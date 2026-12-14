import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'impulse_network_types.dart';
import 'mqtt_codec.dart';
import 'security_service.dart';

export 'impulse_network_types.dart';

/// Реальный сетевой транспорт «Импульс» для Android / iOS / Windows / macOS (`dart:io` WebSocket).
class ImpulseSyncService {
  ImpulseSyncService._();
  static final ImpulseSyncService instance = ImpulseSyncService._();

  final StreamController<Map<String, dynamic>> _controller =
      StreamController<Map<String, dynamic>>.broadcast();
  final ValueNotifier<ImpulseStatusInfo> statusNotifier = ValueNotifier(
    const ImpulseStatusInfo(
      status: ImpulseNetStatus.offline,
      mode: ImpulseServerMode.cloudRelay,
      endpointLabel: 'Облачный сервер Kineto',
    ),
  );

  final Set<String> _channels = {'lobby'};
  final List<Map<String, dynamic>> _outbox = [];
  final Set<String> _seenPacketIds = {};
  final MqttStreamParser _mqttParser = MqttStreamParser();

  WebSocket? _ws;
  StreamSubscription? _wsSub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _packetSeq = 1;
  int _brokerIdx = 0;
  bool _started = false;
  bool _mqttReady = false;
  int _reconnectAttempt = 0;

  ImpulseServerMode _mode = ImpulseTopicHelper.envProductionServerUrl.isNotEmpty
      ? ImpulseServerMode.customServer
      : ImpulseServerMode.cloudRelay;
  String _customUrl = ImpulseTopicHelper.defaultCustomServerUrl;

  Stream<Map<String, dynamic>> get events => _controller.stream;
  bool get isSupported => true;
  ImpulseServerMode get mode => _mode;
  String get customServerUrl => _customUrl;
  ImpulseStatusInfo get status => statusNotifier.value;

  bool get _isFlutterTest => Platform.environment['FLUTTER_TEST'] == 'true';

  String? getInitialInviteFromUrl() => null;
  String? getInitialInviteNameFromUrl() => null;

  String buildAppInviteLink(String roomCode, String userName) => roomCode;

  void configure({
    required ImpulseServerMode mode,
    String? customServerUrl,
  }) {
    var normalizedUrl = (customServerUrl ?? _customUrl).trim();
    if (mode == ImpulseServerMode.customServer && normalizedUrl.isNotEmpty) {
      final check = KinetoSecurityService.validateWebSocketEndpoint(normalizedUrl);
      if (check.ok) {
        normalizedUrl = check.normalizedUrl;
      } else {
        KinetoSecurityService.instance.recordAudit(
          title: 'Заблокирован небезопасный адрес сервера Импульс',
          detail: check.error ?? normalizedUrl,
          severity: SecuritySeverity.critical,
        );
        normalizedUrl = ImpulseTopicHelper.defaultCustomServerUrl;
      }
    }
    final changed = mode != _mode ||
        (normalizedUrl.isNotEmpty && normalizedUrl != _customUrl);
    _mode = mode;
    if (normalizedUrl.isNotEmpty) {
      _customUrl = normalizedUrl;
    }
    if (_started && changed) {
      reconnect();
    }
  }

  void start() {
    if (_started || _isFlutterTest) return;
    _started = true;
    _connectSocket();
  }

  void reconnect() {
    if (_isFlutterTest) return;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _closeSocketOnly();
    _reconnectAttempt = 0;
    _started = true;
    _connectSocket();
  }

  void subscribeChannels(Iterable<String> rawChannels) {
    final added = <String>[];
    for (final raw in rawChannels) {
      final norm = ImpulseTopicHelper.normalizeChannel(raw);
      if (norm.isNotEmpty && _channels.add(norm)) {
        added.add(norm);
      }
    }
    if (added.isEmpty) return;
    _sendSubscriptions(added);
  }

  Future<void> _connectSocket() async {
    _closeSocketOnly();
    _mqttParser.reset();
    _mqttReady = false;

    final isCustom = _mode == ImpulseServerMode.customServer;
    final endpoint = isCustom
        ? _customUrl
        : ImpulseTopicHelper.cloudBrokers[
            _brokerIdx % ImpulseTopicHelper.cloudBrokers.length];

    statusNotifier.value = ImpulseStatusInfo(
      status: _reconnectAttempt > 0
          ? ImpulseNetStatus.reconnecting
          : ImpulseNetStatus.connecting,
      mode: _mode,
      endpointLabel: isCustom ? _customUrl : 'Облачный сервер Kineto',
    );

    try {
      final ws = await WebSocket.connect(
        endpoint,
        protocols: isCustom ? null : const ['mqtt'],
      ).timeout(const Duration(seconds: 8));
      if (!_started) {
        await ws.close();
        return;
      }
      _ws = ws;
      _reconnectAttempt = 0;

      if (isCustom) {
        statusNotifier.value = ImpulseStatusInfo(
          status: ImpulseNetStatus.connected,
          mode: _mode,
          endpointLabel: _customUrl,
        );
        _sendSubscriptions(_channels.toList());
        _flushOutbox();
        _startHeartbeat();
      } else {
        final cid = 'kineto_n_${KinetoSecurityService.secureTokenHex(10)}';
        ws.add(MqttCodec.buildConnect(cid));
      }

      _wsSub = ws.listen(
        (data) {
          if (isCustom) {
            if (data is String && data.isNotEmpty) {
              _dispatchIncomingJson(data);
            }
          } else if (data is List<int>) {
            final msgs = _mqttParser.feed(data);
            if (!_mqttReady && _mqttParser.receivedConnAck) {
              _mqttReady = true;
              statusNotifier.value = ImpulseStatusInfo(
                status: ImpulseNetStatus.connected,
                mode: _mode,
                endpointLabel: 'Облачный сервер Kineto',
              );
              _sendSubscriptions(_channels.toList());
              _flushOutbox();
              _startHeartbeat();
            }
            for (final m in msgs) {
              _dispatchIncomingJson(m.payload);
            }
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      final ws = _ws;
      if (ws == null || ws.readyState != WebSocket.open) return;
      try {
        if (_mode == ImpulseServerMode.customServer) {
          ws.add(jsonEncode({'type': 'ping'}));
        } else if (_mqttReady) {
          ws.add(MqttCodec.buildPingReq());
        }
      } catch (_) {}
    });
  }

  void _scheduleReconnect() {
    if (!_started) return;
    _heartbeatTimer?.cancel();
    _mqttReady = false;
    _closeSocketOnly();
    _reconnectAttempt++;

    if (_mode == ImpulseServerMode.cloudRelay) {
      _brokerIdx = (_brokerIdx + 1) % ImpulseTopicHelper.cloudBrokers.length;
    }

    statusNotifier.value = ImpulseStatusInfo(
      status: ImpulseNetStatus.reconnecting,
      mode: _mode,
      endpointLabel: _mode == ImpulseServerMode.customServer
          ? _customUrl
          : 'Облачный сервер Kineto',
    );

    final delaySec = math.min(12, 2 + _reconnectAttempt * 2);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (_started) _connectSocket();
    });
  }

  void _sendSubscriptions(List<String> channels) {
    final ws = _ws;
    if (ws == null || ws.readyState != WebSocket.open) return;
    if (channels.isEmpty) return;

    try {
      if (_mode == ImpulseServerMode.customServer) {
        final expanded = <String>{};
        for (final ch in channels) {
          expanded.add(ch);
          if (ch != 'lobby' && !ch.startsWith('peer_')) {
            expanded.add(KinetoSecurityService.blindMqttChannel(ch));
          }
        }
        ws.add(jsonEncode({
          'type': 'subscribe',
          'channels': expanded.take(32).toList(),
        }));
      } else if (_mqttReady) {
        final topics =
            channels.map(ImpulseTopicHelper.mqttTopicFor).toSet().toList();
        _packetSeq = (_packetSeq % 65000) + 1;
        ws.add(MqttCodec.buildSubscribe(_packetSeq, topics));
      }
    } catch (_) {}
  }

  void publish(Map<String, dynamic> packet, {List<String>? channels}) {
    if (_isFlutterTest) return;
    start();
    final enriched = Map<String, dynamic>.from(packet);
    final pid = enriched['_pid']?.toString() ??
        'p_${KinetoSecurityService.secureTokenHex(12)}';
    enriched['_pid'] = pid;
    _rememberPacketId(pid);

    final targets = <String>{};
    if (channels != null && channels.isNotEmpty) {
      for (final ch in channels) {
        final norm = ImpulseTopicHelper.normalizeChannel(ch);
        if (norm.isNotEmpty) targets.add(norm);
      }
    } else {
      final rc = enriched['roomCode']?.toString() ?? '';
      if (rc.isNotEmpty) {
        final norm = ImpulseTopicHelper.normalizeChannel(rc);
        if (norm.isNotEmpty) targets.add(norm);
      }
      final th = enriched['targetHandle']?.toString() ?? '';
      if (th.isNotEmpty) {
        final norm = ImpulseTopicHelper.normalizeChannel(th);
        if (norm.isNotEmpty) targets.add(norm);
      }
      if (targets.isEmpty) targets.add('lobby');
    }

    final jsonStr = jsonEncode(enriched);
    final ws = _ws;
    final canSendWs = ws != null &&
        ws.readyState == WebSocket.open &&
        (_mode == ImpulseServerMode.customServer || _mqttReady);

    if (!canSendWs) {
      _outbox.add({'packet': enriched, 'targets': targets.toList()});
      if (_outbox.length > 40) _outbox.removeAt(0);
      return;
    }
    _sendOverWs(ws, jsonStr, targets.toList());
  }

  void _sendOverWs(WebSocket ws, String jsonStr, List<String> targets) {
    try {
      if (_mode == ImpulseServerMode.customServer) {
        ws.add(jsonStr);
      } else {
        for (final ch in targets) {
          final topic = ImpulseTopicHelper.mqttTopicFor(ch);
          ws.add(MqttCodec.buildPublish(topic, jsonStr));
        }
      }
    } catch (_) {}
  }

  void _flushOutbox() {
    final ws = _ws;
    if (ws == null || ws.readyState != WebSocket.open) return;
    final pending = List<Map<String, dynamic>>.from(_outbox);
    _outbox.clear();
    for (final item in pending) {
      final pkt = item['packet'] as Map<String, dynamic>;
      final targets = (item['targets'] as List).cast<String>();
      _sendOverWs(ws, jsonEncode(pkt), targets);
    }
  }

  void _rememberPacketId(String pid) {
    _seenPacketIds.add(pid);
    if (_seenPacketIds.length > 400) {
      _seenPacketIds.remove(_seenPacketIds.first);
    }
  }

  void _dispatchIncomingJson(String raw) {
    if (raw.length > 98304) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);
      final type = map['type']?.toString() ?? '';
      if (type == 'server_welcome') {
        final rawIce = map['iceServers'];
        if (rawIce is List) {
          final parsed = <IceServerDescriptor>[];
          for (final item in rawIce) {
            if (item is Map && item['urls'] != null) {
              parsed.add(
                IceServerDescriptor(
                  urls: item['urls'].toString(),
                  username: item['username']?.toString(),
                  credential: item['credential']?.toString(),
                ),
              );
            }
          }
          if (parsed.isNotEmpty) {
            ImpulseTopicHelper.setDynamicIceServers(parsed);
          }
        }
        return;
      }
      if (type == 'server_pong') return;

      final pid = map['_pid']?.toString();
      if (pid != null && pid.isNotEmpty) {
        if (_seenPacketIds.contains(pid)) return;
        _rememberPacketId(pid);
      }
      _controller.add(map);
    } catch (_) {}
  }

  void openExternalUrl(String url) {
    if (_isFlutterTest) return;
    final safeHttps = KinetoSecurityService.validateExternalHttpsUrl(url);
    if (safeHttps == null) {
      KinetoSecurityService.instance.recordAudit(
        title: 'Заблокировано открытие небезопасной внешней ссылки',
        detail: 'Разрешён только протокол https://',
        severity: SecuritySeverity.warning,
      );
      return;
    }
    unawaited(
      launchUrl(
        Uri.parse(safeHttps),
        mode: LaunchMode.externalApplication,
      ).catchError((_) => false),
    );
  }

  void _closeSocketOnly() {
    _wsSub?.cancel();
    _wsSub = null;
    try {
      _ws?.close();
    } catch (_) {}
    _ws = null;
  }

  void dispose() {
    _started = false;
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _closeSocketOnly();
  }
}
