import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import '../widgets/exercise_animator.dart';

class _EditablePlanDay {
  String dayLabel;
  String title;
  String sport;
  int rounds;
  int roundRestSec;
  String coachNotes;
  final List<String> exerciseIds;

  _EditablePlanDay({
    required this.dayLabel,
    required this.title,
    required this.sport,
    this.rounds = 3,
    List<String>? exerciseIds,
  })  : roundRestSec = 45,
        coachNotes = '',
        exerciseIds = exerciseIds ?? [];
}

class CoachPlanBuilderScreen extends StatefulWidget {
  final AppState state;
  final DirectConversation? initialStudent;

  const CoachPlanBuilderScreen({
    super.key,
    required this.state,
    this.initialStudent,
  });

  @override
  State<CoachPlanBuilderScreen> createState() => _CoachPlanBuilderScreenState();
}

class _CoachPlanBuilderScreenState extends State<CoachPlanBuilderScreen> {
  late String _selectedStudentId;
  final TextEditingController _planTitleCtrl = TextEditingController(
    text: 'Индивидуальная программа • 3 дня',
  );
  final TextEditingController _planNotesCtrl = TextEditingController(
    text: 'Следи за ровным дыханием, пей воду и записывай рабочие веса в плеере.',
  );
  String _selectedGoal = 'Сила';
  int _activeDayIdx = 0;

  late final List<_EditablePlanDay> _days;

  static const List<String> _goals = [
    'Сила',
    'Выносливость',
    'Похудение',
    'Техника',
    'Гибкость',
  ];

  static const List<String> _dayPresets = [
    'День 1 • Пн',
    'День 2 • Ср',
    'День 3 • Пт',
    'День 4 • Сб',
    'День 5 • Вт',
    'День 6 • Чт',
    'День 7 • Вс',
  ];

  @override
  void initState() {
    super.initState();
    final realContacts = widget.state.conversations
        .where((c) => !c.isAiAssistant)
        .toList();
    _selectedStudentId = widget.initialStudent?.id ??
        (realContacts.isNotEmpty
            ? realContacts
                .firstWhere(
                  (c) => c.role == ContactRole.student,
                  orElse: () => realContacts.first,
                )
                .id
            : '');

    final firstEx = fullExerciseLibrary
        .where((e) => e.sport == 'Бокс' || e.sport == 'Функционал')
        .take(4)
        .map((e) => e.exercise.id)
        .toList();
    final secondEx = fullExerciseLibrary
        .where((e) => e.sport == 'Силовые')
        .take(4)
        .map((e) => e.exercise.id)
        .toList();
    final thirdEx = fullExerciseLibrary
        .where((e) => e.sport == 'Растяжка' || e.sport == 'Йога')
        .take(4)
        .map((e) => e.exercise.id)
        .toList();

    _days = [
      _EditablePlanDay(
        dayLabel: _dayPresets[0],
        title: 'Взрывная база и кор',
        sport: 'Функционал',
        rounds: 3,
        exerciseIds: firstEx,
      ),
      _EditablePlanDay(
        dayLabel: _dayPresets[1],
        title: 'Силовая прогрессия',
        sport: 'Силовые',
        rounds: 3,
        exerciseIds: secondEx,
      ),
      _EditablePlanDay(
        dayLabel: _dayPresets[2],
        title: 'Мобилити и восстановление',
        sport: 'Растяжка',
        rounds: 2,
        exerciseIds: thirdEx,
      ),
    ];
  }

  @override
  void dispose() {
    _planTitleCtrl.dispose();
    _planNotesCtrl.dispose();
    super.dispose();
  }

  void _addDay() {
    if (_days.length >= 7) return;
    HapticFeedback.selectionClick();
    final idx = _days.length;
    setState(() {
      _days.add(
        _EditablePlanDay(
          dayLabel: _dayPresets[idx % _dayPresets.length],
          title: 'Тренировка ${idx + 1}',
          sport: 'Функционал',
          rounds: 3,
          exerciseIds: fullExerciseLibrary
              .take(3)
              .map((e) => e.exercise.id)
              .toList(),
        ),
      );
      _activeDayIdx = _days.length - 1;
    });
  }

  void _removeActiveDay() {
    if (_days.length <= 1) return;
    setState(() {
      _days.removeAt(_activeDayIdx);
      _activeDayIdx = _activeDayIdx.clamp(0, _days.length - 1);
    });
  }

  void _openExercisePicker(_EditablePlanDay day) {
    String query = '';
    String sportFilter = day.sport;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final items = fullExerciseLibrary.where((item) {
            if (sportFilter != 'Все' && item.sport != sportFilter) return false;
            if (query.trim().isNotEmpty) {
              return item.exercise.name
                  .toLowerCase()
                  .contains(query.toLowerCase());
            }
            return true;
          }).take(60).toList();

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Выбрать упражнения (база 1050+)',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w900),
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLime,
                              foregroundColor: AppColors.darkBg,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text('Готово (${day.exerciseIds.length})',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setModal(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'Поиск упражнения (присед, джеб, планка...)',
                          prefixIcon: const Icon(Icons.search_rounded),
                          isDense: true,
                          filled: true,
                          fillColor: Theme.of(context).scaffoldBackgroundColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['Все', ...allSportsList].map((sp) {
                            final sel = sportFilter == sp;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                showCheckmark: false,
                                label: Text(sp,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: sel ? AppColors.darkBg : null)),
                                selected: sel,
                                selectedColor: AppColors.primaryLime,
                                onSelected: (_) =>
                                    setModal(() => sportFilter = sp),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final libItem = items[i];
                      final ex = libItem.exercise;
                      final chosen = day.exerciseIds.contains(ex.id);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: SizedBox(
                            width: 44,
                            height: 44,
                            child: ExerciseAnimator(
                              type: ex.animType,
                              exerciseName: ex.name,
                              sport: libItem.sport,
                              size: 44,
                            ),
                          ),
                          title: Text(ex.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14)),
                          subtitle: Text(
                            '${libItem.sport} • ${ex.durationSec} сек • ${libItem.equipment}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Icon(
                            chosen
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: chosen
                                ? AppColors.primaryLime
                                : AppColors.textSecondaryDark,
                          ),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setModal(() {
                              if (chosen) {
                                day.exerciseIds.remove(ex.id);
                              } else {
                                day.exerciseIds.add(ex.id);
                              }
                            });
                            setState(() {});
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _assignPlan() {
    final student = widget.state.getConversation(_selectedStudentId);
    if (student == null) return;
    if (_days.any((d) => d.exerciseIds.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Добавь хотя бы по 1 упражнению в каждый день плана!'),
        ),
      );
      return;
    }

    final plan = CoachTrainingPlan(
      id: 'cplan_${DateTime.now().millisecondsSinceEpoch}',
      title: _planTitleCtrl.text.trim().isEmpty
          ? 'Индивидуальный план'
          : _planTitleCtrl.text.trim(),
      coachName: widget.state.userName,
      coachHandle: widget.state.userHandle,
      studentId: student.id,
      studentName: student.name,
      goal: _selectedGoal,
      notes: _planNotesCtrl.text.trim(),
      createdAtLabel: AppState.nowTimeLabel(),
      days: _days
          .map(
            (d) => CoachPlanDay(
              dayLabel: d.dayLabel,
              title: d.title,
              sport: d.sport,
              rounds: d.rounds,
              roundRestSec: d.roundRestSec,
              coachNotes: d.coachNotes,
              exerciseIds: List<String>.from(d.exerciseIds),
            ),
          )
          .toList(),
    );

    HapticFeedback.heavyImpact();
    widget.state.assignCoachPlan(plan);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✅ Индивидуальный план «${plan.title}» назначен ученику ${student.name} и отправлен в «Импульс»!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final realContacts = widget.state.conversations
        .where((c) => !c.isAiAssistant)
        .toList();
    final activeDay = _days[_activeDayIdx];

    final exLookup = {
      for (final item in fullExerciseLibrary) item.exercise.id: item.exercise
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Конструктор плана тренера',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Выбор ученика
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.school_rounded,
                                color: AppColors.primaryLime, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Кому назначить индивидуальный план',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: realContacts
                                  .any((c) => c.id == _selectedStudentId)
                              ? _selectedStudentId
                              : (realContacts.isNotEmpty
                                  ? realContacts.first.id
                                  : null),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: realContacts
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(
                                      '${c.avatarEmoji} ${c.name} (${c.handle})'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedStudentId = v);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _planTitleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Название программы',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _goals.map((g) {
                            final sel = _selectedGoal == g;
                            return ChoiceChip(
                              showCheckmark: false,
                              label: Text(g,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: sel ? AppColors.darkBg : null)),
                              selected: sel,
                              selectedColor: AppColors.primaryLime,
                              onSelected: (_) =>
                                  setState(() => _selectedGoal = g),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _planNotesCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Рекомендации тренера (питание, темп, сон)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Вкладки тренировочных дней (1..7)
                Row(
                  children: [
                    const Text(
                      'Дни программы',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    if (_days.length < 7)
                      TextButton.icon(
                        onPressed: _addDay,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Добавить день'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _days.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final d = entry.value;
                      final sel = _activeDayIdx == idx;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Text(
                            '${d.dayLabel} (${d.exerciseIds.length})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: sel ? AppColors.darkBg : null,
                            ),
                          ),
                          selected: sel,
                          selectedColor: AppColors.primaryLime,
                          onSelected: (_) =>
                              setState(() => _activeDayIdx = idx),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                // Настройки выбранного дня
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${activeDay.dayLabel} — настройка',
                                style: const TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w800),
                              ),
                            ),
                            if (_days.length > 1)
                              IconButton(
                                tooltip: 'Удалить день',
                                onPressed: _removeActiveDay,
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.streakCoral),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          key: ValueKey('day_title_$_activeDayIdx'),
                          initialValue: activeDay.title,
                          decoration: const InputDecoration(
                            labelText: 'Тема дня (напр. Верх тела и ударка)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) => activeDay.title = v,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('day_sport_$_activeDayIdx'),
                                initialValue: allSportsList
                                        .contains(activeDay.sport)
                                    ? activeDay.sport
                                    : allSportsList.first,
                                decoration: const InputDecoration(
                                  labelText: 'Вид спорта',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                                items: allSportsList
                                    .map((s) => DropdownMenuItem(
                                        value: s, child: Text(s)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => activeDay.sport = v);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Круги',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondaryDark)),
                                Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => setState(() =>
                                          activeDay.rounds =
                                              (activeDay.rounds - 1)
                                                  .clamp(1, 6)),
                                      icon: const Icon(
                                          Icons.remove_circle_outline),
                                    ),
                                    Text('${activeDay.rounds}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16)),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => setState(() =>
                                          activeDay.rounds =
                                              (activeDay.rounds + 1)
                                                  .clamp(1, 6)),
                                      icon:
                                          const Icon(Icons.add_circle_outline),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              'Упражнения дня (${activeDay.exerciseIds.length})',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            const Spacer(),
                            FilledButton.tonalIcon(
                              onPressed: () => _openExercisePicker(activeDay),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Подобрать'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (activeDay.exerciseIds.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Нажми «Подобрать», чтобы добавить упражнения с анимацией',
                              style: TextStyle(
                                  color: AppColors.textSecondaryDark,
                                  fontSize: 13),
                            ),
                          )
                        else
                          ...activeDay.exerciseIds.asMap().entries.map((entry) {
                            final ex = exLookup[entry.value];
                            if (ex == null) return const SizedBox.shrink();
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: SizedBox(
                                width: 40,
                                height: 40,
                                child: ExerciseAnimator(
                                  type: ex.animType,
                                  exerciseName: ex.name,
                                  sport: activeDay.sport,
                                  size: 40,
                                ),
                              ),
                              title: Text(
                                '${entry.key + 1}. ${ex.name}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                  '${ex.durationSec} сек • отдых ${ex.restSec} сек'),
                              trailing: IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setState(
                                    () => activeDay.exerciseIds.remove(ex.id)),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Кнопка назначения плана ученику
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _assignPlan,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text(
                    'Назначить план ученику в «Импульс»',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
