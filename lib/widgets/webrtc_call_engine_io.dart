import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../services/impulse_network_types.dart';

enum WebRtcLinkState {
  idle,
  ringing,
  negotiating,
  connected,
  failed,
  ended,
}

/// Нативный WebRTC P2P + TURN аудио/видео движок для Android / iOS / Desktop.
/// Работает через глобальные STUN/TURN-серверы (`ImpulseTopicHelper.effectiveIceServers`)
/// с автоматическим ICE Restart для стабильных звонков из любой точки мира.
class WebRtcCallEngine {
  final ValueNotifier<WebRtcLinkState> linkState =
      ValueNotifier(WebRtcLinkState.idle);
  final ValueNotifier<bool> hasLocalVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteAudio = ValueNotifier(false);
  final ValueNotifier<String> statusHint = ValueNotifier('Инициализация...');

  final void Function(String type, Map<String, dynamic> payload) onSignal;

  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  MediaStream? _localStream;
  RTCPeerConnection? _pc;

  bool _renderersReady = false;
  bool _remoteDescSet = false;
  bool _disposed = false;
  bool _mirrored = true;
  bool _micMuted = false;
  bool _cameraEnabled = true;
  bool _iceRestartAttempted = false;
  bool _isCaller = false;
  final List<Map<String, dynamic>> _pendingIce = [];

  bool get _isFlutterTest => Platform.environment['FLUTTER_TEST'] == 'true';

  WebRtcCallEngine({required this.onSignal});

  bool get isWebRtcSupported => !_isFlutterTest;

  Future<void> _ensureRenderers() async {
    if (_renderersReady || _disposed || _isFlutterTest) return;
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();
      _renderersReady = true;
    } catch (_) {}
  }

  Future<void> initMedia({required bool video}) async {
    _cameraEnabled = video;
    if (_disposed) return;
    if (_isFlutterTest) {
      statusHint.value = 'Тестовый режим звонка';
      return;
    }

    await _ensureRenderers();
    if (_disposed) return;

    // 1. Запрашиваем аудио + видео (или только аудио)
    try {
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': video
            ? {
                'facingMode': 'user',
                'width': {'ideal': 720},
                'height': {'ideal': 1280},
                'frameRate': {'ideal': 30},
              }
            : false,
      });
      if (_disposed) {
        _stopStream(stream);
        return;
      }
      await _attachLocalStream(stream);
      if (Platform.isAndroid || Platform.isIOS) {
        try {
          await Helper.setSpeakerphoneOn(video);
        } catch (_) {}
      }
      return;
    } catch (_) {
      // Если камера недоступна/нет разрешения — пробуем хотя бы микрофон
      if (video) {
        try {
          final stream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
          if (_disposed) {
            _stopStream(stream);
            return;
          }
          await _attachLocalStream(stream);
          statusHint.value = 'Камера недоступна — подключён микрофон';
          return;
        } catch (_) {}
      }
    }

    if (!_disposed) {
      statusHint.value = 'Нет доступа к камере/микрофону (режим прослушивания)';
    }
  }

  Future<void> _attachLocalStream(MediaStream stream) async {
    _localStream = stream;
    if (_renderersReady) {
      _localRenderer.srcObject = stream;
    }
    hasLocalVideo.value = stream.getVideoTracks().isNotEmpty;
    _applyTrackStates();
    final pc = _pc;
    if (pc != null) {
      for (final track in stream.getTracks()) {
        try {
          await pc.addTrack(track, stream);
        } catch (_) {}
      }
    }
  }

  Future<RTCPeerConnection> _ensurePeerConnection() async {
    if (_pc != null) return _pc!;
    await _ensureRenderers();

    final iceMaps = <Map<String, dynamic>>[];
    for (final cfg in ImpulseTopicHelper.effectiveIceServers) {
      final entry = <String, dynamic>{'urls': cfg.urls};
      if (cfg.username != null &&
          cfg.username!.isNotEmpty &&
          cfg.credential != null &&
          cfg.credential!.isNotEmpty) {
        entry['username'] = cfg.username!;
        entry['credential'] = cfg.credential!;
      }
      iceMaps.add(entry);
    }

    final pc = await createPeerConnection({
      'iceServers': iceMaps,
      'sdpSemantics': 'unified-plan',
      'iceCandidatePoolSize': 6,
    });
    _pc = pc;
    _remoteDescSet = false;

    final local = _localStream;
    if (local != null) {
      for (final track in local.getTracks()) {
        await pc.addTrack(track, local);
      }
    } else {
      try {
        await pc.addTransceiver(
          kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
          init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
        );
        await pc.addTransceiver(
          kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
          init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
        );
      } catch (_) {}
    }

    pc.onIceCandidate = (RTCIceCandidate cand) {
      if (_disposed) return;
      final c = cand.candidate ?? '';
      if (c.isEmpty) return;
      onSignal('rtc_ice', {
        'candidate': c,
        'sdpMid': cand.sdpMid,
        'sdpMLineIndex': cand.sdpMLineIndex,
      });
    };

    pc.onTrack = (RTCTrackEvent event) {
      if (_disposed) return;
      if (event.streams.isNotEmpty && _renderersReady) {
        _remoteRenderer.srcObject = event.streams.first;
      }
      if (event.track.kind == 'video') {
        hasRemoteVideo.value = true;
      } else if (event.track.kind == 'audio') {
        hasRemoteAudio.value = true;
      }
      linkState.value = WebRtcLinkState.connected;
      statusHint.value = 'WebRTC STUN/TURN • Прямое соединение';
    };

    pc.onConnectionState = (RTCPeerConnectionState st) {
      if (_disposed) return;
      if (st == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _iceRestartAttempted = false;
        linkState.value = WebRtcLinkState.connected;
        statusHint.value = 'WebRTC STUN/TURN • Подключено';
      } else if (st == RTCPeerConnectionState.RTCPeerConnectionStateConnecting) {
        linkState.value = WebRtcLinkState.negotiating;
        statusHint.value = 'Устанавливаем глобальное соединение...';
      } else if (st == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        if (_isCaller && !_iceRestartAttempted) {
          _iceRestartAttempted = true;
          statusHint.value = 'Переключаемся на TURN-маршрут (ICE Restart)...';
          unawaited(restartIce());
        } else {
          linkState.value = WebRtcLinkState.failed;
          statusHint.value =
              'Строгий NAT/фаервол — используй резервную видеокомнату';
        }
      } else if (st ==
          RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
        statusHint.value = 'Связь ослабла — восстанавливаем...';
      }
    };

    pc.onIceConnectionState = (RTCIceConnectionState st) {
      if (_disposed) return;
      if (st == RTCIceConnectionState.RTCIceConnectionStateConnected ||
          st == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
        _iceRestartAttempted = false;
        linkState.value = WebRtcLinkState.connected;
        statusHint.value = 'WebRTC STUN/TURN • Подключено';
      } else if (st == RTCIceConnectionState.RTCIceConnectionStateFailed) {
        if (_isCaller && !_iceRestartAttempted) {
          _iceRestartAttempted = true;
          statusHint.value = 'Переключаемся на TURN-маршрут (ICE Restart)...';
          unawaited(restartIce());
        } else {
          linkState.value = WebRtcLinkState.failed;
          statusHint.value =
              'Строгий NAT/фаервол — используй резервную видеокомнату';
        }
      }
    };

    return pc;
  }

  Future<void> startOffer({bool iceRestart = false}) async {
    if (_disposed || _isFlutterTest) return;
    _isCaller = true;
    try {
      linkState.value = WebRtcLinkState.negotiating;
      statusHint.value = iceRestart
          ? 'Переподключаем звонок через глобальный TURN...'
          : 'Собеседник ответил — соединяем WebRTC...';
      final pc = await _ensurePeerConnection();
      final offer = await pc.createOffer(
        iceRestart ? {'iceRestart': true} : {},
      );
      await pc.setLocalDescription(offer);
      onSignal('rtc_offer', {
        'sdp': offer.sdp ?? '',
        'sdpType': offer.type ?? 'offer',
      });
    } catch (_) {
      if (!_disposed) {
        linkState.value = WebRtcLinkState.failed;
        statusHint.value = 'Ошибка WebRTC offer — попробуй видеокомнату';
      }
    }
  }

  Future<void> restartIce() async {
    if (_disposed || _pc == null || _isFlutterTest) return;
    await startOffer(iceRestart: true);
  }

  Future<void> handleRemoteOffer(String sdp) async {
    if (_disposed || sdp.isEmpty || _isFlutterTest) return;
    try {
      linkState.value = WebRtcLinkState.negotiating;
      statusHint.value = 'Принимаем WebRTC поток...';
      final pc = await _ensurePeerConnection();
      await pc.setRemoteDescription(RTCSessionDescription(sdp, 'offer'));
      _remoteDescSet = true;
      await _flushPendingIce();
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      onSignal('rtc_answer', {
        'sdp': answer.sdp ?? '',
        'sdpType': answer.type ?? 'answer',
      });
    } catch (_) {
      if (!_disposed) {
        linkState.value = WebRtcLinkState.failed;
        statusHint.value = 'Не удалось принять WebRTC offer';
      }
    }
  }

  Future<void> handleRemoteAnswer(String sdp) async {
    if (_disposed || sdp.isEmpty || _isFlutterTest) return;
    try {
      final pc = _pc;
      if (pc == null) return;
      await pc.setRemoteDescription(RTCSessionDescription(sdp, 'answer'));
      _remoteDescSet = true;
      await _flushPendingIce();
    } catch (_) {}
  }

  Future<void> handleRemoteIce(Map<String, dynamic> data) async {
    if (_disposed || _isFlutterTest) return;
    if (!_remoteDescSet || _pc == null) {
      _pendingIce.add(data);
      return;
    }
    await _addSingleIce(data);
  }

  Future<void> _flushPendingIce() async {
    final queued = List<Map<String, dynamic>>.from(_pendingIce);
    _pendingIce.clear();
    for (final c in queued) {
      await _addSingleIce(c);
    }
  }

  Future<void> _addSingleIce(Map<String, dynamic> data) async {
    try {
      final cand = data['candidate']?.toString() ?? '';
      if (cand.isEmpty) return;
      final mid = data['sdpMid']?.toString();
      final idx = (data['sdpMLineIndex'] as num?)?.toInt();
      await _pc?.addCandidate(RTCIceCandidate(cand, mid, idx));
    } catch (_) {}
  }

  void setMicMuted(bool muted) {
    _micMuted = muted;
    _applyTrackStates();
  }

  void setCameraEnabled(bool enabled) {
    _cameraEnabled = enabled;
    _applyTrackStates();
  }

  void setMirrored(bool mirrored) {
    final switchRequested = mirrored != _mirrored;
    _mirrored = mirrored;
    if (switchRequested && (Platform.isAndroid || Platform.isIOS)) {
      final vTracks = _localStream?.getVideoTracks() ?? const [];
      if (vTracks.isNotEmpty) {
        unawaited(Helper.switchCamera(vTracks.first).catchError((_) => false));
      }
    }
  }

  void _applyTrackStates() {
    final s = _localStream;
    if (s == null) return;
    for (final t in s.getAudioTracks()) {
      t.enabled = !_micMuted;
    }
    for (final t in s.getVideoTracks()) {
      t.enabled = _cameraEnabled;
    }
  }

  Widget buildLocalVideo({bool compact = true}) {
    if (!_renderersReady) return const SizedBox.shrink();
    return RTCVideoView(
      _localRenderer,
      mirror: _mirrored,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  Widget buildRemoteVideo() {
    if (!_renderersReady) return const SizedBox.shrink();
    return RTCVideoView(
      _remoteRenderer,
      mirror: false,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  void _stopStream(MediaStream? s) {
    if (s == null) return;
    try {
      for (final t in s.getTracks()) {
        t.stop();
      }
      s.dispose();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _stopStream(_localStream);
    _localStream = null;
    try {
      _pc?.close();
      _pc?.dispose();
    } catch (_) {}
    _pc = null;
    if (_renderersReady) {
      _localRenderer.srcObject = null;
      _remoteRenderer.srcObject = null;
      unawaited(_localRenderer.dispose());
      unawaited(_remoteRenderer.dispose());
    }
    linkState.dispose();
    hasLocalVideo.dispose();
    hasRemoteVideo.dispose();
    hasRemoteAudio.dispose();
    statusHint.dispose();
  }
}
