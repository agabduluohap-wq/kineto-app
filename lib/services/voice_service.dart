import 'dart:convert';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

class GeminiVoiceOption {
  final String id;
  final String label;
  final String mood;

  const GeminiVoiceOption({
    required this.id,
    required this.label,
    required this.mood,
  });
}

class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  static const List<GeminiVoiceOption> geminiVoices = [
    GeminiVoiceOption(
      id: 'Fenrir',
      label: 'Fenrir • Энергичный тренер',
      mood: 'Сильный мужской голос для бокса и силовых',
    ),
    GeminiVoiceOption(
      id: 'Kore',
      label: 'Kore • Бодрый и чёткий',
      mood: 'Живой женский голос для функционала и фитнеса',
    ),
    GeminiVoiceOption(
      id: 'Puck',
      label: 'Puck • Драйвовый HIIT',
      mood: 'Быстрый мотивирующий темп для кардио',
    ),
    GeminiVoiceOption(
      id: 'Aoede',
      label: 'Aoede • Мягкий и спокойный',
      mood: 'Тёплый голос для йоги, растяжки и дыхания',
    ),
  ];

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _geminiPlayer = AudioPlayer();
  final Map<String, Uint8List> _geminiCache = {};

  bool enabled = true;
  bool _initialized = false;
  String geminiApiKey = const String.fromEnvironment('KINETO_VOICE_API_KEY');
  String geminiVoice = 'Fenrir';
  double speechSpeed = 1.12; // 1.0 = норма, 1.12 = бодрый живой темп тренера!

  bool get isGeminiConfigured => geminiApiKey.trim().isNotEmpty;

  void configure({
    String? apiKey,
    String? voiceName,
    double? speed,
  }) {
    if (apiKey != null && apiKey.trim().isNotEmpty) {
      geminiApiKey = apiKey.trim();
    }
    if (voiceName != null && voiceName.isNotEmpty) {
      geminiVoice = voiceName;
      _initialized = false;
    }
    if (speed != null) {
      speechSpeed = speed.clamp(0.85, 1.45);
      _initialized = false;
    }
  }

  Future<void> _init(String lang) async {
    try {
      final locale = switch (lang) {
        'kk' => 'kk-KZ',
        'en' => 'en-US',
        'tr' => 'tr-TR',
        'es' => 'es-ES',
        'ar' => 'ar-SA',
        'zh' => 'zh-CN',
        _ => 'ru-RU',
      };
      await _tts.setLanguage(locale);
      // Важно: в Web Speech API нормальная скорость = 1.0 (0.52 было в 2 раза медленнее!).
      // В iOS/Android flutter_tts нормальная скорость ~0.52..0.60.
      final voiceRateBoost = switch (geminiVoice) {
        'Puck' => 1.05,
        'Aoede' => 0.96,
        _ => 1.0,
      };
      final voicePitch = switch (geminiVoice) {
        'Fenrir' => 0.92,
        'Kore' => 1.08,
        'Puck' => 1.13,
        'Aoede' => 0.98,
        _ => 1.05,
      };
      final effectiveSpeed = speechSpeed * voiceRateBoost;
      final platformRate = kIsWeb
          ? effectiveSpeed.clamp(0.85, 1.5)
          : (effectiveSpeed * 0.52).clamp(0.45, 0.78);
      await _tts.setSpeechRate(platformRate);
      await _tts.setPitch(voicePitch);
      await _tts.setVolume(0.95);
      _initialized = true;
    } catch (_) {}
  }

  /// Оборачивает сырой 24kHz 16-bit mono PCM из Google AI Studio в стандартный WAV
  Uint8List _pcmToWav(Uint8List pcm, {int sampleRate = 24000}) {
    final byteRate = sampleRate * 2;
    final dataSize = pcm.length;
    final header = ByteData(44);
    header.setUint32(0, 0x52494646, Endian.big); // 'RIFF'
    header.setUint32(4, 36 + dataSize, Endian.little);
    header.setUint32(8, 0x57415645, Endian.big); // 'WAVE'
    header.setUint32(12, 0x666d7420, Endian.big); // 'fmt '
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format
    header.setUint16(22, 1, Endian.little); // Mono
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, 2, Endian.little); // Block align
    header.setUint16(34, 16, Endian.little); // Bits per sample
    header.setUint32(36, 0x64617461, Endian.big); // 'data'
    header.setUint32(40, dataSize, Endian.little);

    final out = Uint8List(44 + dataSize);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataSize, pcm);
    return out;
  }

  Future<bool> _speakWithGoogleAiStudio(String text) async {
    final key = geminiApiKey.trim();
    if (key.isEmpty) return false;

    final cacheKey = '$geminiVoice::$text';
    Uint8List? wavBytes = _geminiCache[cacheKey];

    if (wavBytes == null) {
      try {
        final safeText = text.length > 600 ? text.substring(0, 600) : text;
        // Безопасная передача секретного API-ключа строго в заголовке x-goog-api-key, а НЕ в URL!
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent',
        );
        final body = jsonEncode({
          'contents': [
            {
              'parts': [
                {
                  'text':
                      'Озвучь бодро, живо и естественно как харизматичный фитнес-тренер, в хорошем спортивном темпе: $safeText',
                }
              ]
            }
          ],
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {
                  'voiceName': geminiVoice,
                }
              }
            }
          }
        });

        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 7));

        if (res.statusCode != 200) return false;
        final decoded = jsonDecode(res.body);
        final parts = decoded['candidates']?[0]?['content']?['parts'] as List?;
        if (parts == null || parts.isEmpty) return false;

        Map<String, dynamic>? inlineData;
        for (final p in parts) {
          if (p is Map && p['inlineData'] is Map) {
            inlineData = Map<String, dynamic>.from(p['inlineData']);
            break;
          }
        }
        final b64 = inlineData?['data']?.toString();
        final mime = inlineData?['mimeType']?.toString().toLowerCase() ?? '';
        if (b64 == null || b64.isEmpty) return false;

        final raw = base64Decode(b64);
        wavBytes = mime.contains('wav') || mime.contains('mpeg') || mime.contains('mp3')
            ? raw
            : _pcmToWav(raw, sampleRate: 24000);

        if (_geminiCache.length > 40) {
          _geminiCache.remove(_geminiCache.keys.first);
        }
        _geminiCache[cacheKey] = wavBytes;
      } catch (_) {
        return false;
      }
    }

    try {
      await _geminiPlayer.stop();
      await _geminiPlayer.setVolume(0.95);
      await _geminiPlayer.play(BytesSource(wavBytes));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> speak(String text, {String lang = 'ru'}) async {
    if (!enabled || text.trim().isEmpty) return;

    // 1. Сначала пробуем живой голос Google AI Studio (если задан API-ключ)
    if (isGeminiConfigured) {
      final ok = await _speakWithGoogleAiStudio(text);
      if (ok) return;
    }

    // 2. Быстрый бодрый системный голос (исправлена медленная скорость Web TTS!)
    try {
      if (!_initialized) {
        await _init(lang);
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> setLanguage(String lang) async {
    _initialized = false;
    await _init(lang);
  }

  Future<void> stop() async {
    try {
      await _geminiPlayer.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
