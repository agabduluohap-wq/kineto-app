import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../models/ai_vbt_models.dart';
import '../theme/app_theme.dart';

class AiPoseCameraController {
  VoidCallback? _onPickVideo;
  VoidCallback? _onResetReps;
  ValueChanged<bool>? _onSetPaused;
  VoidCallback? _onRestartCamera;

  void pickVideoFile() => _onPickVideo?.call();
  void resetReps() => _onResetReps?.call();
  void setPaused(bool paused) => _onSetPaused?.call(paused);
  void restartCamera() => _onRestartCamera?.call();
}

/// Нативная 33-точечная ИИ-камера биомеханики и VBT для Android и iOS
/// на базе `camera` + `google_mlkit_pose_detection`.
/// Вся обработка видео выполняется 100% локально на устройстве.
class AiPoseCameraView extends StatefulWidget {
  final VbtExerciseType exercise;
  final double userHeightCm;
  final bool mirrored;
  final bool rearCamera;
  final bool paused;
  final AiPoseCameraController? controller;
  final ValueChanged<LiveCameraPoseSnapshot> onTelemetry;

  const AiPoseCameraView({
    super.key,
    required this.exercise,
    required this.userHeightCm,
    required this.mirrored,
    required this.rearCamera,
    required this.paused,
    this.controller,
    required this.onTelemetry,
  });

  @override
  State<AiPoseCameraView> createState() => _AiPoseCameraViewState();
}

class _AiPoseCameraViewState extends State<AiPoseCameraView> {
  CameraController? _cameraController;
  PoseDetector? _poseDetector;
  CameraDescription? _activeCamera;

  bool _isBusy = false;
  bool _paused = false;
  bool _initializing = false;
  String? _statusMessage;
  Pose? _latestPose;
  Size _imageSize = const Size(720, 1280);
  InputImageRotation _lastRotation = InputImageRotation.rotation0deg;

  // Реальная кинематика VBT и счётчик повторений
  int _repsCount = 0;
  final List<int> _repScores = [];
  final List<double> _curveSamples = [0.1, 0.1];
  bool _inBottomPhase = false;
  double _prevTrackY = 0;
  int _prevTsMs = 0;
  double _peakSpeedMs = 0;
  double _firstRepPeakMs = 0;
  double _currentRepMinAngle = 180;
  double _currentRepPeakVel = 0;
  int _lastEmitMs = 0;

  bool get _isMobileSupported =>
      Platform.environment['FLUTTER_TEST'] != 'true' &&
      (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    _paused = widget.paused;
    _bindController();
    if (_isMobileSupported) {
      _poseDetector = PoseDetector(
        options: PoseDetectorOptions(
          mode: PoseDetectionMode.stream,
          model: PoseDetectionModel.base,
        ),
      );
      unawaited(_startCameraSession());
    }
  }

  void _bindController() {
    final c = widget.controller;
    if (c == null) return;
    c._onResetReps = _resetSessionStats;
    c._onSetPaused = (p) {
      _paused = p;
      if (mounted) setState(() {});
    };
    c._onRestartCamera = () {
      if (_isMobileSupported) {
        unawaited(_startCameraSession());
      }
    };
    c._onPickVideo = () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'На мобильном устройстве ИИ-камера анализирует технику в реальном времени через ML Kit.',
          ),
        ),
      );
    };
  }

  void _resetSessionStats() {
    _repsCount = 0;
    _repScores.clear();
    _curveSamples
      ..clear()
      ..addAll(const [0.1, 0.1]);
    _inBottomPhase = false;
    _peakSpeedMs = 0;
    _firstRepPeakMs = 0;
    _currentRepMinAngle = 180;
    _currentRepPeakVel = 0;
    if (mounted) {
      widget.onTelemetry(LiveCameraPoseSnapshot.initial(widget.exercise));
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant AiPoseCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bindController();
    }
    if (oldWidget.paused != widget.paused) {
      _paused = widget.paused;
    }
    if (oldWidget.exercise != widget.exercise) {
      _resetSessionStats();
    }
    if (oldWidget.rearCamera != widget.rearCamera && _isMobileSupported) {
      unawaited(_startCameraSession());
    }
  }

  Future<void> _startCameraSession() async {
    if (_initializing || !_isMobileSupported) return;
    _initializing = true;
    await _stopCameraOnly();

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _emitError('Камера на устройстве не найдена.');
        return;
      }
      final desired = widget.rearCamera
          ? CameraLensDirection.back
          : CameraLensDirection.front;
      final selected = cameras.firstWhere(
        (c) => c.lensDirection == desired,
        orElse: () => cameras.first,
      );
      _activeCamera = selected;

      final controller = CameraController(
        selected,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      try {
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (_) {}
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _cameraController = controller;
      _statusMessage = null;
      await controller.startImageStream(_processCameraImage);
      if (mounted) {
        widget.onTelemetry(
          LiveCameraPoseSnapshot(
            status: 'searching',
            personDetected: false,
            repsCount: _repsCount,
            telemetry: LiveCameraPoseSnapshot.initial(widget.exercise).telemetry,
            curveSamples: List<double>.from(_curveSamples),
          ),
        );
        setState(() {});
      }
    } catch (e) {
      _emitError('Нет доступа к камере. Разреши доступ в настройках телефона.');
    } finally {
      _initializing = false;
    }
  }

  void _emitError(String msg) {
    _statusMessage = msg;
    if (!mounted) return;
    widget.onTelemetry(
      LiveCameraPoseSnapshot(
        status: 'error',
        errorMessage: msg,
        personDetected: false,
        repsCount: _repsCount,
        telemetry: LiveCameraPoseSnapshot.initial(widget.exercise).telemetry,
        curveSamples: List<double>.from(_curveSamples),
      ),
    );
    setState(() {});
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isBusy || _paused || _poseDetector == null || !mounted) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // Ограничиваем частоту инференса до ~15 FPS для плавности и экономии батареи
    if (nowMs - _lastEmitMs < 65) return;
    _isBusy = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) return;
      final poses = await _poseDetector!.processImage(inputImage);
      if (!mounted) return;
      _lastEmitMs = nowMs;

      if (poses.isEmpty) {
        _latestPose = null;
        widget.onTelemetry(
          LiveCameraPoseSnapshot(
            status: 'searching',
            personDetected: false,
            repsCount: _repsCount,
            telemetry: VbtRepTelemetry(
              repIndex: _repsCount,
              recentRepScores: List<int>.from(_repScores),
              score: _repScores.isEmpty ? 100 : _repScores.last,
              phaseProgress: 0,
              activePhaseIndex: 0,
              phaseBadge: 'ВСТАНЬ В КАДР КАМЕРЫ (2–3 М)',
              velocityMs: 0,
              direction: 0,
              barHeightCm: 0,
              peakSpeedMs: _peakSpeedMs,
              avgUpSpeedMs: _peakSpeedMs * 0.72,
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
                VbtLiveMetric(pinNumber: 1, label: 'ML Kit Скелет', value: 'поиск...'),
              ],
              repChecks: const [
                VbtCheckItem(
                  label: 'Встань в полный рост в кадре',
                  status: 'wait',
                  detail: 'Отойди на 2 метра',
                ),
              ],
            ),
            curveSamples: List<double>.from(_curveSamples),
          ),
        );
        setState(() {});
        return;
      }

      final pose = poses.first;
      _latestPose = pose;
      _imageSize = Size(image.width.toDouble(), image.height.toDouble());
      _analyzePoseAndEmit(pose, nowMs);
      setState(() {});
    } catch (_) {
      // Игнорируем единичные сбои кадра, не роняя поток камеры
    } finally {
      _isBusy = false;
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final cam = _activeCamera;
    if (cam == null) return null;
    // На iOS camera_avfoundation при lockCaptureOrientation(portraitUp) часто отдаёт уже
    // вертикальный буфер BGRA8888 (height >= width); на Android сенсор повернут на 90°/270°.
    final InputImageRotation rotation;
    if (Platform.isIOS && image.height >= image.width) {
      rotation = InputImageRotation.rotation0deg;
    } else {
      rotation = InputImageRotationValue.fromRawValue(cam.sensorOrientation) ??
          InputImageRotation.rotation0deg;
    }
    _lastRotation = rotation;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || image.planes.isEmpty) return null;

    final Uint8List bytes;
    if (image.planes.length == 1) {
      bytes = image.planes.first.bytes;
    } else {
      final bytesBuilder = BytesBuilder(copy: false);
      for (final plane in image.planes) {
        bytesBuilder.add(plane.bytes);
      }
      bytes = bytesBuilder.toBytes();
    }
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  void _analyzePoseAndEmit(Pose pose, int nowMs) {
    final lm = pose.landmarks;
    final lSh = lm[PoseLandmarkType.leftShoulder];
    final rSh = lm[PoseLandmarkType.rightShoulder];
    final lEl = lm[PoseLandmarkType.leftElbow];
    final rEl = lm[PoseLandmarkType.rightElbow];
    final lWr = lm[PoseLandmarkType.leftWrist];
    final rWr = lm[PoseLandmarkType.rightWrist];
    final lHip = lm[PoseLandmarkType.leftHip];
    final rHip = lm[PoseLandmarkType.rightHip];
    final lKn = lm[PoseLandmarkType.leftKnee];
    final rKn = lm[PoseLandmarkType.rightKnee];
    final lAnk = lm[PoseLandmarkType.leftAnkle];
    final rAnk = lm[PoseLandmarkType.rightAnkle];

    if (lSh == null || rSh == null || lHip == null || rHip == null) return;

    final shoulderY = (lSh.y + rSh.y) / 2.0;
    final hipY = (lHip.y + rHip.y) / 2.0;
    final ankleY = (lAnk != null && rAnk != null)
        ? (lAnk.y + rAnk.y) / 2.0
        : hipY + (hipY - shoulderY) * 1.45;
    final wristY = (lWr != null && rWr != null)
        ? (lWr.y + rWr.y) / 2.0
        : shoulderY;

    // Калибровка пикселей в метры по росту пользователя (`userHeightCm`)
    final bodyPx = (ankleY - shoulderY).abs().clamp(80.0, 2400.0);
    final bodyMeters = (widget.userHeightCm * 0.78) / 100.0;
    final metersPerPx = bodyMeters / bodyPx;

    final trackY = switch (widget.exercise) {
      VbtExerciseType.pushPress || VbtExerciseType.boxing => wristY,
      VbtExerciseType.backSquat ||
      VbtExerciseType.deadlift ||
      VbtExerciseType.pushUps ||
      VbtExerciseType.freeWorkout =>
        hipY,
    };

    double velocityMs = 0.0;
    int direction = 0;
    if (_prevTsMs > 0) {
      final dt = (nowMs - _prevTsMs) / 1000.0;
      if (dt > 0.02 && dt < 0.6) {
        final dyMeters = (_prevTrackY - trackY) * metersPerPx;
        velocityMs = (dyMeters.abs() / dt).clamp(0.0, 3.5);
        if (dyMeters > 0.008) {
          direction = 1;
        } else if (dyMeters < -0.008) {
          direction = -1;
        }
      }
    }
    _prevTrackY = trackY;
    _prevTsMs = nowMs;

    if (velocityMs > _peakSpeedMs) _peakSpeedMs = velocityMs;
    if (velocityMs > _currentRepPeakVel) _currentRepPeakVel = velocityMs;

    final leftKneeAngle = (lKn != null && lAnk != null)
        ? _angleDeg(lHip, lKn, lAnk)
        : null;
    final rightKneeAngle = (rKn != null && rAnk != null)
        ? _angleDeg(rHip, rKn, rAnk)
        : null;
    final kneeAngle = (leftKneeAngle != null && rightKneeAngle != null)
        ? (leftKneeAngle + rightKneeAngle) / 2.0
        : (leftKneeAngle ?? rightKneeAngle ?? 170.0);

    final leftElbowAngle = (lEl != null && lWr != null)
        ? _angleDeg(lSh, lEl, lWr)
        : null;
    final rightElbowAngle = (rEl != null && rWr != null)
        ? _angleDeg(rSh, rEl, rWr)
        : null;
    final elbowAngle = (leftElbowAngle != null && rightElbowAngle != null)
        ? (leftElbowAngle + rightElbowAngle) / 2.0
        : (leftElbowAngle ?? rightElbowAngle ?? 165.0);
    final primaryAngle = (widget.exercise == VbtExerciseType.pushUps ||
            widget.exercise == VbtExerciseType.pushPress ||
            widget.exercise == VbtExerciseType.boxing)
        ? elbowAngle
        : kneeAngle;

    if (primaryAngle < _currentRepMinAngle) {
      _currentRepMinAngle = primaryAngle;
    }

    // Детектор повторения
    final bottomThreshold = switch (widget.exercise) {
      VbtExerciseType.backSquat => 105.0,
      VbtExerciseType.deadlift => 132.0,
      VbtExerciseType.pushUps => 102.0,
      VbtExerciseType.pushPress => 112.0,
      VbtExerciseType.boxing => 118.0,
      VbtExerciseType.freeWorkout => 115.0,
    };
    final topThreshold = switch (widget.exercise) {
      VbtExerciseType.backSquat => 152.0,
      VbtExerciseType.deadlift => 162.0,
      VbtExerciseType.pushUps => 152.0,
      VbtExerciseType.pushPress => 158.0,
      VbtExerciseType.boxing => 155.0,
      VbtExerciseType.freeWorkout => 152.0,
    };

    if (!_inBottomPhase && primaryAngle < bottomThreshold) {
      _inBottomPhase = true;
    } else if (_inBottomPhase && primaryAngle > topThreshold) {
      _inBottomPhase = false;
      _repsCount++;
      if (_firstRepPeakMs <= 0 && _currentRepPeakVel > 0.1) {
        _firstRepPeakMs = _currentRepPeakVel;
      }
      final depthBonus = _currentRepMinAngle <= bottomThreshold - 8 ? 6 : 0;
      final repScore = (88 + depthBonus - (lSh.y - rSh.y).abs() * 0.08)
          .round()
          .clamp(72, 100);
      _repScores.add(repScore);
      if (_repScores.length > 12) _repScores.removeAt(0);
      _currentRepMinAngle = 180;
      _currentRepPeakVel = 0;
    }

    final shoulderTiltDeg =
        (math.atan2((rSh.y - lSh.y).abs(), (rSh.x - lSh.x).abs().clamp(1, 999)) *
            180 /
            math.pi);
    final depthCm = ((180 - primaryAngle).clamp(0, 110) * 0.62);
    final degToParallel = (kneeAngle - 90).abs().clamp(0.0, 90.0);
    final velLossPct = (_firstRepPeakMs > 0.1 && _peakSpeedMs > 0.05)
        ? (((_firstRepPeakMs - velocityMs) / _firstRepPeakMs) * 100)
            .clamp(0.0, 45.0)
        : 0.0;

    final curvePoint = ((180 - primaryAngle) / 110.0).clamp(0.05, 1.0);
    _curveSamples.add(curvePoint);
    if (_curveSamples.length > 40) _curveSamples.removeAt(0);

    final phaseIdx = _inBottomPhase
        ? 2
        : direction == 1
            ? 3
            : direction == -1
                ? 1
                : 0;
    final phaseBadge = _inBottomPhase
        ? 'LIVE ML KIT · НИЖНЯЯ ТОЧКА'
        : direction == 1
            ? 'LIVE ML KIT · ПОДЪЁМ ${velocityMs.toStringAsFixed(2)} м/с'
            : 'LIVE ML KIT · 33 ТОЧКИ АКТИВНЫ';

    final liveScore = _repScores.isNotEmpty
        ? _repScores.last
        : (96 - shoulderTiltDeg * 1.4).round().clamp(75, 100);

    widget.onTelemetry(
      LiveCameraPoseSnapshot(
        status: 'tracking',
        personDetected: true,
        repsCount: _repsCount,
        curveSamples: List<double>.from(_curveSamples),
        telemetry: VbtRepTelemetry(
          repIndex: _repsCount,
          recentRepScores: List<int>.from(_repScores),
          score: liveScore,
          phaseProgress: curvePoint,
          activePhaseIndex: phaseIdx,
          phaseBadge: phaseBadge,
          velocityMs: velocityMs,
          direction: direction,
          barHeightCm: (150 - depthCm).clamp(20, 210),
          peakSpeedMs: _peakSpeedMs,
          avgUpSpeedMs: _peakSpeedMs * 0.72,
          velocityLossPct: velLossPct,
          primaryDurationSec: 1.2,
          holdSec: 0.2,
          loweringSec: 1.4,
          barDepthCm: depthCm,
          degreesToParallel: degToParallel,
          repElapsedSec: 1.5,
          parallelMet: kneeAngle <= 98,
          isAtBottomVerdict: _inBottomPhase,
          verdictCues: [
            'Угол колена: ${kneeAngle.round()}°',
            'Симметрия плеч: ${shoulderTiltDeg.toStringAsFixed(1)}°',
            'Пиковая скорость: ${_peakSpeedMs.toStringAsFixed(2)} м/с',
          ],
          liveMetrics: [
            VbtLiveMetric(
              pinNumber: 1,
              label: 'Скорость VBT',
              value: '${velocityMs.toStringAsFixed(2)} м/с',
            ),
            VbtLiveMetric(
              pinNumber: 2,
              label: 'Угол сустава',
              value: '${primaryAngle.round()}°',
              isWarning: _inBottomPhase && primaryAngle > bottomThreshold + 6,
            ),
            VbtLiveMetric(
              pinNumber: 3,
              label: 'Симметрия плеч',
              value: '${shoulderTiltDeg.toStringAsFixed(1)}°',
              isWarning: shoulderTiltDeg > 8.5,
            ),
            VbtLiveMetric(
              label: 'Повторения',
              value: '$_repsCount',
            ),
          ],
          repChecks: [
            VbtCheckItem(
              label: '33 точки скелета ML Kit',
              status: 'ok',
              detail: 'Локально на устройстве',
            ),
            VbtCheckItem(
              label: 'Баланс плеч',
              status: shoulderTiltDeg > 8.5 ? 'warn' : 'ok',
              detail: '${shoulderTiltDeg.toStringAsFixed(1)}°',
            ),
            VbtCheckItem(
              label: 'Амплитуда движения',
              status: _inBottomPhase || _repsCount > 0 ? 'ok' : 'wait',
              detail: '${primaryAngle.round()}°',
            ),
          ],
        ),
      ),
    );
  }

  double _angleDeg(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final bax = a.x - b.x;
    final bay = a.y - b.y;
    final bcx = c.x - b.x;
    final bcy = c.y - b.y;
    final dot = bax * bcx + bay * bcy;
    final mag = math.sqrt(bax * bax + bay * bay) *
        math.sqrt(bcx * bcx + bcy * bcy);
    if (mag < 1e-6) return 180.0;
    final cosVal = (dot / mag).clamp(-1.0, 1.0);
    return math.acos(cosVal) * 180.0 / math.pi;
  }

  Future<void> _stopCameraOnly() async {
    final c = _cameraController;
    _cameraController = null;
    if (c != null) {
      try {
        if (c.value.isStreamingImages) {
          await c.stopImageStream();
        }
      } catch (_) {}
      try {
        await c.dispose();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    unawaited(_stopCameraOnly());
    unawaited(_poseDetector?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _cameraController;
    if (_isMobileSupported && ctrl != null && ctrl.value.isInitialized) {
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: ctrl.value.previewSize?.height ?? 720,
                height: ctrl.value.previewSize?.width ?? 1280,
                child: widget.mirrored && !widget.rearCamera
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(math.pi),
                        child: CameraPreview(ctrl),
                      )
                    : CameraPreview(ctrl),
              ),
            ),
            if (_latestPose != null)
              CustomPaint(
                painter: _NativePoseSkeletonPainter(
                  pose: _latestPose!,
                  imageSize: _imageSize,
                  rotation: _lastRotation,
                  mirrorX: widget.mirrored && !widget.rearCamera,
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      color: const Color(0xFF0E1525),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.videocam_rounded,
            size: 52,
            color: AppColors.primaryLime,
          ),
          const SizedBox(height: 10),
          Text(
            'ИИ-Камера тренировок: ${widget.exercise.title}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _statusMessage ??
                'На Android и iOS запускается нативная ML Kit 33-точечная ИИ-камера в реальном времени.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _NativePoseSkeletonPainter extends CustomPainter {
  final Pose pose;
  final Size imageSize;
  final InputImageRotation rotation;
  final bool mirrorX;

  const _NativePoseSkeletonPainter({
    required this.pose,
    required this.imageSize,
    required this.rotation,
    required this.mirrorX,
  });

  static const _connections = [
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow),
    (PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow),
    (PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
    (PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle),
    (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee),
    (PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle),
  ];

  Offset _mapPoint(PoseLandmark lm, Size canvasSize) {
    final swapped = rotation == InputImageRotation.rotation90deg ||
        rotation == InputImageRotation.rotation270deg;
    final effW = swapped ? imageSize.height : imageSize.width;
    final effH = swapped ? imageSize.width : imageSize.height;
    final nx = (lm.x / math.max(1.0, effW)).clamp(0.0, 1.0);
    final ny = (lm.y / math.max(1.0, effH)).clamp(0.0, 1.0);
    final x = mirrorX ? (1.0 - nx) * canvasSize.width : nx * canvasSize.width;
    final y = ny * canvasSize.height;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bonePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final jointFill = Paint()..color = const Color(0xFFC8FF00);
    final jointRing = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final pair in _connections) {
      final a = pose.landmarks[pair.$1];
      final b = pose.landmarks[pair.$2];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.45 || b.likelihood < 0.45) continue;
      canvas.drawLine(_mapPoint(a, size), _mapPoint(b, size), bonePaint);
    }

    for (final entry in pose.landmarks.values) {
      if (entry.likelihood < 0.5) continue;
      final pt = _mapPoint(entry, size);
      canvas.drawCircle(pt, 4.5, jointFill);
      canvas.drawCircle(pt, 4.5, jointRing);
    }
  }

  @override
  bool shouldRepaint(covariant _NativePoseSkeletonPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.mirrorX != mirrorX;
}
