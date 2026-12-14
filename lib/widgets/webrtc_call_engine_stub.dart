import 'package:flutter/material.dart';

enum WebRtcLinkState {
  idle,
  ringing,
  negotiating,
  connected,
  failed,
  ended,
}

class WebRtcCallEngine {
  final ValueNotifier<WebRtcLinkState> linkState =
      ValueNotifier(WebRtcLinkState.idle);
  final ValueNotifier<bool> hasLocalVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteVideo = ValueNotifier(false);
  final ValueNotifier<bool> hasRemoteAudio = ValueNotifier(false);
  final ValueNotifier<String> statusHint = ValueNotifier('Готов к звонку');

  final void Function(String type, Map<String, dynamic> payload) onSignal;

  WebRtcCallEngine({required this.onSignal});

  bool get isWebRtcSupported => false;

  Future<void> initMedia({required bool video}) async {
    statusHint.value = 'Для мобильной сборки используй кнопку «Видеокомната»';
  }

  Future<void> startOffer({bool iceRestart = false}) async {}

  Future<void> restartIce() async {}

  Future<void> handleRemoteOffer(String sdp) async {}

  Future<void> handleRemoteAnswer(String sdp) async {}

  Future<void> handleRemoteIce(Map<String, dynamic> candidate) async {}

  void setMicMuted(bool muted) {}

  void setCameraEnabled(bool enabled) {}

  void setMirrored(bool mirrored) {}

  Widget buildLocalVideo({bool compact = true}) => const SizedBox.shrink();

  Widget buildRemoteVideo() => const SizedBox.shrink();

  void dispose() {
    linkState.dispose();
    hasLocalVideo.dispose();
    hasRemoteVideo.dispose();
    hasRemoteAudio.dispose();
    statusHint.dispose();
  }
}
