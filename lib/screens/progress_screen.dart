import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import 'bars_rpg_reset_screen.dart';
import 'kineto_pro_screen.dart';

class ProgressScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback? onOpenDirect;
  const ProgressScreen({super.key, required this.state, this.onOpenDirect});

  void _showAddPrDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final weightCtrl = TextEditingController(text: '60');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новый личный рекорд (PR)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Упражнение (напр. Становая тяга)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            _numField(weightCtrl, 'Рабочий вес (кг)'),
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
              final w = double.tryParse(weightCtrl.text.replaceAll(',', '.'));
              if (nameCtrl.text.trim().isNotEmpty && w != null && w > 0) {
                state.logPersonalRecord(nameCtrl.text, w);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить PR'),
          ),
        ],
      ),
    );
  }

  void _showEditBodyDialog(BuildContext context) {
    final weightCtrl =
        TextEditingController(text: state.currentWeightKg.toStringAsFixed(1));
    final heightCtrl =
        TextEditingController(text: state.heightCm.toStringAsFixed(0));
    final targetCtrl =
        TextEditingController(text: state.targetWeightKg.toStringAsFixed(1));
    final ageCtrl = TextEditingController(text: '${state.age}');
    final chestCtrl =
        TextEditingController(text: state.chestCm.toStringAsFixed(0));
    final waistCtrl =
        TextEditingController(text: state.waistCm.toStringAsFixed(0));
    final hipsCtrl =
        TextEditingController(text: state.hipsCm.toStringAsFixed(0));
    final bicepsCtrl =
        TextEditingController(text: state.bicepsCm.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Параметры тела и замеры'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _numField(weightCtrl, 'Текущий вес (кг)'),
              const SizedBox(height: 10),
              _numField(targetCtrl, 'Целевой вес (кг)'),
              const SizedBox(height: 10),
              _numField(heightCtrl, 'Рост (см)'),
              const SizedBox(height: 10),
              _numField(ageCtrl, 'Возраст (лет)'),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(child: _numField(chestCtrl, 'Грудь (см)')),
                  const SizedBox(width: 8),
                  Expanded(child: _numField(waistCtrl, 'Талия (см)')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _numField(hipsCtrl, 'Бёдра (см)')),
                  const SizedBox(width: 8),
                  Expanded(child: _numField(bicepsCtrl, 'Бицепс (см)')),
                ],
              ),
            ],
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
              final w = double.tryParse(weightCtrl.text.replaceAll(',', '.'));
              if (w != null && w >= 30 && w <= 250 && w != state.currentWeightKg) {
                state.addWeight(w);
              }
              state.updateBodyProfile(
                height: double.tryParse(heightCtrl.text.replaceAll(',', '.')),
                targetWeight:
                    double.tryParse(targetCtrl.text.replaceAll(',', '.')),
                newAge: int.tryParse(ageCtrl.text),
                chest: double.tryParse(chestCtrl.text.replaceAll(',', '.')),
                waist: double.tryParse(waistCtrl.text.replaceAll(',', '.')),
                hips: double.tryParse(hipsCtrl.text.replaceAll(',', '.')),
                biceps: double.tryParse(bicepsCtrl.text.replaceAll(',', '.')),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = state.language;
    final days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final maxMin = state.weeklyMinutes.reduce((a, b) => a > b ? a : b);
    final safeMax = maxMin == 0 ? 40 : maxMin;

    final leagueUsers = [
      {'name': 'Данияр (Алматы)', 'xp': 1520, 'me': false},
      {'name': '${state.userName} (Ты)', 'xp': state.xp, 'me': true},
      {'name': 'Алина (Астана)', 'xp': 1180, 'me': false},
      {'name': 'Тимур (Шымкент)', 'xp': 940, 'me': false},
    ]..sort((a, b) => (b['xp'] as int).compareTo(a['xp'] as int));

    final bmi = state.bmi;
    final bmiNorm = ((bmi - 15) / 20).clamp(0.0, 1.0);
    final bmiColor = bmi < 18.5
        ? AppColors.xpBlue
        : bmi < 25
            ? AppColors.primaryLime
            : bmi < 30
                ? AppColors.morningAmber
                : AppColors.streakCoral;

    final diffToGoal = state.currentWeightKg - state.targetWeightKg;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Text(
                AppStrings.t(lang, 'nav_progress'),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: () => _showEditBodyDialog(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Замеры'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // RPG-Прокачка «Путь Барса 66 дней» + Радар 5 статов
          Builder(
            builder: (_) {
              final rpg = state.barsRpgSnapshot;
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => openBarsRpgResetScreen(context, state),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      colors: [
                        rpg.rank.color.withAlpha(32),
                        const Color(0xFF38BDF8).withAlpha(24),
                      ],
                    ),
                    border: Border.all(color: rpg.rank.color.withAlpha(140)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.radar_rounded, color: rpg.rank.color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Путь Барса: День ${rpg.currentDay}/66 • [${rpg.rank.code}] ${rpg.rank.title}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Карточка: Рост, Вес, Цель, ИМТ (BMI) + Дневные нормы
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MetricMini(
                        label: 'Рост',
                        value: '${state.heightCm.round()} см',
                      ),
                      _MetricMini(
                        label: 'Вес',
                        value: '${state.currentWeightKg.toStringAsFixed(1)} кг',
                        highlight: AppColors.primaryLime,
                      ),
                      _MetricMini(
                        label: 'Цель',
                        value: '${state.targetWeightKg.toStringAsFixed(1)} кг',
                      ),
                      _MetricMini(
                        label: 'До цели',
                        value:
                            '${diffToGoal > 0 ? '-' : '+'}${diffToGoal.abs().toStringAsFixed(1)} кг',
                        highlight: AppColors.xpBlue,
                      ),
                    ],
                  ),
                  const Divider(height: 26),
                  Row(
                    children: [
                      const Text('Индекс массы тела (ИМТ)',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text(
                        '${bmi.toStringAsFixed(1)} • ${state.bmiStatus}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: bmiColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: bmiNorm,
                      minHeight: 8,
                      backgroundColor: AppColors.darkBorder,
                      color: bmiColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Норма калорий',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondaryDark)),
                              const SizedBox(height: 2),
                              Text(
                                '${state.dailyCaloriesNorm} ккал',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.morningAmber),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Норма воды',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondaryDark)),
                              const SizedBox(height: 2),
                              Text(
                                '${state.dailyWaterLiters.toStringAsFixed(1)} л / день',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.xpBlue),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Линейный график динамики веса + объёмы тела
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.show_chart_rounded,
                          color: AppColors.primaryLime),
                      const SizedBox(width: 8),
                      const Text(
                        'Динамика веса и объёмы',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WeightChartPainter(
                        entries: state.weightHistory,
                        targetKg: state.targetWeightKg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MetricMini(
                          label: 'Грудь', value: '${state.chestCm.round()} см'),
                      _MetricMini(
                          label: 'Талия', value: '${state.waistCm.round()} см'),
                      _MetricMini(
                          label: 'Бёдра', value: '${state.hipsCm.round()} см'),
                      _MetricMini(
                          label: 'Бицепс',
                          value: '${state.bicepsCm.round()} см'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Карта восстановления мышц (по отзывам пользователей Fitbod / NTC)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.accessibility_new_rounded,
                          color: AppColors.xpBlue),
                      SizedBox(width: 8),
                      Text(
                        'Восстановление мышц',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final entry in const [
                    ('upper', 'Верх тела (грудь, спина, плечи)'),
                    ('core', 'Кор и пресс'),
                    ('lower', 'Ноги и ягодицы'),
                    ('cardio', 'Кардио и выносливость'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Builder(
                        builder: (context) {
                          final pct =
                              (state.muscleRecovery[entry.$1] ?? 90).clamp(0, 100);
                          final color = pct >= 80
                              ? AppColors.primaryLime
                              : pct >= 55
                                  ? AppColors.morningAmber
                                  : AppColors.streakCoral;
                          final status = pct >= 80
                              ? 'Готово'
                              : pct >= 55
                                  ? 'Умеренно'
                                  : 'Нужен отдых';
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      entry.$2,
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  Text(
                                    '$pct% • $status',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: pct / 100.0,
                                  minHeight: 7,
                                  backgroundColor: AppColors.darkBorder,
                                  color: color,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Личные рекорды (PR) и отправка отчёта тренеру в Дайрект
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded,
                          color: AppColors.primaryLime),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Личные рекорды (PR)',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showAddPrDialog(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Рекорд'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: state.personalRecords.entries
                        .map((e) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.primaryLime.withAlpha(90),
                                ),
                              ),
                              child: Text(
                                '${e.key}: ${e.value.toStringAsFixed(1)} кг',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.xpBlue,
                        side: const BorderSide(color: AppColors.xpBlue),
                      ),
                      onPressed: () {
                        final coachName = state.shareProgressToCoach();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Сводка прогресса отправлена в «Импульс»: $coachName 📊'),
                            action: onOpenDirect != null
                                ? SnackBarAction(
                                    label: 'Открыть',
                                    onPressed: onOpenDirect!,
                                  )
                                : null,
                          ),
                        );
                      },
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text(
                        'Отправить прогресс тренеру в Импульс',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // График активности за неделю
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.t(lang, 'weekly_activity'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 130,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(7, (i) {
                        final val = state.weeklyMinutes[i];
                        final h = (val / safeMax) * 90;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              val > 0 ? '$val' : '',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondaryDark),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 24,
                              height: h < 6 ? 6 : h,
                              decoration: BoxDecoration(
                                color: val > 0
                                    ? AppColors.primaryLime
                                    : AppColors.darkBorder,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              days[i],
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Казахстанская лига
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield, color: AppColors.morningAmber),
                      const SizedBox(width: 8),
                      Text(
                        '${AppStrings.t(lang, 'league_title')} 🇰🇿',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...leagueUsers.asMap().entries.map((e) {
                    final rank = e.key + 1;
                    final u = e.value;
                    final isMe = u['me'] as bool;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isMe
                            ? AppColors.primaryLime.withAlpha(30)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: isMe
                            ? Border.all(
                                color: AppColors.primaryLime.withAlpha(120))
                            : null,
                      ),
                      child: Row(
                        children: [
                          Text('#$rank',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              u['name'] as String,
                              style: TextStyle(
                                fontWeight:
                                    isMe ? FontWeight.w800 : FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            '${u['xp']} XP',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.xpBlue,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Дневник рабочих весов и повторений для зала (как в Hevy)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fitness_center_rounded,
                          color: AppColors.xpBlue, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Дневник зала (Рабочие веса)',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (!state.isPro)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD700).withAlpha(32),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFFD700),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (state.gymJournal.isEmpty)
                    const Text(
                      'Открой любую силовую или тренировку «В зале» и нажми «Веса / подходы (Зал)» в плеере — здесь сохранятся твои рабочие веса, прошлые подходы и 1RM.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryDark,
                        height: 1.35,
                      ),
                    )
                  else
                    ...state.gymJournal.values.map((rec) {
                      final setsLine = rec.lastSets
                          .map((s) =>
                              '${s.weightKg % 1 == 0 ? s.weightKg.toStringAsFixed(0) : s.weightKg.toStringAsFixed(1)}×${s.reps}')
                          .join(' • ');
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.xpBlue.withAlpha(80),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    rec.displayName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                Text(
                                  '1RM ~${rec.best1RmKg.round()} кг',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primaryLime,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Прошлый раз (${rec.lastDateLabel}): $setsLine',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Макс. вес: ${rec.bestWeightKg.toStringAsFixed(1)} кг • Тоннаж: ${rec.lastTotalVolume.round()} кг',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.xpBlue,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Графики замеров тела (грудь / талия / бицепс) — Kineto PRO
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.straighten_rounded,
                          color: AppColors.primaryLime, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Графики замеров (Грудь / Талия / Бицепс)',
                          style: TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w800),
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
                  const SizedBox(height: 10),
                  if (state.canUseProProgressAnalytics) ...[
                    Row(
                      children: [
                        _LegendItem(
                          color: AppColors.primaryLime,
                          label: 'Грудь ${state.chestCm.round()} см',
                        ),
                        const SizedBox(width: 12),
                        _LegendItem(
                          color: AppColors.streakCoral,
                          label: 'Талия ${state.waistCm.round()} см',
                        ),
                        const SizedBox(width: 12),
                        _LegendItem(
                          color: AppColors.xpBlue,
                          label: 'Бицепс ${state.bicepsCm.round()} см',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 125,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _MeasurementsChartPainter(
                          entries: state.measurementHistory,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _showEditBodyDialog(context),
                        icon: const Icon(Icons.add_chart_rounded, size: 17),
                        label: const Text('Обновить замеры'),
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Текущие: Грудь ${state.chestCm.round()} см • Талия ${state.waistCm.round()} см • Бицепс ${state.bicepsCm.round()} см',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondaryDark),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFFD700),
                          side: const BorderSide(color: Color(0xFFFFD700)),
                        ),
                        onPressed: () => openKinetoProScreen(
                          context,
                          state,
                          reason:
                              'Графики динамики замеров (грудь, талия, бицепс), полная история и экспорт данных доступны в Kineto PRO.',
                        ),
                        icon: const Icon(Icons.lock_open_rounded, size: 17),
                        label: const Text(
                          'Открыть графики замеров в Kineto PRO',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // История тренировок + Экспорт данных (Kineto PRO)
          Row(
            children: [
              Text(
                AppStrings.t(lang, 'history'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  if (!state.canUseProProgressAnalytics) {
                    openKinetoProScreen(
                      context,
                      state,
                      reason:
                          'Экспорт всех тренировок, замеров и рабочих весов доступен в Kineto PRO.',
                    );
                    return;
                  }
                  final report = state.buildFullExportReport();
                  Clipboard.setData(ClipboardData(text: report));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          '📤 Полный отчёт (тренировки, замеры и веса зала) скопирован в буфер!'),
                    ),
                  );
                },
                icon: Icon(
                  state.canUseProProgressAnalytics
                      ? Icons.ios_share_rounded
                      : Icons.lock_outline_rounded,
                  size: 17,
                  color: state.canUseProProgressAnalytics
                      ? AppColors.primaryLime
                      : const Color(0xFFFFD700),
                ),
                label: Text(
                  state.canUseProProgressAnalytics
                      ? 'Экспорт'
                      : 'Экспорт (PRO)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: state.canUseProProgressAnalytics
                        ? AppColors.primaryLime
                        : const Color(0xFFFFD700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (state.history.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  AppStrings.t(lang, 'no_history_yet'),
                  style: const TextStyle(color: AppColors.textSecondaryDark),
                ),
              ),
            ),
          ...(state.canUseProProgressAnalytics
                  ? state.history
                  : state.history.take(5))
              .map((log) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x28C8FF00),
                  child: Icon(Icons.check, color: AppColors.primaryLime),
                ),
                title: Text(log.title,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${log.dateLabel} • ${log.minutes} ${AppStrings.t(lang, 'min')} • ${log.calories} ${AppStrings.t(lang, 'kcal')}'),
                trailing: Text(
                  '+${log.xp} XP',
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: AppColors.xpBlue),
                ),
              ),
            );
          }),
          if (!state.canUseProProgressAnalytics && state.history.length > 5)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton.icon(
                onPressed: () => openKinetoProScreen(
                  context,
                  state,
                  reason:
                      'Полная история тренировок без лимита доступна в Kineto PRO.',
                ),
                icon: const Icon(Icons.workspace_premium_rounded,
                    color: Color(0xFFFFD700)),
                label: Text(
                  'Показать все ${state.history.length} тренировок (Kineto PRO)',
                  style: const TextStyle(
                      color: Color(0xFFFFD700), fontWeight: FontWeight.w800),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricMini extends StatelessWidget {
  final String label;
  final String value;
  final Color? highlight;
  const _MetricMini({required this.label, required this.value, this.highlight});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 11, color: AppColors.textSecondaryDark),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: highlight,
          ),
        ),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  final List<BodyMetricEntry> entries;
  final double targetKg;

  _WeightChartPainter({required this.entries, required this.targetKg});

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;
    final vals = entries.map((e) => e.weightKg).toList();
    final minVal = [...vals, targetKg].reduce((a, b) => a < b ? a : b) - 1.5;
    final maxVal = [...vals, targetKg].reduce((a, b) => a > b ? a : b) + 1.5;
    final span = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    double yFor(double v) =>
        size.height - ((v - minVal) / span) * (size.height - 20) - 10;

    // Линия цели (пунктир)
    final targetY = yFor(targetKg);
    final dashPaint = Paint()
      ..color = AppColors.xpBlue.withAlpha(130)
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, targetY), Offset(x + 5, targetY), dashPaint);
    }

    // Линия веса
    final path = Path();
    final linePaint = Paint()
      ..color = AppColors.primaryLime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final stepX =
        entries.length > 1 ? size.width / (entries.length - 1) : size.width / 2;
    final dotPaint = Paint()..color = AppColors.primaryLime;

    for (int i = 0; i < entries.length; i++) {
      final x = entries.length > 1 ? i * stepX : size.width / 2;
      final y = yFor(entries[i].weightKg);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 4.5, dotPaint);
    }
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) => true;
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _MeasurementsChartPainter extends CustomPainter {
  final List<BodyMeasurementEntry> entries;
  _MeasurementsChartPainter({required this.entries});

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    void drawSeries(List<double> vals, Color color, double minBase, double maxBase) {
      final lo = vals.reduce((a, b) => a < b ? a : b);
      final hi = vals.reduce((a, b) => a > b ? a : b);
      final minV = (lo < minBase ? lo : minBase) - 2;
      final maxV = (hi > maxBase ? hi : maxBase) + 2;
      final span = (maxV - minV) == 0 ? 1.0 : (maxV - minV);

      final path = Path();
      final stepX =
          vals.length > 1 ? size.width / (vals.length - 1) : size.width / 2;

      for (int i = 0; i < vals.length; i++) {
        final x = vals.length > 1 ? i * stepX : size.width / 2;
        final y = size.height - ((vals[i] - minV) / span) * (size.height - 20) - 10;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
        canvas.drawCircle(Offset(x, y), 4.0, Paint()..color = color);
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }

    drawSeries(entries.map((e) => e.chestCm).toList(), AppColors.primaryLime, 88, 112);
    drawSeries(entries.map((e) => e.waistCm).toList(), AppColors.streakCoral, 68, 96);
    drawSeries(entries.map((e) => e.bicepsCm).toList(), AppColors.xpBlue, 28, 44);
  }

  @override
  bool shouldRepaint(covariant _MeasurementsChartPainter oldDelegate) => true;
}
