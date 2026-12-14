import 'dart:convert';
import 'dart:typed_data';

/// Компактный, полностью стандартный MQTT 3.1.1 кодек (QoS 0) поверх WebSocket.
/// Поддерживает многобайтовую переменную длину (Remaining Length до 256 МБ),
/// поэтому без потерь передаёт большие WebRTC SDP Offer/Answer и ICE-кандидаты.
class MqttIncomingMessage {
  final String topic;
  final String payload;

  const MqttIncomingMessage(this.topic, this.payload);
}

class MqttCodec {
  static List<int> encodeRemainingLength(int length) {
    final out = <int>[];
    var x = length;
    do {
      var encodedByte = x % 128;
      x ~/= 128;
      if (x > 0) {
        encodedByte |= 128;
      }
      out.add(encodedByte);
    } while (x > 0);
    return out;
  }

  static List<int> _utf8Field(String value) {
    final bytes = utf8.encode(value);
    return [(bytes.length >> 8) & 0xFF, bytes.length & 0xFF, ...bytes];
  }

  static Uint8List buildConnect(String clientId, {int keepAliveSec = 45}) {
    final variableHeader = <int>[
      0x00, 0x04, 0x4D, 0x51, 0x54, 0x54, // "MQTT"
      0x04, // Protocol Level 4 (MQTT 3.1.1)
      0x02, // Clean Session
      (keepAliveSec >> 8) & 0xFF,
      keepAliveSec & 0xFF,
    ];
    final payload = _utf8Field(clientId);
    final rem = variableHeader.length + payload.length;
    return Uint8List.fromList([
      0x10, // CONNECT
      ...encodeRemainingLength(rem),
      ...variableHeader,
      ...payload,
    ]);
  }

  static Uint8List buildSubscribe(int packetId, List<String> topics) {
    final body = <int>[
      (packetId >> 8) & 0xFF,
      packetId & 0xFF,
    ];
    for (final t in topics) {
      body.addAll(_utf8Field(t));
      body.add(0x00); // QoS 0
    }
    return Uint8List.fromList([
      0x82, // SUBSCRIBE (QoS 1 header flags required by spec)
      ...encodeRemainingLength(body.length),
      ...body,
    ]);
  }

  static Uint8List buildPublish(String topic, String jsonPayload) {
    final topicBytes = _utf8Field(topic);
    final payloadBytes = utf8.encode(jsonPayload);
    final rem = topicBytes.length + payloadBytes.length;
    return Uint8List.fromList([
      0x30, // PUBLISH QoS 0
      ...encodeRemainingLength(rem),
      ...topicBytes,
      ...payloadBytes,
    ]);
  }

  static Uint8List buildPingReq() => Uint8List.fromList(const [0xC0, 0x00]);
}

/// Потоковый парсер MQTT-пакетов: корректно собирает склеенные или фрагментированные кадры
/// и защищён от DoS-атак переполнения буфера (жёсткий лимит 256 КБ на пакет).
class MqttStreamParser {
  static const int maxAllowedPacketBytes = 256 * 1024;
  static const int maxBufferBytes = 512 * 1024;

  final List<int> _buffer = [];

  bool receivedConnAck = false;

  List<MqttIncomingMessage> feed(List<int> chunk) {
    if (chunk.length > maxBufferBytes ||
        _buffer.length + chunk.length > maxBufferBytes) {
      // Защита от переполнения памяти (OOM DoS)
      _buffer.clear();
      return const [];
    }
    _buffer.addAll(chunk);
    final messages = <MqttIncomingMessage>[];

    while (_buffer.length >= 2) {
      final header = _buffer[0];
      final packetType = (header >> 4) & 0x0F;
      final qos = (header >> 1) & 0x03;

      // Читаем variable-length Remaining Length
      var multiplier = 1;
      var remainingLen = 0;
      var index = 1;
      var lengthComplete = false;

      while (index < _buffer.length) {
        final encodedByte = _buffer[index];
        remainingLen += (encodedByte & 127) * multiplier;
        index++;
        if (remainingLen > maxAllowedPacketBytes) {
          // Слишком большой пакет — сбрасываем буфер (анти-DoS)
          _buffer.clear();
          return messages;
        }
        if ((encodedByte & 128) == 0) {
          lengthComplete = true;
          break;
        }
        multiplier *= 128;
        if (multiplier > 128 * 128 * 128) {
          // Битый пакет — сбрасываем буфер
          _buffer.clear();
          return messages;
        }
      }

      if (!lengthComplete) break;
      final totalLen = index + remainingLen;
      if (_buffer.length < totalLen) break;

      final body = _buffer.sublist(index, totalLen);
      _buffer.removeRange(0, totalLen);

      if (packetType == 2) {
        // CONNACK
        receivedConnAck = true;
      } else if (packetType == 3 && body.length >= 2) {
        // PUBLISH
        final topicLen = (body[0] << 8) | body[1];
        var offset = 2 + topicLen;
        if (offset <= body.length) {
          final topic = utf8.decode(body.sublist(2, offset), allowMalformed: true);
          if (qos > 0) {
            offset += 2; // пропускаем Packet Identifier для QoS 1/2
          }
          if (offset <= body.length) {
            final payload =
                utf8.decode(body.sublist(offset), allowMalformed: true);
            messages.add(MqttIncomingMessage(topic, payload));
          }
        }
      }
    }
    return messages;
  }

  void reset() {
    _buffer.clear();
    receivedConnAck = false;
  }
}
