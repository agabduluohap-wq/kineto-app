import 'package:flutter/material.dart';
import '../models/ai_vbt_models.dart';
import '../theme/app_theme.dart';

class AiPoseCameraController {
  void pickVideoFile() {}
  void resetReps() {}
  void setPaused(bool paused) {}
  void restartCamera() {}
}

/// Заглушка живой AI-камеры для non-web сборок и unit-тестов
class AiPoseCameraView extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
            'ИИ-Камера тренировок: ${exercise.title}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'В браузере Chrome / мобильном Web запускается живая камера с MediaPipe 33-точечным скелетом.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
