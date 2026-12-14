import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../theme/app_theme.dart';

/// Реальный видеопоток с веб-камеры и микрофона пользователя в браузере (WebRTC getUserMedia)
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
  static int _viewCounter = 0;
  late final String _viewType;
  web.HTMLVideoElement? _videoEl;
  web.MediaStream? _stream;
  bool _ready = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _viewType = 'kineto-live-cam-${++_viewCounter}';
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final video = web.HTMLVideoElement()
        ..autoplay = true
        ..muted = true
        ..playsInline = true
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.transform = widget.mirrored ? 'scaleX(-1)' : 'none';

      _videoEl = video;
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int viewId) => video,
      );

      final constraints = web.MediaStreamConstraints(
        video: true.toJS,
        audio: true.toJS,
      );
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;

      if (!mounted) {
        _stopStream(stream);
        return;
      }

      _stream = stream;
      video.srcObject = stream;
      _syncTracks();
      setState(() => _ready = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMsg = 'Нет доступа к камере';
          _ready = false;
        });
      }
    }
  }

  void _syncTracks() {
    final s = _stream;
    if (s == null) return;
    final videoTracks = s.getVideoTracks().toDart;
    for (final t in videoTracks) {
      t.enabled = widget.cameraEnabled;
    }
    final audioTracks = s.getAudioTracks().toDart;
    for (final t in audioTracks) {
      t.enabled = !widget.micMuted;
    }
    if (_videoEl != null) {
      _videoEl!.style.transform = widget.mirrored ? 'scaleX(-1)' : 'none';
    }
  }

  void _stopStream(web.MediaStream? stream) {
    if (stream == null) return;
    try {
      for (final track in stream.getTracks().toDart) {
        track.stop();
      }
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant LiveCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cameraEnabled != widget.cameraEnabled ||
        oldWidget.micMuted != widget.micMuted ||
        oldWidget.mirrored != widget.mirrored) {
      _syncTracks();
    }
  }

  @override
  void dispose() {
    _stopStream(_stream);
    _stream = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || !widget.cameraEnabled) {
      return Container(
        color: const Color(0xFF141925),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.cameraEnabled
                  ? Icons.videocam_rounded
                  : Icons.videocam_off_rounded,
              size: widget.compact ? 32 : 64,
              color: widget.cameraEnabled
                  ? AppColors.primaryLime
                  : Colors.white38,
            ),
            const SizedBox(height: 6),
            Text(
              !widget.cameraEnabled
                  ? 'Камера выкл'
                  : (_errorMsg ?? widget.userName),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white70,
                fontSize: widget.compact ? 10 : 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    return HtmlElementView(viewType: _viewType);
  }
}
