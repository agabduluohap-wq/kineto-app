import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_pose_camera_view.dart';

/// Экран «ИИ-Камера тренировок и VBT»:
/// Человек реально становится перед камерой (или загружает своё видео тренировки),
/// нейросеть MediaPipe (33 точки скелета) в реальном времени отслеживает его тело,
/// считает повторения, скорость (м/с), глубину приседа, углы и выводит Pro HUD / Карточку.
class AiVbtAnalyzerScreen extends StatefulWidget {
  final AppState state;
  final VbtExerciseType initialExercise;

  const AiVbtAnalyzerScreen({
    super.key,
    required this.state,
    this.initialExercise = VbtExerciseType.backSquat,
  });

  @override
  State<AiVbtAnalyzerScreen> createState() => _AiVbtAnalyzerScreenState();
}

class _AiVbtAnalyzerScreenState extends State<AiVbtAnalyzerScreen>
    with SingleTickerProviderStateMixin {
  late VbtExerciseType _exercise = widget.initialExercise;
  late VbtHudStyle _hudStyle = widget.initialExercise == VbtExerciseType.backSquat
      ? VbtHudStyle.editorialDepthCard
      : VbtHudStyle.proTelemetryHud;
  late double _weightKg = widget.initialExercise.defaultWeightKg;

  // Источник: true = Реальная живая камера / видео человека; false = Демо-превью
  bool _useLiveCamera = true;
  bool _isVideoFileMode = false;
  bool _mirrored = true;
  bool _rearCamera = false;
  bool _isPaused = false;
  bool _voiceRepsEnabled = true;

  final AiPoseCameraController _camCtrl = AiPoseCameraController();
  late LiveCameraPoseSnapshot _liveSnap =
      LiveCameraPoseSnapshot.initial(widget.initialExercise);
  int _lastAnnouncedReps = 0;

  // Контроллер используется ТОЛЬКО если пользователь сам переключился на «Демо»
  late final AnimationController _demoCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 11400),
  );

  @override
  void dispose() {
    _demoCtrl.dispose();
    super.dispose();
  }

  void _selectExercise(VbtExerciseType next) {
    HapticFeedback.selectionClick();
    setState(() {
      _exercise = next;
      _weightKg = next.defaultWeightKg;
      _lastAnnouncedReps = 0;
      _liveSnap = LiveCameraPoseSnapshot.initial(next);
      _hudStyle = next == VbtExerciseType.backSquat
          ? VbtHudStyle.editorialDepthCard
          : VbtHudStyle.proTelemetryHud;
    });
  }

  void _onLiveTelemetry(LiveCameraPoseSnapshot snap) {
    if (!mounted) return;
    if (snap.repsCount > _lastAnnouncedReps) {
      _lastAnnouncedReps = snap.repsCount;
      HapticFeedback.mediumImpact();
      SoundService.instance.playCountdownBeep();
      if (_voiceRepsEnabled) {
        VoiceService.instance.speak(
          '${snap.repsCount}',
          lang: widget.state.language,
        );
      }
    }
    setState(() => _liveSnap = snap);
  }

  void _switchSource(int idx) {
    HapticFeedback.selectionClick();
    if (idx == 0) {
      // Живая камера
      _demoCtrl.stop();
      setState(() {
        _useLiveCamera = true;
        _isVideoFileMode = false;
        _isPaused = false;
        _lastAnnouncedReps = 0;
        _liveSnap = LiveCameraPoseSnapshot.initial(_exercise);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _camCtrl.restartCamera();
      });
    } else if (idx == 1) {
      // Загрузить своё видео тренировки
      _demoCtrl.stop();
      setState(() {
        _useLiveCamera = true;
        _isVideoFileMode = true;
        _isPaused = false;
        _lastAnnouncedReps = 0;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _camCtrl.pickVideoFile();
      });
    } else {
      // Демо-превью (без камеры)
      setState(() {
        _useLiveCamera = false;
        _isVideoFileMode = false;
        _isPaused = false;
      });
      _demoCtrl.repeat();
    }
  }

  void _togglePause() {
    HapticFeedback.selectionClick();
    setState(() => _isPaused = !_isPaused);
    if (_useLiveCamera) {
      _camCtrl.setPaused(_isPaused);
    } else {
      if (_isPaused) {
        _demoCtrl.stop();
      } else {
        _demoCtrl.repeat();
      }
    }
  }

  void _saveCurrentSet(VbtRepTelemetry current, int repsCount) {
    HapticFeedback.mediumImpact();
    final safeReps = math.max(1, repsCount);
    widget.state.recordVbtSession(
      exercise: _exercise,
      weightKg: _weightKg,
      reps: safeReps,
      avgScore: current.score,
      peakVelocityMs: current.peakSpeedMs,
      velocityLossPct: current.velocityLossPct,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '⚡ «${_exercise.title}» ($safeReps повт.${_weightKg > 0 ? ' • ${_weightKg.round()} кг' : ''}) сохранено в Дневник (+20 XP)!',
        ),
      ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final int sourceIndex = !_useLiveCamera ? 2 : (_isVideoFileMode ? 1 : 0);

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📷 ИИ-Камера тренировок',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            Text(
              'Живой скелет • Счёт повторений • VBT м/с',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondaryDark),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _voiceRepsEnabled ? 'Озвучка повторений вкл' : 'Озвучка выкл',
            onPressed: () =>
                setState(() => _voiceRepsEnabled = !_voiceRepsEnabled),
            icon: Icon(
              _voiceRepsEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: _voiceRepsEnabled ? AppColors.primaryLime : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              showCheckmark: false,
              label: Text(
                _hudStyle == VbtHudStyle.proTelemetryHud
                    ? 'Pro HUD'
                    : 'Карточка',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              selected: true,
              selectedColor: AppColors.primaryLime.withAlpha(42),
              onSelected: (_) {
                HapticFeedback.selectionClick();
                setState(() {
                  _hudStyle = _hudStyle == VbtHudStyle.proTelemetryHud
                      ? VbtHudStyle.editorialDepthCard
                      : VbtHudStyle.proTelemetryHud;
                });
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Переключатель источника: 📷 Живая камера | 🎞️ Моё видео | 🤖 Демо
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  _SourcePill(
                    label: '📷 Живая камера',
                    selected: sourceIndex == 0,
                    onTap: () => _switchSource(0),
                  ),
                  _SourcePill(
                    label: '🎞️ Моё видео',
                    selected: sourceIndex == 1,
                    onTap: () => _switchSource(1),
                  ),
                  _SourcePill(
                    label: '🤖 Демо',
                    selected: sourceIndex == 2,
                    onTap: () => _switchSource(2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Выбор упражнения (6 режимов для дома и зала!)
            SizedBox(
              height: 66,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: VbtExerciseType.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final ex = VbtExerciseType.values[idx];
                  final sel = ex == _exercise;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _selectExercise(ex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primaryLime : surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: sel ? Colors.transparent : border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(ex.emoji, style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 2),
                          Text(
                            ex.shortLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: sel ? AppColors.darkBg : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),

            // Строка рабочего веса штанги (для силовых) + рост для калибровки см/м/с
            if (_exercise.usesBarbellWeight) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    const Text('⚖️', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Вес штанги / отягощения',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Калибровка ИИ по твоему росту: ${widget.state.heightCm.round()} см',
                            style: TextStyle(fontSize: 10.5, color: secondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => setState(
                        () => _weightKg = (_weightKg - 5).clamp(0.0, 260.0),
                      ),
                      icon: const Icon(Icons.remove_rounded, size: 18),
                      visualDensity: VisualDensity.compact,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${_weightKg.round()} кг',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => setState(
                        () => _weightKg = (_weightKg + 5).clamp(0.0, 260.0),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            // ОСНОВНОЙ ЭКРАН: ЖИВАЯ КАМЕРА + ТЕЛЕМЕТРИЯ (или Демо если выбрано «Демо»)
            if (_useLiveCamera)
              _buildLiveCameraWorkspace(surface: surface, border: border)
            else
              _buildDemoWorkspace(surface: surface, border: border),

            // История сохранённых ИИ-тренировок
            if (widget.state.vbtHistory.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'История ИИ-тренировок на камеру',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              for (final rec in widget.state.vbtHistory.take(5))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLime.withAlpha(32),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${rec.avgScore}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryLime,
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${rec.exerciseName} • ${rec.reps} повт.${rec.weightKg > 0 ? ' • ${rec.weightKg.round()} кг' : ''}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Пик ${rec.peakVelocityMs.toStringAsFixed(2)} м/с • ${rec.dateLabel}',
                              style: TextStyle(fontSize: 11.5, color: secondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLiveCameraWorkspace({
    required Color surface,
    required Color border,
  }) {
    final tel = _liveSnap.telemetry;
    final refCurve = VbtKinematicsEngine.buildCurveSamples(_exercise, 1, 1.0);
    final liveCurve = _liveSnap.curveSamples;

    final cameraStage = Container(
      height: 390,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0B111D),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _liveSnap.personDetected
              ? AppColors.primaryLime.withAlpha(170)
              : const Color(0xFF2B3D5A),
          width: _liveSnap.personDetected ? 2.0 : 1.2,
        ),
      ),
      child: Stack(
        children: [
          // Реальная видеокамера пользователя + MediaPipe AI Canvas поверх неё!
          Positioned.fill(
            child: AiPoseCameraView(
              exercise: _exercise,
              userHeightCm: widget.state.heightCm,
              mirrored: _mirrored,
              rearCamera: _rearCamera,
              paused: _isPaused,
              controller: _camCtrl,
              onTelemetry: _onLiveTelemetry,
            ),
          ),

          // Верхняя строка статусов камеры
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(175),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: _liveSnap.personDetected
                          ? AppColors.primaryLime
                          : Colors.white30,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _liveSnap.status == 'error'
                              ? AppColors.streakCoral
                              : _liveSnap.personDetected
                                  ? AppColors.primaryLime
                                  : AppColors.morningAmber,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _liveSnap.personDetected
                            ? 'AI LIVE • СКЕЛЕТ ЗАХВАЧЕН'
                            : _liveSnap.status == 'loading_ai'
                                ? 'ЗАГРУЗКА ИИ-МОДЕЛИ…'
                                : _liveSnap.status == 'loading_camera'
                                    ? 'ВКЛЮЧЕНИЕ КАМЕРЫ…'
                                    : 'ВСТАНЬ В КАДР',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Большой живой счётчик повторений прямо поверх камеры!
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'ПОВТ: ${_liveSnap.repsCount}',
                    style: const TextStyle(
                      color: AppColors.darkBg,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Сообщение об ошибке камеры (если отказали в доступе или камеры нет)
          if (_liveSnap.status == 'error')
            Positioned.fill(
              child: Container(
                color: Colors.black.withAlpha(205),
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.videocam_off_rounded,
                      size: 46,
                      color: AppColors.morningAmber,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _liveSnap.errorMessage ?? 'Нет доступа к камере',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _camCtrl.restartCamera(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Включить камеру'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _switchSource(1),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.video_library_rounded, size: 18),
                          label: const Text('Загрузить видео'),
                        ),
                        TextButton(
                          onPressed: () => _switchSource(2),
                          child: const Text('Посмотреть Демо'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

          // Вердикт параллели приседа / глубины отжиманий прямо поверх живого видео!
          if (_liveSnap.personDetected && tel.isAtBottomVerdict)
            Positioned(
              left: 12,
              right: 12,
              bottom: 54,
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(238),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          tel.parallelMet ? 'глубина отличная!' : 'опустись чуть ниже',
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tel.parallelMet
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            tel.parallelMet
                                ? 'ЦЕЛЬ: ДОСТИГНУТА'
                                : 'ЕЩЁ НИЖЕ',
                            style: TextStyle(
                              color: tel.parallelMet
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB45309),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    for (final cue in tel.verdictCues)
                      Text(
                        '• $cue',
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // Нижняя панель кнопок управления прямо на камере (Зеркало / Камера / Сброс / Видео)
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Row(
              children: [
                _CamMiniBtn(
                  icon: _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  label: _isPaused ? 'Пуск' : 'Пауза',
                  onTap: _togglePause,
                ),
                const SizedBox(width: 6),
                if (!_isVideoFileMode) ...[
                  _CamMiniBtn(
                    icon: Icons.flip_rounded,
                    label: _mirrored ? 'Зерк.' : 'Обыч.',
                    onTap: () => setState(() => _mirrored = !_mirrored),
                  ),
                  const SizedBox(width: 6),
                  _CamMiniBtn(
                    icon: Icons.cameraswitch_rounded,
                    label: _rearCamera ? 'Задн.' : 'Фронт.',
                    onTap: () => setState(() => _rearCamera = !_rearCamera),
                  ),
                ] else
                  _CamMiniBtn(
                    icon: Icons.video_file_rounded,
                    label: 'Другое видео',
                    onTap: () => _camCtrl.pickVideoFile(),
                  ),
                const Spacer(),
                _CamMiniBtn(
                  icon: Icons.restart_alt_rounded,
                  label: 'Сброс',
                  onTap: () {
                    _camCtrl.resetReps();
                    setState(() {
                      _lastAnnouncedReps = 0;
                      _liveSnap = LiveCameraPoseSnapshot.initial(_exercise);
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final telemetryPanel = _hudStyle == VbtHudStyle.proTelemetryHud
        ? _ProTelemetryHudPanel(
            exercise: _exercise,
            telemetry: tel,
            refCurve: refCurve,
            liveCurve: liveCurve,
            isLiveCamera: true,
          )
        : _EditorialSquatDepthCard(
            exercise: _exercise,
            telemetry: tel,
            refCurve: refCurve,
            liveCurve: liveCurve,
            isLiveCamera: true,
          );

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final isWide = constraints.maxWidth >= 740;
        return Column(
          children: [
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 11, child: cameraStage),
                  const SizedBox(width: 12),
                  Expanded(flex: 9, child: telemetryPanel),
                ],
              )
            else ...[
              cameraStage,
              const SizedBox(height: 12),
              telemetryPanel,
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _saveCurrentSet(tel, _liveSnap.repsCount),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryLime,
                  foregroundColor: AppColors.darkBg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_circle_rounded),
                label: Text(
                  _liveSnap.repsCount > 0
                      ? 'Завершить подход (${_liveSnap.repsCount} повт.) и сохранить (+20 XP)'
                      : 'Сохранить разбор техники в Дневник (+20 XP)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDemoWorkspace({
    required Color surface,
    required Color border,
  }) {
    return AnimatedBuilder(
      animation: _demoCtrl,
      builder: (context, _) {
        final totalVal = _demoCtrl.value * 3.0;
        final repIdx = totalVal.floor().clamp(0, 2) + 1;
        final repT = (totalVal - (repIdx - 1)).clamp(0.0, 1.0);
        final tel = VbtKinematicsEngine.evaluate(
          exercise: _exercise,
          repIndex: repIdx,
          t: repT,
          weightKg: _weightKg,
        );
        final refCurve = VbtKinematicsEngine.buildCurveSamples(_exercise, 1, 1.0);
        final liveCurve =
            VbtKinematicsEngine.buildCurveSamples(_exercise, repIdx, repT);

        final demoStage = Container(
          height: 310,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF0E1525),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF2B3D5A)),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _DemoSkeletonPainter(
                    exercise: _exercise,
                    telemetry: tel,
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(160),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    '🤖 ДЕМО-ПРЕВЬЮ • НАЖМИ «📷 ЖИВАЯ КАМЕРА» ДЛЯ РЕАЛЬНОЙ ТРЕНИРОВКИ',
                    style: TextStyle(
                      color: AppColors.primaryLime,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        final telemetryPanel = _hudStyle == VbtHudStyle.proTelemetryHud
            ? _ProTelemetryHudPanel(
                exercise: _exercise,
                telemetry: tel,
                refCurve: refCurve,
                liveCurve: liveCurve,
                isLiveCamera: false,
              )
            : _EditorialSquatDepthCard(
                exercise: _exercise,
                telemetry: tel,
                refCurve: refCurve,
                liveCurve: liveCurve,
                isLiveCamera: false,
              );

        return Column(
          children: [
            demoStage,
            const SizedBox(height: 12),
            telemetryPanel,
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _switchSource(0),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: AppColors.darkBg,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.videocam_rounded),
              label: const Text(
                'Включить мою живую камеру',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SourcePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SourcePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLime : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: selected ? AppColors.darkBg : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _CamMiniBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CamMiniBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(175),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// PATTERN A: DARK GLASSMORPHIC PRO TELEMETRY HUD
// =============================================================================

class _ProTelemetryHudPanel extends StatelessWidget {
  final VbtExerciseType exercise;
  final VbtRepTelemetry telemetry;
  final List<double> refCurve;
  final List<double> liveCurve;
  final bool isLiveCamera;

  const _ProTelemetryHudPanel({
    required this.exercise,
    required this.telemetry,
    required this.refCurve,
    required this.liveCurve,
    required this.isLiveCamera,
  });

  @override
  Widget build(BuildContext context) {
    final phases = exercise.phaseNames;
    final dirLabel = telemetry.direction > 0
        ? '▲ движение вверх'
        : telemetry.direction < 0
            ? '▼ движение вниз'
            : '● статика / пауза';
    final dirColor = telemetry.direction > 0
        ? AppColors.primaryLime
        : telemetry.direction < 0
            ? const Color(0xFF38BDF8)
            : Colors.white70;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF101726),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF26344D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.englishCode,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      isLiveCamera
                          ? '${exercise.cameraAngleLabel} • повт: ${telemetry.repIndex}'
                          : '${exercise.cameraAngleLabel}, демо ${telemetry.repIndex}/3',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${telemetry.score}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                  const Text(
                    '/100',
                    style: TextStyle(
                      color: Color(0xFF38BDF8),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Фазы движения
          Row(
            children: List.generate(phases.length, (i) {
              final active = i == telemetry.activePhaseIndex;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i == phases.length - 1 ? 0 : 4),
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFF2563EB)
                        : Colors.white.withAlpha(14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    phases[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? Colors.white : Colors.white60,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          // Оценки последних повторений
          Row(
            children: [0, 1, 2].map((idx) {
              final hasScore = idx < telemetry.recentRepScores.length;
              final sc = hasScore ? telemetry.recentRepScores[idx] : null;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: idx == 2 ? 0 : 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: hasScore
                        ? const Color(0xFF1E3A5F)
                        : Colors.white.withAlpha(10),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: hasScore
                          ? const Color(0xFF38BDF8)
                          : Colors.white12,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'повт ${idx + 1}',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        sc != null ? '$sc' : '—',
                        style: TextStyle(
                          color: sc != null ? Colors.white : Colors.white38,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),

          // Живой график движения
          const Text(
            'Живой график траектории и амплитуды',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: CustomPaint(
              painter: _VbtSparklinePainter(
                refCurve: refCurve,
                liveCurve: liveCurve,
                lineColor: const Color(0xFF38BDF8),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // VBT Скорость м/с
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                telemetry.velocityMs.toStringAsFixed(2),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'м/с',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    dirLabel,
                    style: TextStyle(
                      color: dirColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Пик: ${telemetry.peakSpeedMs.toStringAsFixed(2)} м/с • Потеря: ${telemetry.velocityLossPct.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          const Text(
            'LIVE БИОМЕХАНИКА (ТВОИ СУСТАВЫ)',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          for (final m in telemetry.liveMetrics)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  if (m.pinNumber != null)
                    Container(
                      width: 18,
                      height: 18,
                      margin: const EdgeInsets.only(right: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: m.isWarning
                            ? AppColors.morningAmber
                            : AppColors.primaryLime,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${m.pinNumber}',
                        style: const TextStyle(
                          color: Color(0xFF0A0F1A),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 25),
                  Expanded(
                    child: Text(
                      m.label,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    m.value,
                    style: TextStyle(
                      color: m.isWarning ? AppColors.morningAmber : Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 10),
          const Text(
            'ПРОВЕРКИ ТЕХНИКИ',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 5),
          for (final chk in telemetry.repChecks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(
                children: [
                  Icon(
                    chk.status == 'ok'
                        ? Icons.check_circle_rounded
                        : chk.status == 'warn'
                            ? Icons.warning_amber_rounded
                            : Icons.schedule_rounded,
                    size: 15,
                    color: chk.status == 'ok'
                        ? AppColors.primaryLime
                        : chk.status == 'warn'
                            ? AppColors.streakCoral
                            : Colors.white38,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      chk.label,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    chk.detail,
                    style: TextStyle(
                      color: chk.status == 'warn'
                          ? AppColors.streakCoral
                          : Colors.white54,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// PATTERN B: LIGHT EDITORIAL SQUAT DEPTH & STICKING POINT CARD
// =============================================================================

class _EditorialSquatDepthCard extends StatelessWidget {
  final VbtExerciseType exercise;
  final VbtRepTelemetry telemetry;
  final List<double> refCurve;
  final List<double> liveCurve;
  final bool isLiveCamera;

  const _EditorialSquatDepthCard({
    required this.exercise,
    required this.telemetry,
    required this.refCurve,
    required this.liveCurve,
    required this.isLiveCamera,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: telemetry.activePhaseIndex == 2
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  telemetry.phaseBadge,
                  style: TextStyle(
                    color: telemetry.activePhaseIndex == 2
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF0369A1),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${telemetry.velocityMs.toStringAsFixed(2)} м/с',
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _EditorialKpi(
                  label: 'ГЛУБИНА',
                  value: '${telemetry.barDepthCm.round()} см',
                ),
              ),
              Expanded(
                child: _EditorialKpi(
                  label: exercise == VbtExerciseType.backSquat
                      ? 'ДО ПАРАЛЛЕЛИ'
                      : 'СКОРОСТЬ',
                  value: exercise == VbtExerciseType.backSquat
                      ? '${telemetry.degreesToParallel.round()}°'
                      : '${telemetry.velocityMs.toStringAsFixed(2)} м/с',
                ),
              ),
              Expanded(
                child: _EditorialKpi(
                  label: isLiveCamera ? 'ПОВТОРЕНИЯ' : 'ОЦЕНКА',
                  value: isLiveCamera
                      ? '${telemetry.repIndex}'
                      : '${telemetry.score}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 104,
            width: double.infinity,
            child: CustomPaint(
              painter: _EditorialDepthCurvePainter(
                refCurve: refCurve,
                liveCurve: liveCurve,
                showStickingPoint: exercise == VbtExerciseType.backSquat,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialKpi extends StatelessWidget {
  final String label;
  final String value;

  const _EditorialKpi({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

class _VbtSparklinePainter extends CustomPainter {
  final List<double> refCurve;
  final List<double> liveCurve;
  final Color lineColor;

  _VbtSparklinePainter({
    required this.refCurve,
    required this.liveCurve,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      Paint()..color = Colors.white.withAlpha(10),
    );
    if (liveCurve.length < 2) return;
    final path = Path();
    Offset lastPt = Offset.zero;
    for (int i = 0; i < liveCurve.length; i++) {
      final x = (i / math.max(1, liveCurve.length - 1)) * (size.width - 12) + 6;
      final y = size.height - 6 - liveCurve[i] * (size.height - 12);
      lastPt = Offset(x, y);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(lastPt, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _VbtSparklinePainter old) => true;
}

class _EditorialDepthCurvePainter extends CustomPainter {
  final List<double> refCurve;
  final List<double> liveCurve;
  final bool showStickingPoint;

  _EditorialDepthCurvePainter({
    required this.refCurve,
    required this.liveCurve,
    required this.showStickingPoint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final parallelY = 14 + 0.80 * (size.height - 28);
    final dashPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 1.2;
    for (double x = 8; x < size.width - 8; x += 10) {
      canvas.drawLine(Offset(x, parallelY), Offset(x + 5, parallelY), dashPaint);
    }

    final parText = TextPainter(
      text: const TextSpan(
        text: 'параллель',
        style: TextStyle(
          color: Color(0xFF64748B),
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    parText.paint(canvas, Offset(size.width - parText.width - 8, parallelY - 14));

    if (liveCurve.length >= 2) {
      final path = Path();
      Offset lastPt = Offset.zero;
      for (int i = 0; i < liveCurve.length; i++) {
        final x = 8 + (i / math.max(1, liveCurve.length - 1)) * (size.width - 16);
        final y = 14 + liveCurve[i] * (size.height - 28);
        lastPt = Offset(x, y);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF0F172A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(lastPt, 5, Paint()..color = const Color(0xFF0284C7));
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialDepthCurvePainter old) => true;
}

class _DemoSkeletonPainter extends CustomPainter {
  final VbtExerciseType exercise;
  final VbtRepTelemetry telemetry;

  _DemoSkeletonPainter({required this.exercise, required this.telemetry});

  @override
  void paint(Canvas canvas, Size size) {
    final floorY = size.height - 30;
    final cx = size.width * 0.5;
    final depthRatio = (telemetry.barDepthCm / 57.0).clamp(0.0, 1.0);
    final ankle = Offset(cx + 6, floorY);
    final knee = Offset(cx + 26 * depthRatio + 4, floorY - 64 + 8 * depthRatio);
    final hip = Offset(cx - 34 * depthRatio - 4, floorY - 126 + 60 * depthRatio);
    final sh = Offset(hip.dx + 18 * depthRatio + 4, hip.dy - 72 + 12 * depthRatio);

    final bone = Paint()
      ..color = AppColors.primaryLime
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(ankle, knee, bone);
    canvas.drawLine(knee, hip, bone);
    canvas.drawLine(hip, sh, bone);
    canvas.drawCircle(sh, 13, Paint()..color = const Color(0xFF38BDF8));
  }

  @override
  bool shouldRepaint(covariant _DemoSkeletonPainter old) =>
      old.telemetry.phaseProgress != telemetry.phaseProgress;
}
