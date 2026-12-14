import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import 'recipes_and_fasting_views.dart';

class NutritionScreen extends StatefulWidget {
  final AppState state;

  const NutritionScreen({super.key, required this.state});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  int _subTab = 0; // 0 = Дневник, 1 = Рецепты, 2 = Голодание
  final Set<int> _visitedSubTabs = {0};

  void _selectSubTab(int idx) {
    setState(() {
      _subTab = idx;
      _visitedSubTabs.add(idx);
    });
  }

  void _openFoodPicker(MealType initialMeal, {int initialMode = 0}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FoodPickerSheet(
        state: widget.state,
        initialMeal: initialMeal,
        initialMode: initialMode,
        onOpenRecipesTab: () {
          Navigator.pop(ctx);
          _selectSubTab(1);
        },
      ),
    );
  }

  void _openExtraBurnSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ExtraBurnSheet(state: widget.state),
    );
  }

  void _openManualStepsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ManualStepsSheet(state: widget.state),
    );
  }

  void _openDailyNoteSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DailyMoodNoteSheet(state: widget.state),
    );
  }

  void _openExactWeightDialog() {
    final ctrl = TextEditingController(
      text: widget.state.currentWeightKg.toStringAsFixed(1),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Текущий вес (кг)'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(
            suffixText: 'кг',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim().replaceAll(',', '.'));
              if (v != null && v >= 35 && v <= 220) {
                widget.state.setInitialWeight(v);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showSummaryDetailsSheet() {
    final s = widget.state;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '⚖️ Подробности баланса «Съел / Сжёг»',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              _detailRow('Базовая норма (цель: ${s.userGoal})', '${s.dailyCaloriesNorm} ккал'),
              _detailRow('Сожжено на тренировках Kineto', '+${s.dailyWorkoutCaloriesBurned} ккал'),
              _detailRow('Сожжено шагами (${s.todaySteps} ш.)', '+${s.stepsBurnKcalToday} ккал'),
              _detailRow('Доп. активность вручную', '+${s.extraBurnKcalToday} ккал'),
              const Divider(height: 20),
              _detailRow('Итоговый дневной бюджет', '${s.effectiveCalorieBudget} ккал', bold: true),
              _detailRow('Съедено сегодня', '${s.eatenKcalToday} ккал'),
              _detailRow('Чистые (Съел − Сжёг)', '${s.netCaloriesToday} ккал', bold: true),
              _detailRow('Вода из напитков + пищи', '${s.waterDrunkMl} + ${s.waterFromFoodMl} мл'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _weekdayShort() {
    const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    return days[(DateTime.now().weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final tealAccent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Верхняя строка (в стиле YAZIO: день недели | Кристаллы XP | Стрик | Календарь)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  Text(
                    _weekdayShort(),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: tealAccent.withAlpha(24),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${FoodDatabase.items.length + s.customFoods.length}+ прод.',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: tealAccent,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _TopMetricChip(
                    emoji: '💎',
                    value: '${s.xp}',
                    surface: surface,
                    border: border,
                  ),
                  const SizedBox(width: 8),
                  _TopMetricChip(
                    emoji: '🔥',
                    value: '${s.streak}',
                    surface: surface,
                    border: border,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _showSummaryDetailsSheet,
                    icon: const Icon(Icons.calendar_today_rounded, size: 19),
                    tooltip: 'Сводка дня',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),

            // 3-вкладочный переключатель YAZIO: Дневник | Рецепты | Голодание
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    _SubTabButton(
                      icon: Icons.menu_book_rounded,
                      label: 'Дневник',
                      selected: _subTab == 0,
                      accent: tealAccent,
                      isDark: isDark,
                      onTap: () => _selectSubTab(0),
                    ),
                    _SubTabButton(
                      icon: Icons.restaurant_menu_rounded,
                      label: 'Рецепты',
                      selected: _subTab == 1,
                      accent: tealAccent,
                      isDark: isDark,
                      onTap: () => _selectSubTab(1),
                    ),
                    _SubTabButton(
                      icon: Icons.timer_outlined,
                      label: s.isFastingActive ? 'Голодание ●' : 'Голодание',
                      selected: _subTab == 2,
                      accent: tealAccent,
                      isDark: isDark,
                      onTap: () => _selectSubTab(2),
                    ),
                  ],
                ),
              ),
            ),

            // Ленивый IndexedStack + TickerMode (скрытые подвкладки не грузят RAM и CPU!)
            Expanded(
              child: IndexedStack(
                index: _subTab,
                children: [
                  TickerMode(
                    enabled: _subTab == 0,
                    child: _buildDiaryBody(
                      s: s,
                      isDark: isDark,
                      surface: surface,
                      elevated: elevated,
                      border: border,
                      secondary: secondary,
                      accent: tealAccent,
                    ),
                  ),
                  TickerMode(
                    enabled: _subTab == 1,
                    child: _visitedSubTabs.contains(1)
                        ? RecipesTabView(state: s)
                        : const SizedBox.shrink(),
                  ),
                  TickerMode(
                    enabled: _subTab == 2,
                    child: _visitedSubTabs.contains(2)
                        ? FastingTabView(state: s)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiaryBody({
    required AppState s,
    required bool isDark,
    required Color surface,
    required Color elevated,
    required Color border,
    required Color secondary,
    required Color accent,
  }) {
    return ListView(
      addAutomaticKeepAlives: false,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        // 1. СВОДКА + Подробности (Скрин 1)
        Row(
          children: [
            const Text(
              'Сводка',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            TextButton(
              onPressed: _showSummaryDetailsSheet,
              child: Text(
                'Подробности',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _YazioSummaryCard(
          state: s,
          isDark: isDark,
          surface: surface,
          elevated: elevated,
          border: border,
          secondary: secondary,
          accent: accent,
        ),
        const SizedBox(height: 20),

        // 2. ПИТАНИЕ + Больше (Скрин 1 — объединённая карточка с бюджетами на каждый приём!)
        Row(
          children: [
            const Text(
              'Питание',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => _openFoodPicker(_suggestMealForNow(), initialMode: 1),
              child: Text(
                '📷 ИИ / Штрих-код',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _GroupedMealsCard(
          state: s,
          isDark: isDark,
          surface: surface,
          elevated: elevated,
          border: border,
          secondary: secondary,
          accent: accent,
          onAddMeal: (meal) => _openFoodPicker(meal),
        ),
        const SizedBox(height: 22),

        // 3. ОТСЛЕЖИВАНИЕ ВЫПИТОЙ ВОДЫ (Скрин 4 — интерактивная сетка стаканов + вода из пищи!)
        const Text(
          'Отслеживание выпитой воды',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        _WaterGlassesCard(
          state: s,
          isDark: isDark,
          surface: surface,
          elevated: elevated,
          border: border,
          secondary: secondary,
        ),
        const SizedBox(height: 22),

        // 4. ИЗМЕРЕНИЯ ТЕЛА — ВЕС с ⊖ / ⊕ (Скрин 4)
        Row(
          children: [
            const Text(
              'Измерения тела',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            TextButton(
              onPressed: _openExactWeightDialog,
              child: Text(
                'Изменить',
                style: TextStyle(fontWeight: FontWeight.w800, color: accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _InlineWeightCard(
          state: s,
          surface: surface,
          border: border,
          secondary: secondary,
          onTapNumber: _openExactWeightDialog,
        ),
        const SizedBox(height: 22),

        // 5. АКТИВНОСТЬ — ШАГИ + ДОБАВИТЬ (Скрин 2)
        Row(
          children: [
            const Text(
              'Активность',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            TextButton(
              onPressed: _openExtraBurnSheet,
              child: Text(
                'Больше',
                style: TextStyle(fontWeight: FontWeight.w800, color: accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _StepsActivityCard(
          state: s,
          isDark: isDark,
          surface: surface,
          elevated: elevated,
          border: border,
          secondary: secondary,
          accent: accent,
          onManualSteps: _openManualStepsSheet,
        ),
        const SizedBox(height: 12),

        // Кнопка «+ Добавить» + список сожжённой активности сегодня (Скрин 2)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _openExtraBurnSheet,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: const Icon(Icons.add_circle_outline_rounded, size: 28),
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Добавить',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 15)),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Тренировки Kineto',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '-${s.dailyWorkoutCaloriesBurned} ккал',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.streakCoral,
                          ),
                        ),
                      ],
                    ),
                    if (s.todaySteps > 0) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text('👟', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${s.todaySteps} шагов сегодня',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '-${s.stepsBurnKcalToday} ккал',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.streakCoral,
                            ),
                          ),
                        ],
                      ),
                    ],
                    for (final b in s.todayExtraBurns) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(b.emoji, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${b.title} (${b.minutes}м)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '-${b.kcal} ккал',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.streakCoral,
                            ),
                          ),
                          InkWell(
                            onTap: () => s.removeExtraBurn(b.id),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // 6. ЗАМЕТКИ («Как прошёл ваш день?» — Скрин 2)
        const Text(
          'Заметки',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        _DailyNotesCard(
          state: s,
          isDark: isDark,
          surface: surface,
          elevated: elevated,
          border: border,
          secondary: secondary,
          onAddNote: _openDailyNoteSheet,
        ),
      ],
    );
  }

  MealType _suggestMealForNow() {
    final h = DateTime.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 16) return MealType.lunch;
    if (h < 21) return MealType.dinner;
    return MealType.snack;
  }
}

class _TopMetricChip extends StatelessWidget {
  final String emoji;
  final String value;
  final Color surface;
  final Color border;

  const _TopMetricChip({
    required this.emoji,
    required this.value,
    required this.surface,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _SubTabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final bool isDark;
  final VoidCallback onTap;

  const _SubTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.isDark,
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
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected
                    ? (isDark ? AppColors.darkBg : Colors.white)
                    : null,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? (isDark ? AppColors.darkBg : Colors.white)
                        : null,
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

// =============================================================================
// КАРТОЧКА «СВОДКА» (открытая дуга + Углеводы / Белки / Жиры как в YAZIO!)
// =============================================================================

class _YazioSummaryCard extends StatelessWidget {
  final AppState state;
  final bool isDark;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;
  final Color accent;

  const _YazioSummaryCard({
    required this.state,
    required this.isDark,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final eaten = state.eatenKcalToday;
    final burned = state.burnedKcalToday;
    final remaining = state.remainingCaloriesToday;
    final isOver = remaining < 0;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isOver ? AppColors.streakCoral.withAlpha(130) : border,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Слева: Съедено
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$eaten',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Съедено',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Центр: Открытая дуга Осталось (как на Скрине 1!)
                SizedBox(
                  width: 146,
                  height: 136,
                  child: CustomPaint(
                    painter: _OpenCalorieArcPainter(
                      progress: state.nutritionProgress,
                      trackColor: elevated,
                      fillColor: isOver ? AppColors.streakCoral : accent,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isOver ? '+${remaining.abs()}' : '$remaining',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                              color: isOver ? AppColors.streakCoral : null,
                            ),
                          ),
                          Text(
                            isOver ? 'Сверх цели' : 'Осталось',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Справа: Сожжено
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$burned',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Сожжено',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3 шкалы КБЖУ: Углеводы | Белки | Жиры (в точном порядке YAZIO!)
            Row(
              children: [
                Expanded(
                  child: _YazioMacroBar(
                    label: 'Углеводы',
                    current: state.eatenCarbsToday,
                    goal: state.carbsGoalG.toDouble(),
                    color: accent,
                    trackColor: elevated,
                    secondary: secondary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _YazioMacroBar(
                    label: 'Белки',
                    current: state.eatenProteinToday,
                    goal: state.proteinGoalG.toDouble(),
                    color: AppColors.xpBlue,
                    trackColor: elevated,
                    secondary: secondary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _YazioMacroBar(
                    label: 'Жиры',
                    current: state.eatenFatToday,
                    goal: state.fatGoalG.toDouble(),
                    color: AppColors.morningAmber,
                    trackColor: elevated,
                    secondary: secondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _YazioMacroBar extends StatelessWidget {
  final String label;
  final double current;
  final double goal;
  final Color color;
  final Color trackColor;
  final Color secondary;

  const _YazioMacroBar({
    required this.label,
    required this.current,
    required this.goal,
    required this.color,
    required this.trackColor,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final pct = goal <= 0 ? 0.0 : (current / goal).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: secondary,
          ),
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct == 0 ? 0.04 : pct,
            minHeight: 6,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '${current.round()} / ${goal.round()} г',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _OpenCalorieArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;

  _OpenCalorieArcPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = (math.min(size.width, size.height) / 2) - 8;
    const stroke = 9.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    const startAngle = math.pi * 0.72;
    const totalSweep = math.pi * 1.56;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    final sweep = totalSweep * clamped;
    if (sweep > 0.02) {
      canvas.drawArc(rect, startAngle, sweep, false, fillPaint);
    }

    // Фирменная точка на конце прогресс-дуги (как на Скрине 1)
    final dotAngle = startAngle + sweep;
    final dotPos = Offset(
      center.dx + radius * math.cos(dotAngle),
      center.dy + radius * math.sin(dotAngle),
    );
    canvas.drawCircle(dotPos, 5.0, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(covariant _OpenCalorieArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor;
}

// =============================================================================
// КАРТОЧКА «ПИТАНИЕ» (Завтрак / Обед / Ужин / Перекус с индивидуальным бюджетом)
// =============================================================================

class _GroupedMealsCard extends StatelessWidget {
  final AppState state;
  final bool isDark;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;
  final Color accent;
  final ValueChanged<MealType> onAddMeal;

  const _GroupedMealsCard({
    required this.state,
    required this.isDark,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
    required this.accent,
    required this.onAddMeal,
  });

  String _mealIconEmoji(MealType meal) {
    switch (meal) {
      case MealType.breakfast:
        return '☕';
      case MealType.lunch:
        return '🍝';
      case MealType.dinner:
        return '🥗';
      case MealType.snack:
        return '🍎';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < MealType.values.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 16, endIndent: 16, color: border),
            _buildMealRow(MealType.values[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildMealRow(MealType meal) {
    final logs = state.foodLogsForMeal(meal);
    final eatenKcal = state.mealKcal(meal);
    final targetKcal = state.mealCalorieTarget(meal);
    final pct = targetKcal <= 0 ? 0.0 : (eatenKcal / targetKcal).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onAddMeal(meal),
            child: Row(
              children: [
                // Круглая иконка с тонким кольцом прогресса приёма пищи
                SizedBox(
                  width: 48,
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          value: pct,
                          strokeWidth: 3.2,
                          backgroundColor: elevated,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                      Text(
                        _mealIconEmoji(meal),
                        style: const TextStyle(fontSize: 22),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${meal.title} →',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$eatenKcal / $targetKcal ккал',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: eatenKcal > targetKcal
                              ? AppColors.streakCoral
                              : secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => onAddMeal(meal),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.primaryLime : const Color(0xFF18181B),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: isDark ? AppColors.darkBg : Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (logs.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final entry in logs)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 6),
                child: Row(
                  children: [
                    Text(entry.emoji, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.foodName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${entry.grams.round()} г • Б ${entry.protein.toStringAsFixed(0)} • Ж ${entry.fat.toStringAsFixed(0)} • У ${entry.carbs.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${entry.kcal.round()} ккал',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () => state.removeFoodLog(entry.id),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// КАРТОЧКА «ОТСЛЕЖИВАНИЕ ВЫПИТОЙ ВОДЫ» (Сетка стаканов + «вода из пищи» — Скрин 4)
// =============================================================================

class _WaterGlassesCard extends StatelessWidget {
  final AppState state;
  final bool isDark;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;

  const _WaterGlassesCard({
    required this.state,
    required this.isDark,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final drunkL = (state.waterDrunkMl / 1000.0).toStringAsFixed(2).replaceAll('.', ',');
    final goalL = state.dailyWaterLiters.toStringAsFixed(2).replaceAll('.', ',');
    final filledCount = state.waterGlassesDrunk;
    final goalGlasses = state.waterGlassesGoal;
    final totalShown = math.max(goalGlasses, math.min(12, filledCount + 1));

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          const Text(
            'Вода',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          Text(
            'Цель: $goalL л',
            style: TextStyle(
              fontSize: 13,
              color: secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$drunkL л',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),

          // Сетка интерактивных стаканов (по 250 мл каждый!)
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: List.generate(totalShown, (idx) {
              final isFilled = idx < filledCount;
              final isNext = idx == filledCount;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  final nextGlasses = isFilled && idx == filledCount - 1
                      ? idx
                      : idx + 1;
                  final justHit = state.setWaterGlasses(nextGlasses);
                  if (justHit) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('💧 Норма воды выполнена! +1 ⚡ энергии и +15 XP!'),
                      ),
                    );
                  }
                },
                child: _WaterGlassIcon(
                  filled: isFilled,
                  showPlus: isNext,
                  isDark: isDark,
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Text(
            '+ вода из пищи: ${state.waterFromFoodMl} мл',
            style: TextStyle(
              fontSize: 13,
              color: secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterGlassIcon extends StatelessWidget {
  final bool filled;
  final bool showPlus;
  final bool isDark;

  const _WaterGlassIcon({
    required this.filled,
    required this.showPlus,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = filled
        ? const Color(0xFF0EA5E9)
        : (isDark ? const Color(0xFF1E3A5F) : const Color(0xFFBAE6FD));
    final rimColor = filled
        ? const Color(0xFF38BDF8)
        : (isDark ? const Color(0xFF2B4C73) : const Color(0xFFE0F2FE));

    return SizedBox(
      width: 38,
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(36, 44),
            painter: _GlassPainter(fillColor: fillColor, rimColor: rimColor),
          ),
          if (showPlus)
            Icon(
              Icons.add_rounded,
              size: 18,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            )
          else if (filled)
            const Icon(
              Icons.check_rounded,
              size: 15,
              color: Colors.white,
            ),
        ],
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  final Color fillColor;
  final Color rimColor;

  _GlassPainter({required this.fillColor, required this.rimColor});

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..moveTo(3, 5)
      ..lineTo(size.width - 3, 5)
      ..lineTo(size.width - 7, size.height - 3)
      ..quadraticBezierTo(size.width / 2, size.height + 1, 7, size.height - 3)
      ..close();
    canvas.drawPath(body, Paint()..color = fillColor);
    canvas.drawOval(
      Rect.fromLTWH(3, 2, size.width - 6, 6),
      Paint()..color = rimColor,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassPainter old) =>
      old.fillColor != fillColor || old.rimColor != rimColor;
}

// =============================================================================
// КАРТОЧКА «ИЗМЕРЕНИЯ ТЕЛА — ВЕС» (⊖ 87,4 кг ⊕ — Скрин 4)
// =============================================================================

class _InlineWeightCard extends StatelessWidget {
  final AppState state;
  final Color surface;
  final Color border;
  final Color secondary;
  final VoidCallback onTapNumber;

  const _InlineWeightCard({
    required this.state,
    required this.surface,
    required this.border,
    required this.secondary,
    required this.onTapNumber,
  });

  @override
  Widget build(BuildContext context) {
    final cur = state.currentWeightKg.toStringAsFixed(1).replaceAll('.', ',');
    final target = state.targetWeightKg.toStringAsFixed(1).replaceAll('.', ',');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          const Text(
            'Вес',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          Text(
            'Цель: $target кг',
            style: TextStyle(
              fontSize: 13,
              color: secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  state.adjustWeightBy(-0.1);
                },
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 34),
                tooltip: '-0,1 кг',
              ),
              const SizedBox(width: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onTapNumber,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    '$cur кг',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  state.adjustWeightBy(0.1);
                },
                icon: const Icon(Icons.add_circle_outline_rounded, size: 34),
                tooltip: '+0,1 кг',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// КАРТОЧКА «АКТИВНОСТЬ — ШАГИ» (Подключить + Внести вручную — Скрин 2)
// =============================================================================

class _StepsActivityCard extends StatelessWidget {
  final AppState state;
  final bool isDark;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;
  final Color accent;
  final VoidCallback onManualSteps;

  const _StepsActivityCard({
    required this.state,
    required this.isDark,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
    required this.accent,
    required this.onManualSteps,
  });

  @override
  Widget build(BuildContext context) {
    final connected = state.autoStepsTracking;
    final steps = state.todaySteps;
    final goal = state.dailyStepsGoal;
    final pct = (steps / goal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: connected ? accent.withAlpha(110) : border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('👟', style: TextStyle(fontSize: 30)),
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'Шаги',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      connected
                          ? 'Трекинг подключён • -${state.stepsBurnKcalToday} ккал'
                          : 'Автоматический трекинг',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Text('🐆', style: TextStyle(fontSize: 28)),
            ],
          ),
          if (connected || steps > 0) ...[
            const SizedBox(height: 14),
            Text(
              '$steps / $goal',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: elevated,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text('+500 ш.'),
                  onPressed: () => state.addTodaySteps(500),
                ),
                ActionChip(
                  label: const Text('+1 500 ш.'),
                  onPressed: () => state.addTodaySteps(1500),
                ),
                ActionChip(
                  label: const Text('+3 000 ш.'),
                  onPressed: () => state.addTodaySteps(3000),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 14),
            SizedBox(
              width: 190,
              child: FilledButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  state.toggleAutoStepsTracking();
                },
                style: FilledButton.styleFrom(
                  backgroundColor:
                      isDark ? AppColors.primaryLime : const Color(0xFF1F2421),
                  foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Подключить',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextButton(
            onPressed: onManualSteps,
            child: Text(
              'Внести количество шагов вручную',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// КАРТОЧКА «ЗАМЕТКИ — КАК ПРОШЁЛ ВАШ ДЕНЬ?» (Скрин 2)
// =============================================================================

class _DailyNotesCard extends StatelessWidget {
  final AppState state;
  final bool isDark;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;
  final VoidCallback onAddNote;

  const _DailyNotesCard({
    required this.state,
    required this.isDark,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
    required this.onAddNote,
  });

  @override
  Widget build(BuildContext context) {
    final notes = state.todayMoodNotes;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('☀️', style: TextStyle(fontSize: 28)),
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'Как прошёл ваш день?',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Следите за здоровьем и чувствами',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Text('⛈️', style: TextStyle(fontSize: 28)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onAddNote,
              style: FilledButton.styleFrom(
                backgroundColor:
                    isDark ? AppColors.primaryLime : const Color(0xFF1F2421),
                foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Добавить примечание',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final n in notes)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: elevated,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.moodEmoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                n.moodLabel,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                n.timeLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: secondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            n.text,
                            style: const TextStyle(fontSize: 12.5, height: 1.3),
                          ),
                          if (n.tags.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              children: n.tags
                                  .map(
                                    (t) => Text(
                                      '#$t',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => state.removeDailyMoodNote(n.id),
                      child: Icon(Icons.close_rounded, size: 16, color: secondary),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// МОДАЛЬНОЕ ОКНО: YAZIO ПОИСК + 📷 КАМЕРА ИИ + 📊 ШТРИХ-КОД + ⋯ БОЛЬШЕ (Скрин 3)
// =============================================================================

class _FoodPickerSheet extends StatefulWidget {
  final AppState state;
  final MealType initialMeal;
  final int initialMode; // 0=Поиск, 1=Камера, 2=Штрих-код, 3=Больше
  final VoidCallback onOpenRecipesTab;

  const _FoodPickerSheet({
    required this.state,
    required this.initialMeal,
    this.initialMode = 0,
    required this.onOpenRecipesTab,
  });

  @override
  State<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends State<_FoodPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _barcodeCtrl = TextEditingController();
  late int _mode = widget.initialMode;
  String _selectedCategory = FoodDatabase.catAll;
  String _sortMode = 'Частые'; // Частые | Последние | Избранное | Белок+ | Ккал-
  late MealType _selectedMeal = widget.initialMeal;
  int _sessionAddedCount = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  String _mealPrompt() {
    switch (_selectedMeal) {
      case MealType.breakfast:
        return 'Что вы ели на завтрак?';
      case MealType.lunch:
        return 'Что вы ели на обед?';
      case MealType.dinner:
        return 'Что вы ели на ужин?';
      case MealType.snack:
        return 'Что вы перекусили?';
    }
  }

  void _quickAddFood(FoodItem food) {
    HapticFeedback.lightImpact();
    widget.state.addFoodLog(food, food.defaultGrams, _selectedMeal);
    setState(() => _sessionAddedCount += 1);
  }

  void _openPortionSheet(FoodItem food) {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FoodPortionSheet(
        state: widget.state,
        food: food,
        initialMeal: _selectedMeal,
      ),
    ).then((added) {
      if (added == true && mounted) {
        setState(() => _sessionAddedCount += 1);
      }
    });
  }

  void _openCustomFoodSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CreateCustomFoodSheet(
        state: widget.state,
        defaultMeal: _selectedMeal,
      ),
    );
  }

  List<FoodItem> _filteredFoods() {
    var list = FoodDatabase.search(
      query: _searchCtrl.text,
      category: _selectedCategory,
      customFoods: widget.state.customFoods,
    );

    if (_sortMode == 'Избранное') {
      list = list.where((f) => widget.state.isFoodFavorite(f.id)).toList();
    } else if (_sortMode == 'Последние' && widget.state.recentFoodIds.isNotEmpty) {
      final idxMap = {
        for (int i = 0; i < widget.state.recentFoodIds.length; i++)
          widget.state.recentFoodIds[i]: i,
      };
      list = [...list]..sort((a, b) {
          final ia = idxMap[a.id] ?? 9999;
          final ib = idxMap[b.id] ?? 9999;
          return ia.compareTo(ib);
        });
    } else if (_sortMode == 'Белок+') {
      list = [...list]..sort((a, b) => b.proteinPer100.compareTo(a.proteinPer100));
    } else if (_sortMode == 'Ккал-') {
      list = [...list]..sort((a, b) => a.kcalPer100.compareTo(b.kcalPer100));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final tealAccent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    final cats = [
      ...FoodDatabase.categories,
      if (widget.state.customFoods.isNotEmpty) 'Свои продукты',
    ];
    final results = _filteredFoods();

    return DraggableScrollableSheet(
      initialChildSize: 0.93,
      minChildSize: 0.6,
      maxChildSize: 0.97,
      builder: (ctx, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: secondary.withAlpha(110),
                borderRadius: BorderRadius.circular(99),
              ),
            ),

            // Верхняя строка: зелёный счётчик (0) | Название приёма пищи | Закрыть (Скрин 3!)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _sessionAddedCount > 0
                          ? tealAccent.withAlpha(35)
                          : Colors.transparent,
                      border: Border.all(color: tealAccent, width: 1.8),
                    ),
                    child: Text(
                      '$_sessionAddedCount',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: tealAccent,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: DropdownButton<MealType>(
                        value: _selectedMeal,
                        underline: const SizedBox.shrink(),
                        borderRadius: BorderRadius.circular(14),
                        items: MealType.values
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  m.title,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedMeal = v);
                        },
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),

            // 4 квадратные кнопки режимов: Поиск | Камера | Штрих-код | Больше (Скрин 3!)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _PickerModeTile(
                    emoji: '🔍',
                    label: 'Поиск',
                    selected: _mode == 0,
                    accent: tealAccent,
                    surface: surface,
                    border: border,
                    onTap: () => setState(() => _mode = 0),
                  ),
                  const SizedBox(width: 8),
                  _PickerModeTile(
                    emoji: '📷',
                    label: 'Камера',
                    selected: _mode == 1,
                    accent: tealAccent,
                    surface: surface,
                    border: border,
                    onTap: () => setState(() => _mode = 1),
                  ),
                  const SizedBox(width: 8),
                  _PickerModeTile(
                    emoji: '📊',
                    label: 'Штрих-код',
                    selected: _mode == 2,
                    accent: tealAccent,
                    surface: surface,
                    border: border,
                    onTap: () => setState(() => _mode = 2),
                  ),
                  const SizedBox(width: 8),
                  _PickerModeTile(
                    emoji: '⋯',
                    label: 'Больше',
                    selected: _mode == 3,
                    accent: tealAccent,
                    surface: surface,
                    border: border,
                    onTap: () => setState(() => _mode = 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Контент выбранного режима
            Expanded(
              child: _mode == 0
                  ? _buildSearchMode(
                      scrollCtrl: scrollCtrl,
                      cats: cats,
                      results: results,
                      surface: surface,
                      border: border,
                      secondary: secondary,
                      accent: tealAccent,
                    )
                  : _mode == 1
                      ? _buildAiCameraMode(
                          scrollCtrl: scrollCtrl,
                          surface: surface,
                          elevated: elevated,
                          border: border,
                          secondary: secondary,
                          accent: tealAccent,
                        )
                      : _mode == 2
                          ? _buildBarcodeMode(
                              scrollCtrl: scrollCtrl,
                              surface: surface,
                              elevated: elevated,
                              border: border,
                              secondary: secondary,
                              accent: tealAccent,
                            )
                          : _buildMoreMode(
                              surface: surface,
                              border: border,
                              secondary: secondary,
                              accent: tealAccent,
                            ),
            ),

            // Нижняя кнопка «Готово» (Скрин 3!)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.primaryLime
                          : const Color(0xFF1F2421),
                      foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      _sessionAddedCount > 0
                          ? 'Готово (добавлено: $_sessionAddedCount)'
                          : 'Готово',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchMode({
    required ScrollController scrollCtrl,
    required List<String> cats,
    required List<FoodItem> results,
    required Color surface,
    required Color border,
    required Color secondary,
    required Color accent,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: _mealPrompt(),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: accent, width: 1.4),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: accent.withAlpha(150), width: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Два дропдауна рядом: Продукты ▾ | Частые ▾ (Скрин 3!)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: cats.contains(_selectedCategory)
                          ? _selectedCategory
                          : cats.first,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(14),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      items: cats
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(
                                c == FoodDatabase.catAll ? 'Продукты (Все)' : c,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCategory = v);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortMode,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(14),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Частые', child: Text('Частые')),
                        DropdownMenuItem(value: 'Последние', child: Text('Последние')),
                        DropdownMenuItem(value: 'Избранное', child: Text('Избранное ★')),
                        DropdownMenuItem(value: 'Белок+', child: Text('Больше белка')),
                        DropdownMenuItem(value: 'Ккал-', child: Text('Меньше ккал')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _sortMode = v);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Text(
                    'Ничего не найдено — попробуй другое слово',
                    style: TextStyle(color: secondary, fontWeight: FontWeight.w600),
                  ),
                )
              : ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => Divider(height: 1, color: border),
                  itemBuilder: (ctx, idx) {
                    final item = results[idx];
                    final portionKcal = item.kcalFor(item.defaultGrams).round();
                    final isFav = widget.state.isFoodFavorite(item.id);
                    return InkWell(
                      onTap: () => _openPortionSheet(item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            Text(item.emoji, style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.servingLabel} • Б ${item.proteinFor(item.defaultGrams).round()}г',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: () {
                                widget.state.toggleFavoriteFood(item.id);
                                setState(() {});
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  isFav
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 18,
                                  color: isFav
                                      ? AppColors.morningAmber
                                      : secondary.withAlpha(140),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$portionKcal ккал',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: () => _quickAddFood(item),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: accent, width: 1.8),
                                ),
                                child: Icon(Icons.add_rounded, size: 19, color: accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Режим 1: 📷 ИИ-КАМЕРА (распознавание блюда и КБЖУ по фото тарелки)
  Widget _buildAiCameraMode({
    required ScrollController scrollCtrl,
    required Color surface,
    required Color elevated,
    required Color border,
    required Color secondary,
    required Color accent,
  }) {
    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withAlpha(120)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('📷', style: TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ИИ-распознавание тарелки',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      'Нейросеть определяет состав блюда, вес и КБЖУ за 1 клик',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final preset in AiCameraMealCatalog.presets) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    SizedBox(
                      height: 136,
                      width: double.infinity,
                      child: Image.network(
                        preset.imageUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 500,
                        errorBuilder: (_, _, _) => Container(
                          color: elevated,
                          alignment: Alignment.center,
                          child: Text(preset.emoji, style: const TextStyle(fontSize: 40)),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(165),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'AI точность ${preset.confidencePct}% • ~${preset.estimatedGrams.round()} г',
                          style: const TextStyle(
                            color: AppColors.primaryLime,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preset.detectedLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preset.detectedComponents.join(' • '),
                        style: TextStyle(fontSize: 11.5, color: secondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '${preset.food.kcalFor(preset.estimatedGrams).round()} ккал • Б ${preset.food.proteinFor(preset.estimatedGrams).round()}г',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: accent,
                            ),
                          ),
                          const Spacer(),
                          OutlinedButton(
                            onPressed: () => _openPortionSheet(preset.food),
                            child: const Text('Вес'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => _quickAddFood(preset.food),
                            child: const Text('+ В дневник'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // Режим 2: 📊 ШТРИХ-КОД (сканер Казахстана 487... и СНГ)
  Widget _buildBarcodeMode({
    required ScrollController scrollCtrl,
    required Color surface,
    required Color elevated,
    required Color border,
    required Color secondary,
    required Color accent,
  }) {
    final matched = KzBarcodeDatabase.findByCode(_barcodeCtrl.text);

    return ListView(
      controller: scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        // Видоискатель сканера штрих-кодов
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withAlpha(150)),
          ),
          child: Column(
            children: [
              const Text(
                '📊 Сканер штрих-кодов РК / СНГ (EAN-13)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 68,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(120),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.streakCoral, width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      '║▌│█║▌│ █║▌│█│║▌║',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 22,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Container(
                      height: 2,
                      width: 180,
                      color: AppColors.streakCoral,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _barcodeCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Введите штрих-код (напр. 4870002510124)',
                  hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
                  prefixIcon: const Icon(Icons.qr_code_scanner_rounded,
                      color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white.withAlpha(18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (matched != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: accent.withAlpha(24),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent, width: 1.6),
            ),
            child: Row(
              children: [
                Text(matched.food.emoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${matched.brand} • ${matched.code}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                      Text(
                        matched.food.name,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${matched.food.kcalFor(matched.food.defaultGrams).round()} ккал (${matched.food.servingLabel})',
                        style: TextStyle(fontSize: 12, color: secondary),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => _quickAddFood(matched.food),
                  child: const Text('+ Добавить'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        const Text(
          'Быстрое сканирование (популярные товары РК)',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        for (final bp in KzBarcodeDatabase.products) ...[
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              _barcodeCtrl.text = bp.code;
              setState(() {});
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Text(bp.food.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bp.food.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${bp.brand} • ${bp.code} • ${bp.food.kcalFor(bp.food.defaultGrams).round()} ккал',
                          style: TextStyle(fontSize: 11.5, color: secondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _quickAddFood(bp.food),
                    icon: Icon(Icons.add_circle_outline_rounded, color: accent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  // Режим 3: ⋯ БОЛЬШЕ (Свой продукт, Быстрые калории, Рецепты)
  Widget _buildMoreMode({
    required Color surface,
    required Color border,
    required Color secondary,
    required Color accent,
  }) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        _MoreActionCard(
          emoji: '🍽️',
          title: 'Создать свой продукт / блюдо',
          subtitle: 'Введи своё КБЖУ на 100 г и сохрани в личную базу',
          surface: surface,
          border: border,
          secondary: secondary,
          onTap: _openCustomFoodSheet,
        ),
        const SizedBox(height: 10),
        _MoreActionCard(
          emoji: '👨‍🍳',
          title: 'Добавить из каталога «Рецепты»',
          subtitle: 'Выбирай ПП-блюда по калорийности 50–600 ккал',
          surface: surface,
          border: border,
          secondary: secondary,
          onTap: widget.onOpenRecipesTab,
        ),
        const SizedBox(height: 10),
        _MoreActionCard(
          emoji: '⚡',
          title: 'Быстрый перекус (+150 ккал)',
          subtitle: 'Мгновенно записать калории без поиска по базе',
          surface: surface,
          border: border,
          secondary: secondary,
          onTap: () {
            _quickAddFood(
              const FoodItem(
                id: 'quick_150',
                name: 'Быстрый перекус',
                category: 'Быстрые',
                emoji: '⚡',
                kcalPer100: 150,
                proteinPer100: 8,
                fatPer100: 5,
                carbsPer100: 18,
                defaultGrams: 100,
                servingLabel: '1 порция',
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PickerModeTile extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final Color accent;
  final Color surface;
  final Color border;
  final VoidCallback onTap;

  const _PickerModeTile({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.accent,
    required this.surface,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? accent.withAlpha(24) : surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? accent : border,
                  width: selected ? 1.8 : 1.0,
                ),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreActionCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color surface;
  final Color border;
  final Color secondary;
  final VoidCallback onTap;

  const _MoreActionCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.border,
    required this.secondary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// МОДАЛЬНЫЕ ОКНА: ПОРЦИЯ, ШАГИ ВРУЧНУЮ, ЗАМЕТКА НАСТРОЕНИЯ, ДОП. АКТИВНОСТЬ, СВОЙ ПРОДУКТ
// =============================================================================

class _ManualStepsSheet extends StatefulWidget {
  final AppState state;

  const _ManualStepsSheet({required this.state});

  @override
  State<_ManualStepsSheet> createState() => _ManualStepsSheetState();
}

class _ManualStepsSheetState extends State<_ManualStepsSheet> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.state.todaySteps > 0 ? widget.state.todaySteps.toString() : '',
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '👟 Внести количество шагов за сегодня',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Например: 8500',
                suffixText: 'шагов',
                filled: true,
                fillColor: elevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in [3000, 5000, 8000, 10000, 15000])
                  ActionChip(
                    label: Text('$v ш.'),
                    onPressed: () => setState(() => _ctrl.text = '$v'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final val = int.tryParse(_ctrl.text.trim()) ?? 0;
                  widget.state.setTodaySteps(val);
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Сохранить шаги',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyMoodNoteSheet extends StatefulWidget {
  final AppState state;

  const _DailyMoodNoteSheet({required this.state});

  @override
  State<_DailyMoodNoteSheet> createState() => _DailyMoodNoteSheetState();
}

class _DailyMoodNoteSheetState extends State<_DailyMoodNoteSheet> {
  final _ctrl = TextEditingController();
  int _moodIdx = 0;
  final Set<String> _selectedTags = {'Энергия'};

  static const _moods = [
    ('☀️', 'Отлично'),
    ('😊', 'Хорошо'),
    ('⛅', 'Нормально'),
    ('😴', 'Устал'),
    ('⛈️', 'Стресс'),
  ];

  static const _tags = ['Энергия', 'Хороший сон', 'Крепатура', 'Лёгкость', 'Голод', 'Фокус'];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Как прошёл ваш день?',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(_moods.length, (i) {
                  final m = _moods[i];
                  final sel = i == _moodIdx;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _moodIdx = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primaryLime.withAlpha(38) : elevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: sel ? AppColors.primaryLime : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(m.$1, style: const TextStyle(fontSize: 24)),
                          const SizedBox(height: 3),
                          Text(
                            m.$2,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _tags.map((t) {
                  final active = _selectedTags.contains(t);
                  return FilterChip(
                    label: Text(t, style: const TextStyle(fontSize: 12)),
                    selected: active,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _selectedTags.add(t);
                        } else {
                          _selectedTags.remove(t);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Запиши мысли о питании, сне или тренировке…',
                  filled: true,
                  fillColor: elevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final m = _moods[_moodIdx];
                    widget.state.addDailyMoodNote(
                      moodEmoji: m.$1,
                      moodLabel: m.$2,
                      text: _ctrl.text,
                      tags: _selectedTags.toList(),
                    );
                    Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Сохранить примечание (+5 XP)',
                    style: TextStyle(fontWeight: FontWeight.w900),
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

class _FoodPortionSheet extends StatefulWidget {
  final AppState state;
  final FoodItem food;
  final MealType initialMeal;

  const _FoodPortionSheet({
    required this.state,
    required this.food,
    required this.initialMeal,
  });

  @override
  State<_FoodPortionSheet> createState() => _FoodPortionSheetState();
}

class _FoodPortionSheetState extends State<_FoodPortionSheet> {
  late double _grams = widget.food.defaultGrams;
  late final MealType _meal = widget.initialMeal;
  late final TextEditingController _gramsCtrl = TextEditingController(
    text: widget.food.defaultGrams.round().toString(),
  );

  @override
  void dispose() {
    _gramsCtrl.dispose();
    super.dispose();
  }

  void _setGrams(double g) {
    final safe = g.clamp(5.0, 3000.0);
    setState(() {
      _grams = safe;
      _gramsCtrl.text = safe.round().toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    final f = widget.food;
    final kcal = f.kcalFor(_grams).round();
    final p = f.proteinFor(_grams);
    final fat = f.fatFor(_grams);
    final c = f.carbsFor(_grams);

    final presets = <double>{f.defaultGrams, 50, 100, 150, 200, 300}.toList()
      ..sort();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: secondary.withAlpha(110),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(f.emoji, style: const TextStyle(fontSize: 30)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${f.category} • ${f.servingLabel}',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: elevated,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniNutrient(label: 'Калории', value: '$kcal', unit: 'ккал', color: accent),
                    _MiniNutrient(label: 'Белки', value: p.toStringAsFixed(1), unit: 'г', color: AppColors.xpBlue),
                    _MiniNutrient(label: 'Жиры', value: fat.toStringAsFixed(1), unit: 'г', color: AppColors.morningAmber),
                    _MiniNutrient(label: 'Углеводы', value: c.toStringAsFixed(1), unit: 'г', color: AppColors.impulsePurple),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: () => _setGrams(_grams - 25),
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _gramsCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      decoration: InputDecoration(
                        suffixText: 'г / мл',
                        filled: true,
                        fillColor: elevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (txt) {
                        final parsed = double.tryParse(txt.replaceAll(',', '.'));
                        if (parsed != null && parsed > 0) {
                          setState(() => _grams = parsed.clamp(1.0, 5000.0));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () => _setGrams(_grams + 25),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presets.map((g) {
                  final active = (_grams - g).abs() < 0.5;
                  return ChoiceChip(
                    label: Text('${g.round()} г'),
                    selected: active,
                    selectedColor: accent,
                    onSelected: (_) => _setGrams(g),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    widget.state.addFoodLog(f, _grams, _meal);
                    Navigator.pop(context, true);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    'Добавить ($kcal ккал) в ${_meal.title}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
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

class _MiniNutrient extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _MiniNutrient({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value $unit',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: color),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _ExtraBurnSheet extends StatefulWidget {
  final AppState state;

  const _ExtraBurnSheet({required this.state});

  @override
  State<_ExtraBurnSheet> createState() => _ExtraBurnSheetState();
}

class _ExtraBurnSheetState extends State<_ExtraBurnSheet> {
  final TextEditingController _customTitleCtrl = TextEditingController();
  final TextEditingController _customKcalCtrl = TextEditingController();
  final TextEditingController _customMinCtrl = TextEditingController(text: '30');

  @override
  void dispose() {
    _customTitleCtrl.dispose();
    _customKcalCtrl.dispose();
    _customMinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final weight = widget.state.currentWeightKg;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            const Text(
              '🔥 Добавить активность',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              'Расчёт адаптирован под вес ${weight.toStringAsFixed(1)} кг',
              style: TextStyle(fontSize: 12, color: secondary),
            ),
            const SizedBox(height: 12),
            for (final preset in kActivityBurnPresets) ...[
              Builder(builder: (context) {
                final estKcal = preset.estimateKcal(preset.defaultMinutes, weight);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      widget.state.addExtraBurn(
                        title: preset.title,
                        kcal: estKcal,
                        minutes: preset.defaultMinutes,
                        emoji: preset.emoji,
                      );
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        color: elevated,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(preset.emoji, style: const TextStyle(fontSize: 19)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${preset.title} (${preset.defaultMinutes} мин)',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            '-$estKcal ккал',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.streakCoral,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _customTitleCtrl,
              decoration: InputDecoration(
                hintText: 'Своя активность (напр. Прогулка)',
                filled: true,
                fillColor: elevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customKcalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Ккал',
                      filled: true,
                      fillColor: elevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _customMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'Минуты',
                      filled: true,
                      fillColor: elevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                final kcal = int.tryParse(_customKcalCtrl.text.trim()) ?? 0;
                final mins = int.tryParse(_customMinCtrl.text.trim()) ?? 30;
                if (kcal <= 0) return;
                widget.state.addExtraBurn(
                  title: _customTitleCtrl.text.trim().isEmpty
                      ? 'Своя активность'
                      : _customTitleCtrl.text.trim(),
                  kcal: kcal,
                  minutes: mins,
                );
                Navigator.pop(context);
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.streakCoral,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Записать', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateCustomFoodSheet extends StatefulWidget {
  final AppState state;
  final MealType defaultMeal;

  const _CreateCustomFoodSheet({
    required this.state,
    required this.defaultMeal,
  });

  @override
  State<_CreateCustomFoodSheet> createState() => _CreateCustomFoodSheetState();
}

class _CreateCustomFoodSheetState extends State<_CreateCustomFoodSheet> {
  final _nameCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _protCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _gramsCtrl = TextEditingController(text: '150');
  bool _logImmediately = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _protCtrl.dispose();
    _fatCtrl.dispose();
    _carbsCtrl.dispose();
    _gramsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '🍽️ Добавить свой продукт',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  hintText: 'Название (напр. Домашний плов)',
                  filled: true,
                  fillColor: elevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _numField(_kcalCtrl, 'Ккал/100г', elevated),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(_protCtrl, 'Белки', elevated),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _numField(_fatCtrl, 'Жиры', elevated),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(_carbsCtrl, 'Углеводы', elevated),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _numField(_gramsCtrl, 'Порция г', elevated),
                  ),
                ],
              ),
              SwitchListTile(
                value: _logImmediately,
                onChanged: (v) => setState(() => _logImmediately = v),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Сразу записать в ${widget.defaultMeal.title}',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final name = _nameCtrl.text.trim();
                    final kcal = double.tryParse(_kcalCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    if (name.isEmpty || kcal <= 0) return;
                    final prot = double.tryParse(_protCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    final fat = double.tryParse(_fatCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    final carbs = double.tryParse(_carbsCtrl.text.trim().replaceAll(',', '.')) ?? 0;
                    final grams = double.tryParse(_gramsCtrl.text.trim().replaceAll(',', '.')) ?? 100;
                    final item = FoodItem(
                      id: 'cf_${DateTime.now().microsecondsSinceEpoch}',
                      name: name,
                      category: 'Свои продукты',
                      emoji: '🍽️',
                      kcalPer100: kcal,
                      proteinPer100: prot,
                      fatPer100: fat,
                      carbsPer100: carbs,
                      defaultGrams: grams,
                      servingLabel: '1 порция (${grams.round()} г)',
                      isCustom: true,
                    );
                    widget.state.addCustomFood(item);
                    if (_logImmediately) {
                      widget.state.addFoodLog(item, grams, widget.defaultMeal);
                    }
                    Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'Сохранить продукт',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String hint, Color fill) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
