import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_media_view.dart';
import 'ai_vbt_analyzer_screen.dart';
import 'coach_plan_builder_screen.dart';
import 'kineto_pro_screen.dart';
import 'kz_gyms_screen.dart';
import 'workout_player_screen.dart';

class WorkoutsScreen extends StatefulWidget {
  final AppState state;
  final ValueNotifier<int>? tabNotifier;

  const WorkoutsScreen({
    super.key,
    required this.state,
    this.tabNotifier,
  });

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  int _localTab = 0; // 0 = Программы, 1 = База 1050+, 2 = 30 дней, 3 = Залы РК

  int get _tab => widget.tabNotifier?.value ?? _localTab;
  set _tab(int value) => _setTab(value);

  void _setTab(int value) {
    if (widget.tabNotifier != null) {
      widget.tabNotifier!.value = value;
    }
    setState(() => _localTab = value);
  }

  void _onExternalTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.tabNotifier?.addListener(_onExternalTabChanged);
  }

  @override
  void dispose() {
    widget.tabNotifier?.removeListener(_onExternalTabChanged);
    super.dispose();
  }
  String _selectedSport = 'Все';
  String _selectedLevel = 'Все';
  String _selectedEquip = 'Все';
  String _searchQuery = '';
  int _selectedChallengeIdx = 0;

  final List<String> _levels = ['Все', 'Новичок', 'Средний', 'Продвинутый'];
  final Set<String> _customSelectedIds = {};

  // Мемоизация фильтрации каталогов (исключает повторный скан 1200+ упражнений на каждом клике!)
  String _lastProgKey = '';
  List<WorkoutItem> _cachedFilteredPrograms = const [];
  String _lastLibKey = '';
  List<LibraryExercise> _cachedFilteredLibrary = const [];

  List<WorkoutItem> _getFilteredPrograms() {
    final key = '$_selectedSport|$_selectedLevel|$_selectedEquip';
    if (key == _lastProgKey) return _cachedFilteredPrograms;
    _lastProgKey = key;
    _cachedFilteredPrograms = sampleWorkouts.where((w) {
      final sportOk = _selectedSport == 'Все' || w.sport == _selectedSport;
      final levelOk = _selectedLevel == 'Все' || w.level == _selectedLevel;
      final equipOk = _selectedEquip == 'Все' || w.equipment == _selectedEquip;
      return sportOk && levelOk && equipOk;
    }).toList();
    return _cachedFilteredPrograms;
  }

  List<LibraryExercise> _getFilteredLibrary() {
    final key = '$_selectedSport|$_selectedLevel|$_selectedEquip|$_searchQuery';
    if (key == _lastLibKey) return _cachedFilteredLibrary;
    _lastLibKey = key;
    _cachedFilteredLibrary = fullExerciseLibrary.where((item) {
      final sportOk = _selectedSport == 'Все' || item.sport == _selectedSport;
      final levelOk = _selectedLevel == 'Все' || item.level == _selectedLevel;
      final equipOk = _selectedEquip == 'Все' || item.equipment == _selectedEquip;
      final queryOk = _searchQuery.isEmpty ||
          item.exercise.name.toLowerCase().contains(_searchQuery) ||
          item.exercise.targetMuscles
              .any((m) => m.toLowerCase().contains(_searchQuery));
      return sportOk && levelOk && equipOk && queryOk;
    }).toList();
    return _cachedFilteredLibrary;
  }

  Widget _locationChip(String key, String label, IconData icon) {
    final selected = _selectedEquip == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        showCheckmark: false,
        avatar: Icon(
          icon,
          size: 16,
          color: selected ? AppColors.darkBg : AppColors.xpBlue,
        ),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.darkBg : null,
          ),
        ),
        selected: selected,
        selectedColor: AppColors.xpBlue,
        onSelected: (_) {
          HapticFeedback.selectionClick();
          setState(() => _selectedEquip = key);
        },
      ),
    );
  }

  void _saveCustomWorkoutDialog() {
    if (!widget.state.canSaveMoreCustomWorkouts) {
      openKinetoProScreen(
        context,
        widget.state,
        reason:
            'В бесплатной версии доступна 1 сохранённая тренировка. В Kineto PRO — безлимит шаблонов и дневник зала!',
      );
      return;
    }
    final chosen = fullExerciseLibrary
        .where((e) => _customSelectedIds.contains(e.exercise.id))
        .map((e) => e.exercise)
        .toList();
    if (chosen.isEmpty) return;

    final ctrl = TextEditingController(
      text: 'Моя тренировка (${chosen.length} упр.)',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сохранить тренировку'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Название шаблона',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryLime,
              foregroundColor: AppColors.darkBg,
            ),
            onPressed: () {
              final title = ctrl.text.trim().isEmpty
                  ? 'Моя тренировка'
                  : ctrl.text.trim();
              final customWorkout = WorkoutItem(
                id: 'wk_custom_${DateTime.now().millisecondsSinceEpoch}',
                title: title,
                sport: _selectedSport == 'Все' ? 'Функционал' : _selectedSport,
                slot: widget.state.selectedSlot,
                level: _selectedLevel == 'Все'
                    ? widget.state.userLevel
                    : _selectedLevel,
                goal: widget.state.userGoal,
                equipment: 'Дома',
                rounds: 3,
                roundRestSec: 45,
                calories: chosen.length * 45,
                xpReward: chosen.length * 15,
                icon: Icons.bolt,
                exercises: chosen,
              );
              widget.state.saveCustomWorkout(customWorkout);
              Navigator.pop(ctx);
              setState(() {
                _customSelectedIds.clear();
                _tab = 0;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Сохранено: $title')),
              );
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _startCustomWorkout() {
    final chosen = fullExerciseLibrary
        .where((e) => _customSelectedIds.contains(e.exercise.id))
        .map((e) => e.exercise)
        .toList();
    if (chosen.isEmpty) return;

    final customWorkout = WorkoutItem(
      id: 'wk_custom_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Своя тренировка (${chosen.length} упр.)',
      sport: _selectedSport == 'Все' ? 'Функционал' : _selectedSport,
      slot: widget.state.selectedSlot,
      level: _selectedLevel == 'Все' ? widget.state.userLevel : _selectedLevel,
      goal: widget.state.userGoal,
      equipment: 'Дома',
      rounds: 3,
      roundRestSec: 45,
      calories: chosen.length * 45,
      xpReward: chosen.length * 15,
      icon: Icons.bolt,
      exercises: chosen,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutPreviewScreen(
          workout: customWorkout,
          state: widget.state,
        ),
      ),
    );
  }

  void _showExerciseDetail(LibraryExercise item) {
    final adapted = item.exercise.adaptForInjuries(widget.state.injuries);
    showDetailedExerciseGuideSheet(
      context,
      exercise: adapted,
      sport: item.sport,
      gender: widget.state.gender,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final totalLibCount = fullExerciseLibrary.length;
    final gender = widget.state.gender;

    return SafeArea(
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Заголовок + быстрый переключатель Мужской / Женский
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Row(
                  children: [
                    Text(
                      AppStrings.t(lang, 'nav_workouts'),
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AiVbtAnalyzerScreen(
                              state: widget.state,
                            ),
                          ),
                        );
                      },
                      tooltip: 'ИИ-Биомеханика и VBT штанги',
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF38BDF8).withAlpha(36),
                        foregroundColor: const Color(0xFF38BDF8),
                      ),
                      icon: const Icon(Icons.biotech_rounded, size: 20),
                    ),
                    const SizedBox(width: 6),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: const [
                        ButtonSegment(value: 'male', label: Text('Муж.')),
                        ButtonSegment(value: 'female', label: Text('Жен.')),
                      ],
                      selected: {gender},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        widget.state.setGender(s.first);
                      },
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        label: Text('Программы', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('База', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: 2,
                        label: Text('30д', style: TextStyle(fontSize: 12)),
                      ),
                      ButtonSegment(
                        value: 3,
                        label: Text('Залы РК', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (s) => _setTab(s.first),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (_tab == 0 || _tab == 1) ...[
                if (_tab == 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _searchQuery = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Поиск среди $totalLibCount упражнений...',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),

                // Фото-галерея разделов спорта (с фото атлетов под выбранный пол!)
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: allSportsList.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final isAll = i == 0;
                      final sport = isAll ? 'Все' : allSportsList[i - 1];
                      final selected = _selectedSport == sport;
                      final visual = isAll
                          ? SportMedia.of(
                              gender == 'female' ? 'Функционал' : 'Силовые')
                          : SportMedia.of(sport);
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedSport = sport);
                        },
                        child: Container(
                          width: 118,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryLime
                                  : Theme.of(context).colorScheme.outline,
                              width: selected ? 2.2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                visual.imageForGender(gender),
                                fit: BoxFit.cover,
                                cacheWidth: 260,
                                filterQuality: FilterQuality.low,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => Container(
                                  color: visual.accentColor.withAlpha(60),
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withAlpha(45),
                                      Colors.black.withAlpha(205),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (selected)
                                      Container(
                                        width: 18,
                                        height: 3,
                                        margin:
                                            const EdgeInsets.only(bottom: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryLime,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                    Text(
                                      isAll ? 'Все виды' : sport,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? AppColors.primaryLime
                                            : Colors.white,
                                      ),
                                    ),
                                  ],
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

                // Удобный выбор места тренировки: Везде / Без инвентаря / Дома / В зале
                SizedBox(
                  height: 38,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    children: [
                      _locationChip('Все', 'Все места', Icons.apps_rounded),
                      _locationChip('Без инвентаря', 'Без инвентаря', Icons.accessibility_new_rounded),
                      _locationChip('Дома', 'Дома', Icons.home_rounded),
                      _locationChip('Зал', 'В зале', Icons.fitness_center_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Фильтр по уровню
                SizedBox(
                  height: 34,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    children: _levels.map((lvl) {
                      final selected = _selectedLevel == lvl;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            lvl == 'Все' ? 'Все уровни' : lvl,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected ? AppColors.darkBg : null,
                            ),
                          ),
                          selected: selected,
                          selectedColor: AppColors.streakCoral,
                          onSelected: (_) =>
                              setState(() => _selectedLevel = lvl),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              if (_tab == 0) _buildProgramsList(lang, gender),
              if (_tab == 1) _buildExerciseLibraryList(),
              if (_tab == 2) _buildChallengesTab(),
              if (_tab == 3) Expanded(child: KzGymsView(state: widget.state)),
            ],
          ),

          if (_tab == 1 && _customSelectedIds.isNotEmpty)
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
              child: Row(
                children: [
                  SizedBox(
                    height: 56,
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _saveCustomWorkoutDialog,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: Text(AppStrings.t(lang, 'save_template')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryLime,
                          foregroundColor: AppColors.darkBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: _startCustomWorkout,
                        icon: const Icon(Icons.play_arrow_rounded, size: 26),
                        label: Text(
                          '${AppStrings.t(lang, 'start')} (${_customSelectedIds.length})',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _openWorkoutChecked(WorkoutItem w) {
    if (widget.state.isWorkoutProLocked(w)) {
      openKinetoProScreen(
        context,
        widget.state,
        reason: w.id.startsWith('lfk_')
            ? 'Расширенные протоколы восстановления и ЛФК-комплексы доступны в Kineto PRO.'
            : (w.id.startsWith('camp_')
                ? 'Профильные сборы (Бокс, Дзюдо, MMA) доступны в Kineto PRO.'
                : 'PRO-уровень тренировок открывается в Kineto PRO. Базовые программы (Новичок / Средний) — всегда бесплатно!'),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutPreviewScreen(
          workout: w,
          state: widget.state,
        ),
      ),
    );
  }

  Widget _buildProgramsList(String lang, String gender) {
    final savedCustoms = widget.state.customWorkouts;
    final coachPlans = widget.state.coachPlans;
    final lfkList = ProCatalogExtras.lfkRecoveryProtocols;
    final campsList = ProCatalogExtras.proCombatCamps;
    final showProShowcases = _selectedLevel == 'Все' || _selectedLevel == 'Продвинутый';
    final hasHeaderBlock = savedCustoms.isNotEmpty ||
        coachPlans.isNotEmpty ||
        widget.state.isCoachMode ||
        showProShowcases;
    final filtered = _getFilteredPrograms();

    return Expanded(
      child: (filtered.isEmpty && !hasHeaderBlock)
          ? const Center(child: Text('Нет программ по выбранным фильтрам'))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              addAutomaticKeepAlives: false,
              cacheExtent: 350,
              itemCount: filtered.length + (hasHeaderBlock ? 1 : 0),
              itemBuilder: (context, rawIndex) {
                if (hasHeaderBlock && rawIndex == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.state.isCoachMode) ...[
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLime,
                              foregroundColor: AppColors.darkBg,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CoachPlanBuilderScreen(
                                      state: widget.state),
                                ),
                              );
                            },
                            icon: const Icon(Icons.assignment_add),
                            label: const Text(
                              'Составить индивидуальный план ученику',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (coachPlans.isNotEmpty) ...[
                        const Row(
                          children: [
                            Icon(Icons.workspace_premium_rounded,
                                size: 19, color: AppColors.primaryLime),
                            SizedBox(width: 6),
                            Text(
                              'Индивидуальные планы от тренера',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...coachPlans.map((plan) => Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                plan.title,
                                                style: const TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              Text(
                                                'Тренер: ${plan.coachName} • Для: ${plan.studentName} • Цель: ${plan.goal}',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.xpBlue,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Удалить план',
                                          icon: const Icon(
                                              Icons.delete_outline,
                                              size: 19,
                                              color: AppColors.streakCoral),
                                          onPressed: () => widget.state
                                              .deleteCoachPlan(plan.id),
                                        ),
                                      ],
                                    ),
                                    if (plan.notes.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '💬 ${plan.notes}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondaryDark,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: plan.progress,
                                        minHeight: 6,
                                        backgroundColor: AppColors.darkBorder,
                                        color: AppColors.primaryLime,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: plan.days
                                          .asMap()
                                          .entries
                                          .map((entry) {
                                        final dIdx = entry.key;
                                        final day = entry.value;
                                        final done = plan.completedDayIndices
                                            .contains(dIdx);
                                        return ActionChip(
                                          avatar: Icon(
                                            done
                                                ? Icons.check_circle_rounded
                                                : Icons.play_circle_outline,
                                            size: 17,
                                            color: done
                                                ? AppColors.primaryLime
                                                : AppColors.xpBlue,
                                          ),
                                          label: Text(
                                            '${day.dayLabel}: ${day.title}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: () {
                                            final wk = widget.state
                                                .buildWorkoutFromCoachPlanDay(
                                                    plan, dIdx);
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    WorkoutPreviewScreen(
                                                  workout: wk,
                                                  state: widget.state,
                                                  coachPlanId: plan.id,
                                                  coachPlanDayIndex: dIdx,
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                            )),
                        const SizedBox(height: 6),
                      ],
                      if (savedCustoms.isNotEmpty) ...[
                        Text(
                          AppStrings.t(lang, 'my_workouts'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        ...savedCustoms.map((cw) => Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0x28C8FF00),
                                  child: Icon(Icons.bolt,
                                      color: AppColors.primaryLime),
                                ),
                                title: Text(cw.title,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                subtitle: Text(
                                    '${cw.durationMin} ${AppStrings.t(lang, 'min')} • ${cw.exercises.length} упр. • +${cw.xpReward} XP'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.streakCoral),
                                  onPressed: () =>
                                      widget.state.deleteCustomWorkout(cw.id),
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => WorkoutPreviewScreen(
                                        workout: cw,
                                        state: widget.state,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            )),
                        const SizedBox(height: 10),
                      ],
                      // Профильные сборы (Бокс, Дзюдо, MMA) — Kineto PRO
                      if (showProShowcases &&
                          campsList.isNotEmpty &&
                          (_selectedSport == 'Все' ||
                              _selectedSport == 'Бокс' ||
                              _selectedSport == 'Дзюдо' ||
                              _selectedSport == 'MMA')) ...[
                        Row(
                          children: [
                            const Icon(Icons.military_tech_rounded,
                                size: 19, color: Color(0xFFFFD700)),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Профильные сборы (Бокс • Дзюдо • MMA)',
                                style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD700),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'PRO',
                                style: TextStyle(
                                  color: AppColors.darkBg,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: campsList.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final camp = campsList[idx];
                              final locked =
                                  widget.state.isWorkoutProLocked(camp);
                              return SizedBox(
                                width: 245,
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: BorderSide(
                                      color: const Color(0xFFFFD700)
                                          .withAlpha(110),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () => _openWorkoutChecked(camp),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(camp.icon,
                                                  size: 18,
                                                  color:
                                                      const Color(0xFFFFD700)),
                                              const SizedBox(width: 6),
                                              Text(
                                                camp.sport,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w900,
                                                  color: Color(0xFFFFD700),
                                                ),
                                              ),
                                              const Spacer(),
                                              Icon(
                                                locked
                                                    ? Icons.lock_outline_rounded
                                                    : Icons.play_circle_fill,
                                                size: 18,
                                                color: locked
                                                    ? const Color(0xFFFFD700)
                                                    : AppColors.primaryLime,
                                              ),
                                            ],
                                          ),
                                          const Spacer(),
                                          Text(
                                            camp.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${camp.durationMin} мин • ${camp.rounds} раунда • +${camp.xpReward * widget.state.xpMultiplier} XP',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color:
                                                  AppColors.textSecondaryDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Расширенные протоколы восстановления и ЛФК — Kineto PRO
                      if (showProShowcases &&
                          lfkList.isNotEmpty &&
                          (_selectedSport == 'Все' ||
                              _selectedSport == 'Растяжка' ||
                              _selectedSport == 'Йога')) ...[
                        Row(
                          children: [
                            const Icon(Icons.health_and_safety_rounded,
                                size: 19, color: AppColors.xpBlue),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Протоколы восстановления и ЛФК',
                                style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD700),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'PRO',
                                style: TextStyle(
                                  color: AppColors.darkBg,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 106,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: lfkList.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, idx) {
                              final lfk = lfkList[idx];
                              final locked =
                                  widget.state.isWorkoutProLocked(lfk);
                              return SizedBox(
                                width: 235,
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    side: BorderSide(
                                      color: AppColors.xpBlue.withAlpha(110),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () => _openWorkoutChecked(lfk),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(lfk.icon,
                                                  size: 18,
                                                  color: AppColors.xpBlue),
                                              const SizedBox(width: 6),
                                              const Text(
                                                'ЛФК / Здоровье',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.xpBlue,
                                                ),
                                              ),
                                              const Spacer(),
                                              Icon(
                                                locked
                                                    ? Icons.lock_outline_rounded
                                                    : Icons.play_circle_fill,
                                                size: 18,
                                                color: locked
                                                    ? const Color(0xFFFFD700)
                                                    : AppColors.primaryLime,
                                              ),
                                            ],
                                          ),
                                          const Spacer(),
                                          Text(
                                            lfk.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  );
                }
                final index = hasHeaderBlock ? rawIndex - 1 : rawIndex;
                final w = filtered[index];
                final visual = SportMedia.of(w.sport);
                final isOffline =
                    widget.state.downloadedWorkoutIds.contains(w.id);
                final isProLocked = widget.state.isWorkoutProLocked(w);

                return GestureDetector(
                  onTap: () => _openWorkoutChecked(w),
                  child: Container(
                    height: 150,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: Theme.of(context).colorScheme.outline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          visual.imageForGender(gender),
                          fit: BoxFit.cover,
                          cacheWidth: 640,
                          filterQuality: FilterQuality.low,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => Container(
                            color: visual.accentColor.withAlpha(45),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Colors.black.withAlpha(225),
                                Colors.black.withAlpha(110),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: visual.accentColor.withAlpha(220),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${w.sport} • ${w.level}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                  if (isProLocked) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD700),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.lock_rounded,
                                              size: 11,
                                              color: AppColors.darkBg),
                                          SizedBox(width: 3),
                                          Text(
                                            'PRO',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.darkBg,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      isOffline
                                          ? Icons.download_done_rounded
                                          : Icons.download_for_offline_outlined,
                                      color: isOffline
                                          ? AppColors.primaryLime
                                          : Colors.white70,
                                    ),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      if (!widget.state.canUseOfflineDownload) {
                                        openKinetoProScreen(
                                          context,
                                          widget.state,
                                          reason:
                                              'Офлайн-загрузка тренировок доступна в подписке Kineto PRO.',
                                        );
                                        return;
                                      }
                                      widget.state.toggleDownload(w.id);
                                    },
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Text(
                                w.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${w.durationMin} ${AppStrings.t(lang, 'min')} • ${w.exercises.length} упр. × ${w.rounds} кр. • ${w.equipment} • +${w.xpReward} XP',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withAlpha(200),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildExerciseLibraryList() {
    final filtered = _getFilteredLibrary();

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: Text(
              'Найдено упражнений: ${filtered.length} (жми + для своей тренировки)',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondaryDark),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                _customSelectedIds.isNotEmpty ? 84 : 20,
              ),
              itemExtent: 82,
              addAutomaticKeepAlives: false,
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final item = filtered[index];
                final ex = item.exercise;
                final isSelected = _customSelectedIds.contains(ex.id);
                return RepaintBoundary(
                  child: Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryLime.withAlpha(28),
                      child: Icon(ex.icon,
                          size: 20, color: AppColors.primaryLime),
                    ),
                    title: Text(
                      ex.name,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${item.sport} • ${item.level} • ${ex.targetMuscles.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        color: isSelected ? AppColors.primaryLime : null,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (isSelected) {
                            _customSelectedIds.remove(ex.id);
                          } else {
                            _customSelectedIds.add(ex.id);
                          }
                        });
                      },
                    ),
                    onTap: () => _showExerciseDetail(item),
                  ),
                ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChallengesTab() {
    final ch = widget.state.challenges[_selectedChallengeIdx];
    final nextDay = ch.completedDays.length + 1;
    return Expanded(
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: widget.state.challenges.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final item = widget.state.challenges[i];
                final selected = _selectedChallengeIdx == i;
                return ChoiceChip(
                  showCheckmark: false,
                  label: Text(
                    item.sport,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.darkBg : null,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppColors.streakCoral,
                  onSelected: (_) =>
                      setState(() => _selectedChallengeIdx = i),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.emoji_events,
                                color: AppColors.streakCoral, size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ch.title,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.state.isPro
                              ? 'Пройдено ${ch.completedDays.length} из 30 дней • Все 30 дней открыты (PRO)'
                              : 'Пройдено ${ch.completedDays.length} из 30 дней • Дни 1–3 бесплатно, 4–30 — в Kineto PRO',
                          style: const TextStyle(
                              color: AppColors.textSecondaryDark),
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: 30,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 6,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemBuilder: (context, i) {
                            final day = i + 1;
                            final done = ch.completedDays.contains(day);
                            final current = day == nextDay;
                            final proLocked =
                                widget.state.isChallengeDayProLocked(day);
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: proLocked
                                  ? () => openKinetoProScreen(
                                        context,
                                        widget.state,
                                        reason:
                                            'Первые 3 дня 30-дневного челленджа — бесплатно! Дни 4–30 открываются в Kineto PRO.',
                                      )
                                  : (current
                                      ? () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  WorkoutPreviewScreen(
                                                workout: ch.sampleWorkout,
                                                state: widget.state,
                                                challenge: ch,
                                                challengeDay: day,
                                              ),
                                            ),
                                          );
                                        }
                                      : null),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: done
                                      ? AppColors.primaryLime
                                      : current && !proLocked
                                          ? AppColors.streakCoral.withAlpha(55)
                                          : proLocked
                                              ? const Color(0xFFFFD700)
                                                  .withAlpha(18)
                                              : Theme.of(context)
                                                  .scaffoldBackgroundColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: current && !proLocked
                                        ? AppColors.streakCoral
                                        : proLocked
                                            ? const Color(0xFFFFD700)
                                                .withAlpha(90)
                                            : Theme.of(context)
                                                .colorScheme
                                                .outline,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: done
                                    ? const Icon(Icons.check,
                                        size: 18, color: AppColors.darkBg)
                                    : proLocked
                                        ? Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.lock_rounded,
                                                  size: 12,
                                                  color: Color(0xFFFFD700)),
                                              Text(
                                                '$day',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFFFFD700),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Text(
                                            '$day',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: current
                                                  ? AppColors.streakCoral
                                                  : null,
                                            ),
                                          ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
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
