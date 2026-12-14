import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/exercise_guide.dart';
import '../models/workout_models.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_pose_camera_view.dart';
import '../widgets/exercise_animator.dart';
import '../widgets/exercise_media_view.dart';
import '../widgets/gym_hevy_logger.dart';
import '../widgets/kino_mascot.dart';
import 'kineto_pro_screen.dart';

class WorkoutPreviewScreen extends StatefulWidget {
  final WorkoutItem workout;
  final AppState state;
  final Challenge30? challenge;
  final int? challengeDay;
  final String? coachPlanId;
  final int? coachPlanDayIndex;

  const WorkoutPreviewScreen({
    super.key,
    required this.workout,
    required this.state,
    this.challenge,
    this.challengeDay,
    this.coachPlanId,
    this.coachPlanDayIndex,
  });

  @override
  State<WorkoutPreviewScreen> createState() => _WorkoutPreviewScreenState();
}

class _WorkoutPreviewScreenState extends State<WorkoutPreviewScreen> {
  bool _includeWarmup = true;
  double _tempoMultiplier = 1.0; // 0.8 = Щадящий, 1.0 = Стандарт, 1.2 = Хардкор
  final Map<String, ExerciseItem> _swappedExercises = {};

  Future<void> _showSwapPicker(ExerciseItem ex) async {
    final alt = await showSmartReplaceExerciseSheet(
      context,
      state: widget.state,
      current: ex,
      sport: widget.workout.sport,
    );
    if (alt == null || !mounted) return;
    setState(() {
      _swappedExercises[ex.id] = ExerciseItem(
        id: alt.id,
        name: alt.name,
        phase: ex.phase,
        durationSec: ex.durationSec,
        restSec: ex.restSec,
        icon: alt.icon,
        animType: alt.animType,
        coachCue: alt.coachCue,
        mediaAsset: alt.mediaAsset,
        mediaUrl: alt.mediaUrl,
        targetMuscles: alt.targetMuscles,
        techniqueSteps: alt.techniqueSteps,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final adaptedList = widget.workout.exercises
        .where((e) => _includeWarmup || e.phase != 'warmup')
        .map((e) {
          final adapted = e.adaptForInjuries(widget.state.injuries);
          return _swappedExercises[adapted.id] ?? _swappedExercises[e.id] ?? adapted;
        })
        .toList();
    final hasAdaptations = widget.workout.exercises.any(
      (e) => e.contraindications.any(widget.state.injuries.contains),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(widget.workout.sport),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.workout.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _TagChip(
                        icon: Icons.timer_outlined,
                        label:
                            '${widget.workout.durationMin} ${AppStrings.t(lang, 'min')}'),
                    _TagChip(
                        icon: Icons.local_fire_department,
                        label:
                            '${widget.workout.calories} ${AppStrings.t(lang, 'kcal')}'),
                    _TagChip(
                        icon: Icons.bolt,
                        label: '+${widget.workout.xpReward} XP'),
                    _TagChip(
                        icon: Icons.signal_cellular_alt,
                        label: widget.workout.level),
                    _TagChip(
                        icon: Icons.repeat_rounded,
                        label: '${widget.workout.rounds} круга'),
                    _TagChip(
                        icon: Icons.fitness_center,
                        label: widget.workout.equipment),
                  ],
                ),
                const SizedBox(height: 16),
                if (hasAdaptations)
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppColors.xpBlue.withAlpha(30),
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: AppColors.xpBlue.withAlpha(100)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.health_and_safety,
                            color: AppColors.xpBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.t(lang, 'injury_adapted'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                Card(
                  child: SwitchListTile(
                    title: Text(
                      AppStrings.t(lang, 'warmup_included'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    value: _includeWarmup,
                    activeThumbColor: AppColors.primaryLime,
                    onChanged: (v) => setState(() => _includeWarmup = v),
                  ),
                ),
                const SizedBox(height: 10),
                // Гибкий режим темпа (по отзывам пользователей Fitbod / Freeletics)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Темп и длительность подходов',
                          style: TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<double>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                  value: 0.8, label: Text('0.8x Мягкий')),
                              ButtonSegment(
                                  value: 1.0, label: Text('1.0x Норма')),
                              ButtonSegment(
                                  value: 1.2, label: Text('1.2x Хардкор')),
                            ],
                            selected: {_tempoMultiplier},
                            onSelectionChanged: (s) {
                              HapticFeedback.selectionClick();
                              setState(() => _tempoMultiplier = s.first);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ...adaptedList.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final ex = entry.value;
                  final scaledSec =
                      (ex.durationSec * _tempoMultiplier).round().clamp(15, 180);
                  final prevRec = widget.state.getGymRecord(ex.name);
                  final prevSummary = (prevRec != null && prevRec.lastSets.isNotEmpty)
                      ? ' • 🏋️ Прошлый раз: ${prevRec.lastSets.first.weightKg.toStringAsFixed(prevRec.lastSets.first.weightKg % 1 == 0 ? 0 : 1)} кг × ${prevRec.lastSets.first.reps}'
                      : '';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLime.withAlpha(22),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: ExerciseAnimator(
                          type: ex.animType,
                          exerciseName: ex.name,
                          sport: widget.workout.sport,
                          size: 44,
                        ),
                      ),
                      title: Text(
                        '$idx. ${ex.name}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '$scaledSec сек$prevSummary • Нажми для 3D-демо',
                      ),
                      onTap: () => showDetailedExerciseGuideSheet(
                        context,
                        exercise: ex,
                        sport: widget.workout.sport,
                        gender: widget.state.gender,
                      ),
                      trailing: IconButton(
                        tooltip: 'Заменить упражнение',
                        icon: const Icon(Icons.swap_horiz_rounded,
                            color: AppColors.xpBlue),
                        onPressed: () => _showSwapPicker(ex),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    final rawQueue = widget.workout.buildSessionQueue(
                      includeWarmup: _includeWarmup,
                      injuries: widget.state.injuries,
                    );
                    final fullQueue = rawQueue.map((item) {
                      final baseId = item.id.split('_r').first;
                      final rep = _swappedExercises[baseId] ?? item;
                      return ExerciseItem(
                        id: item.id,
                        name: rep.name == item.name
                            ? item.name
                            : rep.name,
                        phase: item.phase,
                        durationSec: (item.durationSec * _tempoMultiplier)
                            .round()
                            .clamp(15, 180),
                        restSec: item.restSec,
                        icon: rep.icon,
                        animType: rep.animType,
                        coachCue: rep.coachCue,
                        mediaAsset: rep.mediaAsset,
                        mediaUrl: rep.mediaUrl,
                        targetMuscles: rep.targetMuscles,
                        techniqueSteps: rep.techniqueSteps,
                        contraindications: rep.contraindications,
                      );
                    }).toList();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => ActiveWorkoutPlayer(
                          workout: widget.workout,
                          exercises: fullQueue,
                          state: widget.state,
                          challenge: widget.challenge,
                          challengeDay: widget.challengeDay,
                          coachPlanId: widget.coachPlanId,
                          coachPlanDayIndex: widget.coachPlanDayIndex,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(
                    AppStrings.t(lang, 'start'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TagChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryLime),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class ActiveWorkoutPlayer extends StatefulWidget {
  final WorkoutItem workout;
  final List<ExerciseItem> exercises;
  final AppState state;
  final Challenge30? challenge;
  final int? challengeDay;
  final String? coachPlanId;
  final int? coachPlanDayIndex;

  const ActiveWorkoutPlayer({
    super.key,
    required this.workout,
    required this.exercises,
    required this.state,
    this.challenge,
    this.challengeDay,
    this.coachPlanId,
    this.coachPlanDayIndex,
  });

  @override
  State<ActiveWorkoutPlayer> createState() => _ActiveWorkoutPlayerState();
}

class _ActiveWorkoutPlayerState extends State<ActiveWorkoutPlayer> {
  late final List<ExerciseItem> _queue;
  int _index = 0;
  bool _isPrep = true;
  bool _isRest = false;
  bool _isPaused = false;
  bool _isFinished = false;
  bool _voiceEnabled = true;
  bool _musicEnabled = true;
  bool _showGymLogger = false;
  bool _aiCameraEnabled = false;
  final AiPoseCameraController _aiCamCtrl = AiPoseCameraController();
  LiveCameraPoseSnapshot? _aiPoseSnap;
  int _aiLastReps = 0;
  double _quickWeightKg = 20.0;
  late int _secondsLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _queue = List<ExerciseItem>.from(widget.exercises);
    _secondsLeft = 5; // 5 секунд на подготовку (положить телефон)
    _showGymLogger = widget.workout.equipment == 'Зал' ||
        widget.state.trainingLocation == 'Зал' ||
        widget.workout.sport == 'Силовые';

    final proComfort = widget.state.canUseProVoiceAndMusic;
    _voiceEnabled = proComfort;
    VoiceService.instance.enabled = _voiceEnabled;
    final lang = widget.state.language;
    if (_voiceEnabled) {
      VoiceService.instance.speak(
        '${AppStrings.t(lang, 'get_ready')} ${_queue.first.name}',
        lang: lang,
      );
    }
    _musicEnabled = proComfort && widget.state.preferredMusicTrack != 'off';
    if (_musicEnabled) {
      SoundService.instance.startBackgroundMusic(
        sport: widget.workout.sport,
        preferredTrackId: widget.state.preferredMusicTrack,
      );
    }
    _startTimer();
  }

  void _showMusicPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.music_note_rounded,
                        color: AppColors.xpBlue),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Музыка для тренировки',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime.withAlpha(35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '100% Без АП',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryLime,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Оригинальные треки Kineto (CC0) — можно свободно использовать в видео и на тренировках.',
                  style: TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondaryDark),
                ),
                const SizedBox(height: 12),
                ...SoundService.workoutTracks.map((tr) {
                  final active = _musicEnabled &&
                      SoundService.instance.currentTrackId == tr.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: active
                            ? AppColors.xpBlue
                            : Theme.of(context).colorScheme.outline,
                        width: active ? 1.6 : 1,
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.xpBlue.withAlpha(35),
                        child: Icon(
                          active
                              ? Icons.graphic_eq_rounded
                              : Icons.play_arrow_rounded,
                          color: AppColors.xpBlue,
                        ),
                      ),
                      title: Text(
                        '${tr.title} • ${tr.bpmLabel}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(tr.subtitle,
                          style: const TextStyle(fontSize: 12)),
                      trailing: active
                          ? const Icon(Icons.check_circle_rounded,
                              color: AppColors.primaryLime)
                          : null,
                      onTap: () async {
                        setState(() => _musicEnabled = true);
                        widget.state.setPreferredMusicTrack(tr.id);
                        await SoundService.instance.switchTrack(tr.id);
                        setModal(() {});
                      },
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.volume_down_rounded, size: 20),
                    Expanded(
                      child: Slider(
                        value: SoundService.instance.musicVolume,
                        min: 0.05,
                        max: 1.0,
                        activeColor: AppColors.xpBlue,
                        onChanged: (v) async {
                          await SoundService.instance.setMusicVolume(v);
                          setModal(() {});
                        },
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        setState(() => _musicEnabled = false);
                        await SoundService.instance.stopBackgroundMusic();
                        setModal(() {});
                      },
                      child: const Text('Выкл'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _swapCurrentExercise() async {
    HapticFeedback.selectionClick();
    final wasPaused = _isPaused;
    setState(() => _isPaused = true);
    final current = _queue[_index];
    final alt = await showSmartReplaceExerciseSheet(
      context,
      state: widget.state,
      current: current,
      sport: widget.workout.sport,
    );
    if (!mounted) return;
    if (alt == null) {
      setState(() => _isPaused = wasPaused);
      return;
    }
    setState(() {
      _queue[_index] = ExerciseItem(
        id: alt.id,
        name: alt.name,
        phase: current.phase,
        durationSec: current.durationSec,
        restSec: current.restSec,
        icon: alt.icon,
        animType: alt.animType,
        coachCue: alt.coachCue,
        mediaAsset: alt.mediaAsset,
        mediaUrl: alt.mediaUrl,
        targetMuscles: alt.targetMuscles,
        techniqueSteps: alt.techniqueSteps,
      );
      if (!_isRest && !_isPrep) {
        _secondsLeft = _queue[_index].durationSec;
      }
      _isPaused = wasPaused;
    });
    if (_voiceEnabled) {
      VoiceService.instance.speak(alt.name, lang: widget.state.language);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🔄 Заменено на: ${alt.name}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPaused || _isFinished) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
        if (_voiceEnabled && _secondsLeft <= 3) {
          SoundService.instance.playCountdownBeep();
        }
      } else {
        HapticFeedback.mediumImpact();
        _advanceStep();
      }
    });
  }

  void _prevStep() {
    if (_index > 0) {
      setState(() {
        _isRest = false;
        _index--;
        _secondsLeft = _queue[_index].durationSec;
      });
    }
  }

  void _advanceStep() {
    final lang = widget.state.language;
    if (_isPrep) {
      SoundService.instance.playExerciseStart(widget.workout.sport);
      if (_voiceEnabled) {
        VoiceService.instance.speak(_queue[_index].name, lang: lang);
      }
      setState(() {
        _isPrep = false;
        _secondsLeft = _queue[_index].durationSec;
      });
      return;
    }

    final current = _queue[_index];
    if (!_isRest &&
        current.restSec > 0 &&
        _index < _queue.length - 1) {
      SoundService.instance.playRestStart();
      if (_voiceEnabled) {
        final nextName = _queue[_index + 1].name;
        VoiceService.instance.speak(
          '${AppStrings.t(lang, 'rest')}. ${AppStrings.t(lang, 'next_ex')}: $nextName',
          lang: lang,
        );
      }
      setState(() {
        _isRest = true;
        _secondsLeft = current.restSec;
      });
    } else if (_index < _queue.length - 1) {
      SoundService.instance.playExerciseStart(widget.workout.sport);
      setState(() {
        _isRest = false;
        _index++;
        _secondsLeft = _queue[_index].durationSec;
      });
      if (_voiceEnabled) {
        VoiceService.instance.speak(_queue[_index].name, lang: lang);
      }
    } else {
      _timer?.cancel();
      SoundService.instance.stopBackgroundMusic();
      SoundService.instance.playWorkoutComplete();
      if (_voiceEnabled) {
        VoiceService.instance.speak(AppStrings.t(lang, 'workout_done'), lang: lang);
      }
      widget.state.completeWorkout(
        widget.workout,
        challenge: widget.challenge,
        challengeDay: widget.challengeDay,
        coachPlanId: widget.coachPlanId,
        coachPlanDayIndex: widget.coachPlanDayIndex,
      );
      HapticFeedback.heavyImpact();
      setState(() => _isFinished = true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    SoundService.instance.stopBackgroundMusic();
    VoiceService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    if (_isFinished) {
      return _CelebrationScreen(workout: widget.workout, state: widget.state);
    }

    final current = _queue[_index];
    final next = _index + 1 < _queue.length ? _queue[_index + 1] : null;
    final total = _isPrep ? 5 : (_isRest ? current.restSec : current.durationSec);
    final progress = total > 0 ? (_secondsLeft / total).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('${_index + 1} / ${_queue.length}'),
        actions: [
          if (!_isRest)
            IconButton(
              tooltip: _aiCameraEnabled
                  ? 'Выключить ИИ-камеру'
                  : 'Включить ИИ-камеру (трекинг скелета)',
              icon: Icon(
                _aiCameraEnabled
                    ? Icons.videocam_rounded
                    : Icons.videocam_outlined,
                color: _aiCameraEnabled
                    ? AppColors.primaryLime
                    : const Color(0xFF38BDF8),
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _aiCameraEnabled = !_aiCameraEnabled;
                  _aiLastReps = 0;
                  _aiPoseSnap = null;
                });
              },
            ),
          if (!_isRest)
            IconButton(
              tooltip: 'Заменить упражнение (1 клик)',
              icon: const Icon(Icons.swap_horiz_rounded,
                  color: AppColors.primaryLime),
              onPressed: _swapCurrentExercise,
            ),
          IconButton(
            tooltip: AppStrings.t(lang, 'voice_on'),
            icon: Icon(
              _voiceEnabled ? Icons.record_voice_over : Icons.voice_over_off,
              color: _voiceEnabled ? AppColors.primaryLime : null,
            ),
            onPressed: () {
              if (!widget.state.canUseProVoiceAndMusic) {
                setState(() => _isPaused = true);
                openKinetoProScreen(
                  context,
                  widget.state,
                  reason:
                      'Полный голосовой тренер доступен в подписке Kineto PRO.',
                );
                return;
              }
              setState(() => _voiceEnabled = !_voiceEnabled);
              VoiceService.instance.enabled = _voiceEnabled;
              if (!_voiceEnabled) VoiceService.instance.stop();
            },
          ),
          IconButton(
            tooltip: AppStrings.t(lang, 'music_on'),
            icon: Icon(
              _musicEnabled ? Icons.music_note : Icons.music_off,
              color: _musicEnabled ? AppColors.xpBlue : null,
            ),
            onPressed: () {
              if (!widget.state.canUseProVoiceAndMusic) {
                setState(() => _isPaused = true);
                openKinetoProScreen(
                  context,
                  widget.state,
                  reason:
                      'Фоновая музыка для тренировок доступна в подписке Kineto PRO.',
                );
                return;
              }
              _showMusicPickerSheet();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.exercises.length,
            backgroundColor: AppColors.darkBorder,
            color: _isRest ? AppColors.xpBlue : AppColors.primaryLime,
            minHeight: 5,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 5),
                            decoration: BoxDecoration(
                              color: (_isRest
                                      ? AppColors.xpBlue
                                      : AppColors.primaryLime)
                                  .withAlpha(35),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              _isPrep
                                  ? AppStrings.t(lang, 'get_ready').toUpperCase()
                                  : _isRest
                                      ? AppStrings.t(lang, 'rest').toUpperCase()
                                      : current.phase.toUpperCase(),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _isPrep
                                    ? AppColors.morningAmber
                                    : _isRest
                                        ? AppColors.xpBlue
                                        : AppColors.primaryLime,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isRest
                                ? '${AppStrings.t(lang, 'next_ex')}: ${next?.name ?? ''}'
                                : current.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 21, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),

                          // Заметная панель быстрых действий прямо в плеере: «Заменить упражнение» + «Веса (Зал)»
                          if (!_isRest)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          AppColors.primaryLime.withAlpha(34),
                                      foregroundColor: AppColors.primaryLime,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color: AppColors.primaryLime
                                              .withAlpha(130),
                                        ),
                                      ),
                                    ),
                                    onPressed: _swapCurrentExercise,
                                    icon: const Icon(Icons.swap_horiz_rounded,
                                        size: 18),
                                    label: const Text(
                                      'Заменить упражнение',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: _showGymLogger
                                          ? AppColors.xpBlue
                                          : AppColors.xpBlue.withAlpha(28),
                                      foregroundColor: _showGymLogger
                                          ? AppColors.darkBg
                                          : AppColors.xpBlue,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(
                                          color:
                                              AppColors.xpBlue.withAlpha(130),
                                        ),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      setState(() =>
                                          _showGymLogger = !_showGymLogger);
                                    },
                                    icon: const Icon(
                                        Icons.fitness_center_rounded,
                                        size: 17),
                                      label: Text(
                                        _showGymLogger
                                            ? 'Скрыть веса (Зал)'
                                            : 'Веса / подходы (Зал)',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _aiCameraEnabled
                                            ? const Color(0xFF38BDF8)
                                            : const Color(0xFF38BDF8)
                                                .withAlpha(28),
                                        foregroundColor: _aiCameraEnabled
                                            ? AppColors.darkBg
                                            : const Color(0xFF38BDF8),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          side: BorderSide(
                                            color: const Color(0xFF38BDF8)
                                                .withAlpha(140),
                                          ),
                                        ),
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _aiCameraEnabled = !_aiCameraEnabled;
                                          _aiLastReps = 0;
                                          _aiPoseSnap = null;
                                        });
                                      },
                                      icon: Icon(
                                        _aiCameraEnabled
                                            ? Icons.videocam_rounded
                                            : Icons.videocam_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        _aiCameraEnabled
                                            ? 'ИИ-Камера ВКЛ'
                                            : '📷 ИИ-Камера (Тренер)',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                          // Живая ИИ-камера тренировки (MediaPipe 33 точки поверх человека) ИЛИ 3D-демо техники
                          if (_aiCameraEnabled && !_isRest)
                            Builder(builder: (context) {
                              final camEx = VbtExerciseType.inferFromExercise(
                                current.name,
                                widget.workout.sport,
                              );
                              final snap = _aiPoseSnap ??
                                  LiveCameraPoseSnapshot.initial(camEx);
                              return Container(
                                height: 270,
                                width: double.infinity,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0B111D),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: snap.personDetected
                                        ? AppColors.primaryLime
                                        : const Color(0xFF38BDF8),
                                    width: 1.8,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: AiPoseCameraView(
                                        exercise: camEx,
                                        userHeightCm: widget.state.heightCm,
                                        mirrored: true,
                                        rearCamera: false,
                                        paused: _isPaused,
                                        controller: _aiCamCtrl,
                                        onTelemetry: (next) {
                                          if (!mounted) return;
                                          if (next.repsCount > _aiLastReps) {
                                            _aiLastReps = next.repsCount;
                                            HapticFeedback.mediumImpact();
                                            SoundService.instance.playCountdownBeep();
                                          }
                                          setState(() => _aiPoseSnap = next);
                                        },
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      left: 10,
                                      right: 10,
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withAlpha(175),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              snap.personDetected
                                                  ? 'LIVE • ${snap.telemetry.score}/100 • ${snap.telemetry.velocityMs.toStringAsFixed(2)} м/с'
                                                  : snap.telemetry.phaseBadge,
                                              style: const TextStyle(
                                                color: AppColors.primaryLime,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryLime,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              'ПОВТ: ${snap.repsCount}',
                                              style: const TextStyle(
                                                color: AppColors.darkBg,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (snap.status == 'error')
                                      Positioned.fill(
                                        child: Container(
                                          color: Colors.black.withAlpha(190),
                                          padding: const EdgeInsets.all(16),
                                          alignment: Alignment.center,
                                          child: Text(
                                            snap.errorMessage ??
                                                'Разрешите доступ к камере в браузере',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            })
                          else
                            ExerciseMediaView(
                              exercise: current,
                              sport: widget.workout.sport,
                              gender: widget.state.gender,
                              isRest: _isRest,
                              isPaused: _isPaused,
                              height: _showGymLogger
                                  ? 205
                                  : (MediaQuery.of(context).size.height < 760
                                      ? 215
                                      : 256),
                            ),

                          // Дневник весов и повторений для режима «В зале» (в стиле Hevy)
                          if (!_isRest && _showGymLogger) ...[
                            const SizedBox(height: 10),
                            GymHevyLoggerCard(
                              state: widget.state,
                              exerciseName: current.name,
                            ),
                          ],

                          if (!_isRest) ...[
                            const SizedBox(height: 10),
                            Builder(
                              builder: (context) {
                                final guide = ExerciseGuide.forExercise(
                                  current,
                                  sport: widget.workout.sport,
                                );
                                return InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setState(() => _isPaused = true);
                                    showDetailedExerciseGuideSheet(
                                      context,
                                      exercise: current,
                                      sport: widget.workout.sport,
                                      gender: widget.state.gender,
                                    );
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(context).colorScheme.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.primaryLime
                                            .withAlpha(90),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Row(
                                          children: [
                                            Icon(Icons.menu_book_rounded,
                                                size: 16,
                                                color: AppColors.primaryLime),
                                            SizedBox(width: 6),
                                            Text(
                                              'Как делать правильно',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.primaryLime,
                                              ),
                                            ),
                                            Spacer(),
                                            Text(
                                              'Подробнее ›',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.xpBlue,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '1) ${guide.steps.first}\n2) ${guide.steps.length > 1 ? guide.steps[1] : guide.breathing}',
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            height: 1.32,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                          const SizedBox(height: 10),

                          // Голосовая подсказка тренера
                          if (_voiceEnabled)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.xpBlue.withAlpha(25),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.campaign,
                                      size: 18, color: AppColors.xpBlue),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _isRest
                                          ? 'Восстанови дыхание и приготовься!'
                                          : _secondsLeft <= 5
                                              ? 'Осталось $_secondsLeft сек — дожимаем!'
                                              : current.coachCue,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 12),

                          // Крупный таймер с прогрессом
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 42,
                                height: 42,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 6,
                                  backgroundColor: AppColors.darkBorder,
                                  color: _isRest
                                      ? AppColors.xpBlue
                                      : AppColors.primaryLime,
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                '00:${_secondsLeft.toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),

              if (_isRest) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => setState(
                            () => _secondsLeft = (_secondsLeft - 10).clamp(3, 300)),
                        child: const Text('-10 сек'),
                      ),
                      OutlinedButton(
                        onPressed: () => setState(() => _secondsLeft += 15),
                        child: const Text('+15 сек'),
                      ),
                      FilledButton.tonal(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _advanceStep();
                        },
                        child: const Text('Пропустить отдых'),
                      ),
                    ],
                  ),
                ),
                // Быстрый логгер веса для мокрых рук (без клавиатуры — 1 клик)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Вес PR:',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _quickWeightKg =
                            (_quickWeightKg - 2.5).clamp(2.5, 300)),
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                      ),
                      Text(
                        '${_quickWeightKg.toStringAsFixed(1)} кг',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryLime,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _quickWeightKg =
                            (_quickWeightKg + 2.5).clamp(2.5, 300)),
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                      ),
                      TextButton(
                        onPressed: () {
                          final exName = current.name.split(' (').first;
                          widget.state
                              .logPersonalRecord(exName, _quickWeightKg);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  '🏆 Рекорд сохранён: $exName — ${_quickWeightKg.toStringAsFixed(1)} кг (+10 XP)'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: const Text('Сохранить',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ],

              // Нижняя панель управления одной рукой
              Row(
                children: [
                  SizedBox(
                    height: 58,
                    width: 58,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _index > 0 ? _prevStep : null,
                      child: const Icon(Icons.skip_previous_rounded),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 58,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryLime,
                          foregroundColor: AppColors.darkBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          setState(() => _isPaused = !_isPaused);
                          if (_isPaused) {
                            SoundService.instance.pauseBackgroundMusic();
                          } else if (_musicEnabled) {
                            SoundService.instance.resumeBackgroundMusic(
                              sport: widget.workout.sport,
                              preferredTrackId: widget.state.preferredMusicTrack,
                            );
                          }
                        },
                        icon: Icon(_isPaused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded),
                        label: Text(
                          _isPaused
                              ? AppStrings.t(lang, 'resume')
                              : AppStrings.t(lang, 'pause'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 58,
                    width: 58,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        _advanceStep();
                      },
                      child: const Icon(Icons.skip_next_rounded),
                    ),
                  ),
                ],
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CelebrationScreen extends StatefulWidget {
  final WorkoutItem workout;
  final AppState state;

  const _CelebrationScreen({required this.workout, required this.state});

  @override
  State<_CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<_CelebrationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiCtrl;
  int _selectedRpe = 2;
  bool _sharedToCoach = false;

  @override
  void initState() {
    super.initState();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _confettiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    const rpeOptions = [
      (1, '😌', 'Легко'),
      (2, '💪', 'Норма'),
      (3, '🔥', 'Тяжело'),
      (4, '🥵', 'Предел'),
    ];
    return Scaffold(
      body: Stack(
        children: [
          AnimatedBuilder(
            animation: _confettiCtrl,
            builder: (context, child) => CustomPaint(
              size: MediaQuery.of(context).size,
              painter: _ConfettiPainter(_confettiCtrl.value),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  const KinoMascot(
                    slot: TimeOfDaySlot.day,
                    size: 112,
                    celebrating: true,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppStrings.t(lang, 'workout_done'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.t(lang, 'great_job'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 15, color: AppColors.textSecondaryDark),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatBadge(
                        icon: Icons.bolt,
                        color: AppColors.xpBlue,
                        value: '+${widget.workout.xpReward} XP',
                      ),
                      _StatBadge(
                        icon: Icons.local_fire_department,
                        color: AppColors.streakCoral,
                        value:
                            '${widget.state.streak} ${AppStrings.t(lang, 'days')}',
                      ),
                      _StatBadge(
                        icon: Icons.whatshot,
                        color: AppColors.primaryLime,
                        value:
                            '${widget.workout.calories} ${AppStrings.t(lang, 'kcal')}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Честная оценка сложности (RPE) — адаптирует будущие тренировки
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: Theme.of(context).colorScheme.outline),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Как ощущалась нагрузка? (подстроим план)',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: rpeOptions.map((opt) {
                            final sel = _selectedRpe == opt.$1;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selectedRpe = opt.$1);
                                    widget.state.rateLastWorkout(opt.$1);
                                  },
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? AppColors.primaryLime.withAlpha(45)
                                          : Theme.of(context)
                                              .scaffoldBackgroundColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: sel
                                            ? AppColors.primaryLime
                                            : Theme.of(context)
                                                .colorScheme
                                                .outline,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(opt.$2,
                                            style:
                                                const TextStyle(fontSize: 18)),
                                        const SizedBox(height: 2),
                                        Text(
                                          opt.$3,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: sel
                                                ? AppColors.primaryLime
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.xpBlue,
                        side: const BorderSide(color: AppColors.xpBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _sharedToCoach
                          ? null
                          : () {
                              final coachName = widget.state.shareWorkoutToCoach(
                                widget.workout,
                                rpe: _selectedRpe,
                              );
                              setState(() => _sharedToCoach = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Отчёт отправлен в «Импульс»: $coachName 💬'),
                                ),
                              );
                            },
                      icon: Icon(_sharedToCoach
                          ? Icons.check_circle_outline
                          : Icons.send_rounded),
                      label: Text(
                        _sharedToCoach
                            ? 'Отчёт отправлен тренеру ✓'
                            : 'Отправить отчёт тренеру в Импульс',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryLime,
                        foregroundColor: AppColors.darkBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        AppStrings.t(lang, 'done'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  const _StatBadge(
      {required this.icon, required this.color, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  _ConfettiPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      AppColors.primaryLime,
      AppColors.streakCoral,
      AppColors.xpBlue,
      AppColors.morningAmber,
    ];
    for (int i = 0; i < 30; i++) {
      final seed = i * 37.0;
      final x = ((seed * 19) % size.width);
      final y = ((progress * size.height + seed * 13) % size.height);
      final paint = Paint()..color = colors[i % colors.length].withAlpha(175);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * math.pi * 2 + i);
      canvas.drawRect(const Rect.fromLTWH(-4, -4, 8, 5), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => true;
}
