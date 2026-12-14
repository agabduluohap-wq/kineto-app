import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import '../widgets/kino_mascot.dart';
import '../widgets/kino_streak_widget.dart';
import 'ai_vbt_analyzer_screen.dart';
import 'bars_rpg_reset_screen.dart';
import 'coach_reels_player_screen.dart';
import 'workout_player_screen.dart';

class HomeScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onOpenChallenges;
  final VoidCallback? onOpenKzGyms;
  final VoidCallback? onOpenDirect;
  final VoidCallback? onOpenCoachFeed;
  final VoidCallback? onOpenNutrition;

  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenChallenges,
    this.onOpenKzGyms,
    this.onOpenDirect,
    this.onOpenCoachFeed,
    this.onOpenNutrition,
  });

  void _showStreakProtectionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.ac_unit_rounded,
                      color: AppColors.xpBlue, size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Защита серии и День восстановления',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.xpBlue.withAlpha(35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '❄️ ${state.streakFreezes} щит.',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.xpBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Отдых — часть прогресса! Если сегодня нужна пауза или восстановление, активируй День восстановления: твоя серия сохранится, мышцы восстановятся (+15%), и ты получишь +15 XP без чувства вины.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondaryDark,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: state.isRecoveryDayToday
                        ? AppColors.darkBorder
                        : AppColors.xpBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: state.isRecoveryDayToday
                      ? null
                      : () {
                          final ok = state.activateRecoveryDay();
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? '❄️ День восстановления активирован! Серия под защитой (+15 XP).'
                                    : 'Нет доступных щитов заморозки — заверши 7 дней подряд, чтобы получить новый!',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.spa_rounded),
                  label: Text(
                    state.isRecoveryDayToday
                        ? 'День восстановления уже активен сегодня ✓'
                        : 'Взять День восстановления (1 ❄️)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = state.language;
    final rec = state.recommendedWorkout;
    final visual = SportMedia.of(rec.sport);
    final activeCh = state.challenges.first;

    final slotColor = state.selectedSlot == TimeOfDaySlot.morning
        ? AppColors.morningAmber
        : state.selectedSlot == TimeOfDaySlot.day
            ? AppColors.primaryLime
            : AppColors.eveningIndigo;

    final kinoText = state.selectedSlot == TimeOfDaySlot.morning
        ? AppStrings.t(lang, 'kino_morning')
        : state.selectedSlot == TimeOfDaySlot.day
            ? AppStrings.t(lang, 'kino_day')
            : AppStrings.t(lang, 'kino_evening');

    return SafeArea(
      child: ListView(
        addAutomaticKeepAlives: false,
        padding: const EdgeInsets.all(20),
        children: [
          // Шапка: Лого + KZ флаг + Стрик + XP
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'KINETO',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00AFCA).withAlpha(45),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF00AFCA).withAlpha(150),
                          ),
                        ),
                        child: const Text(
                          '🇰🇿 KZ',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Привет, ${state.userName} • ${state.gender == 'female' ? 'Женский режим' : 'Мужской режим'}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondaryDark),
                  ),
                ],
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showStreakProtectionSheet(context);
                },
                child: _HeaderPill(
                  icon: Icons.local_fire_department,
                  color: state.isRecoveryDayToday
                      ? AppColors.xpBlue
                      : AppColors.streakCoral,
                  text: '${state.streak} • ❄️${state.streakFreezes}',
                ),
              ),
              const SizedBox(width: 8),
              _HeaderPill(
                icon: Icons.bolt,
                color: AppColors.xpBlue,
                text: '${state.xp} XP',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Фирменный эмоциональный виджет серии Барса Кино (Алатау)
          RepaintBoundary(
            child: KinoStreakWidget(
              state: state,
              onTapProtect: () => _showStreakProtectionSheet(context),
            ),
          ),
          const SizedBox(height: 12),

          // Карточка «Путь Барса — 66 дней» (3D-Ядро, 5-осевой радар RPG и шаринг Stories/Threads)
          Builder(
            builder: (_) {
              final rpg = state.barsRpgSnapshot;
              return InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  HapticFeedback.selectionClick();
                  openBarsRpgResetScreen(context, state);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF0E1626),
                        rpg.rank.color.withAlpha(32),
                        const Color(0xFF00AFCA).withAlpha(24),
                      ],
                    ),
                    border: Border.all(
                      color: rpg.rank.color.withAlpha(135),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: rpg.rank.color.withAlpha(34),
                          border: Border.all(color: rpg.rank.color, width: 1.8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          rpg.rank.code,
                          style: TextStyle(
                            color: rpg.rank.color,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Путь Барса • День ${rpg.currentDay}/66',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLime.withAlpha(32),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${rpg.overallPowerScore} CP',
                                    style: const TextStyle(
                                      color: AppColors.primaryLime,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${rpg.rank.title} • Квесты: ${rpg.completedQuestsToday}/${rpg.totalQuestsToday} • 3D-Ядро & Радар',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primaryLime,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Переключатель времени суток
          Row(
            children: TimeOfDaySlot.values.map((slot) {
              final selected = state.selectedSlot == slot;
              final label = slot == TimeOfDaySlot.morning
                  ? AppStrings.t(lang, 'morning')
                  : slot == TimeOfDaySlot.day
                      ? AppStrings.t(lang, 'day')
                      : AppStrings.t(lang, 'evening');
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.darkBg : null,
                        ),
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primaryLime,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      state.setTimeSlot(slot);
                    },
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Маскот Кино (снежный барс Казахстана)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  KinoMascot(slot: state.selectedSlot, size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Кино • Цель: ${state.userGoal} • ${state.dailyCaloriesNorm} ккал/день',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.xpBlue,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kinoText,
                          style: const TextStyle(fontSize: 14, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Чек-ин самочувствия (Daily Readiness) — адаптация нагрузки на основе отзывов
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.favorite_outline_rounded,
                          size: 18, color: AppColors.primaryLime),
                      const SizedBox(width: 6),
                      const Text(
                        'Как ты себя чувствуешь сегодня?',
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      if (state.dailyReadiness == 'tired')
                        const Text(
                          'Щадящий план',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.xpBlue,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _ReadinessChip(
                        emoji: '⚡',
                        label: 'Свежий',
                        selected: state.dailyReadiness == 'fresh',
                        color: AppColors.primaryLime,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          state.setDailyReadiness('fresh');
                        },
                      ),
                      const SizedBox(width: 8),
                      _ReadinessChip(
                        emoji: '💪',
                        label: 'Норма',
                        selected: state.dailyReadiness == 'normal',
                        color: AppColors.xpBlue,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          state.setDailyReadiness('normal');
                        },
                      ),
                      const SizedBox(width: 8),
                      _ReadinessChip(
                        emoji: '🌿',
                        label: 'Устал',
                        selected: state.dailyReadiness == 'tired',
                        color: AppColors.morningAmber,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          state.setDailyReadiness('tired');
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Кинематографичная Hero-карточка тренировки дня с фото атлета
          Container(
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: slotColor.withAlpha(140), width: 1.2),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  visual.imageForGender(state.gender),
                  fit: BoxFit.cover,
                  cacheWidth: 720,
                  filterQuality: FilterQuality.low,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [slotColor.withAlpha(65), AppColors.darkSurface],
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withAlpha(70),
                        Colors.black.withAlpha(225),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: slotColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              AppStrings.t(lang, 'best_now').toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.darkBg,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withAlpha(140),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${rec.durationMin} ${AppStrings.t(lang, 'min')} • ${rec.rounds} кр.',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        rec.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${visual.taglineForGender(state.gender)} • +${rec.xpReward} XP',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withAlpha(200),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryLime,
                            foregroundColor: AppColors.darkBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => WorkoutPreviewScreen(
                                    workout: rec, state: state),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 26),
                          label: Text(
                            AppStrings.t(lang, 'start'),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Дневная цель + Норма воды
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: state.dailyGoalProgress,
                                strokeWidth: 6,
                                backgroundColor: AppColors.darkBorder,
                                color: AppColors.primaryLime,
                                strokeCap: StrokeCap.round,
                              ),
                              Text(
                                '${(state.dailyGoalProgress * 100).round()}%',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.t(lang, 'daily_goal'),
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                '${state.dailyMinutesDone}/${state.dailyGoalMinutes} ${AppStrings.t(lang, 'min')}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondaryDark),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    final reached = state.addWater(250);
                    if (reached) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppStrings.t(lang, 'water_goal_done')),
                          backgroundColor: AppColors.xpBlue,
                        ),
                      );
                    }
                  },
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.water_drop_rounded,
                                  color: AppColors.xpBlue, size: 20),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  AppStrings.t(lang, 'water_norm'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.xpBlue.withAlpha(45),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  AppStrings.t(lang, 'water_add'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.xpBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${(state.waterDrunkMl / 1000).toStringAsFixed(2)} / ${state.dailyWaterLiters.toStringAsFixed(1)} л',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondaryDark),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: state.waterProgress,
                              minHeight: 6,
                              backgroundColor: AppColors.darkBorder,
                              color: AppColors.xpBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Живая карточка КБЖУ и связки «Съел / Сжёг»
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () {
              HapticFeedback.mediumImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AiVbtAnalyzerScreen(state: state),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF10192D), Color(0xFF1A2942)],
                ),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withAlpha(110),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF38BDF8).withAlpha(36),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text('📷', style: TextStyle(fontSize: 24)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'ИИ-Камера тренировок и VBT',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLime,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'LIVE AI',
                                style: TextStyle(
                                  color: AppColors.darkBg,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Включи камеру или загрузи видео: живой скелет, счёт повторений и м/с',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: Color(0xFF38BDF8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onOpenNutrition,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime.withAlpha(32),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text('🍽️', style: TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Питание • Рецепты • Голодание',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'База ${FoodDatabase.items.length + state.customFoods.length}+ • ${RecipesDatabase.recipes.length} рец. • Шаги: ${state.todaySteps}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondaryDark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime.withAlpha(36),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '+ Еда',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryLime,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🍽️ ${state.eatenKcalToday}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Text(
                                'Съел',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🔥 ${state.burnedKcalToday}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.streakCoral,
                                ),
                              ),
                              const Text(
                                'Сжёг',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                state.remainingCaloriesToday >= 0
                                    ? '${state.remainingCaloriesToday} ккал'
                                    : '+${state.remainingCaloriesToday.abs()} сверх',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: state.remainingCaloriesToday >= 0
                                      ? AppColors.primaryLime
                                      : AppColors.streakCoral,
                                ),
                              ),
                              Text(
                                state.remainingCaloriesToday >= 0
                                    ? 'Осталось'
                                    : 'Профицит',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: state.nutritionProgress.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: AppColors.darkBorder,
                        color: state.remainingCaloriesToday < 0
                            ? AppColors.streakCoral
                            : AppColors.primaryLime,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Б ${state.eatenProteinToday.round()}/${state.proteinGoalG}г',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.xpBlue,
                          ),
                        ),
                        Text(
                          'Ж ${state.eatenFatToday.round()}/${state.fatGoalG}г',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.morningAmber,
                          ),
                        ),
                        Text(
                          'У ${state.eatenCarbsToday.round()}/${state.carbsGoalG}г',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.impulsePurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Превью-витрина «🎬 Лента тренеров» (3-колоночная сетка в стиле Instagram Explore)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.impulsePurple.withAlpha(38),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.explore_rounded,
                          color: AppColors.impulsePurple,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Лента тренеров',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Смотри навыки вживую и записывайся к лучшим',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenCoachFeed,
                        child: const Text(
                          'Все →',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryLime,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 146,
                    child: Row(
                      children: [
                        for (int i = 0; i < 3 && i < state.allCoachReels.length; i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final reel = state.allCoachReels[i];
                                final coach = state.resolveCoachProfile(reel);
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CoachReelsPlayerScreen(
                                          state: state,
                                          reels: state.allCoachReels,
                                          initialIndex: i,
                                        ),
                                      ),
                                    );
                                  },
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Image.network(
                                          reel.thumbnailUrl,
                                          fit: BoxFit.cover,
                                          cacheWidth: 280,
                                          filterQuality: FilterQuality.low,
                                          gaplessPlayback: true,
                                          errorBuilder: (_, _, _) => Container(
                                            color: coach.accentColor.withAlpha(65),
                                            alignment: Alignment.center,
                                            child: Text(
                                              reel.coachEmoji,
                                              style: const TextStyle(fontSize: 28),
                                            ),
                                          ),
                                        ),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Colors.transparent,
                                                Colors.black.withAlpha(205),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 5,
                                          left: 5,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withAlpha(145),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              reel.sport,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: 6,
                                          right: 6,
                                          bottom: 6,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                reel.coachName.split(' ').first,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.remove_red_eye_outlined,
                                                    color: Colors.white,
                                                    size: 11,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Expanded(
                                                    child: Text(
                                                      CoachReelPost.formatCount(
                                                        reel.viewsCount,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                ],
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
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Карточка «🇰🇿 Залы и тренировочные сессии по всем 20 городам Казахстана»
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.xpBlue.withAlpha(35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('🇰🇿', style: TextStyle(fontSize: 20)),
              ),
              title: const Text(
                'Залы и сессии Казахстана',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                '${state.selectedKzCity} • ${KzGymsDatabase.cities.length} городов • ${state.allKzGyms.length} залов и ${state.allKzSessions.length} сессий (1Fit, 24/7, 2ГИС)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenKzGyms,
            ),
          ),
          const SizedBox(height: 12),

          // Активный челлендж 30 дней
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.streakCoral.withAlpha(35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.emoji_events,
                    color: AppColors.streakCoral),
              ),
              title: Text(
                activeCh.title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle:
                  Text('Пройдено ${activeCh.completedDays.length} из 30 дн.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenChallenges,
            ),
          ),
          const SizedBox(height: 12),

          // Быстрый доступ в «Импульс» (Живые тренеры + Аудио/Видеозвонок)
          Card(
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLime.withAlpha(35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.hub_rounded,
                    color: AppColors.primaryLime),
              ),
              title: const Text(
                'Импульс: Тренеры и видеосвязь',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                state.totalUnreadMessages > 0
                    ? 'Новых сообщений: ${state.totalUnreadMessages} • Живой чат, аудио и видеозвонки'
                    : 'Подключайся по коду ${state.myInviteCode}, общайся и созванивайся по видео',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenDirect,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadinessChip extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ReadinessChip({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? color.withAlpha(42)
                : Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : Theme.of(context).colorScheme.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected ? color : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _HeaderPill(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 17),
          const SizedBox(width: 4),
          Text(text,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
