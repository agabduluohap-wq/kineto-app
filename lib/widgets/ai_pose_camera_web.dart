import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../models/ai_vbt_models.dart';

@JS('KinetoPoseEngine')
external _KinetoPoseEngineJS? get _kinetoPoseEngine;

extension type _KinetoPoseEngineJS._(JSObject _) implements JSObject {
  external void registerListener(String sessionId, JSFunction callback);
  external void unregisterListener(String sessionId);
  external void startSession(
    String sessionId,
    web.HTMLElement containerEl,
    String configJson,
  );
  external void updateConfig(String sessionId, String configJson);
  external void pickAndAnalyzeVideo(String sessionId);
  external void setPaused(String sessionId, bool paused);
  external void resetReps(String sessionId);
  external void stopSession(String sessionId);
}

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

/// Живая AI-камера (MediaPipe 33 точки + VBT + анализ видео) для Flutter Web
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
  static int _counter = 0;
  late final String _sessionId = 'kineto-ai-pose-${++_counter}';
  web.HTMLDivElement? _container;
  late LiveCameraPoseSnapshot _lastSnap =
      LiveCameraPoseSnapshot.initial(widget.exercise);

  String _encodeConfig({String source = 'camera'}) => jsonEncode({
        'source': source,
        'facingMode': widget.rearCamera ? 'environment' : 'user',
        'mirrored': widget.mirrored,
        'exercise': widget.exercise.name,
        'userHeightCm': widget.userHeightCm,
      });

  @override
  void initState() {
    super.initState();
    _bindController();

    final div = web.HTMLDivElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.position = 'relative'
      ..style.backgroundColor = '#0B111D';
    _container = div;

    ui_web.platformViewRegistry.registerViewFactory(
      _sessionId,
      (int viewId) => div,
    );

    final engine = _kinetoPoseEngine;
    if (engine != null) {
      final jsCb = ((JSString raw) {
        if (!mounted) return;
        final parsed = LiveCameraPoseSnapshot.tryParseJson(
          raw.toDart,
          widget.exercise,
          _lastSnap,
        );
        if (parsed != null) {
          _lastSnap = parsed;
          widget.onTelemetry(parsed);
        }
      }).toJS;
      engine.registerListener(_sessionId, jsCb);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _container != null) {
          engine.startSession(_sessionId, _container!, _encodeConfig());
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onTelemetry(
          LiveCameraPoseSnapshot(
            status: 'error',
            errorMessage: 'ИИ-движок камеры загружается — обновите страницу браузера.',
            personDetected: false,
            repsCount: 0,
            telemetry: _lastSnap.telemetry,
            curveSamples: _lastSnap.curveSamples,
          ),
        );
      });
    }
  }

  void _bindController() {
    final c = widget.controller;
    if (c == null) return;
    c._onPickVideo = () => _kinetoPoseEngine?.pickAndAnalyzeVideo(_sessionId);
    c._onResetReps = () => _kinetoPoseEngine?.resetReps(_sessionId);
    c._onSetPaused = (p) => _kinetoPoseEngine?.setPaused(_sessionId, p);
    c._onRestartCamera = () {
      if (_container != null) {
        _kinetoPoseEngine?.startSession(
          _sessionId,
          _container!,
          _encodeConfig(source: 'camera'),
        );
      }
    };
  }

  @override
  void didUpdateWidget(covariant AiPoseCameraView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _bindController();
    }
    final engine = _kinetoPoseEngine;
    if (engine == null) return;
    if (oldWidget.exercise != widget.exercise ||
        oldWidget.mirrored != widget.mirrored ||
        oldWidget.rearCamera != widget.rearCamera ||
        oldWidget.userHeightCm != widget.userHeightCm) {
      engine.updateConfig(_sessionId, _encodeConfig());
    }
    if (oldWidget.paused != widget.paused) {
      engine.setPaused(_sessionId, widget.paused);
    }
  }

  @override
  void dispose() {
    final engine = _kinetoPoseEngine;
    engine?.unregisterListener(_sessionId);
    engine?.stopSession(_sessionId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _sessionId);
  }
}
