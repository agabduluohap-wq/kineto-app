import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class WorkoutMusicTrack {
  final String id;
  final String title;
  final String bpmLabel;
  final String subtitle;
  final String fileName;

  const WorkoutMusicTrack({
    required this.id,
    required this.title,
    required this.bpmLabel,
    required this.subtitle,
    required this.fileName,
  });
}

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  static const List<WorkoutMusicTrack> workoutTracks = [
    WorkoutMusicTrack(
      id: 'pulse',
      title: 'Kineto Pulse',
      bpmLabel: '128 BPM',
      subtitle: 'Энергичный бит для бокса, MMA и HIIT • Original CC0',
      fileName: 'music_kineto_pulse.wav',
    ),
    WorkoutMusicTrack(
      id: 'drive',
      title: 'Iron Drive',
      bpmLabel: '112 BPM',
      subtitle: 'Мощный грув для силовых и борьбы • Original CC0',
      fileName: 'music_iron_drive.wav',
    ),
    WorkoutMusicTrack(
      id: 'flow',
      title: 'Alatau Flow',
      bpmLabel: '86 BPM',
      subtitle: 'Спокойный ритм для йоги и растяжки • Original CC0',
      fileName: 'music_alatau_flow.wav',
    ),
  ];

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();
  final Map<String, bool> _assetExistsCache = {};

  bool enabled = true;
  bool _musicPlaying = false;
  String _currentTrackId = 'pulse';
  double musicVolume = 0.36;
  DateTime _lastPlayTime = DateTime.fromMillisecondsSinceEpoch(0);

  String get currentTrackId => _currentTrackId;

  WorkoutMusicTrack get currentTrack => workoutTracks.firstWhere(
        (t) => t.id == _currentTrackId,
        orElse: () => workoutTracks.first,
      );

  static const Set<String> _combatSports = {'Бокс', 'MMA', 'Борьба', 'Дзюдо'};

  static WorkoutMusicTrack resolveTrack({
    required String sport,
    required String preferredId,
  }) {
    if (preferredId != 'auto' && preferredId != 'off') {
      return workoutTracks.firstWhere(
        (t) => t.id == preferredId,
        orElse: () => workoutTracks.first,
      );
    }
    if (sport == 'Йога' || sport == 'Растяжка') {
      return workoutTracks[2]; // Alatau Flow
    }
    if (sport == 'Силовые' || sport == 'Борьба' || sport == 'Дзюдо') {
      return workoutTracks[1]; // Iron Drive
    }
    return workoutTracks[0]; // Kineto Pulse
  }

  Future<bool> _hasAsset(String fileName) async {
    if (_assetExistsCache.containsKey(fileName)) {
      return _assetExistsCache[fileName]!;
    }
    try {
      await rootBundle.load('assets/sounds/$fileName');
      _assetExistsCache[fileName] = true;
      return true;
    } catch (_) {
      _assetExistsCache[fileName] = false;
      return false;
    }
  }

  Future<void> _playSfx(String fileName, {double volume = 0.85}) async {
    if (!enabled) return;
    final now = DateTime.now();
    if (now.difference(_lastPlayTime).inMilliseconds < 120) return;
    _lastPlayTime = now;

    if (!await _hasAsset(fileName)) return;

    try {
      await _sfxPlayer.setVolume(volume);
      await _sfxPlayer.play(AssetSource('sounds/$fileName'));
    } catch (_) {}
  }

  Future<void> playCountdownBeep() =>
      _playSfx('countdown_beep.wav', volume: 0.75);

  Future<void> playExerciseStart(String sport) {
    if (_combatSports.contains(sport)) {
      return _playSfx('boxing_bell.wav', volume: 0.9);
    }
    return _playSfx('start_chime.wav', volume: 0.85);
  }

  Future<void> playRestStart() => _playSfx('rest_chime.wav', volume: 0.75);

  Future<void> playWorkoutComplete() =>
      _playSfx('workout_complete.wav', volume: 0.95);

  Future<void> playBossHit() => _playSfx('punch_hit.wav', volume: 0.9);

  Future<void> playBossDefeated() =>
      _playSfx('boss_defeated.wav', volume: 0.95);

  Future<void> startBackgroundMusic({
    String sport = 'Функционал',
    String preferredTrackId = 'auto',
  }) async {
    if (!enabled || preferredTrackId == 'off') return;
    final track = resolveTrack(sport: sport, preferredId: preferredTrackId);
    if (!await _hasAsset(track.fileName)) return;
    try {
      _currentTrackId = track.id;
      await _musicPlayer.stop();
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(musicVolume);
      await _musicPlayer.play(AssetSource('sounds/${track.fileName}'));
      _musicPlaying = true;
    } catch (_) {
      _musicPlaying = false;
    }
  }

  Future<void> switchTrack(String trackId) async {
    if (trackId == 'off') {
      await stopBackgroundMusic();
      return;
    }
    await startBackgroundMusic(preferredTrackId: trackId);
  }

  Future<void> setMusicVolume(double vol) async {
    musicVolume = vol.clamp(0.05, 1.0);
    try {
      await _musicPlayer.setVolume(musicVolume);
    } catch (_) {}
  }

  Future<void> pauseBackgroundMusic() async {
    if (!_musicPlaying) return;
    try {
      await _musicPlayer.pause();
    } catch (_) {}
  }

  Future<void> resumeBackgroundMusic({
    String sport = 'Функционал',
    String preferredTrackId = 'auto',
  }) async {
    if (!enabled || preferredTrackId == 'off') return;
    try {
      if (_musicPlaying) {
        await _musicPlayer.resume();
      } else {
        await startBackgroundMusic(
          sport: sport,
          preferredTrackId: preferredTrackId,
        );
      }
    } catch (_) {}
  }

  Future<void> stopBackgroundMusic() async {
    if (!_musicPlaying) return;
    try {
      await _musicPlayer.stop();
      _musicPlaying = false;
    } catch (_) {}
  }
}
