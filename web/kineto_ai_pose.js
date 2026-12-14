// Kineto Real-Time AI Pose & Barbell VBT Engine (MediaPipe Tasks Vision)
// Работает локально в браузере на WebGL GPU с живой веб-камерой или загруженным видео.

(function () {
  if (window.KinetoPoseEngine) return;

  const VISION_CDN =
    'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/vision_bundle.mjs';
  const WASM_ROOT =
    'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/wasm';
  const MODEL_URL =
    'https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task';

  let sharedLandmarkerPromise = null;
  const sessions = new Map();
  const listeners = new Map();

  function emitTelemetry(sessionId, payload) {
    const fn = listeners.get(sessionId);
    if (typeof fn === 'function') {
      try {
        fn(JSON.stringify(payload));
      } catch (_) {}
    }
  }

  async function getPoseLandmarker() {
    if (sharedLandmarkerPromise) return sharedLandmarkerPromise;
    sharedLandmarkerPromise = (async () => {
      const mod = await import(VISION_CDN);
      const FilesetResolver = mod.FilesetResolver;
      const PoseLandmarker = mod.PoseLandmarker;
      const vision = await FilesetResolver.forVisionTasks(WASM_ROOT);
      try {
        return await PoseLandmarker.createFromOptions(vision, {
          baseOptions: { modelAssetPath: MODEL_URL, delegate: 'GPU' },
          runningMode: 'VIDEO',
          numPoses: 1,
          minPoseDetectionConfidence: 0.45,
          minPosePresenceConfidence: 0.45,
          minTrackingConfidence: 0.45,
        });
      } catch (_) {
        // Fallback на CPU, если WebGL-делегат недоступен
        return await PoseLandmarker.createFromOptions(vision, {
          baseOptions: { modelAssetPath: MODEL_URL, delegate: 'CPU' },
          runningMode: 'VIDEO',
          numPoses: 1,
        });
      }
    })();
    return sharedLandmarkerPromise;
  }

  function angleDeg(a, b, c) {
    const abx = a.x - b.x;
    const aby = a.y - b.y;
    const cbx = c.x - b.x;
    const cby = c.y - b.y;
    const dot = abx * cbx + aby * cby;
    const mag = Math.hypot(abx, aby) * Math.hypot(cbx, cby);
    if (mag < 1e-6) return 180;
    const cos = Math.max(-1, Math.min(1, dot / mag));
    return (Math.acos(cos) * 180) / Math.PI;
  }

  function lineAngleFromVerticalDeg(a, b) {
    const dx = Math.abs(b.x - a.x);
    const dy = Math.abs(b.y - a.y);
    return (Math.atan2(dx, Math.max(dy, 1e-5)) * 180) / Math.PI;
  }

  function lineTiltHorizontalDeg(a, b) {
    const dx = Math.abs(b.x - a.x);
    const dy = Math.abs(b.y - a.y);
    return (Math.atan2(dy, Math.max(dx, 1e-5)) * 180) / Math.PI;
  }

  function pickDominantSide(lm) {
    const leftVis =
      (lm[11].visibility || 0) +
      (lm[13].visibility || 0) +
      (lm[23].visibility || 0) +
      (lm[25].visibility || 0);
    const rightVis =
      (lm[12].visibility || 0) +
      (lm[14].visibility || 0) +
      (lm[24].visibility || 0) +
      (lm[26].visibility || 0);
    return rightVis > leftVis ? 'right' : 'left';
  }

  function drawPin(ctx, x, y, text, warning) {
    ctx.save();
    ctx.beginPath();
    ctx.arc(x, y, 12, 0, Math.PI * 2);
    ctx.fillStyle = warning ? '#FFB020' : '#C8FF00';
    ctx.fill();
    ctx.lineWidth = 2;
    ctx.strokeStyle = '#0A0F1A';
    ctx.stroke();
    ctx.fillStyle = '#0A0F1A';
    ctx.font = '900 12px system-ui, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(String(text), x, y + 0.5);
    ctx.restore();
  }

  function drawBone(ctx, p1, p2, color, width) {
    if (!p1 || !p2) return;
    ctx.save();
    ctx.beginPath();
    ctx.moveTo(p1.x, p1.y);
    ctx.lineTo(p2.x, p2.y);
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.lineCap = 'round';
    ctx.stroke();
    ctx.fillStyle = '#FFFFFF';
    ctx.beginPath();
    ctx.arc(p1.x, p1.y, width * 0.85, 0, Math.PI * 2);
    ctx.arc(p2.x, p2.y, width * 0.85, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  function createTrackerState() {
    return {
      reps: 0,
      repScores: [],
      repState: 'idle', // idle | down | bottom | up
      phaseIndex: 0,
      phaseBadge: 'LIVE · ГОТОВ К ПОДХОДУ',
      baselineTrackY: null,
      baselineHipY: null,
      prevTrackY: null,
      prevTrackX: null,
      prevTimeMs: null,
      smoothVelMs: 0,
      direction: 0,
      peakSpeedCurRep: 0,
      rep1PeakSpeed: 0,
      upSpeedSum: 0,
      upSpeedSamples: 0,
      repStartMs: null,
      bottomStartMs: null,
      maxDepthCmCurRep: 0,
      barTrail: [], // {x, y, vel, dir}
      curveSamples: [], // 0..1 normalized for Flutter chart
      lastEmitMs: 0,
      punchCooldownMs: 0,
    };
  }

  function toCanvasPt(lmPt, w, h, mirrored) {
    return {
      x: (mirrored ? 1.0 - lmPt.x : lmPt.x) * w,
      y: lmPt.y * h,
      v: lmPt.visibility || 0.8,
    };
  }

  function processFrame(session, nowMs) {
    if (session.stopped) return;
    session.rafId = requestAnimationFrame((ts) => processFrame(session, ts));

    const video = session.video;
    const canvas = session.canvas;
    if (!video || !canvas || video.readyState < 2 || session.paused) return;

    const rect = canvas.getBoundingClientRect();
    const cw = Math.max(240, Math.round(rect.width || 640));
    const ch = Math.max(240, Math.round(rect.height || 480));
    if (canvas.width !== cw || canvas.height !== ch) {
      canvas.width = cw;
      canvas.height = ch;
    }

    const ctx = canvas.getContext('2d');
    ctx.clearRect(0, 0, cw, ch);

    if (!session.landmarker) return;
    if (video.currentTime === session.lastVideoTime) return;
    session.lastVideoTime = video.currentTime;

    let result = null;
    try {
      result = session.landmarker.detectForVideo(video, nowMs);
    } catch (_) {
      return;
    }

    const poses = result && result.landmarks ? result.landmarks : [];
    const st = session.tracker;
    const cfg = session.config;
    const mirrored = cfg.source === 'camera' && cfg.mirrored;

    if (!poses.length || !poses[0] || poses[0].length < 29) {
      // Человек ещё не в кадре — рисуем направляющую рамку
      ctx.save();
      ctx.strokeStyle = 'rgba(200, 255, 0, 0.45)';
      ctx.setLineDash([8, 8]);
      ctx.lineWidth = 2;
      ctx.strokeRect(cw * 0.16, ch * 0.08, cw * 0.68, ch * 0.84);
      ctx.restore();

      if (nowMs - st.lastEmitMs > 180) {
        st.lastEmitMs = nowMs;
        emitTelemetry(session.id, {
          status: 'searching',
          personDetected: false,
          reps: st.reps,
          repScores: st.repScores.slice(-3),
          phaseBadge: 'ВСТАНЬ В КАДР В ПОЛНЫЙ РОСТ',
        });
      }
      return;
    }

    const lm = poses[0];
    const side = pickDominantSide(lm);
    const sIdx = side === 'right' ? 12 : 11;
    const eIdx = side === 'right' ? 14 : 13;
    const wIdx = side === 'right' ? 16 : 15;
    const hIdx = side === 'right' ? 24 : 23;
    const kIdx = side === 'right' ? 26 : 25;
    const aIdx = side === 'right' ? 28 : 27;

    // Точки в координатах canvas (учёт object-fit: cover!)
    const vw = video.videoWidth || cw;
    const vh = video.videoHeight || ch;
    const scale = Math.max(cw / vw, ch / vh);
    const dispW = vw * scale;
    const dispH = vh * scale;
    const offX = (cw - dispW) * 0.5;
    const offY = (ch - dispH) * 0.5;

    const pt = (idx) => {
      const raw = lm[idx];
      const nx = mirrored ? 1.0 - raw.x : raw.x;
      return {
        x: offX + nx * dispW,
        y: offY + raw.y * dispH,
        nx,
        ny: raw.y,
        v: raw.visibility || 0.7,
      };
    };

    const nose = pt(0);
    const lSh = pt(11), rSh = pt(12);
    const lEl = pt(13), rEl = pt(14);
    const lWr = pt(15), rWr = pt(16);
    const lHip = pt(23), rHip = pt(24);
    const lKn = pt(25), rKn = pt(26);
    const lAn = pt(27), rAn = pt(28);

    const sh = pt(sIdx), el = pt(eIdx), wr = pt(wIdx);
    const hip = pt(hIdx), kn = pt(kIdx), an = pt(aIdx);

    const midSh = { x: (lSh.x + rSh.x) / 2, y: (lSh.y + rSh.y) / 2 };
    const midHip = { x: (lHip.x + rHip.x) / 2, y: (lHip.y + rHip.y) / 2 };
    const midWr = { x: (lWr.x + rWr.x) / 2, y: (lWr.y + rWr.y) / 2 };
    const midAn = { x: (lAn.x + rAn.x) / 2, y: (lAn.y + rAn.y) / 2 };

    // Калибровка пиксели -> сантиметры по росту атлета!
    const bodySpanPx = Math.max(
      110,
      Math.abs(midAn.y - nose.y) * 1.12 || Math.abs(midHip.y - midSh.y) * 3.1
    );
    const userHeightCm = Number(cfg.userHeightCm || 178);
    const cmPerPx = userHeightCm / bodySpanPx;

    // Реальные углы суставов
    const elbowDeg = Math.round(angleDeg(sh, el, wr));
    const kneeDeg = Math.round(angleDeg(hip, kn, an));
    const torsoDeg = Math.round(lineAngleFromVerticalDeg(hip, sh));
    const forearmDeg = Math.round(lineAngleFromVerticalDeg(el, wr));
    const barTiltDeg = Number(lineTiltHorizontalDeg(lWr, rWr).toFixed(1));
    const shouldersDeg = Number(lineTiltHorizontalDeg(lSh, rSh).toFixed(1));
    const hipsOffCenterCm = Number(
      (Math.abs(midHip.x - midAn.x) * cmPerPx).toFixed(1)
    );
    const feetWidthPx = Math.max(20, Math.abs(rAn.x - lAn.x));
    const kneesWidthPx = Math.abs(rKn.x - lKn.x);
    const kneesVsFeetCm = Math.round((kneesWidthPx - feetWidthPx) * cmPerPx);

    // Угол бедра до параллели (0° = бедро строго горизонтально)
    const thighDx = Math.abs(kn.x - hip.x);
    const thighDy = kn.y - hip.y; // положительное = таз выше колена, <=0 = ниже параллели!
    const degToParallel = Math.max(
      -12,
      Math.min(75, Math.round((Math.atan2(thighDy, Math.max(thighDx, 20)) * 180) / Math.PI))
    );

    // Опорная точка для трекинга скорости (м/с) зависит от упражнения
    const ex = cfg.exercise || 'backSquat';
    let trackPt = midWr;
    if (ex === 'backSquat') trackPt = midSh;
    else if (ex === 'pushUps') trackPt = midSh;
    else if (ex === 'pushPress') trackPt = wr;
    else if (ex === 'boxing') {
      // Берём более быструю руку
      trackPt = lWr.y < rWr.y ? lWr : rWr;
    }

    if (st.baselineTrackY === null) st.baselineTrackY = trackPt.y;
    if (st.baselineHipY === null) st.baselineHipY = midHip.y;

    const dtSec = st.prevTimeMs ? Math.max(0.012, (nowMs - st.prevTimeMs) / 1000) : 0.033;
    let rawVelMs = 0;
    let dir = 0;
    if (st.prevTrackY !== null) {
      const dyPx = st.prevTrackY - trackPt.y; // >0 вверх, <0 вниз
      const dxPx = trackPt.x - (st.prevTrackX || trackPt.x);
      const distCm =
        ex === 'boxing'
          ? Math.hypot(dxPx, dyPx) * cmPerPx
          : Math.abs(dyPx) * cmPerPx;
      rawVelMs = Math.min(4.5, distCm / 100.0 / dtSec);
      if (Math.abs(dyPx) > 1.8) dir = dyPx > 0 ? 1 : -1;
    }
    st.smoothVelMs = st.smoothVelMs * 0.65 + rawVelMs * 0.35;
    if (st.smoothVelMs < 0.05) dir = 0;
    st.direction = dir;
    st.prevTrackY = trackPt.y;
    st.prevTrackX = trackPt.x;
    st.prevTimeMs = nowMs;

    // Хвост траектории штанги / руки
    st.barTrail.push({ x: trackPt.x, y: trackPt.y, vel: st.smoothVelMs, dir });
    if (st.barTrail.length > 42) st.barTrail.shift();

    // Показатели глубины / высоты
    const barDepthCm = Math.max(0, Math.round((trackPt.y - st.baselineTrackY) * cmPerPx));
    const barVsShoulderCm = Math.round((midSh.y - midWr.y) * cmPerPx);
    const barFloorCm = Math.max(10, Math.round((midAn.y - midWr.y) * cmPerPx));
    const barAheadMidfootCm = Number((Math.abs(wr.x - an.x) * cmPerPx).toFixed(1));
    const lowBackShiftMm = Math.round((midHip.y - st.baselineHipY) * cmPerPx * 10);

    // Реальный автомат подсчёта повторений и фаз!
    let parallelMet = degToParallel <= 12;
    let isAtBottomVerdict = false;
    let verdictCues = [];
    let score = 92;
    let curveVal = 0.2;

    if (ex === 'backSquat') {
      curveVal = Math.max(0, Math.min(1, barDepthCm / 62));
      if (barDepthCm > st.maxDepthCmCurRep) st.maxDepthCmCurRep = barDepthCm;
      if (kneeDeg > 152 && barDepthCm < 12) {
        if (st.repState === 'bottom' || st.repState === 'up') {
          st.reps += 1;
          const repScore = Math.max(
            70,
            Math.min(100, (st.maxDepthCmCurRep >= 38 ? 96 : 82) - Math.max(0, torsoDeg - 36))
          );
          st.repScores.push(repScore);
          if (st.reps === 1) st.rep1PeakSpeed = Math.max(0.25, st.peakSpeedCurRep);
          st.peakSpeedCurRep = 0;
          st.maxDepthCmCurRep = 0;
        }
        st.repState = 'idle';
        st.phaseIndex = 0;
        st.phaseBadge = 'LIVE · ГОТОВ К ПРИСЕДУ';
        // Плавно подстраиваем базовую высоту стоя
        st.baselineTrackY = st.baselineTrackY * 0.94 + trackPt.y * 0.06;
      } else if (kneeDeg < 115 || degToParallel <= 14) {
        st.repState = 'bottom';
        st.phaseIndex = 1;
        st.phaseBadge = 'LIVE · НИЖНЯЯ ТОЧКА';
        isAtBottomVerdict = true;
        parallelMet = degToParallel <= 12;
        verdictCues = parallelMet
          ? [
              `угол бедра ${degToParallel}° — параллель пройдена!`,
              `угол колена ${kneeDeg}° • глубина ${barDepthCm} см`,
              `корпус ${torsoDeg}° — уверенный контроль`,
            ]
          : [
              `бедро ещё на ${degToParallel}° выше параллели`,
              `опусти таз ещё на ${Math.max(2, Math.round(degToParallel * 0.35))} см ниже`,
              `держи грудь выше (наклон сейчас ${torsoDeg}°)`,
            ];
      } else if (dir < 0) {
        st.repState = 'down';
        st.phaseIndex = 0;
        st.phaseBadge = 'LIVE · СПУСК';
      } else if (dir > 0) {
        st.repState = 'up';
        st.phaseIndex = st.smoothVelMs < 0.22 ? 2 : 3;
        st.phaseBadge = st.smoothVelMs < 0.22 ? 'LIVE · МЁРТВАЯ ТОЧКА' : 'LIVE · МОЩНЫЙ ПОДЪЁМ';
      }
      score = Math.max(70, Math.min(100, 96 - Math.max(0, torsoDeg - 38) - (barAheadMidfootCm > 8 ? 5 : 0)));
    } else if (ex === 'pushPress') {
      curveVal = Math.max(0, Math.min(1, (barVsShoulderCm + 12) / 62));
      if (barVsShoulderCm > 28 && elbowDeg > 142) {
        if (st.repState !== 'up') {
          st.reps += 1;
          const repScore = Math.max(74, Math.min(100, 98 - Math.max(0, torsoDeg - 12)));
          st.repScores.push(repScore);
          if (st.reps === 1) st.rep1PeakSpeed = Math.max(0.35, st.peakSpeedCurRep);
          st.peakSpeedCurRep = 0;
        }
        st.repState = 'up';
        st.phaseIndex = 2;
        st.phaseBadge = 'LIVE · ФИКСАЦИЯ НАВЕРХУ';
      } else if (kneeDeg < 156 && barVsShoulderCm < 12) {
        st.repState = 'down';
        st.phaseIndex = 0;
        st.phaseBadge = 'LIVE · ПОДСЕД (DIP)';
      } else if (dir > 0 && barVsShoulderCm >= 4) {
        st.phaseIndex = 1;
        st.phaseBadge = 'LIVE · ВЫТАЛКИВАНИЕ';
      } else {
        st.repState = 'idle';
        st.phaseIndex = 3;
        st.phaseBadge = 'LIVE · СТАРТ / СПУСК';
      }
      score = Math.max(72, Math.min(100, 98 - Math.max(0, torsoDeg - 10) - (barAheadMidfootCm > 9 ? 6 : 0)));
    } else if (ex === 'deadlift') {
      curveVal = Math.max(0, Math.min(1, (barFloorCm - 18) / 74));
      if (torsoDeg > 34 && barFloorCm < 52) {
        st.repState = 'down';
        st.phaseIndex = 0;
        st.phaseBadge = 'LIVE · СРЫВ / НАКЛОН';
      } else if (torsoDeg < 16 && barFloorCm >= 62) {
        if (st.repState === 'down' || st.repState === 'up') {
          st.reps += 1;
          const repScore = Math.max(72, Math.min(100, Math.round(98 - barTiltDeg * 3 - shouldersDeg * 2)));
          st.repScores.push(repScore);
          if (st.reps === 1) st.rep1PeakSpeed = Math.max(0.3, st.peakSpeedCurRep);
          st.peakSpeedCurRep = 0;
        }
        st.repState = 'idle';
        st.phaseIndex = 2;
        st.phaseBadge = 'LIVE · ЛОКАУТ ЗАСЧИТАН';
      } else if (dir > 0) {
        st.repState = 'up';
        st.phaseIndex = 1;
        st.phaseBadge = 'LIVE · ТЯГА ВВЕРХ';
      } else {
        st.phaseIndex = 3;
        st.phaseBadge = 'LIVE · ОПУСКАНИЕ';
      }
      score = Math.max(70, Math.min(100, Math.round(98 - barTiltDeg * 2.5 - shouldersDeg * 2)));
    } else if (ex === 'pushUps') {
      curveVal = Math.max(0, Math.min(1, (175 - elbowDeg) / 100));
      if (elbowDeg < 105) {
        st.repState = 'bottom';
        st.phaseIndex = 1;
        st.phaseBadge = 'LIVE · НИЖНЯЯ ТОЧКА';
        isAtBottomVerdict = true;
        parallelMet = elbowDeg <= 95;
        verdictCues = [
          `угол в локтях: ${elbowDeg}°`,
          parallelMet ? 'глубина отличная — выжимаем вверх!' : 'опусти грудь чуть ниже до 90°',
        ];
      } else if (elbowDeg > 152) {
        if (st.repState === 'bottom') {
          st.reps += 1;
          st.repScores.push(95);
        }
        st.repState = 'idle';
        st.phaseIndex = 2;
        st.phaseBadge = 'LIVE · УПОР ЛЁЖА';
      } else {
        st.phaseIndex = dir > 0 ? 3 : 0;
        st.phaseBadge = dir > 0 ? 'LIVE · ЖИМ ВВЕРХ' : 'LIVE · СПУСК';
      }
      score = Math.max(75, Math.min(100, 96 - Math.round(shouldersDeg * 2)));
    } else if (ex === 'boxing') {
      curveVal = Math.max(0, Math.min(1, st.smoothVelMs / 2.6));
      if (st.smoothVelMs > 1.35 && nowMs - st.punchCooldownMs > 420) {
        st.reps += 1;
        st.punchCooldownMs = nowMs;
        st.repScores.push(Math.min(100, Math.round(80 + st.smoothVelMs * 7)));
        st.phaseIndex = 1;
        st.phaseBadge = 'LIVE · УДАР ЗАСЧИТАН!';
      } else {
        st.phaseIndex = elbowDeg < 110 ? 0 : 2;
        st.phaseBadge = elbowDeg < 110 ? 'LIVE · БОЕВАЯ СТОЙКА' : 'LIVE · ВОЗВРАТ В ЗАЩИТУ';
      }
      score = Math.min(100, Math.round(84 + Math.min(16, st.smoothVelMs * 8)));
    } else {
      // freeWorkout
      curveVal = Math.max(0, Math.min(1, st.smoothVelMs / 1.8));
      if (st.smoothVelMs > 0.65 && nowMs - st.punchCooldownMs > 900) {
        st.reps += 1;
        st.punchCooldownMs = nowMs;
        st.repScores.push(94);
      }
      st.phaseIndex = dir > 0 ? 1 : dir < 0 ? 0 : 2;
      st.phaseBadge = dir > 0 ? 'LIVE · АКТИВНАЯ ФАЗА' : 'LIVE · КОНТРОЛЬ ПОЗЫ';
      score = Math.max(76, Math.min(100, Math.round(97 - shouldersDeg * 2)));
    }

    if (st.smoothVelMs > st.peakSpeedCurRep) st.peakSpeedCurRep = st.smoothVelMs;
    if (dir > 0) {
      st.upSpeedSum += st.smoothVelMs;
      st.upSpeedSamples += 1;
    }

    st.curveSamples.push(curveVal);
    if (st.curveSamples.length > 40) st.curveSamples.shift();

    // =========================================================================
    // ОТРИСОВКА LIVE AI-ОВЕРЛЕЯ ПРЯМО ПОВЕРХ РЕАЛЬНОГО ВИДЕО С КАМЕРЫ!
    // =========================================================================

    // 1. Вертикальная пунктирная ось середины стоп
    ctx.save();
    ctx.setLineDash([6, 6]);
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.45)';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.moveTo(midAn.x, Math.max(20, nose.y - 45));
    ctx.lineTo(midAn.x, Math.min(ch - 10, midAn.y + 10));
    ctx.stroke();

    // Горизонтальная линия параллели на уровне колена для приседа
    if (ex === 'backSquat') {
      ctx.strokeStyle = parallelMet ? '#C8FF00' : 'rgba(56, 189, 248, 0.75)';
      ctx.beginPath();
      ctx.moveTo(kn.x - 95, kn.y);
      ctx.lineTo(kn.x + 95, kn.y);
      ctx.stroke();
    }
    ctx.restore();

    // 2. Цветной след траектории штанги / кистей
    if (st.barTrail.length >= 2) {
      ctx.save();
      for (let i = 1; i < st.barTrail.length; i++) {
        const a = st.barTrail[i - 1];
        const b = st.barTrail[i];
        const alpha = (i / st.barTrail.length) * 0.9;
        ctx.beginPath();
        ctx.moveTo(a.x, a.y);
        ctx.lineTo(b.x, b.y);
        ctx.strokeStyle =
          b.dir > 0
            ? `rgba(56, 189, 248, ${alpha})`
            : `rgba(255, 176, 32, ${alpha})`;
        ctx.lineWidth = 3.2;
        ctx.lineCap = 'round';
        ctx.stroke();
      }
      ctx.restore();
    }

    // 3. Неоновый скелет поверх реального человека!
    drawBone(ctx, lSh, rSh, '#38BDF8', 3.2);
    drawBone(ctx, lHip, rHip, '#38BDF8', 3.2);
    drawBone(ctx, lSh, lHip, '#C8FF00', 4.0);
    drawBone(ctx, rSh, rHip, '#C8FF00', 4.0);
    drawBone(ctx, lSh, lEl, '#86EFAC', 3.4);
    drawBone(ctx, lEl, lWr, '#38BDF8', 3.4);
    drawBone(ctx, rSh, rEl, '#86EFAC', 3.4);
    drawBone(ctx, rEl, rWr, '#38BDF8', 3.4);
    drawBone(ctx, lHip, lKn, '#C8FF00', 4.2);
    drawBone(ctx, lKn, lAn, '#38BDF8', 4.0);
    drawBone(ctx, rHip, rKn, '#C8FF00', 4.2);
    drawBone(ctx, rKn, rAn, '#38BDF8', 4.0);

    // Горизонтальная линия грифа для тяги / жима
    if (ex === 'deadlift' || ex === 'pushPress') {
      drawBone(ctx, lWr, rWr, '#38BDF8', 2.6);
    }

    // 4. Голубое кольцо трекинга штанги / ключевой точки + плавающая пилюля скорости!
    ctx.save();
    ctx.beginPath();
    ctx.arc(trackPt.x, trackPt.y, 17, 0, Math.PI * 2);
    ctx.fillStyle = 'rgba(56, 189, 248, 0.25)';
    ctx.fill();
    ctx.lineWidth = 2.8;
    ctx.strokeStyle = '#38BDF8';
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(trackPt.x, trackPt.y, 4.5, 0, Math.PI * 2);
    ctx.fillStyle = '#FFFFFF';
    ctx.fill();

    // Пилюля скорости рядом со штангой (как в Reels Clip 2!)
    const pillText = `${st.smoothVelMs.toFixed(2)} м/с ${dir > 0 ? '▲' : dir < 0 ? '▼' : '●'}`;
    ctx.font = '800 12px system-ui, sans-serif';
    const tw = ctx.measureText(pillText).width + 18;
    const px = Math.min(cw - tw - 8, Math.max(8, trackPt.x + 22));
    const py = Math.min(ch - 32, Math.max(36, trackPt.y - 14));
    ctx.fillStyle = 'rgba(10, 15, 26, 0.82)';
    ctx.beginPath();
    ctx.roundRect(px, py - 13, tw, 26, 13);
    ctx.fill();
    ctx.strokeStyle = dir >= 0 ? '#38BDF8' : '#FFB020';
    ctx.lineWidth = 1.4;
    ctx.stroke();
    ctx.fillStyle = dir >= 0 ? '#38BDF8' : '#FFB020';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'middle';
    ctx.fillText(pillText, px + 9, py);
    ctx.restore();

    // 5. Пронумерованные пины 1, 2, 3, 4 прямо на суставах человека!
    if (ex === 'deadlift') {
      drawPin(ctx, rWr.x + 14, rWr.y - 12, '1', barTiltDeg > 3.5);
      drawPin(ctx, midHip.x, midHip.y - 12, '2', hipsOffCenterCm > 4);
      drawPin(ctx, lSh.x - 14, lSh.y - 10, '3', shouldersDeg > 3.5);
      drawPin(ctx, rKn.x + 16, rKn.y, '4', kneesVsFeetCm < -4);
    } else if (ex === 'backSquat') {
      drawPin(ctx, midSh.x + 18, midSh.y - 8, '1', false);
      drawPin(ctx, hip.x - 18, hip.y, '2', !parallelMet && isAtBottomVerdict);
      drawPin(ctx, kn.x + 18, kn.y, '3', false);
    } else {
      drawPin(ctx, el.x + 16, el.y, '1', false);
      drawPin(ctx, midSh.x - 18, (midSh.y + midHip.y) * 0.5, '2', torsoDeg > 15);
      drawPin(ctx, hip.x - 18, hip.y, '3', Math.abs(lowBackShiftMm) > 25);
    }

    // 6. Отправляем живую телеметрию в Flutter (~12 Гц)
    if (nowMs - st.lastEmitMs >= 80) {
      st.lastEmitMs = nowMs;
      const peakNow = Math.max(st.peakSpeedCurRep, st.rep1PeakSpeed, st.smoothVelMs);
      const avgUp =
        st.upSpeedSamples > 0 ? st.upSpeedSum / st.upSpeedSamples : st.smoothVelMs;
      const velLoss =
        st.rep1PeakSpeed > 0.1 && st.reps >= 2
          ? Math.max(-50, Math.min(15, ((st.peakSpeedCurRep - st.rep1PeakSpeed) / st.rep1PeakSpeed) * 100))
          : 0;

      const liveMetrics =
        ex === 'deadlift'
          ? [
              { pin: 1, label: 'Перекос штанги/рук', value: `${barTiltDeg}°`, warn: barTiltDeg > 3.5 },
              { pin: 2, label: 'Таз от центра стоп', value: `${hipsOffCenterCm} см`, warn: hipsOffCenterCm > 4 },
              { pin: 3, label: 'Уровень плеч', value: `${shouldersDeg}°`, warn: shouldersDeg > 3.5 },
              { pin: 4, label: 'Колени vs стопы', value: `${kneesVsFeetCm} см`, warn: kneesVsFeetCm < -4 },
              { label: 'Высота рук от пола', value: `${barFloorCm} см`, warn: false },
            ]
          : ex === 'backSquat'
          ? [
              { pin: 1, label: 'Глубина приседа', value: `${barDepthCm} см`, warn: false },
              { pin: 2, label: 'До параллели', value: `${degToParallel}°`, warn: isAtBottomVerdict && !parallelMet },
              { pin: 3, label: 'Угол колена', value: `${kneeDeg}°`, warn: false },
              { label: 'Наклон корпуса', value: `${torsoDeg}°`, warn: torsoDeg > 42 },
              { label: 'Уровень плеч', value: `${shouldersDeg}°`, warn: shouldersDeg > 4 },
            ]
          : [
              { pin: 1, label: 'Угол локтя', value: `${elbowDeg}°`, warn: false },
              { pin: 2, label: 'Наклон корпуса', value: `${torsoDeg}°`, warn: torsoDeg > 16 },
              { pin: 3, label: 'Смещение таза', value: `${lowBackShiftMm >= 0 ? '+' : ''}${lowBackShiftMm} мм`, warn: Math.abs(lowBackShiftMm) > 25 },
              { label: 'Угол колена', value: `${kneeDeg}°`, warn: false },
              { label: 'Предплечье от верт.', value: `${forearmDeg}°`, warn: forearmDeg > 20 },
              { label: 'Руки vs плечи', value: `${barVsShoulderCm >= 0 ? '+' : ''}${barVsShoulderCm} см`, warn: false },
            ];

      const repChecks = [
        {
          label: ex === 'backSquat' ? 'Глубина до параллели' : 'Симметрия плеч',
          status: (ex === 'backSquat' ? parallelMet : shouldersDeg <= 4) ? 'ok' : 'warn',
          detail: ex === 'backSquat' ? `${degToParallel}° до линии` : `${shouldersDeg}° перекос`,
        },
        {
          label: 'Контроль корпуса',
          status: torsoDeg <= (ex === 'backSquat' || ex === 'deadlift' ? 44 : 18) ? 'ok' : 'warn',
          detail: `${torsoDeg}° от вертикали`,
        },
        {
          label: 'Авто-счётчик повторений',
          status: st.reps > 0 ? 'ok' : 'wait',
          detail: st.reps > 0 ? `${st.reps} повт. выполнено` : 'начни движение',
        },
      ];

      emitTelemetry(session.id, {
        status: 'tracking',
        personDetected: true,
        reps: st.reps,
        repScores: st.repScores.slice(-3),
        score,
        phaseIndex: st.phaseIndex,
        phaseBadge: st.phaseBadge,
        velocityMs: Number(st.smoothVelMs.toFixed(2)),
        direction: dir,
        barHeightCm: ex === 'deadlift' ? barFloorCm : barVsShoulderCm,
        peakSpeedMs: Number(peakNow.toFixed(2)),
        avgUpSpeedMs: Number(avgUp.toFixed(2)),
        velocityLossPct: Number(velLoss.toFixed(0)),
        barDepthCm,
        degreesToParallel: degToParallel,
        parallelMet,
        isAtBottomVerdict,
        verdictCues,
        liveMetrics,
        repChecks,
        curveSamples: st.curveSamples.slice(-40),
      });
    }
  }

  async function startCameraStream(session) {
    stopMedia(session);
    const facingMode = session.config.facingMode || 'user';
    const stream = await navigator.mediaDevices.getUserMedia({
      video: {
        facingMode: { ideal: facingMode },
        width: { ideal: 960 },
        height: { ideal: 720 },
      },
      audio: false,
    });
    if (session.stopped) {
      stream.getTracks().forEach((t) => t.stop());
      return;
    }
    session.stream = stream;
    session.video.srcObject = stream;
    session.video.loop = false;
    session.video.style.transform =
      session.config.mirrored && facingMode === 'user' ? 'scaleX(-1)' : 'none';
    await session.video.play();
  }

  function stopMedia(session) {
    if (session.stream) {
      try {
        session.stream.getTracks().forEach((t) => t.stop());
      } catch (_) {}
      session.stream = null;
    }
    if (session.objectUrl) {
      try {
        URL.revokeObjectURL(session.objectUrl);
      } catch (_) {}
      session.objectUrl = null;
    }
    if (session.video) {
      session.video.srcObject = null;
      session.video.removeAttribute('src');
    }
  }

  window.KinetoPoseEngine = {
    registerListener(sessionId, cb) {
      listeners.set(sessionId, cb);
    },
    unregisterListener(sessionId) {
      listeners.delete(sessionId);
    },
    async startSession(sessionId, containerEl, configJson) {
      this.stopSession(sessionId);
      const config =
        typeof configJson === 'string' ? JSON.parse(configJson) : configJson || {};

      containerEl.innerHTML = '';
      containerEl.style.position = 'relative';
      containerEl.style.width = '100%';
      containerEl.style.height = '100%';
      containerEl.style.background = '#0B111D';
      containerEl.style.overflow = 'hidden';

      const video = document.createElement('video');
      video.autoplay = true;
      video.muted = true;
      video.playsInline = true;
      video.style.width = '100%';
      video.style.height = '100%';
      video.style.objectFit = 'cover';
      video.style.display = 'block';

      const canvas = document.createElement('canvas');
      canvas.style.position = 'absolute';
      canvas.style.inset = '0';
      canvas.style.width = '100%';
      canvas.style.height = '100%';
      canvas.style.pointerEvents = 'none';

      containerEl.appendChild(video);
      containerEl.appendChild(canvas);

      const session = {
        id: sessionId,
        containerEl,
        video,
        canvas,
        config,
        stream: null,
        objectUrl: null,
        landmarker: null,
        rafId: null,
        paused: false,
        stopped: false,
        lastVideoTime: -1,
        tracker: createTrackerState(),
      };
      sessions.set(sessionId, session);

      emitTelemetry(sessionId, {
        status: 'loading_camera',
        phaseBadge: 'ЗАПУСК КАМЕРЫ И ИИ-МОДЕЛИ…',
      });

      try {
        if ((config.source || 'camera') === 'camera') {
          await startCameraStream(session);
        }
        emitTelemetry(sessionId, {
          status: 'loading_ai',
          phaseBadge: 'ЗАГРУЗКА НЕЙРОСЕТИ СКЕЛЕТА…',
        });
        session.landmarker = await getPoseLandmarker();
        if (session.stopped) return;
        emitTelemetry(sessionId, {
          status: 'ready',
          phaseBadge: 'ИИ ГОТОВ • ВСТАНЬ В КАДР',
        });
        session.rafId = requestAnimationFrame((ts) => processFrame(session, ts));
      } catch (err) {
        if (!session.stopped) {
          emitTelemetry(sessionId, {
            status: 'error',
            error:
              err && err.name === 'NotAllowedError'
                ? 'Разрешите доступ к камере в браузере (значок камеры в адресной строке) или загрузите своё видео.'
                : 'Камера не найдена или занята другим приложением. Можно загрузить видео тренировки или включить Демо.',
          });
        }
      }
    },

    async pickAndAnalyzeVideo(sessionId) {
      const session = sessions.get(sessionId);
      if (!session) return;
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = 'video/*';
      input.onchange = async () => {
        const file = input.files && input.files[0];
        if (!file || session.stopped) return;
        if (file.type && !file.type.startsWith('video/')) {
          emitTelemetry(sessionId, {
            status: 'error',
            error: 'Разрешены только видеофайлы (MP4, WebM, MOV).',
          });
          return;
        }
        if (file.size > 300 * 1024 * 1024) {
          emitTelemetry(sessionId, {
            status: 'error',
            error: 'Видео слишком большое (макс. 300 МБ для локального ИИ-разбора).',
          });
          return;
        }
        stopMedia(session);
        session.config.source = 'video';
        session.tracker = createTrackerState();
        session.objectUrl = URL.createObjectURL(file);
        session.video.src = session.objectUrl;
        session.video.loop = true;
        session.video.muted = true;
        session.video.style.transform = 'none';
        try {
          await session.video.play();
          if (!session.landmarker) {
            emitTelemetry(sessionId, {
              status: 'loading_ai',
              phaseBadge: 'ЗАГРУЗКА ИИ ДЛЯ АНАЛИЗА ВИДЕО…',
            });
            session.landmarker = await getPoseLandmarker();
          }
          if (!session.rafId && !session.stopped) {
            session.rafId = requestAnimationFrame((ts) => processFrame(session, ts));
          }
          const safeFileName = String(file.name || 'video').replace(/[^\w.\-а-яА-ЯёЁ ]/g, '').slice(0, 48);
          emitTelemetry(sessionId, {
            status: 'ready',
            phaseBadge: `АНАЛИЗ ВИДЕО: ${safeFileName}`,
          });
        } catch (_) {
          emitTelemetry(sessionId, {
            status: 'error',
            error: 'Не удалось воспроизвести выбранный видеофайл.',
          });
        }
      };
      input.click();
    },

    async updateConfig(sessionId, configJson) {
      const session = sessions.get(sessionId);
      if (!session) return;
      const next =
        typeof configJson === 'string' ? JSON.parse(configJson) : configJson || {};
      const needRestartCam =
        (next.source === 'camera' && session.config.source !== 'camera') ||
        (next.source === 'camera' && next.facingMode !== session.config.facingMode);
      const exerciseChanged = next.exercise !== session.config.exercise;

      session.config = Object.assign({}, session.config, next);
      if (exerciseChanged) {
        session.tracker = createTrackerState();
      }
      if (session.video && session.config.source === 'camera') {
        session.video.style.transform =
          session.config.mirrored && (session.config.facingMode || 'user') === 'user'
            ? 'scaleX(-1)'
            : 'none';
      }
      if (needRestartCam) {
        try {
          await startCameraStream(session);
        } catch (_) {}
      }
    },

    setPaused(sessionId, paused) {
      const session = sessions.get(sessionId);
      if (!session) return;
      session.paused = !!paused;
      if (session.video && session.config.source === 'video') {
        if (paused) session.video.pause();
        else session.video.play().catch(() => {});
      }
    },

    resetReps(sessionId) {
      const session = sessions.get(sessionId);
      if (!session) return;
      session.tracker = createTrackerState();
    },

    stopSession(sessionId) {
      const session = sessions.get(sessionId);
      if (!session) return;
      session.stopped = true;
      if (session.rafId) cancelAnimationFrame(session.rafId);
      stopMedia(session);
      sessions.delete(sessionId);
    },
  };

  Object.freeze(window.KinetoPoseEngine);

  // Гарантированное отключение веб-камеры при закрытии вкладки (защита приватности)
  window.addEventListener('pagehide', () => {
    for (const sid of Array.from(sessions.keys())) {
      window.KinetoPoseEngine.stopSession(sid);
    }
  });
})();
