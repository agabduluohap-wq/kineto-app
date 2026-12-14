import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/kino_mascot.dart';

class OnboardingScreen extends StatefulWidget {
  final AppState state;
  const OnboardingScreen({super.key, required this.state});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0; // 0..5 (6 шагов)
  bool _healthAccepted = true;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _handleCtrl;

  final List<String> _goals = [
    'Сила',
    'Выносливость',
    'Похудение',
    'Техника',
    'Гибкость',
  ];
  final List<String> _levels = ['Новичок', 'Средний', 'Продвинутый'];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.state.userName);
    _handleCtrl = TextEditingController(text: widget.state.userHandle);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    SoundService.instance.stopBackgroundMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final injuryKeys = allInjuryKeys
        .map((k) => (k, AppStrings.t(lang, 'injury_$k')))
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Прогресс-бар онбординга (6 шагов)
              Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => setState(() => _step--),
                    ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / 6,
                        minHeight: 8,
                        backgroundColor: AppColors.darkBorder,
                        color: AppColors.primaryLime,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Expanded(
                child: SingleChildScrollView(
                  child: _buildStepContent(lang, injuryKeys),
                ),
              ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: (_step == 0 && !_healthAccepted)
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          if (_step == 1 && _nameCtrl.text.trim().isNotEmpty) {
                            widget.state.updateBodyProfile(name: _nameCtrl.text);
                          }
                          if (_step < 5) {
                            setState(() => _step++);
                          } else {
                            widget.state.finishOnboarding();
                          }
                        },
                  child: Text(
                    _step < 5
                        ? AppStrings.t(lang, 'onb_next')
                        : AppStrings.t(lang, 'onb_finish'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(String lang, List<(String, String)> injuryKeys) {
    // Шаг 0: Язык, Пол, Приветствие
    if (_step == 0) {
      return Column(
        children: [
          const KinoMascot(slot: TimeOfDaySlot.day, size: 105),
          const SizedBox(height: 18),
          Text(
            AppStrings.t(lang, 'onb_welcome'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Text(
            AppStrings.t(lang, 'onb_sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, color: AppColors.textSecondaryDark),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: AppStrings.supportedLanguages.map((l) {
              final selected = widget.state.language == l['code'];
              return ChoiceChip(
                showCheckmark: false,
                label: Text('${l['flag']} ${l['name']}'),
                selected: selected,
                selectedColor: AppColors.primaryLime,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.darkBg : null,
                ),
                onSelected: (_) => widget.state.setLanguage(l['code']!),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: 'male',
                  icon: Icon(Icons.male, size: 18),
                  label: Text('Мужской')),
              ButtonSegment(
                  value: 'female',
                  icon: Icon(Icons.female, size: 18),
                  label: Text('Женский')),
            ],
            selected: {widget.state.gender},
            onSelectionChanged: (s) => widget.state.setGender(s.first),
          ),
          const SizedBox(height: 12),
          // Выбор роли при старте: Ученик или Тренер
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.directions_run_rounded, size: 18),
                  label: Text('Я Ученик / Атлет')),
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.sports_rounded, size: 18),
                  label: Text('Я Тренер')),
            ],
            selected: {widget.state.isCoachMode},
            onSelectionChanged: (s) => widget.state.setCoachMode(s.first),
          ),
          const SizedBox(height: 16),
          Card(
            child: CheckboxListTile(
              value: _healthAccepted,
              activeColor: AppColors.primaryLime,
              checkColor: AppColors.darkBg,
              title: Text(
                AppStrings.t(lang, 'onb_health_warn'),
                style: const TextStyle(fontSize: 13),
              ),
              onChanged: (v) => setState(() => _healthAccepted = v ?? false),
            ),
          ),
        ],
      );
    }

    // Шаг 1: Имя, Рост, Вес, Целевой вес, Возраст (с расчётом ИМТ)
    if (_step == 1) {
      final s = widget.state;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(lang, 'onb_params_title'),
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.t(lang, 'onb_params_sub'),
            style: TextStyle(fontSize: 14, color: AppColors.textSecondaryDark),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(
              labelText: AppStrings.t(lang, 'onb_name_hint'),
              prefixIcon: const Icon(Icons.person_outline),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onChanged: (v) => s.updateBodyProfile(name: v),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _handleCtrl,
            decoration: InputDecoration(
              labelText: 'Никнейм в «Импульсе» (@handle)',
              prefixIcon: const Icon(Icons.alternate_email_rounded),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onChanged: s.setUserHandle,
          ),
          const SizedBox(height: 14),

          _SliderCard(
            label: AppStrings.t(lang, 'height'),
            valueText: '${s.heightCm.round()} см',
            value: s.heightCm.clamp(135.0, 215.0),
            min: 135,
            max: 215,
            onChanged: (v) => s.updateBodyProfile(height: v.roundToDouble()),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            label: AppStrings.t(lang, 'current_weight'),
            valueText: '${s.currentWeightKg.toStringAsFixed(1)} кг',
            value: s.currentWeightKg.clamp(40.0, 150.0),
            min: 40,
            max: 150,
            onChanged: (v) => s.setInitialWeight((v * 2).round() / 2.0),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            label: AppStrings.t(lang, 'target_weight'),
            valueText: '${s.targetWeightKg.toStringAsFixed(1)} кг',
            value: s.targetWeightKg.clamp(40.0, 140.0),
            min: 40,
            max: 140,
            onChanged: (v) =>
                s.updateBodyProfile(targetWeight: (v * 2).round() / 2.0),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            label: AppStrings.t(lang, 'age'),
            valueText: '${s.age} лет',
            value: s.age.toDouble().clamp(14.0, 75.0),
            min: 14,
            max: 75,
            onChanged: (v) => s.updateBodyProfile(newAge: v.round()),
          ),
          const SizedBox(height: 10),
          _SliderCard(
            label: 'Средний сон в сутки',
            valueText: '${s.avgSleepHours.toStringAsFixed(1)} ч',
            value: s.avgSleepHours.clamp(5.0, 10.0),
            min: 5.0,
            max: 10.0,
            onChanged: (v) => s.setAvgSleepHours((v * 2).round() / 2.0),
          ),
          const SizedBox(height: 10),
          // Сколько воды пьёт сейчас в день (примерно)
          _SliderCard(
            label: 'Сколько воды пьёшь сейчас в день?',
            valueText: '${s.currentWaterIntakeLiters.toStringAsFixed(1)} л',
            value: s.currentWaterIntakeLiters.clamp(0.5, 4.0),
            min: 0.5,
            max: 4.0,
            onChanged: (v) => s.setCurrentWaterIntake((v * 10).round() / 10.0),
          ),
          const SizedBox(height: 10),
          // Сколько калорий ест примерно в день
          _SliderCard(
            label: 'Сколько калорий ешь примерно в день?',
            valueText: '${s.currentCaloriesIntake} ккал',
            value: s.currentCaloriesIntake.toDouble().clamp(1200.0, 4000.0),
            min: 1200,
            max: 4000,
            onChanged: (v) =>
                s.setCurrentCaloriesIntake((v / 50).round() * 50),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final preset in const [
                (1600, 'Мало ~1600'),
                (2200, 'Средне ~2200'),
                (2900, 'Плотно ~2900'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        side: BorderSide(
                          color: s.currentCaloriesIntake == preset.$1
                              ? AppColors.primaryLime
                              : Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      onPressed: () => s.setCurrentCaloriesIntake(preset.$1),
                      child: Text(
                        preset.$2,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Активность в течение дня (работа / учёба)',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'sedentary', label: Text('Сидячий')),
                ButtonSegment(value: 'moderate', label: Text('Умеренный')),
                ButtonSegment(value: 'active', label: Text('Активный')),
              ],
              selected: {s.lifestyleActivity},
              onSelectionChanged: (v) => s.setLifestyleActivity(v.first),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.xpBlue.withAlpha(28),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.xpBlue.withAlpha(110)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text('ИМТ',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondaryDark)),
                    Text(s.bmi.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryLime)),
                  ],
                ),
                Column(
                  children: [
                    const Text('Калории/день',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondaryDark)),
                    Text('${s.dailyCaloriesNorm} ккал',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.morningAmber)),
                  ],
                ),
                Column(
                  children: [
                    const Text('Вода/день',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondaryDark)),
                    Text('${s.dailyWaterLiters.toStringAsFixed(1)} л',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: AppColors.xpBlue)),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Шаг 2: Травмы и болезни (16 пунктов)
    if (_step == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.health_and_safety,
              size: 48, color: AppColors.xpBlue),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(lang, 'injuries_title'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(lang, 'injuries_sub'),
            style: const TextStyle(
                fontSize: 15, color: AppColors.textSecondaryDark),
          ),
          const SizedBox(height: 20),
          ...injuryKeys.map((pair) {
            final key = pair.$1;
            final label = pair.$2;
            final active = widget.state.injuries.contains(key);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                value: active,
                activeColor: AppColors.streakCoral,
                title: Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                onChanged: (_) => widget.state.toggleInjury(key),
              ),
            );
          }),
        ],
      );
    }

    // Шаг 3: Цель и уровень
    if (_step == 3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(lang, 'onb_goal_title'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _goals.map((g) {
              final selected = widget.state.userGoal == g;
              return ChoiceChip(
                showCheckmark: false,
                label: Text(g),
                selected: selected,
                selectedColor: AppColors.primaryLime,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.darkBg : null,
                ),
                onSelected: (_) => widget.state.setGoal(g),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          const Text(
            'Уровень подготовки',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ..._levels.map((lvl) {
            final selected = widget.state.userLevel == lvl;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: selected
                      ? AppColors.primaryLime
                      : Theme.of(context).colorScheme.outline,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ListTile(
                title: Text(lvl,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: selected
                    ? const Icon(Icons.check_circle,
                        color: AppColors.primaryLime)
                    : null,
                onTap: () => widget.state.setLevel(lvl),
              ),
            );
          }),
          const SizedBox(height: 18),
          const Text(
            'Где будешь тренироваться?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: 'Без инвентаря', label: Text('Без инвентаря')),
                ButtonSegment(value: 'Дома', label: Text('Дома')),
                ButtonSegment(value: 'Зал', label: Text('Зал')),
              ],
              selected: {widget.state.trainingLocation},
              onSelectionChanged: (s) =>
                  widget.state.setTrainingLocation(s.first),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Желаемая длительность тренировки',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [15, 30, 45, 60].map((min) {
              final sel = widget.state.dailyGoalMinutes == min;
              return ChoiceChip(
                showCheckmark: false,
                label: Text('$min мин'),
                selected: sel,
                selectedColor: AppColors.primaryLime,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sel ? AppColors.darkBg : null,
                ),
                onSelected: (_) => widget.state.setDailyGoalMinutes(min),
              );
            }).toList(),
          ),
        ],
      );
    }

    // Шаг 4: Любимые виды спорта
    if (_step == 4) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(lang, 'onb_sports_title'),
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: allSportsList.map((sport) {
              final selected = widget.state.favoriteSports.contains(sport);
              return FilterChip(
                showCheckmark: false,
                label: Text(sport),
                selected: selected,
                selectedColor: AppColors.primaryLime,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.darkBg : null,
                ),
                onSelected: (_) => widget.state.toggleFavoriteSport(sport),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          Text(
            'Тренировок в неделю: ${widget.state.weeklyGoalDays}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Slider(
            value: widget.state.weeklyGoalDays.toDouble(),
            min: 2,
            max: 7,
            divisions: 5,
            activeColor: AppColors.primaryLime,
            label: '${widget.state.weeklyGoalDays}',
            onChanged: (v) => widget.state.setWeeklyGoalDays(v.round()),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              Icon(Icons.music_note_rounded, color: AppColors.xpBlue, size: 20),
              SizedBox(width: 6),
              Text(
                'Музыка на тренировках (без АП)',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              ('auto', '🎵 Авто по спорту'),
              ('pulse', '⚡ Kineto Pulse (128 BPM)'),
              ('drive', '🏋️ Iron Drive (112 BPM)'),
              ('flow', '🌿 Alatau Flow (86 BPM)'),
              ('off', '🔇 Без музыки'),
            ].map((item) {
              final sel = widget.state.preferredMusicTrack == item.$1;
              return ChoiceChip(
                showCheckmark: false,
                label: Text(item.$2),
                selected: sel,
                selectedColor: AppColors.xpBlue,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: sel ? AppColors.darkBg : null,
                ),
                onSelected: (_) {
                  widget.state.setPreferredMusicTrack(item.$1);
                  if (item.$1 == 'off') {
                    SoundService.instance.stopBackgroundMusic();
                  } else {
                    SoundService.instance.startBackgroundMusic(
                      preferredTrackId: item.$1 == 'auto' ? 'pulse' : item.$1,
                    );
                  }
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    // Шаг 5 — План готов!
    return Column(
      children: [
        const SizedBox(height: 16),
        const KinoMascot(
            slot: TimeOfDaySlot.day, size: 120, celebrating: true),
        const SizedBox(height: 20),
        Text(
          AppStrings.t(lang, 'onb_ready_title'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _PlanRow(
                    label: 'Атлет / Роль',
                    value:
                        '${widget.state.userName} (${widget.state.isCoachMode ? 'Тренер' : 'Ученик'})'),
                const Divider(),
                _PlanRow(
                    label: 'Рост / Вес / Сон',
                    value:
                        '${widget.state.heightCm.round()} см • ${widget.state.currentWeightKg.toStringAsFixed(1)} кг • ${widget.state.avgSleepHours.toStringAsFixed(1)} ч'),
                const Divider(),
                _PlanRow(
                    label: 'Цель и место',
                    value:
                        '${widget.state.userGoal} • ${widget.state.trainingLocation}'),
                const Divider(),
                _PlanRow(label: 'Уровень', value: widget.state.userLevel),
                const Divider(),
                _PlanRow(
                    label: 'Питание и вода сейчас',
                    value:
                        '${widget.state.currentCaloriesIntake} ккал • ${widget.state.currentWaterIntakeLiters.toStringAsFixed(1)} л'),
                const Divider(),
                _PlanRow(
                    label: 'График и время',
                    value:
                        '${widget.state.weeklyGoalDays} дн./нед • ${widget.state.dailyGoalMinutes} мин'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SliderCard extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _SliderCard({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  valueText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primaryLime,
                  ),
                ),
              ],
            ),
            Slider(
              value: value,
              min: min,
              max: max,
              activeColor: AppColors.primaryLime,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  final String label;
  final String value;
  const _PlanRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textSecondaryDark)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
