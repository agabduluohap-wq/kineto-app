import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import '../services/impulse_network_types.dart';

enum WebRtcLinkState {
  idle,
  ringing,
  negotiating,
  connected,
  failed,
  ended,
}

/// Полноценный WebRTC P2P аудио/видео движок прямо в браузере (Chrome/Edge/Safari).
/// Поддерживает двустороннюю передачу голоса и видео через публичные STUN-серверы
/// с сигнализацией по сети Kineto «Импульс» (Облачный сервер или свой сервер Kineto).
class WebRtcCallEngine {
  static int _viewSeq = 0;

  final ValueNotifier<WebRtcLinkState> linkState =
      ValueNotifier(WebRtcLinkState.idle);
  final ValueNotifier<bool> hasLocalVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteAudio = ValueNotifier(false);
  final ValueNotifier<String> statusHint = ValueNotifier('Инициализация...');

  final void Function(String type, Map<String, dynamic> payload) onSignal;

  late final String _localViewType;
  late final String _remoteViewType;
  web.HTMLVideoElement? _localVideoEl;
  web.HTMLVideoElement? _remoteVideoEl;
  web.MediaStream? _localStream;
  web.MediaStream? _remoteStream;
  web.RTCPeerConnection? _pc;

  bool _remoteDescSet = false;
  bool _disposed = false;
  bool _mirrored = true;
  bool _micMuted = false;
  bool _cameraEnabled = true;
  bool _iceRestartAttempted = false;
  bool _isCaller = false;
  final List<Map<String, dynamic>> _pendingIce = [];

  WebRtcCallEngine({required this.onSignal}) {
    _localViewType = 'kineto-rtc-local-${++_viewSeq}';
    _remoteViewType = 'kineto-rtc-remote-${++_viewSeq}';

    _localVideoEl = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)';

    _remoteVideoEl = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = false
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover';

    ui_web.platformViewRegistry.registerViewFactory(
      _localViewType,
      (int _) => _localVideoEl!,
    );
    ui_web.platformViewRegistry.registerViewFactory(
      _remoteViewType,
      (int _) => _remoteVideoEl!,
    );
  }

  bool get isWebRtcSupported => true;

  Future<void> initMedia({required bool video}) async {
    _cameraEnabled = video;
    if (_disposed) return;

    // 1. Пробуем запросить аудио + видео (или только аудио)
    try {
      final constraints = web.MediaStreamConstraints(
        audio: true.toJS,
        video: video.toJS,
      );
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;
      if (_disposed) {
        _stopStream(stream);
        return;
      }
      _attachLocalStream(stream);
      return;
    } catch (_) {
      // Если камера не найдена/занята — пробуем хотя бы микрофон
      if (video) {
        try {
          final audioOnly = web.MediaStreamConstraints(
            audio: true.toJS,
            video: false.toJS,
          );
          final stream = await web.window.navigator.mediaDevices
              .getUserMedia(audioOnly)
              .toDart;
          if (_disposed) {
            _stopStream(stream);
            return;
          }
          _attachLocalStream(stream);
          statusHint.value = 'Камера недоступна — подключён микрофон';
          return;
        } catch (_) {}
      }
    }

    if (!_disposed) {
      statusHint.value = 'Нет доступа к камере/микрофону (режим прослушивания)';
    }
  }

  void _attachLocalStream(web.MediaStream stream) {
    _localStream = stream;
    _localVideoEl?.srcObject = stream;
    hasLocalVideo.value = stream.getVideoTracks().toDart.isNotEmpty;
    _applyTrackStates();
    if (_pc != null) {
      for (final track in stream.getTracks().toDart) {
        try {
          _pc!.addTrack(track, stream);
        } catch (_) {}
      }
    }
  }

  web.RTCPeerConnection _ensurePeerConnection() {
    if (_pc != null) return _pc!;

    final iceList = <web.RTCIceServer>[];
    for (final cfg in ImpulseTopicHelper.effectiveIceServers) {
      if (cfg.username != null &&
          cfg.username!.isNotEmpty &&
          cfg.credential != null &&
          cfg.credential!.isNotEmpty) {
        iceList.add(
          web.RTCIceServer(
            urls: cfg.urls.toJS,
            username: cfg.username!,
            credential: cfg.credential!,
          ),
        );
      } else {
        iceList.add(web.RTCIceServer(urls: cfg.urls.toJS));
      }
    }
    final iceServers = iceList.toJS;

    final pc = web.RTCPeerConnection(
      web.RTCConfiguration(
        iceServers: iceServers,
        iceCandidatePoolSize: 6,
      ),
    );
    _pc = pc;
    _remoteDescSet = false;
    _remoteStream = web.MediaStream();

    final local = _localStream;
    if (local != null) {
      for (final track in local.getTracks().toDart) {
        pc.addTrack(track, local);
      }
    } else {
      // Даже без локального микрофона/камеры принимаем поток собеседника
      try {
        pc.addTransceiver('audio'.toJS);
        pc.addTransceiver('video'.toJS);
      } catch (_) {}
    }

    pc.onicecandidate = (web.RTCPeerConnectionIceEvent event) {
      if (_disposed) return;
      final cand = event.candidate;
      if (cand == null) return;
      onSignal('rtc_ice', {
        'candidate': cand.candidate,
        'sdpMid': cand.sdpMid,
        'sdpMLineIndex': cand.sdpMLineIndex,
      });
    }.toJS;

    pc.ontrack = (web.RTCTrackEvent event) {
      if (_disposed) return;
      final streams = event.streams.toDart;
      if (streams.isNotEmpty) {
        _remoteStream = streams.first;
      } else {
        _remoteStream ??= web.MediaStream();
        _remoteStream!.addTrack(event.track);
      }
      _remoteVideoEl?.srcObject = _remoteStream;
      try {
        _remoteVideoEl?.play();
      } catch (_) {}

      final kind = event.track.kind;
      if (kind == 'video') {
        hasRemoteVideo.value = true;
      } else if (kind == 'audio') {
        hasRemoteAudio.value = true;
      }
      linkState.value = WebRtcLinkState.connected;
      statusHint.value = 'WebRTC P2P • Прямое соединение';
    }.toJS;

    pc.onconnectionstatechange = (web.Event _) {
      if (_disposed) return;
      final st = pc.connectionState;
      if (st == 'connected') {
        linkState.value = WebRtcLinkState.connected;
        statusHint.value = 'WebRTC P2P • Подключено';
      } else if (st == 'connecting') {
        linkState.value = WebRtcLinkState.negotiating;
        statusHint.value = 'Устанавливаем прямое P2P-соединение...';
      } else if (st == 'failed') {
        linkState.value = WebRtcLinkState.failed;
        statusHint.value =
            'Прямой P2P заблокирован NAT — открой резервную видеокомнату';
      } else if (st == 'disconnected') {
        statusHint.value = 'Связь ослабла — восстанавливаем...';
      }
    }.toJS;

    pc.oniceconnectionstatechange = (web.Event _) {
      if (_disposed) return;
      final st = pc.iceConnectionState;
      if (st == 'connected' || st == 'completed') {
        _iceRestartAttempted = false;
        linkState.value = WebRtcLinkState.connected;
        statusHint.value = 'WebRTC STUN/TURN • Подключено';
      } else if (st == 'failed') {
        if (_isCaller && !_iceRestartAttempted) {
          _iceRestartAttempted = true;
          statusHint.value =
              'Переключаемся на TURN-маршрут (ICE Restart)...';
          restartIce();
        } else {
          linkState.value = WebRtcLinkState.failed;
          statusHint.value =
              'Строгий NAT/фаервол — используй резервную видеокомнату';
        }
      }
    }.toJS;

    return pc;
  }

  Future<void> startOffer({bool iceRestart = false}) async {
    if (_disposed) return;
    _isCaller = true;
    try {
      linkState.value = WebRtcLinkState.negotiating;
      statusHint.value = iceRestart
          ? 'Переподключаем звонок через глобальный TURN...'
          : 'Собеседник ответил — соединяем WebRTC...';
      final pc = _ensurePeerConnection();
      final offer = iceRestart
          ? await pc.createOffer(web.RTCOfferOptions(iceRestart: true)).toDart
          : await pc.createOffer().toDart;
      if (offer == null) return;
      final sdp = offer.sdp;
      final type = offer.type;
      await pc
          .setLocalDescription(
            web.RTCLocalSessionDescriptionInit(type: type, sdp: sdp),
          )
          .toDart;
      onSignal('rtc_offer', {
        'sdp': sdp,
        'sdpType': type,
      });
    } catch (_) {
      if (!_disposed) {
        linkState.value = WebRtcLinkState.failed;
        statusHint.value = 'Ошибка WebRTC offer — попробуй видеокомнату';
      }
    }
  }

  Future<void> restartIce() async {
    if (_disposed || _pc == null) return;
    await startOffer(iceRestart: true);
  }

  Future<void> handleRemoteOffer(String sdp) async {
    if (_disposed || sdp.isEmpty) return;
    try {
      linkState.value = WebRtcLinkState.negotiating;
      statusHint.value = 'Принимаем WebRTC поток...';
      final pc = _ensurePeerConnection();
      await pc
          .setRemoteDescription(
            web.RTCSessionDescriptionInit(type: 'offer', sdp: sdp),
          )
          .toDart;
      _remoteDescSet = true;
      await _flushPendingIce();
      final answer = await pc.createAnswer().toDart;
      if (answer == null) return;
      final ansSdp = answer.sdp;
      final ansType = answer.type;
      await pc
          .setLocalDescription(
            web.RTCLocalSessionDescriptionInit(type: ansType, sdp: ansSdp),
          )
          .toDart;
      onSignal('rtc_answer', {
        'sdp': ansSdp,
        'sdpType': ansType,
      });
    } catch (_) {
      if (!_disposed) {
        linkState.value = WebRtcLinkState.failed;
        statusHint.value = 'Не удалось принять WebRTC offer';
      }
    }
  }

  Future<void> handleRemoteAnswer(String sdp) async {
    if (_disposed || sdp.isEmpty) return;
    try {
      final pc = _pc;
      if (pc == null) return;
      await pc
          .setRemoteDescription(
            web.RTCSessionDescriptionInit(type: 'answer', sdp: sdp),
          )
          .toDart;
      _remoteDescSet = true;
      await _flushPendingIce();
    } catch (_) {}
  }

  Future<void> handleRemoteIce(Map<String, dynamic> data) async {
    if (_disposed) return;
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
      await _pc!
          .addIceCandidate(
            web.RTCIceCandidateInit(
              candidate: cand,
              sdpMid: mid,
              sdpMLineIndex: idx,
            ),
          )
          .toDart;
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
    _mirrored = mirrored;
    _localVideoEl?.style.transform = _mirrored ? 'scaleX(-1)' : 'none';
  }

  void _applyTrackStates() {
    final s = _localStream;
    if (s == null) return;
    for (final t in s.getAudioTracks().toDart) {
      t.enabled = !_micMuted;
    }
    for (final t in s.getVideoTracks().toDart) {
      t.enabled = _cameraEnabled;
    }
    _localVideoEl?.style.transform = _mirrored ? 'scaleX(-1)' : 'none';
  }

  Widget buildLocalVideo({bool compact = true}) {
    return HtmlElementView(viewType: _localViewType);
  }

  Widget buildRemoteVideo() {
    return HtmlElementView(viewType: _remoteViewType);
  }

  void _stopStream(web.MediaStream? s) {
    if (s == null) return;
    try {
      for (final t in s.getTracks().toDart) {
        t.stop();
      }
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _stopStream(_localStream);
    _localStream = null;
    try {
      _pc?.close();
    } catch (_) {}
    _pc = null;
    _localVideoEl?.srcObject = null;
    _remoteVideoEl?.srcObject = null;
    linkState.dispose();
    hasLocalVideo.dispose();
    hasRemoteVideo.dispose();
    hasRemoteAudio.dispose();
    statusHint.dispose();
  }
}
