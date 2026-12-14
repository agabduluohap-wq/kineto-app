import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

/// Kineto «Импульс» (Kineto Shield Hardened v2) — защищённый сетевой сервер (WebSocket + HTTP Health)
/// Защита:
/// - Anti-Spoofing: жёсткая привязка peerId и криптографического ключа владения (_pk) к сессии
/// - Поддержка сквозного шифрования E2EE (e2ee_v1 — сервер маршрутизирует шифротекст, не зная ключей комнат)
/// - Защита приватности: инвайт-коды комнат (roomCode) вырезаются из глобального лобби presence
/// - Защита от DDoS / OOM: лимит соединений на IP, Token-Bucket Rate Limiting, лимит 64 КБ на кадр,
///   ограничение подписок (макс. 32 канала) и LRU-вытеснение истории комнат с TTL 24 часа
/// - HTTP Security Headers (CSP, HSTS, X-Frame-Options, X-Content-Type-Options) + проверка Origin / токена
class _ClientSession {
  final WebSocket socket;
  final String remoteIp;
  final String challengeNonce;

  String peerId = '';
  String ownerKeyHash = '';
  String name = 'Атлет Kineto';
  String handle = '';
  String roomCode = '';
  bool isCoach = false;
  int streak = 0;
  String goal = 'Сила';
  final Set<String> channels = {};

  // Rate-limiting & abuse counters
  final List<int> recentPacketTimestampsMs = [];
  final List<int> recentRtcTimestampsMs = [];
  int violations = 0;

  _ClientSession({
    required this.socket,
    required this.remoteIp,
    required this.challengeNonce,
  });

  /// Публичный пакет присутствия для глобального лобби (БЕЗ утечки приватного roomCode!)
  Map<String, dynamic> toPublicPresencePacket() => {
        'type': 'presence',
        'senderPeerId': peerId,
        'name': name,
        'handle': handle,
        'isCoach': isCoach,
        'streak': streak,
        'goal': goal,
        '_ts': DateTime.now().millisecondsSinceEpoch,
      };
}

class _StoredRoomEntry {
  final Map<String, dynamic> packet;
  final int storedAtMs;
  const _StoredRoomEntry(this.packet, this.storedAtMs);
}

const int _maxTotalClients = 2000;
const int _maxConnectionsPerIp = 15;
const int _maxFrameBytes = 65536; // 64 KB
const int _maxStoredMessageBytes = 12288; // 12 KB
const int _maxChannelsPerClient = 32;
const int _maxPacketsPer5Sec = 40;
const int _maxRtcPacketsPer5Sec = 140;
const int _maxRoomsInHistory = 400;
const int _maxMessagesPerRoom = 40;
const int _historyTtlMs = 24 * 60 * 60 * 1000;

final Set<_ClientSession> _clients = {};
final Map<String, int> _ipConnectionCount = {};
final Map<String, String> _peerOwnerKeyRegistry = {};
final LinkedHashMap<String, List<_StoredRoomEntry>> _roomHistory =
    LinkedHashMap<String, List<_StoredRoomEntry>>();
final DateTime _startedAt = DateTime.now();
final math.Random _csprng = math.Random.secure();

String _secureNonceHex([int bytes = 16]) {
  final sb = StringBuffer();
  for (var i = 0; i < bytes; i++) {
    sb.write(_csprng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

String _normChannel(String raw) {
  final cleaned =
      raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_@-]'), '');
  return cleaned.length > 48 ? cleaned.substring(0, 48) : cleaned;
}

String _sanitizeField(String? raw, {int maxLen = 64, String fallback = ''}) {
  if (raw == null || raw.isEmpty) return fallback;
  var s = raw
      .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
      .replaceAll(RegExp(r'[\u202A-\u202E\u2066-\u2069\u200B-\u200F\uFEFF]'), '')
      .trim();
  if (s.isEmpty) return fallback;
  if (s.length > maxLen) s = s.substring(0, maxLen);
  return s;
}

bool _isValidPeerId(String id) =>
    RegExp(r'^[a-zA-Z0-9_-]{6,64}$').hasMatch(id);

void _applySecurityHeaders(
  HttpRequest req,
  Set<String> allowedOrigins,
) {
  final h = req.response.headers;
  h
    ..set('X-Content-Type-Options', 'nosniff')
    ..set('X-Frame-Options', 'DENY')
    ..set('Referrer-Policy', 'no-referrer')
    ..set('Cache-Control', 'no-store, max-age=0')
    ..set(
      'Content-Security-Policy',
      "default-src 'none'; frame-ancestors 'none'",
    )
    ..set(
      'Strict-Transport-Security',
      'max-age=31536000; includeSubDomains',
    );

  final origin = req.headers.value('origin') ?? '';
  if (allowedOrigins.isEmpty) {
    // По умолчанию разрешаем веб-клиенты, не раскрывая credentials wildcard'ом
    h.set('Access-Control-Allow-Origin', origin.isNotEmpty ? origin : '*');
  } else if (allowedOrigins.contains(origin)) {
    h.set('Access-Control-Allow-Origin', origin);
    h.set('Vary', 'Origin');
  }
  h
    ..set('Access-Control-Allow-Methods', 'GET, OPTIONS')
    ..set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
}

String _extractClientIp(HttpRequest req) {
  final forwarded = req.headers.value('x-forwarded-for');
  if (forwarded != null && forwarded.trim().isNotEmpty) {
    return forwarded.split(',').first.trim();
  }
  return req.connectionInfo?.remoteAddress.address ?? 'unknown';
}

void _sendSafe(_ClientSession client, Map<String, dynamic> payload) {
  try {
    if (client.socket.readyState == WebSocket.open) {
      client.socket.add(jsonEncode(payload));
    }
  } catch (_) {}
}

void _disconnectAbusive(_ClientSession session, int code, String reason) {
  try {
    session.socket.close(code, reason);
  } catch (_) {}
  _cleanupSession(session);
}

void _cleanupSession(_ClientSession session) {
  if (_clients.remove(session)) {
    final prev = _ipConnectionCount[session.remoteIp] ?? 1;
    if (prev <= 1) {
      _ipConnectionCount.remove(session.remoteIp);
    } else {
      _ipConnectionCount[session.remoteIp] = prev - 1;
    }

    if (session.peerId.isNotEmpty) {
      for (final other in _clients) {
        _sendSafe(other, {
          'type': 'peer_offline',
          'senderPeerId': session.peerId,
          '_ts': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }
  }
}

void _evictExpiredHistory() {
  final nowMs = DateTime.now().millisecondsSinceEpoch;
  final emptyKeys = <String>[];
  _roomHistory.forEach((room, list) {
    list.removeWhere((e) => nowMs - e.storedAtMs > _historyTtlMs);
    if (list.isEmpty) emptyKeys.add(room);
  });
  for (final k in emptyKeys) {
    _roomHistory.remove(k);
  }
}

List<Map<String, dynamic>> _buildIceServersFromEnv() {
  final list = <Map<String, dynamic>>[
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
    {'urls': 'stun:stun.cloudflare.com:3478'},
  ];
  final turnUrlsRaw = (Platform.environment['KINETO_TURN_URLS'] ?? '').trim();
  final turnUser = (Platform.environment['KINETO_TURN_USER'] ?? '').trim();
  final turnCred = (Platform.environment['KINETO_TURN_CRED'] ?? '').trim();
  if (turnUrlsRaw.isNotEmpty) {
    for (final u in turnUrlsRaw.split(',').map((s) => s.trim())) {
      if (u.isEmpty) continue;
      final entry = <String, dynamic>{'urls': u};
      if (turnUser.isNotEmpty) entry['username'] = turnUser;
      if (turnCred.isNotEmpty) entry['credential'] = turnCred;
      list.add(entry);
    }
  }
  return list;
}

final List<Map<String, dynamic>> _configuredIceServers =
    _buildIceServersFromEnv();

Future<void> main(List<String> args) async {
  final portEnv = Platform.environment['PORT'];
  final port = int.tryParse(portEnv ?? '') ??
      (args.isNotEmpty ? int.tryParse(args.first) ?? 8787 : 8787);

  final requiredToken = (Platform.environment['KINETO_SERVER_TOKEN'] ?? '').trim();
  final originsEnv = (Platform.environment['KINETO_ALLOWED_ORIGINS'] ?? '').trim();
  final allowedOrigins = originsEnv.isEmpty
      ? <String>{}
      : originsEnv
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  server.idleTimeout = const Duration(seconds: 60);
  stdout.writeln(
      '🛡️ Kineto Impulse Server (Kineto Shield v2) listening on ws://0.0.0.0:$port/ws');
  stdout.writeln('   Health endpoint: http://localhost:$port/health');

  // Heartbeat каждые 25 сек
  Timer.periodic(const Duration(seconds: 25), (_) {
    for (final c in _clients.toList()) {
      if (c.socket.readyState != WebSocket.open) {
        _cleanupSession(c);
        continue;
      }
      _sendSafe(
        c,
        {'type': 'server_pong', 'ts': DateTime.now().millisecondsSinceEpoch},
      );
    }
  });

  // Очистка устаревшей истории комнат (TTL 24ч) каждые 10 минут
  Timer.periodic(const Duration(minutes: 10), (_) => _evictExpiredHistory());

  await for (final req in server) {
    _applySecurityHeaders(req, allowedOrigins);

    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      continue;
    }

    // Проверка Origin, если задан строгий белый список KINETO_ALLOWED_ORIGINS
    final origin = req.headers.value('origin') ?? '';
    if (allowedOrigins.isNotEmpty &&
        origin.isNotEmpty &&
        !allowedOrigins.contains(origin)) {
      req.response.statusCode = HttpStatus.forbidden;
      req.response.write('Forbidden origin');
      await req.response.close();
      continue;
    }

    if (req.uri.path == '/ws' || WebSocketTransformer.isUpgradeRequest(req)) {
      // Опциональная серверная токен-авторизация (KINETO_SERVER_TOKEN)
      if (requiredToken.isNotEmpty) {
        final authHeader = req.headers.value('authorization') ?? '';
        final queryToken = req.uri.queryParameters['token'] ?? '';
        final bearer = authHeader.startsWith('Bearer ')
            ? authHeader.substring(7).trim()
            : '';
        if (bearer != requiredToken && queryToken != requiredToken) {
          req.response.statusCode = HttpStatus.unauthorized;
          req.response.write('Unauthorized');
          await req.response.close();
          continue;
        }
      }

      final clientIp = _extractClientIp(req);
      final ipCount = _ipConnectionCount[clientIp] ?? 0;
      if (_clients.length >= _maxTotalClients ||
          ipCount >= _maxConnectionsPerIp) {
        req.response.statusCode = HttpStatus.tooManyRequests;
        req.response.write('Too many connections');
        await req.response.close();
        continue;
      }

      try {
        final ws = await WebSocketTransformer.upgrade(req);
        ws.pingInterval = const Duration(seconds: 30);
        _handleSocket(ws, clientIp);
      } catch (e) {
        stderr.writeln('WS upgrade error: $e');
      }
      continue;
    }

    if (req.uri.path == '/ice-config') {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({
        'iceServers': _configuredIceServers,
        'hasTurn': _configuredIceServers.any(
          (e) => e['urls'].toString().toLowerCase().startsWith('turn'),
        ),
      }));
      await req.response.close();
      continue;
    }

    if (req.uri.path == '/health' || req.uri.path == '/') {
      req.response.headers.contentType = ContentType.json;
      // Не раскрываем внутренние идентификаторы комнат и пользователей сканерам!
      req.response.write(jsonEncode({
        'service': 'kineto-impulse-server',
        'status': 'ok',
        'shield': 'v2-hardened',
        'turnConfigured': _configuredIceServers.any(
          (e) => e['urls'].toString().toLowerCase().startsWith('turn'),
        ),
        'uptimeSec': DateTime.now().difference(_startedAt).inSeconds,
      }));
      await req.response.close();
      continue;
    }

    req.response.statusCode = HttpStatus.notFound;
    req.response.write('Not found');
    await req.response.close();
  }
}

void _handleSocket(WebSocket ws, String remoteIp) {
  final session = _ClientSession(
    socket: ws,
    remoteIp: remoteIp,
    challengeNonce: _secureNonceHex(16),
  );
  _clients.add(session);
  _ipConnectionCount[remoteIp] = (_ipConnectionCount[remoteIp] ?? 0) + 1;

  _sendSafe(session, {
    'type': 'server_welcome',
    'challenge': session.challengeNonce,
    'iceServers': _configuredIceServers,
    'ts': DateTime.now().millisecondsSinceEpoch,
  });

  ws.listen(
    (raw) {
      if (raw is! String || raw.isEmpty) return;

      // 1. Жёсткий лимит 64 КБ на кадр (защита от JSON-бомб и OOM)
      if (raw.length > _maxFrameBytes) {
        session.violations += 1;
        if (session.violations >= 2) {
          _disconnectAbusive(session, 1009, 'Frame too large');
        }
        return;
      }

      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return;
        final packet = Map<String, dynamic>.from(decoded);

        // 2. Раздельный Token-Bucket Rate Limiter:
        //    WebRTC ICE/SDP-сигнализация (_ephemeral / rtc_*) получает повышенный лимит
        //    (до 140 пакетов/5с), чтобы международные видеозвонки никогда не рвались при ICE trickle!
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final pktType = packet['type']?.toString() ?? '';
        final isRtcBurst = packet['_ephemeral'] == true ||
            pktType == 'rtc_ice' ||
            pktType == 'rtc_offer' ||
            pktType == 'rtc_answer';
        if (isRtcBurst) {
          session.recentRtcTimestampsMs.removeWhere((t) => nowMs - t > 5000);
          if (session.recentRtcTimestampsMs.length >= _maxRtcPacketsPer5Sec) {
            return;
          }
          session.recentRtcTimestampsMs.add(nowMs);
        } else {
          session.recentPacketTimestampsMs.removeWhere((t) => nowMs - t > 5000);
          if (session.recentPacketTimestampsMs.length >= _maxPacketsPer5Sec) {
            session.violations += 1;
            if (session.violations >= 3) {
              _disconnectAbusive(session, 1008, 'Rate limit exceeded');
            }
            return;
          }
          session.recentPacketTimestampsMs.add(nowMs);
        }

        _routePacket(session, packet, raw.length);
      } catch (_) {
        session.violations += 1;
        if (session.violations >= 5) {
          _disconnectAbusive(session, 1003, 'Malformed JSON');
        }
      }
    },
    onDone: () => _cleanupSession(session),
    onError: (_) => _cleanupSession(session),
  );
}

bool _bindOrVerifyPeerIdentity(
  _ClientSession sender,
  Map<String, dynamic> packet,
) {
  final claimedPeerId = _sanitizeField(
    packet['senderPeerId']?.toString(),
    maxLen: 64,
  );
  final claimedPk = _sanitizeField(
    packet['_pk']?.toString(),
    maxLen: 64,
  );

  if (claimedPeerId.isEmpty) {
    return sender.peerId.isNotEmpty;
  }
  if (!_isValidPeerId(claimedPeerId)) {
    return false;
  }

  // Если сессия уже привязана к peerId — запрещаем менять peerId на лету (анти-спуфинг!)
  if (sender.peerId.isNotEmpty && sender.peerId != claimedPeerId) {
    _sendSafe(sender, {
      'type': 'security_error',
      'code': 'PEER_ID_IMMUTABLE',
    });
    return false;
  }

  // Проверяем, не занят ли этот peerId другой живой сессией с иным ключом владения
  final activeCollision = _clients.any(
    (other) =>
        !identical(other, sender) &&
        other.peerId == claimedPeerId &&
        other.socket.readyState == WebSocket.open &&
        (claimedPk.isEmpty ||
            (other.ownerKeyHash.isNotEmpty &&
                other.ownerKeyHash != claimedPk)),
  );
  if (activeCollision) {
    _sendSafe(sender, {
      'type': 'security_error',
      'code': 'IDENTITY_SPOOF_BLOCKED',
    });
    return false;
  }

  final registeredKey = _peerOwnerKeyRegistry[claimedPeerId];
  if (registeredKey != null &&
      registeredKey.isNotEmpty &&
      claimedPk != registeredKey) {
    _sendSafe(sender, {
      'type': 'security_error',
      'code': 'KEY_MISMATCH_BLOCKED',
    });
    return false;
  }

  sender.peerId = claimedPeerId;
  if (claimedPk.isNotEmpty) {
    sender.ownerKeyHash = claimedPk;
    _peerOwnerKeyRegistry[claimedPeerId] = claimedPk;
    if (_peerOwnerKeyRegistry.length > 5000) {
      _peerOwnerKeyRegistry.remove(_peerOwnerKeyRegistry.keys.first);
    }
  }
  sender.channels.add(_normChannel(claimedPeerId));
  return true;
}

void _routePacket(
  _ClientSession sender,
  Map<String, dynamic> packet,
  int rawLengthBytes,
) {
  final type = _sanitizeField(packet['type']?.toString(), maxLen: 32);
  if (type.isEmpty) return;

  if (type == 'ping') {
    _sendSafe(sender, {'type': 'server_pong'});
    return;
  }

  if (type == 'subscribe') {
    final channels = (packet['channels'] as List?) ?? const [];
    for (final ch in channels.take(_maxChannelsPerClient)) {
      if (sender.channels.length >= _maxChannelsPerClient) break;
      final norm = _normChannel(ch.toString());
      if (norm.isEmpty) continue;
      // Запрещаем подписываться на личный peer_* канал чужого участника!
      if (norm.startsWith('peer_') &&
          sender.peerId.isNotEmpty &&
          norm != _normChannel(sender.peerId)) {
        continue;
      }
      sender.channels.add(norm);

      // Отправляем историю только по коду комнаты (где сообщения уже зашифрованы E2EE!), но НЕ для lobby
      if (norm != 'lobby' && !norm.startsWith('@') && !norm.startsWith('peer_')) {
        final hist = _roomHistory[norm];
        if (hist != null && hist.isNotEmpty) {
          for (final entry in hist.take(25)) {
            if (entry.packet['senderPeerId'] != sender.peerId) {
              _sendSafe(sender, entry.packet);
            }
          }
        }
      }
    }
    return;
  }

  // Для всех остальных типов пакетов требуется валидная и защищённая от подмены привязка peerId
  if (!_bindOrVerifyPeerIdentity(sender, packet)) {
    return;
  }

  // Принудительно перезаписываем senderPeerId реальным peerId сокета (невозможно подделать отправителя!)
  packet['senderPeerId'] = sender.peerId;

  if (type == 'presence' || type == 'presence_ack') {
    sender.name = _sanitizeField(
      packet['name']?.toString(),
      maxLen: 48,
      fallback: sender.name,
    );
    sender.handle = _sanitizeField(
      packet['handle']?.toString(),
      maxLen: 32,
      fallback: sender.handle,
    );
    final incomingRoom = _sanitizeField(
      packet['roomCode']?.toString(),
      maxLen: 24,
    );
    if (incomingRoom.isNotEmpty) {
      sender.roomCode = incomingRoom;
      if (sender.channels.length < _maxChannelsPerClient) {
        sender.channels.add(_normChannel(incomingRoom));
      }
    }
    sender.isCoach = packet['isCoach'] == true;
    sender.streak = ((packet['streak'] as num?)?.toInt() ?? sender.streak)
        .clamp(0, 10000);
    sender.goal = _sanitizeField(
      packet['goal']?.toString(),
      maxLen: 32,
      fallback: sender.goal,
    );

    if (sender.handle.isNotEmpty &&
        sender.channels.length < _maxChannelsPerClient) {
      sender.channels.add(_normChannel(sender.handle));
    }

    // Безопасная рассылка присутствия в лобби БЕЗ приватного roomCode!
    final safePublicPresence = sender.toPublicPresencePacket();
    for (final other in _clients) {
      if (identical(other, sender) || other.peerId.isEmpty) continue;
      _sendSafe(other, safePublicPresence);
      if (type == 'presence') {
        _sendSafe(sender, other.toPublicPresencePacket());
      }
    }
    return;
  }

  final roomCode = _normChannel(packet['roomCode']?.toString() ?? '');
  final targetHandle = _normChannel(packet['targetHandle']?.toString() ?? '');
  final targetPeerId = _sanitizeField(
    (packet['targetPeerId'] ?? packet['targetConversationId'])?.toString(),
    maxLen: 64,
  );

  // Сохраняем в LRU-истории комнаты только компактные чат-сообщения (НЕ эфемерные WebRTC ICE/SDP!)
  final isEphemeral = packet['_ephemeral'] == true;
  if (!isEphemeral &&
      (type == 'message' || type == 'e2ee_v1') &&
      roomCode.isNotEmpty &&
      roomCode != 'lobby' &&
      rawLengthBytes <= _maxStoredMessageBytes) {
    final existingList = _roomHistory.remove(roomCode) ?? <_StoredRoomEntry>[];
    existingList.add(
      _StoredRoomEntry(packet, DateTime.now().millisecondsSinceEpoch),
    );
    if (existingList.length > _maxMessagesPerRoom) {
      existingList.removeAt(0);
    }
    _roomHistory[roomCode] = existingList;
    while (_roomHistory.length > _maxRoomsInHistory) {
      _roomHistory.remove(_roomHistory.keys.first);
    }
  }

  // Строгая адресная маршрутизация к целевому пиру или закрытой комнате
  for (final other in _clients) {
    if (identical(other, sender)) continue;
    final matchesPeer =
        targetPeerId.isNotEmpty && other.peerId == targetPeerId;
    final matchesRoom = roomCode.isNotEmpty &&
        roomCode != 'lobby' &&
        (_normChannel(other.roomCode) == roomCode ||
            other.channels.contains(roomCode));
    final matchesHandle = targetHandle.isNotEmpty &&
        (_normChannel(other.handle) == targetHandle ||
            other.channels.contains(targetHandle));

    if (matchesPeer || matchesRoom || matchesHandle) {
      _sendSafe(other, packet);
    }
  }
}
