import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class LiveCameraPreview extends StatelessWidget {
  final bool cameraEnabled;
  final bool micMuted;
  final bool mirrored;
  final String userName;
  final bool compact;

  const LiveCameraPreview({
    super.key,
    required this.cameraEnabled,
    required this.micMuted,
    required this.mirrored,
    required this.userName,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF151A26),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            cameraEnabled ? Icons.person_rounded : Icons.videocam_off_rounded,
            size: compact ? 36 : 72,
            color: cameraEnabled ? AppColors.primaryLime : Colors.white38,
          ),
          const SizedBox(height: 6),
          Text(
            cameraEnabled ? userName : 'Камера выкл',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: compact ? 10 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
