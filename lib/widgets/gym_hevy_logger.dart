import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../screens/kineto_pro_screen.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

/// Умный выбор замены упражнения прямо во время тренировки или предпросмотра
Future<ExerciseItem?> showSmartReplaceExerciseSheet(
  BuildContext context, {
  required AppState state,
  required ExerciseItem current,
  required String sport,
}) async {
  String query = '';
  return showModalBottomSheet<ExerciseItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final alts = state.getSwapAlternatives(
          current,
          sport: sport,
          query: query,
          limit: 12,
        );
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (ctx, scrollCtrl) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.swap_horiz_rounded,
                          color: AppColors.primaryLime),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Заменить упражнение',
                          style: TextStyle(
                              fontSize: 19, fontWeight: FontWeight.w900),
                        ),
                      ),
                      if (alts.isNotEmpty)
                        FilledButton.tonalIcon(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            Navigator.pop(ctx, alts.first);
                          },
                          icon: const Icon(Icons.shuffle_rounded, size: 16),
                          label: const Text(
                            'Быстрая',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Сейчас: ${current.name}${state.injuries.isNotEmpty ? ' • С учётом твоих травм 🛡️' : ''}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setModal(() => query = v),
                    decoration: InputDecoration(
                      hintText: 'Найти другое упражнение или мышцу...',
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
                  const SizedBox(height: 12),
                  Expanded(
                    child: alts.isEmpty
                        ? const Center(
                            child: Text(
                              'Ничего не найдено. Попробуй другой запрос.',
                              style:
                                  TextStyle(color: AppColors.textSecondaryDark),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            itemCount: alts.length,
                            itemBuilder: (_, i) {
                              final alt = alts[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        AppColors.primaryLime.withAlpha(32),
                                    child: Icon(alt.icon,
                                        color: AppColors.primaryLime, size: 20),
                                  ),
                                  title: Text(
                                    alt.name,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${alt.targetMuscles.join(', ')} • ${alt.durationSec} сек',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.xpBlue.withAlpha(30),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'Выбрать',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.xpBlue,
                                      ),
                                    ),
                                  ),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.pop(ctx, alt);
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Дневник рабочих весов и повторений для режима «В зале» (в стиле Hevy)
/// Показывает ПРОШЛЫЙ рабочий вес/повторы напротив каждого подхода, считает тоннаж и ловит рекорды PR!
class GymHevyLoggerCard extends StatefulWidget {
  final AppState state;
  final String exerciseName;
  final VoidCallback? onSetCompleted;

  const GymHevyLoggerCard({
    super.key,
    required this.state,
    required this.exerciseName,
    this.onSetCompleted,
  });

  @override
  State<GymHevyLoggerCard> createState() => _GymHevyLoggerCardState();
}

class _GymHevyLoggerCardState extends State<GymHevyLoggerCard> {
  late List<GymSetLog> _sets;
  late List<GymSetLog> _previousSets;
  double _prevBestWeight = 0;
  double _prevBest1Rm = 0;
  String? _lastPrBanner;

  @override
  void initState() {
    super.initState();
    _loadForExercise();
  }

  @override
  void didUpdateWidget(covariant GymHevyLoggerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (AppState.normalizeGymKey(oldWidget.exerciseName) !=
        AppState.normalizeGymKey(widget.exerciseName)) {
      _loadForExercise();
    }
  }

  void _loadForExercise() {
    final rec = widget.state.getGymRecord(widget.exerciseName);
    _previousSets = rec?.lastSets ?? const [];
    _prevBestWeight = rec?.bestWeightKg ?? 0;
    _prevBest1Rm = rec?.best1RmKg ?? 0;
    _lastPrBanner = null;

    if (_previousSets.isNotEmpty) {
      _sets = _previousSets
          .asMap()
          .entries
          .map((e) => GymSetLog(
                setNumber: e.key + 1,
                weightKg: e.value.weightKg,
                reps: e.value.reps,
                completed: false,
              ))
          .toList();
    } else {
      final clean = widget.exerciseName.split(' (').first.trim();
      final prWeight = widget.state.personalRecords[clean] ?? 20.0;
      _sets = [
        GymSetLog(setNumber: 1, weightKg: prWeight, reps: 10),
        GymSetLog(setNumber: 2, weightKg: prWeight, reps: 10),
        GymSetLog(setNumber: 3, weightKg: prWeight, reps: 8),
      ];
    }
  }

  double get _sessionVolume =>
      _sets.fold(0.0, (sum, s) => sum + s.volume);

  String _fmtKg(double kg) =>
      kg % 1 == 0 ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);

  void _toggleComplete(int index) {
    HapticFeedback.mediumImpact();
    final curr = _sets[index];
    final nextDone = !curr.completed;

    // Проверяем лимит Free на сохранение многоупражненческого дневника зала (1 упражнение в Free для пробы, безлимит в PRO)
    final key = AppState.normalizeGymKey(widget.exerciseName);
    final isAlreadySaved = widget.state.gymJournal.containsKey(key);
    final blockedByFree =
        !widget.state.isPro && !isAlreadySaved && widget.state.gymJournal.isNotEmpty;

    setState(() {
      _sets[index] = curr.copyWith(completed: nextDone);
    });

    if (nextDone) {
      SoundService.instance.playCountdownBeep();
      if (!blockedByFree) {
        final isNewPr = widget.state.saveGymExerciseSets(
          widget.exerciseName,
          _sets,
        );
        if (isNewPr) {
          SoundService.instance.playWorkoutComplete();
          setState(() {
            _lastPrBanner =
                '🏆 НОВЫЙ РЕКОРД: ${_fmtKg(curr.weightKg)} кг × ${curr.reps}!';
          });
        }
      }
      widget.onSetCompleted?.call();
    }
  }

  void _editWeightDialog(int index) {
    final s = _sets[index];
    final wCtrl = TextEditingController(text: _fmtKg(s.weightKg));
    final rCtrl = TextEditingController(text: '${s.reps}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Подход ${s.setNumber}'),
        content: Row(
          children: [
            Expanded(
              child: TextField(
                controller: wCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Вес (кг)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: rCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Повторы',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          ],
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
              final w = double.tryParse(wCtrl.text.replaceAll(',', '.'));
              final r = int.tryParse(rCtrl.text);
              setState(() {
                _sets[index] = s.copyWith(
                  weightKg: (w != null && w >= 0 && w <= 500) ? w : s.weightKg,
                  reps: (r != null && r >= 1 && r <= 100) ? r : s.reps,
                );
              });
              Navigator.pop(ctx);
            },
            child: const Text('Ок'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final key = AppState.normalizeGymKey(widget.exerciseName);
    final blockedByFree = !widget.state.isPro &&
        !widget.state.gymJournal.containsKey(key) &&
        widget.state.gymJournal.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.xpBlue.withAlpha(115),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Шапка дневника зала (Hevy-стиль)
          Row(
            children: [
              const Icon(Icons.fitness_center_rounded,
                  size: 17, color: AppColors.xpBlue),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Дневник зала • Веса и повторы',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.xpBlue,
                  ),
                ),
              ),
              if (_prevBestWeight > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime.withAlpha(28),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Макс: ${_fmtKg(_prevBestWeight)} кг • 1RM ~${_prevBest1Rm.round()}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryLime,
                    ),
                  ),
                ),
            ],
          ),
          if (_lastPrBanner != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700).withAlpha(35),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFFD700)),
              ),
              child: Text(
                _lastPrBanner!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD700),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Заголовки колонок (как в Hevy)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text('#',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondaryDark)),
                ),
                Expanded(
                  flex: 3,
                  child: Text('Прошлый раз',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondaryDark)),
                ),
                Expanded(
                  flex: 4,
                  child: Center(
                    child: Text('Кг',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondaryDark)),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Center(
                    child: Text('Повт.',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondaryDark)),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Center(
                    child: Icon(Icons.check,
                        size: 14, color: AppColors.textSecondaryDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Строки подходов
          for (int i = 0; i < _sets.length; i++) ...[
            Builder(
              builder: (_) {
                final s = _sets[i];
                final prev = i < _previousSets.length ? _previousSets[i] : null;
                final prevText = prev != null
                    ? '${_fmtKg(prev.weightKg)} кг × ${prev.reps}'
                    : '—';
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(
                    color: s.completed
                        ? AppColors.primaryLime.withAlpha(24)
                        : Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: s.completed
                          ? AppColors.primaryLime.withAlpha(150)
                          : Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${s.setNumber}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: s.completed ? AppColors.primaryLime : null,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: GestureDetector(
                          onTap: prev == null
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _sets[i] = s.copyWith(
                                      weightKg: prev.weightKg,
                                      reps: prev.reps,
                                    );
                                  });
                                },
                          child: Text(
                            prevText,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      // Вес (кг) со степпером -2.5 / +2.5 и тапом для ввода
                      Expanded(
                        flex: 4,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _MiniStepBtn(
                              icon: Icons.remove,
                              onTap: () => setState(() {
                                _sets[i] = s.copyWith(
                                  weightKg:
                                      (s.weightKg - 2.5).clamp(0.0, 500.0),
                                );
                              }),
                            ),
                            GestureDetector(
                              onTap: () => _editWeightDialog(i),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Text(
                                  _fmtKg(s.weightKg),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            _MiniStepBtn(
                              icon: Icons.add,
                              onTap: () => setState(() {
                                _sets[i] = s.copyWith(
                                  weightKg:
                                      (s.weightKg + 2.5).clamp(0.0, 500.0),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      // Повторы со степпером -1 / +1
                      Expanded(
                        flex: 3,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _MiniStepBtn(
                              icon: Icons.remove,
                              onTap: () => setState(() {
                                _sets[i] = s.copyWith(
                                  reps: (s.reps - 1).clamp(1, 100),
                                );
                              }),
                            ),
                            GestureDetector(
                              onTap: () => _editWeightDialog(i),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                child: Text(
                                  '${s.reps}',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            _MiniStepBtn(
                              icon: Icons.add,
                              onTap: () => setState(() {
                                _sets[i] = s.copyWith(
                                  reps: (s.reps + 1).clamp(1, 100),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        height: 30,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () => _toggleComplete(i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: s.completed
                                  ? AppColors.primaryLime
                                  : Colors.white10,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: s.completed
                                  ? AppColors.darkBg
                                  : Colors.white54,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  final last = _sets.last;
                  setState(() {
                    _sets.add(GymSetLog(
                      setNumber: _sets.length + 1,
                      weightKg: last.weightKg,
                      reps: last.reps,
                    ));
                  });
                },
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text(
                  'Подход',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              if (_sets.length > 1)
                IconButton(
                  tooltip: 'Убрать последний подход',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _sets.removeLast()),
                  icon: const Icon(Icons.remove_circle_outline,
                      size: 18, color: AppColors.textSecondaryDark),
                ),
              const Spacer(),
              Text(
                'Тоннаж: ${_sessionVolume.round()} кг',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryLime,
                ),
              ),
            ],
          ),

          if (blockedByFree) ...[
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => openKinetoProScreen(
                context,
                widget.state,
                reason:
                    'Безлимитный дневник рабочих весов и повторений по всем упражнениям зала доступен в Kineto PRO.',
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700).withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color(0xFFFFD700).withAlpha(120)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.workspace_premium_rounded,
                        size: 16, color: Color(0xFFFFD700)),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Сохранение истории всех упражнений зала — в Kineto PRO',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFFFD700),
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 16, color: Color(0xFFFFD700)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _MiniStepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, size: 14),
      ),
    );
  }
}
