import 'dart:async';

typedef ImpulsePacketHandler = void Function(Map<String, dynamic> packet);

/// Заглушка для не-веб платформ и unit-тестов
class ImpulseSyncService {
  ImpulseSyncService._();
  static final ImpulseSyncService instance = ImpulseSyncService._();

  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get events => _controller.stream;
  bool get isSupported => false;

  void start() {}

  void publish(Map<String, dynamic> packet) {}

  void openExternalUrl(String url) {}

  void dispose() {}
}
