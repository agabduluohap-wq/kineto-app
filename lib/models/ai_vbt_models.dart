// Модели ИИ-биомеханики, живой камеры тренировок и VBT (Velocity-Based Training)
// Поддерживает 6 режимов камеры + парсинг реальной телеметрии MediaPipe 33 точек.

import 'dart:convert';
import 'dart:math' as math;

enum VbtExerciseType {
  backSquat,
  pushPress,
  deadlift,
  pushUps,
  boxing,
  freeWorkout;

  String get title {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 'ШВУНГ / ЖИМ ВВЕРХ';
      case VbtExerciseType.backSquat:
        return 'ПРИСЕДАНИЯ';
      case VbtExerciseType.deadlift:
        return 'СТАНОВАЯ ТЯГА';
      case VbtExerciseType.pushUps:
        return 'ОТЖИМАНИЯ';
      case VbtExerciseType.boxing:
        return 'БОКС / УДАРЫ';
      case VbtExerciseType.freeWorkout:
        return 'СВОБОДНАЯ КАМЕРА';
    }
  }

  String get shortLabel {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 'Швунг';
      case VbtExerciseType.backSquat:
        return 'Присед';
      case VbtExerciseType.deadlift:
        return 'Тяга';
      case VbtExerciseType.pushUps:
        return 'Отжимания';
      case VbtExerciseType.boxing:
        return 'Бокс';
      case VbtExerciseType.freeWorkout:
        return 'Свободно';
    }
  }

  String get englishCode {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 'PUSH PRESS';
      case VbtExerciseType.backSquat:
        return 'BACK SQUAT';
      case VbtExerciseType.deadlift:
        return 'DEADLIFT';
      case VbtExerciseType.pushUps:
        return 'PUSH-UPS';
      case VbtExerciseType.boxing:
        return 'BOXING SPEED';
      case VbtExerciseType.freeWorkout:
        return 'AI COACH LIVE';
    }
  }

  String get cameraAngleLabel {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 'вид сбоку / спереди';
      case VbtExerciseType.backSquat:
        return 'вид сбоку / 45°';
      case VbtExerciseType.deadlift:
        return 'вид спереди';
      case VbtExerciseType.pushUps:
        return 'вид сбоку';
      case VbtExerciseType.boxing:
        return 'вид спереди';
      case VbtExerciseType.freeWorkout:
        return 'в полный рост';
    }
  }

  String get emoji {
    switch (this) {
      case VbtExerciseType.pushPress:
        return '🏋️';
      case VbtExerciseType.backSquat:
        return '🦵';
      case VbtExerciseType.deadlift:
        return '⚡';
      case VbtExerciseType.pushUps:
        return '💪';
      case VbtExerciseType.boxing:
        return '🥊';
      case VbtExerciseType.freeWorkout:
        return '📷';
    }
  }

  double get defaultWeightKg {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 60.0;
      case VbtExerciseType.backSquat:
        return 80.0;
      case VbtExerciseType.deadlift:
        return 110.0;
      case VbtExerciseType.pushUps:
        return 0.0;
      case VbtExerciseType.boxing:
        return 0.0;
      case VbtExerciseType.freeWorkout:
        return 0.0;
    }
  }

  bool get usesBarbellWeight =>
      this == VbtExerciseType.pushPress ||
      this == VbtExerciseType.backSquat ||
      this == VbtExerciseType.deadlift;

  String get gymJournalKey {
    switch (this) {
      case VbtExerciseType.pushPress:
        return 'Швунг жимовой со штангой';
      case VbtExerciseType.backSquat:
        return 'Приседания со штангой';
      case VbtExerciseType.deadlift:
        return 'Становая тяга со штангой';
      case VbtExerciseType.pushUps:
        return 'Отжимания (ИИ-Камера)';
      case VbtExerciseType.boxing:
        return 'Бокс: скорость ударов (ИИ-Камера)';
      case VbtExerciseType.freeWorkout:
        return 'Свободная тренировка (ИИ-Камера)';
    }
  }

  List<String> get phaseNames {
    switch (this) {
      case VbtExerciseType.pushPress:
        return const ['подсед', 'жим', 'фиксация', 'спуск'];
      case VbtExerciseType.backSquat:
        return const ['спуск', 'дно', 'мёртвая точка', 'подъём'];
      case VbtExerciseType.deadlift:
        return const ['срыв', 'тяга', 'локаут', 'спуск'];
      case VbtExerciseType.pushUps:
        return const ['спуск', 'дно', 'упор', 'жим'];
      case VbtExerciseType.boxing:
        return const ['стойка', 'удар', 'возврат', 'серия'];
      case VbtExerciseType.freeWorkout:
        return const ['старт', 'работа', 'контроль', 'темп'];
    }
  }

  /// Автоподбор режима ИИ-камеры по названию упражнения и виду спорта в плеере тренировок!
  static VbtExerciseType inferFromExercise(String exerciseName, String sport) {
    final n = exerciseName.toLowerCase();
    final sp = sport.toLowerCase();
    if (n.contains('присед') || n.contains('выпад') || n.contains('пистолетик')) {
      return VbtExerciseType.backSquat;
    }
    if (n.contains('станов') || n.contains('тяга') || n.contains('румын')) {
      return VbtExerciseType.deadlift;
    }
    if (n.contains('швунг') ||
        n.contains('жим стоя') ||
        n.contains('армейск') ||
        n.contains('трастер') ||
        n.contains('толчок')) {
      return VbtExerciseType.pushPress;
    }
    if (n.contains('отжим') || n.contains('бёрпи') || n.contains('планк')) {
      return VbtExerciseType.pushUps;
    }
    if (sp.contains('бокс') ||
        sp.contains('mma') ||
        sp.contains('кикбокс') ||
        n.contains('джеб') ||
        n.contains('хук') ||
        n.contains('удар') ||
        n.contains('бой с тенью')) {
      return VbtExerciseType.boxing;
    }
    return VbtExerciseType.freeWorkout;
  }
}

enum VbtHudStyle {
  proTelemetryHud, // Pattern A: Dark Glassmorphic Coach HUD
  editorialDepthCard, // Pattern B: Light Editorial Squat Depth & Sticking Point Card
}

class VbtCheckItem {
  final String label;
  final String status; // 'ok' | 'warn' | 'wait'
  final String detail;

  const VbtCheckItem({
    required this.label,
    required this.status,
    required this.detail,
  });
}

class VbtLiveMetric {
  final int? pinNumber; // 1, 2, 3, 4 (соответствует пинам на видео!)
  final String label;
  final String value;
  final bool isWarning;

  const VbtLiveMetric({
    this.pinNumber,
    required this.label,
    required this.value,
    this.isWarning = false,
  });
}

class VbtRepTelemetry {
  final int repIndex; // количество выполненных повторений или номер текущего
  final List<int> recentRepScores;
  final int score; // 0..100
  final double phaseProgress; // 0.0..1.0 within rep
  final int activePhaseIndex; // 0..3
  final String phaseBadge;
  final double velocityMs; // м/с
  final int direction; // -1 lowering, 0 still, +1 rising
  final double barHeightCm;
  final double peakSpeedMs;
  final double avgUpSpeedMs;
  final double velocityLossPct;
  final double primaryDurationSec;
  final double holdSec;
  final double loweringSec;
  final double barDepthCm;
  final double degreesToParallel;
  final double repElapsedSec;
  final bool parallelMet;
  final bool isAtBottomVerdict;
  final List<String> verdictCues;
  final List<VbtLiveMetric> liveMetrics;
  final List<VbtCheckItem> repChecks;

  const VbtRepTelemetry({
    required this.repIndex,
    this.recentRepScores = const [],
    required this.score,
    required this.phaseProgress,
    required this.activePhaseIndex,
    required this.phaseBadge,
    required this.velocityMs,
    required this.direction,
    required this.barHeightCm,
    required this.peakSpeedMs,
    required this.avgUpSpeedMs,
    required this.velocityLossPct,
    required this.primaryDurationSec,
    required this.holdSec,
    required this.loweringSec,
    required this.barDepthCm,
    required this.degreesToParallel,
    required this.repElapsedSec,
    required this.parallelMet,
    required this.isAtBottomVerdict,
    required this.verdictCues,
    required this.liveMetrics,
    required this.repChecks,
  });
}

/// Живой снимок телеметрии от реальной MediaPipe-камеры (web/kineto_ai_pose.js)
class LiveCameraPoseSnapshot {
  final String status; // loading_camera | loading_ai | ready | searching | tracking | error
  final String? errorMessage;
  final bool personDetected;
  final int repsCount;
  final VbtRepTelemetry telemetry;
  final List<double> curveSamples;

  const LiveCameraPoseSnapshot({
    required this.status,
    this.errorMessage,
    required this.personDetected,
    required this.repsCount,
    required this.telemetry,
    required this.curveSamples,
  });

  factory LiveCameraPoseSnapshot.initial(VbtExerciseType ex) {
    return LiveCameraPoseSnapshot(
      status: 'loading_camera',
      personDetected: false,
      repsCount: 0,
      telemetry: VbtRepTelemetry(
        repIndex: 0,
        score: 100,
        phaseProgress: 0,
        activePhaseIndex: 0,
        phaseBadge: 'ЗАПУСК КАМЕРЫ И ИИ-СЕНСОРА…',
        velocityMs: 0,
        direction: 0,
        barHeightCm: 0,
        peakSpeedMs: 0,
        avgUpSpeedMs: 0,
        velocityLossPct: 0,
        primaryDurationSec: 0,
        holdSec: 0,
        loweringSec: 0,
        barDepthCm: 0,
        degreesToParallel: 45,
        repElapsedSec: 0,
        parallelMet: false,
        isAtBottomVerdict: false,
        verdictCues: const [],
        liveMetrics: const [
          VbtLiveMetric(pinNumber: 1, label: 'ИИ-скелет', value: 'ожидание'),
          VbtLiveMetric(pinNumber: 2, label: 'Корпус', value: '—'),
          VbtLiveMetric(pinNumber: 3, label: 'Глубина / угол', value: '—'),
        ],
        repChecks: const [
          VbtCheckItem(
            label: 'Встань в кадр камеры в полный рост',
            status: 'wait',
            detail: '2–3 метра от камеры',
          ),
        ],
      ),
      curveSamples: const [0.1, 0.1],
    );
  }

  static LiveCameraPoseSnapshot? tryParseJson(
    String rawJson,
    VbtExerciseType ex,
    LiveCameraPoseSnapshot prev,
  ) {
    try {
      final Map<String, dynamic> d = jsonDecode(rawJson);
      final status = d['status']?.toString() ?? prev.status;
      final errorMsg = d['error']?.toString();
      final detected = d['personDetected'] == true;
      final reps = (d['reps'] as num?)?.toInt() ?? prev.repsCount;

      if (status != 'tracking') {
        return LiveCameraPoseSnapshot(
          status: status,
          errorMessage: errorMsg,
          personDetected: detected,
          repsCount: reps,
          telemetry: VbtRepTelemetry(
            repIndex: reps,
            recentRepScores: (d['repScores'] as List?)
                    ?.map((e) => (e as num).toInt())
                    .toList() ??
                prev.telemetry.recentRepScores,
            score: prev.telemetry.score,
            phaseProgress: 0,
            activePhaseIndex: 0,
            phaseBadge: d['phaseBadge']?.toString() ?? prev.telemetry.phaseBadge,
            velocityMs: 0,
            direction: 0,
            barHeightCm: 0,
            peakSpeedMs: prev.telemetry.peakSpeedMs,
            avgUpSpeedMs: prev.telemetry.avgUpSpeedMs,
            velocityLossPct: prev.telemetry.velocityLossPct,
            primaryDurationSec: 0,
            holdSec: 0,
            loweringSec: 0,
            barDepthCm: 0,
            degreesToParallel: 45,
            repElapsedSec: 0,
            parallelMet: false,
            isAtBottomVerdict: false,
            verdictCues: const [],
            liveMetrics: prev.telemetry.liveMetrics,
            repChecks: prev.telemetry.repChecks,
          ),
          curveSamples: prev.curveSamples,
        );
      }

      final metricsRaw = (d['liveMetrics'] as List? ?? const []);
      final metrics = metricsRaw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return VbtLiveMetric(
          pinNumber: (m['pin'] as num?)?.toInt(),
          label: m['label']?.toString() ?? '',
          value: m['value']?.toString() ?? '',
          isWarning: m['warn'] == true,
        );
      }).toList();

      final checksRaw = (d['repChecks'] as List? ?? const []);
      final checks = checksRaw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return VbtCheckItem(
          label: m['label']?.toString() ?? '',
          status: m['status']?.toString() ?? 'wait',
          detail: m['detail']?.toString() ?? '',
        );
      }).toList();

      final curve = (d['curveSamples'] as List? ?? const [])
          .map((e) => (e as num).toDouble().clamp(0.0, 1.0))
          .toList();

      final repScores = (d['repScores'] as List? ?? const [])
          .map((e) => (e as num).toInt())
          .toList();

      return LiveCameraPoseSnapshot(
        status: status,
        personDetected: true,
        repsCount: reps,
        curveSamples: curve.length >= 2 ? curve : const [0.1, 0.1],
        telemetry: VbtRepTelemetry(
          repIndex: reps,
          recentRepScores: repScores,
          score: (d['score'] as num?)?.toInt() ?? 92,
          phaseProgress: 0.5,
          activePhaseIndex: ((d['phaseIndex'] as num?)?.toInt() ?? 0).clamp(0, 3),
          phaseBadge: d['phaseBadge']?.toString() ?? 'LIVE · ТРЕКИНГ',
          velocityMs: (d['velocityMs'] as num?)?.toDouble() ?? 0.0,
          direction: (d['direction'] as num?)?.toInt() ?? 0,
          barHeightCm: (d['barHeightCm'] as num?)?.toDouble() ?? 0.0,
          peakSpeedMs: (d['peakSpeedMs'] as num?)?.toDouble() ?? 0.0,
          avgUpSpeedMs: (d['avgUpSpeedMs'] as num?)?.toDouble() ?? 0.0,
          velocityLossPct: (d['velocityLossPct'] as num?)?.toDouble() ?? 0.0,
          primaryDurationSec: 1.0,
          holdSec: 0.4,
          loweringSec: 1.1,
          barDepthCm: (d['barDepthCm'] as num?)?.toDouble() ?? 0.0,
          degreesToParallel: (d['degreesToParallel'] as num?)?.toDouble() ?? 0.0,
          repElapsedSec: 0.0,
          parallelMet: d['parallelMet'] == true,
          isAtBottomVerdict: d['isAtBottomVerdict'] == true,
          verdictCues: (d['verdictCues'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
          liveMetrics: metrics,
          repChecks: checks,
        ),
      );
    } catch (_) {
      return null;
    }
  }
}

class VbtSessionRecord {
  final String id;
  final String exerciseName;
  final String exerciseCode;
  final double weightKg;
  final int reps;
  final int avgScore;
  final double peakVelocityMs;
  final double velocityLossPct;
  final String dateLabel;

  const VbtSessionRecord({
    required this.id,
    required this.exerciseName,
    required this.exerciseCode,
    required this.weightKg,
    required this.reps,
    required this.avgScore,
    required this.peakVelocityMs,
    required this.velocityLossPct,
    required this.dateLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseName': exerciseName,
        'exerciseCode': exerciseCode,
        'weightKg': weightKg,
        'reps': reps,
        'avgScore': avgScore,
        'peakVelocityMs': peakVelocityMs,
        'velocityLossPct': velocityLossPct,
        'dateLabel': dateLabel,
      };

  factory VbtSessionRecord.fromJson(Map<String, dynamic> j) => VbtSessionRecord(
        id: j['id']?.toString() ?? 'vbt_0',
        exerciseName: j['exerciseName']?.toString() ?? 'Приседания',
        exerciseCode: j['exerciseCode']?.toString() ?? 'BACK SQUAT',
        weightKg: (j['weightKg'] as num?)?.toDouble() ?? 60.0,
        reps: (j['reps'] as num?)?.toInt() ?? 3,
        avgScore: (j['avgScore'] as num?)?.toInt() ?? 92,
        peakVelocityMs: (j['peakVelocityMs'] as num?)?.toDouble() ?? 0.92,
        velocityLossPct: (j['velocityLossPct'] as num?)?.toDouble() ?? -12.0,
        dateLabel: j['dateLabel']?.toString() ?? 'Сегодня',
      );
}

/// Демо-симулятор (используется ТОЛЬКО если пользователь сам переключился на «Демо» или нет камеры)
class VbtKinematicsEngine {
  static VbtRepTelemetry evaluate({
    required VbtExerciseType exercise,
    required int repIndex,
    required double t,
    required double weightKg,
  }) {
    final p = t.clamp(0.0, 1.0);
    final fatigueFactor = 1.0 - (repIndex - 1) * 0.105;
    final baseW = exercise.defaultWeightKg > 0 ? exercise.defaultWeightKg : 60.0;
    final safeW = weightKg > 0 ? weightKg : baseW;
    final loadFactor = (baseW / safeW.clamp(20.0, 260.0)).clamp(0.68, 1.28);
    final speedScale = fatigueFactor * loadFactor;
    final velLoss = repIndex == 1 ? 0.0 : -((repIndex - 1) * 10.5);

    switch (exercise) {
      case VbtExerciseType.pushPress:
        return _evalPushPress(repIndex, p, speedScale, velLoss);
      case VbtExerciseType.backSquat:
        return _evalBackSquat(repIndex, p, speedScale, velLoss);
      case VbtExerciseType.deadlift:
        return _evalDeadlift(repIndex, p, speedScale, velLoss);
      case VbtExerciseType.pushUps:
      case VbtExerciseType.boxing:
      case VbtExerciseType.freeWorkout:
        return _evalBackSquat(repIndex, p, speedScale, velLoss);
    }
  }

  static VbtRepTelemetry _evalPushPress(
    int repIndex,
    double p,
    double speedScale,
    double velLoss,
  ) {
    int phaseIdx;
    int dir;
    double vel;
    double barVsShoulderCm;
    double elbowDeg;
    double kneeDeg;
    double torsoDeg;
    double lowBackMm;
    double forearmDeg;
    double barMidfootCm;

    if (p < 0.22) {
      phaseIdx = 0;
      final u = p / 0.22;
      dir = -1;
      vel = (0.34 * math.sin(u * math.pi)) * speedScale;
      barVsShoulderCm = 8.0 - 11.0 * math.sin(u * math.pi * 0.5);
      elbowDeg = 22 + 12 * u;
      kneeDeg = 172 - 41 * math.sin(u * math.pi * 0.5);
      torsoDeg = 3 + 3 * u;
      lowBackMm = -18 + 6 * u;
      forearmDeg = 2 + 4 * u;
      barMidfootCm = 4.2 + 0.8 * u;
    } else if (p < 0.52) {
      phaseIdx = 1;
      final u = (p - 0.22) / 0.30;
      dir = 1;
      vel = (1.12 * math.sin(u * math.pi)) * speedScale;
      barVsShoulderCm = -3.0 + 48.0 * _smoothstep(u);
      elbowDeg = 34 + 138 * _smoothstep(u);
      kneeDeg = 131 + 43 * _smoothstep(u);
      torsoDeg = 6 - 2 * u + (repIndex == 3 ? 3 : 0);
      lowBackMm = -12 + 19 * u;
      forearmDeg = 6 + 10 * math.sin(u * math.pi);
      barMidfootCm = 5.0 - 1.2 * u;
    } else if (p < 0.72) {
      phaseIdx = 2;
      dir = 0;
      vel = 0.04 * speedScale;
      barVsShoulderCm = 45.0;
      elbowDeg = 172;
      kneeDeg = 174;
      torsoDeg = 4 + (repIndex - 1) * 1.5;
      lowBackMm = 7;
      forearmDeg = 2;
      barMidfootCm = 3.8;
    } else {
      phaseIdx = 3;
      dir = -1;
      final u = (p - 0.72) / 0.28;
      vel = (0.62 * math.sin(u * math.pi)) * speedScale;
      barVsShoulderCm = 45.0 - 37.0 * _smoothstep(u);
      elbowDeg = 172 - 150 * _smoothstep(u);
      kneeDeg = 174 - 16 * math.sin(u * math.pi);
      torsoDeg = 4 + 3 * math.sin(u * math.pi);
      lowBackMm = 7 - 20 * u;
      forearmDeg = 3 + 7 * math.sin(u * math.pi);
      barMidfootCm = 4.0 + 1.1 * u;
    }

    final score = (100 - (repIndex - 1) * 7 - (torsoDeg > 7 ? 3 : 0)).clamp(72, 100);
    return VbtRepTelemetry(
      repIndex: repIndex,
      recentRepScores: List.generate(repIndex, (i) => (100 - i * 7).clamp(78, 100)),
      score: score,
      phaseProgress: p,
      activePhaseIndex: phaseIdx,
      phaseBadge:
          'ДЕМО · ${VbtExerciseType.pushPress.phaseNames[phaseIdx].toUpperCase()}',
      velocityMs: vel,
      direction: dir,
      barHeightCm: barVsShoulderCm,
      peakSpeedMs: 1.12 * speedScale,
      avgUpSpeedMs: 0.59 * speedScale,
      velocityLossPct: velLoss,
      primaryDurationSec: 1.0 + (repIndex - 1) * 0.15,
      holdSec: 1.4,
      loweringSec: 0.8,
      barDepthCm: (45 - barVsShoulderCm).clamp(0, 60),
      degreesToParallel: 0,
      repElapsedSec: p * 3.6,
      parallelMet: true,
      isAtBottomVerdict: false,
      verdictCues: const [],
      liveMetrics: [
        VbtLiveMetric(pinNumber: 1, label: 'Локоть (угол)', value: '${elbowDeg.round()}°'),
        VbtLiveMetric(pinNumber: 2, label: 'Наклон корпуса', value: '${torsoDeg.round()}°', isWarning: torsoDeg > 7.5),
        VbtLiveMetric(pinNumber: 3, label: 'Поясница от старта', value: '${lowBackMm >= 0 ? '+' : ''}${lowBackMm.round()} мм', isWarning: lowBackMm.abs() > 16),
        VbtLiveMetric(label: 'Колено', value: '${kneeDeg.round()}°'),
        VbtLiveMetric(label: 'Предплечье от верт.', value: '${forearmDeg.round()}°'),
        VbtLiveMetric(label: 'Штанга от стопы', value: '${barMidfootCm.toStringAsFixed(1)} см'),
        VbtLiveMetric(label: 'Штанга vs плечо', value: '${barVsShoulderCm >= 0 ? '+' : ''}${barVsShoulderCm.round()} см'),
      ],
      repChecks: [
        const VbtCheckItem(label: 'Глубина подседа (125–140°)', status: 'ok', detail: '131° — оптимальный импульс'),
        VbtCheckItem(label: 'Траектория над стопой', status: barMidfootCm > 5.2 ? 'warn' : 'ok', detail: '${barMidfootCm.toStringAsFixed(1)} см'),
        VbtCheckItem(label: 'Фиксация локтей наверху', status: phaseIdx >= 2 ? 'ok' : 'wait', detail: phaseIdx >= 2 ? '172° локаут' : 'ожидание'),
      ],
    );
  }

  static VbtRepTelemetry _evalBackSquat(
    int repIndex,
    double p,
    double speedScale,
    double velLoss,
  ) {
    int phaseIdx;
    String badge;
    int dir;
    double depthCm;
    double vel;
    double degToParallel;

    if (p < 0.44) {
      phaseIdx = 0;
      badge = 'ДЕМО · СПУСК';
      dir = -1;
      final u = p / 0.44;
      depthCm = 57.0 * _smoothstep(u);
      vel = (0.42 * math.sin(u * math.pi)) * speedScale;
      degToParallel = 47.0 * (1.0 - _smoothstep(u)) + 4.0;
    } else if (p < 0.56) {
      phaseIdx = 1;
      badge = 'ДЕМО · НИЖНЯЯ ТОЧКА';
      dir = 0;
      depthCm = 57.0;
      vel = 0.03 * speedScale;
      degToParallel = 2.0;
    } else if (p < 0.76) {
      phaseIdx = 2;
      badge = 'ДЕМО · МЁРТВАЯ ТОЧКА';
      dir = 1;
      final u = (p - 0.56) / 0.20;
      depthCm = 57.0 - 20.0 * u;
      vel = (0.11 + 0.13 * (u - 0.45).abs()) * speedScale;
      degToParallel = 2.0 + 17.0 * u;
    } else {
      phaseIdx = 3;
      badge = 'ДЕМО · МОЩНЫЙ ПОДЪЁМ';
      dir = 1;
      final u = (p - 0.76) / 0.24;
      depthCm = 37.0 * (1.0 - _smoothstep(u));
      vel = (0.48 * math.sin(u * math.pi * 0.85)) * speedScale;
      degToParallel = 19.0 + 28.0 * _smoothstep(u);
    }

    final isBottom = p >= 0.39 && p <= 0.60;
    final kneeDeg = (174 - depthCm * 1.52).clamp(80, 175);
    final torsoDeg = (12 + depthCm * 0.42).clamp(10, 42);
    final score = (96 - (repIndex - 1) * 5).clamp(78, 100);

    return VbtRepTelemetry(
      repIndex: repIndex,
      recentRepScores: List.generate(repIndex, (i) => (96 - i * 5).clamp(78, 100)),
      score: score,
      phaseProgress: p,
      activePhaseIndex: phaseIdx,
      phaseBadge: badge,
      velocityMs: vel,
      direction: dir,
      barHeightCm: 145.0 - depthCm,
      peakSpeedMs: 0.54 * speedScale,
      avgUpSpeedMs: 0.31 * speedScale,
      velocityLossPct: velLoss,
      primaryDurationSec: 1.8 + (repIndex - 1) * 0.25,
      holdSec: 0.3,
      loweringSec: 1.9,
      barDepthCm: depthCm,
      degreesToParallel: degToParallel,
      repElapsedSec: p * 4.4,
      parallelMet: depthCm >= 52.0,
      isAtBottomVerdict: isBottom,
      verdictCues: const [
        'бедро на 2–4° у линии параллели',
        'тазобедренная складка = верх колена',
        'ещё 2–3 см глубже = запас без сомнений',
      ],
      liveMetrics: [
        VbtLiveMetric(pinNumber: 1, label: 'Глубина штанги', value: '${depthCm.round()} см'),
        VbtLiveMetric(pinNumber: 2, label: 'До параллели', value: '${degToParallel.round()}°', isWarning: isBottom && degToParallel > 6),
        VbtLiveMetric(pinNumber: 3, label: 'Угол колена', value: '${kneeDeg.round()}°'),
        VbtLiveMetric(label: 'Наклон корпуса', value: '${torsoDeg.round()}°'),
      ],
      repChecks: [
        const VbtCheckItem(label: 'Глубина до параллели', status: 'ok', detail: '57 см • Цель достигнута'),
        VbtCheckItem(label: 'Мёртвая точка', status: repIndex == 3 ? 'warn' : 'ok', detail: '${(0.11 * speedScale).toStringAsFixed(2)} м/с'),
      ],
    );
  }

  static VbtRepTelemetry _evalDeadlift(
    int repIndex,
    double p,
    double speedScale,
    double velLoss,
  ) {
    int phaseIdx;
    int dir;
    double barFloorCm;
    double vel;
    double barTiltDeg;
    double hipsOffCm;
    double shouldersDeg;
    double kneesVsFeetCm;

    if (p < 0.18) {
      phaseIdx = 0;
      dir = 0;
      barFloorCm = 21.0;
      vel = 0.0;
      barTiltDeg = 0.6;
      hipsOffCm = 0.3;
      shouldersDeg = 0.4;
      kneesVsFeetCm = 0.0;
    } else if (p < 0.52) {
      phaseIdx = 1;
      dir = 1;
      final u = (p - 0.18) / 0.34;
      barFloorCm = 21.0 + 66.0 * _smoothstep(u);
      vel = (0.86 * math.sin(u * math.pi)) * speedScale;
      barTiltDeg = 0.9 + 1.6 * math.sin(u * math.pi) + (repIndex - 1) * 0.3;
      hipsOffCm = 0.4 + 0.8 * math.sin(u * math.pi);
      shouldersDeg = 0.5 + 0.8 * math.sin(u * math.pi);
      kneesVsFeetCm = -3.2 * math.sin(u * math.pi);
    } else if (p < 0.72) {
      phaseIdx = 2;
      dir = 0;
      barFloorCm = 87.0;
      vel = 0.02;
      barTiltDeg = 0.8;
      hipsOffCm = 0.2;
      shouldersDeg = 0.3;
      kneesVsFeetCm = -0.5;
    } else {
      phaseIdx = 3;
      dir = -1;
      final u = (p - 0.72) / 0.28;
      barFloorCm = 87.0 - 66.0 * _smoothstep(u);
      vel = (0.46 * math.sin(u * math.pi)) * speedScale;
      barTiltDeg = 1.1 + 0.9 * math.sin(u * math.pi);
      hipsOffCm = 0.5 + 0.5 * u;
      shouldersDeg = 0.6;
      kneesVsFeetCm = -1.5 * math.sin(u * math.pi);
    }

    final score = (97 - (repIndex - 1) * 6 - (barTiltDeg > 2.2 ? 4 : 0)).clamp(74, 100);
    return VbtRepTelemetry(
      repIndex: repIndex,
      recentRepScores: List.generate(repIndex, (i) => (97 - i * 6).clamp(76, 100)),
      score: score,
      phaseProgress: p,
      activePhaseIndex: phaseIdx,
      phaseBadge: 'ДЕМО · ${VbtExerciseType.deadlift.phaseNames[phaseIdx].toUpperCase()}',
      velocityMs: vel,
      direction: dir,
      barHeightCm: barFloorCm,
      peakSpeedMs: 0.91 * speedScale,
      avgUpSpeedMs: 0.64 * speedScale,
      velocityLossPct: velLoss,
      primaryDurationSec: 0.8 + (repIndex - 1) * 0.14,
      holdSec: 1.5,
      loweringSec: 0.9,
      barDepthCm: (87 - barFloorCm).clamp(0, 66),
      degreesToParallel: 0,
      repElapsedSec: p * 3.8,
      parallelMet: true,
      isAtBottomVerdict: false,
      verdictCues: const [],
      liveMetrics: [
        VbtLiveMetric(pinNumber: 1, label: 'Перекос штанги', value: '${barTiltDeg.toStringAsFixed(1)}°', isWarning: barTiltDeg > 2.2),
        VbtLiveMetric(pinNumber: 2, label: 'Таз от центра стоп', value: '${hipsOffCm.toStringAsFixed(1)} см'),
        VbtLiveMetric(pinNumber: 3, label: 'Уровень плеч', value: '${shouldersDeg.toStringAsFixed(1)}°'),
        VbtLiveMetric(pinNumber: 4, label: 'Колени vs стопы', value: '${kneesVsFeetCm.toStringAsFixed(0)} см', isWarning: kneesVsFeetCm < -3.0),
        VbtLiveMetric(label: 'Высота грифа от пола', value: '${barFloorCm.round()} см'),
      ],
      repChecks: [
        VbtCheckItem(label: 'Штанга параллельно полу', status: barTiltDeg > 2.2 ? 'warn' : 'ok', detail: '${barTiltDeg.toStringAsFixed(1)}°'),
        const VbtCheckItem(label: 'Плечи на одном уровне', status: 'ok', detail: 'симметрия 98%'),
        VbtCheckItem(label: 'Фиксация / Локаут', status: phaseIdx >= 2 ? 'ok' : 'wait', detail: phaseIdx >= 2 ? '87 см' : 'в процессе'),
      ],
    );
  }

  static List<double> buildCurveSamples(
    VbtExerciseType exercise,
    int repIndex,
    double upToProgress, {
    int totalPoints = 40,
  }) {
    final samples = <double>[];
    final count =
        (totalPoints * upToProgress.clamp(0.05, 1.0)).round().clamp(2, totalPoints);
    for (int i = 0; i < count; i++) {
      final p = i / (totalPoints - 1);
      final frame = evaluate(
        exercise: exercise,
        repIndex: repIndex,
        t: p,
        weightKg: exercise.defaultWeightKg,
      );
      if (exercise == VbtExerciseType.backSquat) {
        samples.add((frame.barDepthCm / 62.0).clamp(0.0, 1.0));
      } else if (exercise == VbtExerciseType.pushPress) {
        samples.add(((frame.barHeightCm + 10.0) / 60.0).clamp(0.0, 1.0));
      } else {
        samples.add(((frame.barHeightCm - 18.0) / 72.0).clamp(0.0, 1.0));
      }
    }
    return samples;
  }

  static double _smoothstep(double x) {
    final c = x.clamp(0.0, 1.0);
    return c * c * (3 - 2 * c);
  }
}
