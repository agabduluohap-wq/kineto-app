import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Нативный живой предпросмотр камеры для Android и iOS (на базе `camera`).
class LiveCameraPreview extends StatefulWidget {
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
  State<LiveCameraPreview> createState() => _LiveCameraPreviewState();
}

class _LiveCameraPreviewState extends State<LiveCameraPreview> {
  CameraController? _controller;
  bool _initializing = false;
  bool _failed = false;

  bool get _isMobilePlatform =>
      Platform.environment['FLUTTER_TEST'] != 'true' &&
      (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    if (widget.cameraEnabled && _isMobilePlatform) {
      unawaited(_startCamera());
    }
  }

  @override
  void didUpdateWidget(covariant LiveCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isMobilePlatform) return;
    if (widget.cameraEnabled != oldWidget.cameraEnabled ||
        widget.mirrored != oldWidget.mirrored) {
      if (widget.cameraEnabled) {
        unawaited(_startCamera());
      } else {
        unawaited(_stopCamera());
      }
    }
  }

  Future<void> _startCamera() async {
    if (_initializing) return;
    _initializing = true;
    await _stopCamera();
    try {
      final cams = await availableCameras();
      if (cams.isEmpty || !mounted) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      final preferred = widget.mirrored
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final desc = cams.firstWhere(
        (c) => c.lensDirection == preferred,
        orElse: () => cams.first,
      );
      final ctrl = CameraController(
        desc,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await ctrl.initialize();
      if (!mounted || !widget.cameraEnabled) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _controller = ctrl;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _initializing = false;
    }
  }

  Future<void> _stopCamera() async {
    final c = _controller;
    _controller = null;
    if (c != null) {
      try {
        await c.dispose();
      } catch (_) {}
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    if (c != null) {
      unawaited(c.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    if (widget.cameraEnabled &&
        !_failed &&
        ctrl != null &&
        ctrl.value.isInitialized) {
      final preview = CameraPreview(ctrl);
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: ctrl.value.previewSize?.height ?? 720,
            height: ctrl.value.previewSize?.width ?? 1280,
            child: widget.mirrored
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: preview,
                  )
                : preview,
          ),
        ),
      );
    }

    return Container(
      color: const Color(0xFF151A26),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.cameraEnabled
                ? Icons.person_rounded
                : Icons.videocam_off_rounded,
            size: widget.compact ? 36 : 72,
            color:
                widget.cameraEnabled ? AppColors.primaryLime : Colors.white38,
          ),
          const SizedBox(height: 6),
          Text(
            widget.cameraEnabled ? widget.userName : 'Камера выкл',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: widget.compact ? 10 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
