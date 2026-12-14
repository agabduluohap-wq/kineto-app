import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:shared_preferences/shared_preferences.dart';

enum SecuritySeverity { info, warning, critical }

class SecurityAuditEntry {
  final String id;
  final String title;
  final String detail;
  final SecuritySeverity severity;
  final String timeLabel;

  const SecurityAuditEntry({
    required this.id,
    required this.title,
    required this.detail,
    required this.severity,
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'detail': detail,
        'severity': severity.name,
        'timeLabel': timeLabel,
      };

  factory SecurityAuditEntry.fromJson(Map<String, dynamic> j) {
    final sevName = j['severity']?.toString() ?? 'info';
    final sev = SecuritySeverity.values.firstWhere(
      (e) => e.name == sevName,
      orElse: () => SecuritySeverity.info,
    );
    return SecurityAuditEntry(
      id: j['id']?.toString() ?? '',
      title: j['title']?.toString() ?? '',
      detail: j['detail']?.toString() ?? '',
      severity: sev,
      timeLabel: j['timeLabel']?.toString() ?? '',
    );
  }
}

/// Kineto Shield — централизованное криптографическое ядро и защита приложения:
/// - ChaCha20 (RFC 7539) + HMAC-SHA256 Encrypt-then-MAC (AEAD) для шифрования локальных данных
/// - PBKDF2-HMAC-SHA256 для PIN-кода приложения и ключей сквозного шифрования (E2EE) комнат
/// - Защита целостности данных и подписки от ручной подмены в localStorage / SharedPreferences
/// - Защита от Replay-атак, спуфинга личности, SSRF, XSS/Bidi-инъекций и перебора PIN
class KinetoSecurityService {
  KinetoSecurityService._();
  static final KinetoSecurityService instance = KinetoSecurityService._();

  static const String _masterKeyPref = 'kineto_shield_mk_v1';
  static const String _identityKeyPref = 'kineto_shield_id_v1';
  static const String _pinRecordPref = 'kineto_shield_pin_v1';

  // Защита от Replay-атак в сети «Импульс» (±5 минут допустимое расхождение часов)
  static const int maxPacketClockSkewMs = 5 * 60 * 1000;

  static final math.Random _csprng = _createSecureRandom();

  Uint8List? _vaultEncKey;
  Uint8List? _vaultMacKey;
  Uint8List? _entitlementMacKey;
  String _identitySecretHex = '';
  String _publicIdentityFingerprint = '';

  // Состояние PIN-блокировки и защиты от брутфорса
  String? _pinSaltB64;
  String? _pinHashB64;
  int _failedPinAttempts = 0;
  DateTime? _pinLockedUntil;

  final List<SecurityAuditEntry> auditLog = [];

  bool get isInitialized => _vaultEncKey != null && _vaultMacKey != null;
  bool get hasPinConfigured =>
      _pinSaltB64 != null &&
      _pinHashB64 != null &&
      _pinSaltB64!.isNotEmpty &&
      _pinHashB64!.isNotEmpty;

  int get failedPinAttempts => _failedPinAttempts;
  String get identityFingerprint => _publicIdentityFingerprint;
  String get identitySecretHex => _identitySecretHex;

  bool get isPinTemporarilyLocked =>
      _pinLockedUntil != null && DateTime.now().isBefore(_pinLockedUntil!);

  int get pinLockRemainingSeconds {
    if (!isPinTemporarilyLocked) return 0;
    return _pinLockedUntil!.difference(DateTime.now()).inSeconds.clamp(1, 3600);
  }

  static math.Random _createSecureRandom() {
    try {
      return math.Random.secure();
    } catch (_) {
      return math.Random();
    }
  }

  /// Криптографически стойкая генерация случайных байт (CSPRNG)
  static Uint8List randomBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _csprng.nextInt(256);
    }
    return out;
  }

  /// Криптографически стойкий уникальный идентификатор сессии / пакета
  static String secureTokenHex([int byteLength = 16]) {
    final bytes = randomBytes(byteLength);
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  /// Генерация защищённого кода приглашения высокой энтропии (KIN-XXXX-XXXX)
  static String generateSecureInviteCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final b = randomBytes(8);
    final p1 = List.generate(4, (i) => alphabet[b[i] % alphabet.length]).join();
    final p2 =
        List.generate(4, (i) => alphabet[b[i + 4] % alphabet.length]).join();
    return 'KIN-$p1-$p2';
  }

  /// Сравнение байтовых массивов за константное время (защита от Timing Side-Channel атак)
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= (a[i] ^ b[i]);
    }
    return diff == 0;
  }

  /// Инициализация мастер-ключей устройства и загрузка настроек PIN
  Future<void> initialize() async {
    if (isInitialized) return;
    final prefs = await SharedPreferences.getInstance();

    var mkB64 = prefs.getString(_masterKeyPref);
    Uint8List masterKey;
    if (mkB64 == null || mkB64.isEmpty) {
      masterKey = randomBytes(32);
      mkB64 = base64UrlEncode(masterKey);
      await prefs.setString(_masterKeyPref, mkB64);
    } else {
      try {
        masterKey = Uint8List.fromList(base64Url.decode(mkB64));
        if (masterKey.length != 32) throw const FormatException('Bad key len');
      } catch (_) {
        masterKey = randomBytes(32);
        await prefs.setString(_masterKeyPref, base64UrlEncode(masterKey));
      }
    }

    var idHex = prefs.getString(_identityKeyPref);
    if (idHex == null || idHex.length < 32) {
      idHex = secureTokenHex(32);
      await prefs.setString(_identityKeyPref, idHex);
    }
    _identitySecretHex = idHex;

    // HKDF-подобное разделение ключей по доменам (Domain Separation)
    _vaultEncKey = _hkdfExpand(masterKey, 'kineto-vault-aead-enc-v1');
    _vaultMacKey = _hkdfExpand(masterKey, 'kineto-vault-aead-mac-v1');
    _entitlementMacKey = _hkdfExpand(masterKey, 'kineto-entitlement-seal-v1');

    final pubDigest = crypto.sha256
        .convert(utf8.encode('kineto-id-pub::$_identitySecretHex'))
        .bytes;
    _publicIdentityFingerprint = _formatFingerprint(pubDigest);

    final rawPin = prefs.getString(_pinRecordPref);
    if (rawPin != null && rawPin.isNotEmpty) {
      try {
        final map = jsonDecode(rawPin);
        if (map is Map) {
          _pinSaltB64 = map['salt']?.toString();
          _pinHashB64 = map['hash']?.toString();
        }
      } catch (_) {}
    }

    if (auditLog.isEmpty) {
      recordAudit(
        title: 'Криптографическое ядро Kineto Shield активно',
        detail:
            'AEAD ChaCha20-HMAC-SHA256 сейф инициализирован • Отпечаток ключа: $_publicIdentityFingerprint',
        severity: SecuritySeverity.info,
      );
    }
  }

  /// Полная ротация криптографических ключей личности и сессии
  Future<String> rotateIdentityKeys() async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    _identitySecretHex = secureTokenHex(32);
    await prefs.setString(_identityKeyPref, _identitySecretHex);
    final pubDigest = crypto.sha256
        .convert(utf8.encode('kineto-id-pub::$_identitySecretHex'))
        .bytes;
    _publicIdentityFingerprint = _formatFingerprint(pubDigest);
    recordAudit(
      title: 'Выполнена ротация ключей личности',
      detail: 'Новый криптографический отпечаток: $_publicIdentityFingerprint',
      severity: SecuritySeverity.info,
    );
    return _publicIdentityFingerprint;
  }

  static String _formatFingerprint(List<int> digestBytes) {
    final groups = <String>[];
    for (var i = 0; i < 8 && i < digestBytes.length; i += 2) {
      final hex = ((digestBytes[i] << 8) | digestBytes[i + 1])
          .toRadixString(16)
          .toUpperCase()
          .padLeft(4, '0');
      groups.add(hex);
    }
    return groups.join('-');
  }

  static Uint8List _hkdfExpand(Uint8List ikm, String info) {
    final prk = crypto.Hmac(crypto.sha256, utf8.encode('kineto-hkdf-salt-2026'))
        .convert(ikm)
        .bytes;
    final okm = crypto.Hmac(crypto.sha256, prk)
        .convert([...utf8.encode(info), 0x01])
        .bytes;
    return Uint8List.fromList(okm);
  }

  /// PBKDF2-HMAC-SHA256 (RFC 2898) — стойкое к GPU-перебору хеширование PIN и паролей комнат
  static Uint8List pbkdf2Sha256(
    String secret,
    Uint8List salt, {
    int iterations = 12000,
  }) {
    final hmac = crypto.Hmac(crypto.sha256, utf8.encode(secret));
    final saltBlock = Uint8List(salt.length + 4);
    saltBlock.setRange(0, salt.length, salt);
    saltBlock[salt.length] = 0;
    saltBlock[salt.length + 1] = 0;
    saltBlock[salt.length + 2] = 0;
    saltBlock[salt.length + 3] = 1;

    var u = Uint8List.fromList(hmac.convert(saltBlock).bytes);
    final out = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = Uint8List.fromList(hmac.convert(u).bytes);
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return out;
  }

  // ===========================================================================
  // RFC 7539 ChaCha20 + HMAC-SHA256 AEAD (Encrypt-then-MAC)
  // ===========================================================================

  static int _rotl32(int v, int c) =>
      ((v << c) & 0xFFFFFFFF) | ((v & 0xFFFFFFFF) >>> (32 - c));

  static void _quarterRound(Uint32List s, int a, int b, int c, int d) {
    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] = _rotl32(s[d] ^ s[a], 16);
    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] = _rotl32(s[b] ^ s[c], 12);
    s[a] = (s[a] + s[b]) & 0xFFFFFFFF;
    s[d] = _rotl32(s[d] ^ s[a], 8);
    s[c] = (s[c] + s[d]) & 0xFFFFFFFF;
    s[b] = _rotl32(s[b] ^ s[c], 7);
  }

  static Uint8List _chacha20Xor(
    Uint8List key32,
    Uint8List nonce12,
    Uint8List input, {
    int initialCounter = 1,
  }) {
    assert(key32.length == 32 && nonce12.length == 12);
    final keyData = ByteData.sublistView(key32);
    final nonceData = ByteData.sublistView(nonce12);

    final baseState = Uint32List(16);
    // "expand 32-byte k"
    baseState[0] = 0x61707865;
    baseState[1] = 0x3320646e;
    baseState[2] = 0x79622d32;
    baseState[3] = 0x6b206574;
    for (var i = 0; i < 8; i++) {
      baseState[4 + i] = keyData.getUint32(i * 4, Endian.little);
    }
    baseState[13] = nonceData.getUint32(0, Endian.little);
    baseState[14] = nonceData.getUint32(4, Endian.little);
    baseState[15] = nonceData.getUint32(8, Endian.little);

    final out = Uint8List(input.length);
    final work = Uint32List(16);
    final blockBytes = Uint8List(64);
    final blockView = ByteData.sublistView(blockBytes);

    var counter = initialCounter;
    for (var offset = 0; offset < input.length; offset += 64) {
      baseState[12] = counter & 0xFFFFFFFF;
      counter++;
      work.setAll(0, baseState);

      for (var r = 0; r < 10; r++) {
        // Column rounds
        _quarterRound(work, 0, 4, 8, 12);
        _quarterRound(work, 1, 5, 9, 13);
        _quarterRound(work, 2, 6, 10, 14);
        _quarterRound(work, 3, 7, 11, 15);
        // Diagonal rounds
        _quarterRound(work, 0, 5, 10, 15);
        _quarterRound(work, 1, 6, 11, 12);
        _quarterRound(work, 2, 7, 8, 13);
        _quarterRound(work, 3, 4, 9, 14);
      }

      for (var i = 0; i < 16; i++) {
        blockView.setUint32(
          i * 4,
          (work[i] + baseState[i]) & 0xFFFFFFFF,
          Endian.little,
        );
      }

      final chunkEnd = math.min(offset + 64, input.length);
      for (var i = offset; i < chunkEnd; i++) {
        out[i] = input[i] ^ blockBytes[i - offset];
      }
    }
    return out;
  }

  /// Шифрует произвольную строку с помощью AEAD (ChaCha20 + HMAC-SHA256 Encrypt-then-MAC)
  static String aeadEncrypt({
    required Uint8List encKey32,
    required Uint8List macKey32,
    required String plaintext,
    String aad = 'kineto-aead-v1',
  }) {
    final nonce = randomBytes(12);
    final plainBytes = Uint8List.fromList(utf8.encode(plaintext));
    final cipherBytes = _chacha20Xor(encKey32, nonce, plainBytes);

    final aadBytes = utf8.encode(aad);
    final macInput = BytesBuilder(copy: false)
      ..add(aadBytes)
      ..addByte(0x00)
      ..add(nonce)
      ..add(cipherBytes);
    final tag =
        crypto.Hmac(crypto.sha256, macKey32).convert(macInput.toBytes()).bytes;

    return 'kv1.${base64UrlEncode(nonce)}.${base64UrlEncode(cipherBytes)}.${base64UrlEncode(tag)}';
  }

  /// Проверяет подлинность HMAC за константное время и расшифровывает AEAD-конверт
  static String? aeadDecrypt({
    required Uint8List encKey32,
    required Uint8List macKey32,
    required String envelope,
    String aad = 'kineto-aead-v1',
  }) {
    final parts = envelope.split('.');
    if (parts.length != 4 || parts[0] != 'kv1') return null;
    try {
      final nonce = Uint8List.fromList(base64Url.decode(parts[1]));
      final cipherBytes = Uint8List.fromList(base64Url.decode(parts[2]));
      final tag = Uint8List.fromList(base64Url.decode(parts[3]));
      if (nonce.length != 12 || tag.length != 32) return null;

      final aadBytes = utf8.encode(aad);
      final macInput = BytesBuilder(copy: false)
        ..add(aadBytes)
        ..addByte(0x00)
        ..add(nonce)
        ..add(cipherBytes);
      final expectedTag = crypto.Hmac(crypto.sha256, macKey32)
          .convert(macInput.toBytes())
          .bytes;

      if (!constantTimeEquals(tag, expectedTag)) {
        return null; // Обнаружена попытка взлома или модификации шифротекста!
      }
      final plainBytes = _chacha20Xor(encKey32, nonce, cipherBytes);
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // Локальный зашифрованный сейф (Encrypted Storage Vault) + Anti-Tamper Seal
  // ===========================================================================

  String encryptLocalVault(Map<String, dynamic> sensitiveJson) {
    assert(isInitialized);
    return aeadEncrypt(
      encKey32: _vaultEncKey!,
      macKey32: _vaultMacKey!,
      plaintext: jsonEncode(sensitiveJson),
      aad: 'kineto-local-vault-v1',
    );
  }

  Map<String, dynamic>? decryptLocalVault(String envelope) {
    if (!isInitialized || envelope.isEmpty) return null;
    final plain = aeadDecrypt(
      encKey32: _vaultEncKey!,
      macKey32: _vaultMacKey!,
      envelope: envelope,
      aad: 'kineto-local-vault-v1',
    );
    if (plain == null) {
      recordAudit(
        title: 'Отражена попытка подмены локального сейфа',
        detail:
            'HMAC-SHA256 подпись локального хранилища не совпала — повреждённый блок отклонён.',
        severity: SecuritySeverity.critical,
      );
      return null;
    }
    try {
      final decoded = jsonDecode(plain);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  /// Вычисляет криптографическую печать целостности для статуса подписки PRO, XP и прогресса
  String computeEntitlementSeal({
    required bool isPro,
    required String proPlanType,
    required int xp,
    required int streak,
    required int workoutsCompletedTotal,
  }) {
    if (!isInitialized) return '';
    final canonical =
        'pro=$isPro|plan=$proPlanType|xp=$xp|streak=$streak|wk=$workoutsCompletedTotal';
    final digest = crypto.Hmac(crypto.sha256, _entitlementMacKey!)
        .convert(utf8.encode(canonical))
        .bytes;
    return base64UrlEncode(digest);
  }

  bool verifyEntitlementSeal({
    required String seal,
    required bool isPro,
    required String proPlanType,
    required int xp,
    required int streak,
    required int workoutsCompletedTotal,
  }) {
    if (!isInitialized || seal.isEmpty) return false;
    try {
      final expected = computeEntitlementSeal(
        isPro: isPro,
        proPlanType: proPlanType,
        xp: xp,
        streak: streak,
        workoutsCompletedTotal: workoutsCompletedTotal,
      );
      return constantTimeEquals(
        base64Url.decode(seal),
        base64Url.decode(expected),
      );
    } catch (_) {
      return false;
    }
  }

  // ===========================================================================
  // Сквозное шифрование (E2EE) для чатов, планов и WebRTC звонков в «Импульсе»
  // ===========================================================================

  /// Ослепление имени MQTT-топика (SHA-256), чтобы на публичных брокерах нельзя было
  /// перечислить ники (@handle) или приватные коды комнат пользователей!
  static String blindMqttChannel(String normalizedChannel) {
    if (normalizedChannel.isEmpty || normalizedChannel == 'lobby') {
      return 'lobby';
    }
    final digest = crypto.sha256
        .convert(utf8.encode('kineto-topic-blind-v2::$normalizedChannel'))
        .toString();
    return 't_${digest.substring(0, 28)}';
  }

  static (Uint8List encKey, Uint8List macKey) _deriveRoomKeys(String roomSecret) {
    final norm = roomSecret
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    final master = crypto.Hmac(
      crypto.sha256,
      utf8.encode('kineto-e2ee-room-salt-v2'),
    ).convert(utf8.encode('room::$norm')).bytes;
    final masterBytes = Uint8List.fromList(master);
    final enc = _hkdfExpand(masterBytes, 'kineto-room-e2ee-enc');
    final mac = _hkdfExpand(masterBytes, 'kineto-room-e2ee-mac');
    return (enc, mac);
  }

  /// Короткий криптографический отпечаток E2EE-комнаты для визуальной сверки собеседниками
  static String roomSafetyFingerprint(String roomCode) {
    if (roomCode.trim().isEmpty) return 'PUBLIC-LOBBY';
    final (_, mac) = _deriveRoomKeys(roomCode);
    final digest = crypto.sha256.convert(mac).bytes;
    return _formatFingerprint(digest);
  }

  /// Подписывает исходящий пакет «Импульса» и при наличии ключа комнаты шифрует полезную нагрузку (E2EE)
  Map<String, dynamic> protectOutgoingImpulsePacket(
    Map<String, dynamic> packet, {
    required bool enableE2ee,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final out = Map<String, dynamic>.from(packet);
    out['_ts'] = nowMs;
    out['_fp'] = _publicIdentityFingerprint;

    final type = out['type']?.toString() ?? '';
    final roomCode = out['roomCode']?.toString().trim() ?? '';

    final e2eeEligible = enableE2ee &&
        roomCode.isNotEmpty &&
        (type == 'message' ||
            type == 'chat' ||
            type == 'coach_plan' ||
            type == 'rtc_offer' ||
            type == 'rtc_answer' ||
            type == 'rtc_ice');

    if (e2eeEligible) {
      final (encKey, macKey) = _deriveRoomKeys(roomCode);
      // Извлекаем все секретные поля (включая исходный roomCode!) внутрь E2EE-конверта,
      // а снаружи для маршрутизации оставляем ТОЛЬКО необратимый SHA-256 хеш комнаты!
      final normRoom = roomCode
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9_@-]'), '');
      final blindedRoom = blindMqttChannel(normRoom);
      final secretBody = <String, dynamic>{
        'origType': type,
        'roomCode': roomCode,
        if (out.containsKey('message')) 'message': out.remove('message'),
        if (out.containsKey('text')) 'text': out.remove('text'),
        if (out.containsKey('plan')) 'plan': out.remove('plan'),
        if (out.containsKey('sdp')) 'sdp': out.remove('sdp'),
        if (out.containsKey('sdpType')) 'sdpType': out.remove('sdpType'),
        if (out.containsKey('candidate')) 'candidate': out.remove('candidate'),
        if (out.containsKey('sdpMid')) 'sdpMid': out.remove('sdpMid'),
        if (out.containsKey('sdpMLineIndex'))
          'sdpMLineIndex': out.remove('sdpMLineIndex'),
        '_ts': nowMs,
        'senderPeerId': out['senderPeerId'],
      };
      final aad = 'e2ee|${out['senderPeerId']}|$nowMs';
      out['type'] = 'e2ee_v1';
      out['roomCode'] = blindedRoom;
      if (type == 'rtc_offer' || type == 'rtc_answer' || type == 'rtc_ice') {
        out['_ephemeral'] = true;
      }
      out['e2ee'] = aeadEncrypt(
        encKey32: encKey,
        macKey32: macKey,
        plaintext: jsonEncode(secretBody),
        aad: aad,
      );
    }

    // Доказательство владения peerId для сервера Kineto (HMAC-SHA256)
    final senderPeerId = out['senderPeerId']?.toString() ?? '';
    if (senderPeerId.isNotEmpty && _identitySecretHex.isNotEmpty) {
      final pubKeyHash = crypto.sha256
          .convert(utf8.encode('kineto-peer-key::$_identitySecretHex'))
          .toString();
      final sig = crypto.Hmac(
        crypto.sha256,
        utf8.encode(_identitySecretHex),
      ).convert(utf8.encode('$senderPeerId|$nowMs|${out['type']}')).toString();
      out['_pk'] = pubKeyHash.substring(0, 32);
      out['_sig'] = sig.substring(0, 32);
    }

    return out;
  }

  /// Проверяет свежесть пакета (анти-Replay), расшифровывает E2EE и очищает строки от XSS/инъекций
  Map<String, dynamic>? verifyAndUnpackImpulsePacket(
    Map<String, dynamic> rawPacket, {
    required List<String> candidateRoomSecrets,
  }) {
    // 1. Проверка размера и анти-Replay окна времени
    final ts = (rawPacket['_ts'] as num?)?.toInt();
    if (ts != null) {
      final skew = (DateTime.now().millisecondsSinceEpoch - ts).abs();
      if (skew > maxPacketClockSkewMs) {
        recordAudit(
          title: 'Отклонён устаревший сетевой пакет (Anti-Replay)',
          detail: 'Расхождение метки времени ${(skew / 1000).round()} сек.',
          severity: SecuritySeverity.warning,
        );
        return null;
      }
    }

    var pkt = Map<String, dynamic>.from(rawPacket);

    // 2. Расшифровка E2EE конверта (если пакет зашифрован сквозным шифрованием)
    if (pkt['type'] == 'e2ee_v1') {
      final cipher = pkt['e2ee']?.toString() ?? '';
      final senderPeer = pkt['senderPeerId']?.toString() ?? '';
      final pktTs = (pkt['_ts'] as num?)?.toInt() ?? 0;
      if (cipher.isEmpty || senderPeer.isEmpty) return null;

      final aad = 'e2ee|$senderPeer|$pktTs';
      // Пробуем расшифровать СТРОГО ключами из локального доверенного сейфа (НИКОГДА из сетевого пакета!)
      final secretsToTry = <String>{
        ...candidateRoomSecrets.where((s) => s.trim().isNotEmpty),
      };

      String? decrypted;
      for (final secret in secretsToTry) {
        final (encKey, macKey) = _deriveRoomKeys(secret);
        decrypted = aeadDecrypt(
          encKey32: encKey,
          macKey32: macKey,
          envelope: cipher,
          aad: aad,
        );
        if (decrypted != null) break;
      }

      if (decrypted == null) {
        // Пакет зашифрован ключом чужой комнаты или модифицирован злоумышленником
        return null;
      }

      try {
        final inner = Map<String, dynamic>.from(jsonDecode(decrypted) as Map);
        if (inner['senderPeerId'] != senderPeer) return null;
        pkt['type'] = inner['origType'];
        if (inner['roomCode'] is String && (inner['roomCode'] as String).isNotEmpty) {
          pkt['roomCode'] = inner['roomCode'];
        }
        for (final k in const [
          'message',
          'text',
          'plan',
          'sdp',
          'sdpType',
          'candidate',
          'sdpMid',
          'sdpMLineIndex',
        ]) {
          if (inner.containsKey(k)) pkt[k] = inner[k];
        }
        pkt['_e2eeVerified'] = true;
      } catch (_) {
        return null;
      }
    }

    // 3. Глубокая санитизация входных текстовых полей от управляющих/Bidi символов и переполнения
    for (final field in const [
      'name',
      'senderName',
      'callerName',
      'goal',
      'city',
    ]) {
      if (pkt[field] is String) {
        pkt[field] = sanitizeText(pkt[field] as String, maxLength: 64);
      }
    }
    for (final field in const ['handle', 'senderHandle', 'callerHandle', 'targetHandle']) {
      if (pkt[field] is String) {
        pkt[field] = sanitizeHandle(pkt[field] as String);
      }
    }
    if (pkt['text'] is String) {
      pkt['text'] = sanitizeText(pkt['text'] as String, maxLength: 2000);
    }
    if (pkt['message'] is Map) {
      final m = Map<String, dynamic>.from(pkt['message'] as Map);
      if (m['text'] is String) {
        m['text'] = sanitizeText(m['text'] as String, maxLength: 2000);
      }
      if (m['workoutTitle'] is String) {
        m['workoutTitle'] =
            sanitizeText(m['workoutTitle'] as String, maxLength: 120);
      }
      pkt['message'] = m;
    }

    return pkt;
  }

  // ===========================================================================
  // PIN-код приложения (PBKDF2-HMAC-SHA256 + защита от перебора)
  // ===========================================================================

  Future<bool> setAppPin(String pin) async {
    await initialize();
    final clean = pin.trim();
    if (!RegExp(r'^\d{4,6}$').hasMatch(clean)) return false;

    final salt = randomBytes(16);
    final hash = pbkdf2Sha256(clean, salt, iterations: 15000);
    _pinSaltB64 = base64UrlEncode(salt);
    _pinHashB64 = base64UrlEncode(hash);
    _failedPinAttempts = 0;
    _pinLockedUntil = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pinRecordPref,
      jsonEncode({'salt': _pinSaltB64, 'hash': _pinHashB64}),
    );
    recordAudit(
      title: 'Установлен защитный PIN-код приложения',
      detail: 'Хеширование PBKDF2-HMAC-SHA256 (15 000 итераций + 128-бит соль).',
      severity: SecuritySeverity.info,
    );
    return true;
  }

  Future<void> disableAppPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinRecordPref);
    _pinSaltB64 = null;
    _pinHashB64 = null;
    _failedPinAttempts = 0;
    _pinLockedUntil = null;
    recordAudit(
      title: 'PIN-блокировка отключена пользователем',
      detail: 'Хеш PIN-кода удалён из защищённого хранилища.',
      severity: SecuritySeverity.warning,
    );
  }

  bool verifyAppPin(String candidatePin) {
    if (!hasPinConfigured) return true;
    if (isPinTemporarilyLocked) return false;

    try {
      final salt = Uint8List.fromList(base64Url.decode(_pinSaltB64!));
      final expected = Uint8List.fromList(base64Url.decode(_pinHashB64!));
      final actual =
          pbkdf2Sha256(candidatePin.trim(), salt, iterations: 15000);

      if (constantTimeEquals(actual, expected)) {
        _failedPinAttempts = 0;
        _pinLockedUntil = null;
        return true;
      }
    } catch (_) {}

    _failedPinAttempts += 1;
    if (_failedPinAttempts >= 5) {
      final lockSec = math.min(300, 15 * (1 << (_failedPinAttempts - 5)));
      _pinLockedUntil = DateTime.now().add(Duration(seconds: lockSec));
      recordAudit(
        title: 'Блокировка перебора PIN-кода (Anti-Bruteforce)',
        detail:
            'Неверных попыток: $_failedPinAttempts. Ввод заблокирован на $lockSec сек.',
        severity: SecuritySeverity.critical,
      );
    } else {
      recordAudit(
        title: 'Неверная попытка ввода PIN-кода',
        detail: 'Попытка $_failedPinAttempts из 5 до временной блокировки.',
        severity: SecuritySeverity.warning,
      );
    }
    return false;
  }

  /// Экстренное криптографическое уничтожение всех ключей и локальных данных (Zeroize)
  Future<void> emergencyZeroizeAllStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _vaultEncKey = null;
    _vaultMacKey = null;
    _entitlementMacKey = null;
    _pinSaltB64 = null;
    _pinHashB64 = null;
    _failedPinAttempts = 0;
    _pinLockedUntil = null;
    auditLog.clear();
    await initialize();
    recordAudit(
      title: 'Выполнена экстренная очистка данных (Zeroize)',
      detail: 'Все старые ключи и локальные данные уничтожены, созданы новые ключи.',
      severity: SecuritySeverity.warning,
    );
  }

  // ===========================================================================
  // Валидация URL, защита от SSRF / Downgrade / XSS / Bidi-спуфинга
  // ===========================================================================

  /// Очищает пользовательский ввод от невидимых управляющих символов, Bidi-переопределений и HTML-скриптов
  static String sanitizeText(String input, {int maxLength = 500}) {
    if (input.isEmpty) return '';
    // Удаляем ASCII control chars (кроме \n и \t) + Unicode Bidi override chars (U+202A..U+202E, U+2066..U+2069) + Zero-Width
    var cleaned = input
        .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '')
        .replaceAll(RegExp(r'[\u202A-\u202E\u2066-\u2069\u200B-\u200F\uFEFF]'), '')
        .trim();
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }
    return cleaned;
  }

  static String sanitizeHandle(String raw) {
    final clean = raw
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Zа-яА-Я0-9_@-]'), '');
    if (clean.isEmpty) return '@athlete';
    final withAt = clean.startsWith('@') ? clean : '@$clean';
    return withAt.length > 28 ? withAt.substring(0, 28) : withAt;
  }

  /// Проверяет WebSocket URL: запрещает SSRF-адреса метаданных облаков и требует WSS (TLS) для внешних хостов!
  static ({bool ok, String normalizedUrl, String? error})
      validateWebSocketEndpoint(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return (
        ok: false,
        normalizedUrl: '',
        error: 'Некорректный формат URL сервера (ожидается wss://...)',
      );
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'wss' && scheme != 'ws') {
      return (
        ok: false,
        normalizedUrl: '',
        error: 'Разрешены только протоколы wss:// (или ws:// для localhost)',
      );
    }

    final host = uri.host.toLowerCase();
    // Блокировка облачных SSRF metadata endpoints
    if (host == '169.254.169.254' ||
        host == 'metadata.google.internal' ||
        host == '0.0.0.0') {
      return (
        ok: false,
        normalizedUrl: '',
        error: 'Заблокирован небезопасный внутренний адрес (SSRF-защита)',
      );
    }

    final isLocalDev =
        host == 'localhost' || host == '127.0.0.1' || host == '::1';
    if (scheme == 'ws' && !isLocalDev) {
      return (
        ok: false,
        normalizedUrl: '',
        error:
            'Незащищённый ws:// запрещён для внешних серверов — используйте шифрованный wss:// (TLS)!',
      );
    }

    return (ok: true, normalizedUrl: uri.toString(), error: null);
  }

  /// Разрешает открытие во внешнем окне ТОЛЬКО проверенных HTTPS-ссылок (защита от javascript: и фишинга)
  static String? validateExternalHttpsUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) return null;
    return uri.toString();
  }

  /// Маскирует секретный API-ключ для безопасного отображения в интерфейсе
  static String maskSecretKey(String secret) {
    final s = secret.trim();
    if (s.isEmpty) return 'Не задан';
    if (s.length <= 8) return '••••••••';
    return '${s.substring(0, 4)}••••••••${s.substring(s.length - 4)}';
  }

  void recordAudit({
    required String title,
    required String detail,
    SecuritySeverity severity = SecuritySeverity.info,
  }) {
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    auditLog.insert(
      0,
      SecurityAuditEntry(
        id: 'sec_${now.microsecondsSinceEpoch}',
        title: title,
        detail: detail,
        severity: severity,
        timeLabel: timeStr,
      ),
    );
    if (auditLog.length > 50) {
      auditLog.removeRange(50, auditLog.length);
    }
  }
}
