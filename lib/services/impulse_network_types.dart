import 'security_service.dart';

enum ImpulseServerMode {
  /// Встроенная облачная сеть Kineto (работает через интернет сразу без настройки сервера)
  cloudRelay,

  /// Собственный выделенный сервер Kineto (server/kineto_server.dart, LAN или Render/VPS)
  customServer,
}

enum ImpulseNetStatus {
  offline,
  connecting,
  connected,
  reconnecting,
}

class ImpulseStatusInfo {
  final ImpulseNetStatus status;
  final ImpulseServerMode mode;
  final String endpointLabel;
  final String? detail;

  const ImpulseStatusInfo({
    required this.status,
    required this.mode,
    required this.endpointLabel,
    this.detail,
  });

  bool get isOnline => status == ImpulseNetStatus.connected;

  String get shortLabel => switch (status) {
        ImpulseNetStatus.connected => mode == ImpulseServerMode.customServer
            ? 'Сервер Kineto • Онлайн'
            : 'Сеть Kineto • Онлайн',
        ImpulseNetStatus.connecting => 'Подключение к сети...',
        ImpulseNetStatus.reconnecting => 'Переподключение...',
        ImpulseNetStatus.offline => 'Офлайн',
      };
}

class IceServerDescriptor {
  final String urls;
  final String? username;
  final String? credential;

  const IceServerDescriptor({
    required this.urls,
    this.username,
    this.credential,
  });

  bool get isTurn =>
      urls.toLowerCase().startsWith('turn:') ||
      urls.toLowerCase().startsWith('turns:');
}

class ImpulseTopicHelper {
  /// Можно задать при релизной сборке:
  /// flutter build apk --dart-define=KINETO_SERVER_URL=wss://impulse.kineto.kz/ws
  static const String envProductionServerUrl =
      String.fromEnvironment('KINETO_SERVER_URL', defaultValue: '');

  static const String envTurnUrls =
      String.fromEnvironment('KINETO_TURN_URLS', defaultValue: '');
  static const String envTurnUser =
      String.fromEnvironment('KINETO_TURN_USER', defaultValue: '');
  static const String envTurnCred =
      String.fromEnvironment('KINETO_TURN_CRED', defaultValue: '');

  static const List<String> cloudBrokers = [
    'wss://broker.emqx.io:8084/mqtt',
    'wss://broker.hivemq.com:8884/mqtt',
  ];

  static String get defaultCustomServerUrl => envProductionServerUrl.isNotEmpty
      ? envProductionServerUrl
      : 'ws://localhost:8787/ws';

  /// Глобальные STUN + TURN ретрансляторы (UDP + TCP 443 TLS) для прохождения
  /// мобильного 4G/5G CGNAT и корпоративных фаерволов между любыми странами мира.
  static final List<IceServerDescriptor> _dynamicServerIce = [];

  static void setDynamicIceServers(List<IceServerDescriptor> servers) {
    _dynamicServerIce
      ..clear()
      ..addAll(servers);
  }

  static List<IceServerDescriptor> get effectiveIceServers {
    final result = <IceServerDescriptor>[
      const IceServerDescriptor(urls: 'stun:stun.l.google.com:19302'),
      const IceServerDescriptor(urls: 'stun:stun1.l.google.com:19302'),
      const IceServerDescriptor(urls: 'stun:stun2.l.google.com:19302'),
      const IceServerDescriptor(urls: 'stun:stun.cloudflare.com:3478'),
      const IceServerDescriptor(urls: 'stun:stun.relay.metered.ca:80'),
      // Публичный OpenRelay TURN (UDP/TCP/TLS 443) — позволяет пробивать строгий 4G/5G NAT
      // между разными городами и странами даже без собственного TURN-сервера!
      const IceServerDescriptor(
        urls: 'turn:openrelay.metered.ca:80',
        username: 'openrelayproject',
        credential: 'openrelayproject',
      ),
      const IceServerDescriptor(
        urls: 'turn:openrelay.metered.ca:443',
        username: 'openrelayproject',
        credential: 'openrelayproject',
      ),
      const IceServerDescriptor(
        urls: 'turns:openrelay.metered.ca:443?transport=tcp',
        username: 'openrelayproject',
        credential: 'openrelayproject',
      ),
    ];

    if (envTurnUrls.isNotEmpty) {
      for (final raw in envTurnUrls.split(',')) {
        final u = raw.trim();
        if (u.isEmpty) continue;
        result.insert(
          0,
          IceServerDescriptor(
            urls: u,
            username: envTurnUser.isEmpty ? null : envTurnUser,
            credential: envTurnCred.isEmpty ? null : envTurnCred,
          ),
        );
      }
    }

    if (_dynamicServerIce.isNotEmpty) {
      for (final s in _dynamicServerIce) {
        if (!result.any((e) => e.urls == s.urls)) {
          result.insert(0, s);
        }
      }
    }
    return result;
  }

  static String normalizeChannel(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_@-]'), '');

  static String mqttTopicFor(String channel) {
    final norm = normalizeChannel(channel);
    if (norm.isEmpty || norm == 'lobby') return 'kineto/v2/lobby';
    // SHA-256 ослепление названия канала: никто на публичном брокере не узнает @handle или код комнаты!
    final blinded = KinetoSecurityService.blindMqttChannel(norm);
    return 'kineto/v2/ch/$blinded';
  }
}
