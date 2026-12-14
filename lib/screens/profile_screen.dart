import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../services/voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/hero_boss_arena.dart';
import 'kineto_pro_screen.dart';
import 'security_center_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback? onOpenDirect;
  const ProfileScreen({super.key, required this.state, this.onOpenDirect});

  void _showPrivacyAndTermsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.policy_rounded, color: AppColors.primaryLime),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Политика конфиденциальности и Условия',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                '1. Локальная приватность: данные о тренировках, КБЖУ и травмах хранятся в зашифрованном сейфе (AEAD) на вашем устройстве.\n\n'
                '2. ИИ-Камера биомеханики: видеопоток обрабатывается исключительно локально на устройстве и никогда не загружается на сторонние серверы.\n\n'
                '3. Мессенджер «Импульс»: личные сообщения, планы тренировок и сигнализация видеозвонков защищены сквозным шифрованием (E2EE).\n\n'
                '4. Медицинский отказ от ответственности: адаптация под 16 травм носит рекомендательный характер и не заменяет консультацию врача.\n\n'
                '5. Поддержка и запросы данных: Instagram @kineto_app01 • Разработано в Казахстане 🇰🇿.',
                style: TextStyle(fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Понятно',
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

  void _confirmDeleteAccount(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Удалить аккаунт и все данные?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Будут безвозвратно удалены профиль, история тренировок, КБЖУ, ключи Kineto Shield, переписки «Импульса» и настройки на этом устройстве.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.streakCoral,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await state.emergencyZeroizeAllData();
              state.restartOnboarding();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Аккаунт и все локальные данные полностью удалены.'),
                  ),
                );
              }
            },
            child: const Text(
              'Удалить навсегда',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  void _showVoiceSettingsDialog(BuildContext context) {
    String selectedVoice = state.geminiVoiceName;
    double speed = state.voiceSpeed;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.record_voice_over_rounded,
                        color: AppColors.primaryLime),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Голосовой тренер',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Выбери характер и скорость озвучки тренера во время тренировок.',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryDark,
                      height: 1.35),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Голос тренера',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...VoiceService.geminiVoices.map((v) {
                  final sel = selectedVoice == v.id;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: sel
                            ? AppColors.primaryLime
                            : Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      title: Text(v.label,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(v.mood, style: const TextStyle(fontSize: 11.5)),
                      trailing: sel
                          ? const Icon(Icons.check_circle_rounded,
                              color: AppColors.primaryLime)
                          : null,
                      onTap: () => setModal(() => selectedVoice = v.id),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Скорость речи:',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(
                      '${speed.toStringAsFixed(2)}x',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryLime),
                    ),
                  ],
                ),
                Slider(
                  value: speed,
                  min: 0.90,
                  max: 1.40,
                  divisions: 10,
                  activeColor: AppColors.primaryLime,
                  onChanged: (v) => setModal(() => speed = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          state.updateVoiceSettings(
                            voiceName: selectedVoice,
                            speed: speed,
                          );
                          VoiceService.instance.speak(
                            'Привет, ${state.userName}! Спина прямая, дышим ровно — поехали!',
                            lang: state.language,
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Проверить'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryLime,
                          foregroundColor: AppColors.darkBg,
                        ),
                        onPressed: () {
                          state.updateVoiceSettings(
                            voiceName: selectedVoice,
                            speed: speed,
                          );
                          Navigator.pop(ctx);
                        },
                        child: const Text('Сохранить',
                            style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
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

  void _showEditProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: state.userName);
    final handleCtrl = TextEditingController(text: state.userHandle);
    final heightCtrl =
        TextEditingController(text: state.heightCm.toStringAsFixed(0));
    final ageCtrl = TextEditingController(text: '${state.age}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редактировать профиль'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Имя',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: handleCtrl,
              decoration: const InputDecoration(
                labelText: 'Ник в «Импульсе» (@handle)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: heightCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Рост (см)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Возраст',
                border: OutlineInputBorder(),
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
              state.updateBodyProfile(
                name: nameCtrl.text,
                height: double.tryParse(heightCtrl.text),
                newAge: int.tryParse(ageCtrl.text),
              );
              state.setUserHandle(handleCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = state.language;
    final injuryKeys = allInjuryKeys
        .map((k) => (k, AppStrings.t(lang, 'injury_$k')))
        .toList();

    final reminderStr =
        '${state.reminderTime.hour.toString().padLeft(2, '0')}:${state.reminderTime.minute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Text(
                AppStrings.t(lang, 'nav_profile'),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Редактировать профиль',
                onPressed: () => _showEditProfileDialog(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Карточка атлета
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primaryLime,
                        child: Icon(
                          state.gender == 'female' ? Icons.woman : Icons.man,
                          size: 30,
                          color: AppColors.darkBg,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.userName,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Уровень ${state.level} • ${state.userLevel} • ${state.heightCm.round()} см • ${state.currentWeightKg.toStringAsFixed(1)} кг',
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryDark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${state.xp} XP',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.xpBlue)),
                      Text('${state.streak} ${AppStrings.t(lang, 'days')} серия',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.streakCoral)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: state.levelProgress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: AppColors.darkBorder,
                    color: AppColors.xpBlue,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                            value: 'male',
                            icon: Icon(Icons.male, size: 18),
                            label: Text('Мужской режим')),
                        ButtonSegment(
                            value: 'female',
                            icon: Icon(Icons.female, size: 18),
                            label: Text('Женский режим')),
                      ],
                      selected: {state.gender},
                      onSelectionChanged: (s) {
                        HapticFeedback.selectionClick();
                        state.setGender(s.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Карточка подписки Kineto PRO (сравнение Free vs PRO)
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => openKinetoProScreen(context, state),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: state.isPro
                      ? [
                          const Color(0xFFFFD700).withAlpha(56),
                          AppColors.primaryLime.withAlpha(36),
                        ]
                      : [
                          const Color(0xFFFFD700).withAlpha(34),
                          Theme.of(context).colorScheme.surface,
                        ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD700)
                      .withAlpha(state.isPro ? 190 : 125),
                  width: 1.3,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withAlpha(42),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD700), size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              state.isPro ? 'Kineto PRO активен' : 'Подключить Kineto PRO',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: state.isPro
                                    ? AppColors.primaryLime
                                    : const Color(0xFFFFD700),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                state.isPro ? '2x XP' : '7 ДНЕЙ FREE',
                                style: const TextStyle(
                                  color: AppColors.darkBg,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          state.isPro
                              ? '+2 ⚡ ежедневно • 2x XP • Дневник зала • ЛФК • «Алтын Адам»'
                              : 'PRO-сборы, ЛФК, дневник весов зала, офлайн, музыка и «Алтын Адам»',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: Color(0xFFFFD700)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Арена героя и битва с боссами
          HeroBossArena(state: state),
          const SizedBox(height: 16),

          // Блок 16 травм и особенностей здоровья (Всегда бесплатно!)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.health_and_safety,
                          color: AppColors.xpBlue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppStrings.t(lang, 'injuries_title'),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.xpBlue.withAlpha(32),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'FREE',
                          style: TextStyle(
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
                    AppStrings.t(lang, 'injuries_sub'),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondaryDark),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: injuryKeys.map((pair) {
                      final key = pair.$1;
                      final label = pair.$2;
                      final active = state.injuries.contains(key);
                      return FilterChip(
                        label: Text(label),
                        selected: active,
                        selectedColor: AppColors.streakCoral.withAlpha(65),
                        onSelected: (_) => state.toggleInjury(key),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Настройки
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text(AppStrings.t(lang, 'dark_theme')),
                  value: state.isDark,
                  activeThumbColor: AppColors.primaryLime,
                  onChanged: state.toggleTheme,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.volume_up_outlined),
                  title: const Text('Звуки тренировок и арены (SFX)'),
                  value: state.soundEnabled,
                  activeThumbColor: AppColors.primaryLime,
                  onChanged: state.toggleSound,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.record_voice_over_rounded,
                      color: AppColors.primaryLime),
                  title: Row(
                    children: [
                      const Text('Голосовой тренер'),
                      if (!state.isPro) ...[
                        const SizedBox(width: 6),
                        const Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFD700),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    state.isPro
                        ? 'Живой голос • ${state.geminiVoiceName} • ${state.voiceSpeed.toStringAsFixed(2)}x'
                        : 'Полный голосовой тренер доступен в Kineto PRO',
                  ),
                  trailing: Icon(
                    state.isPro ? Icons.chevron_right : Icons.lock_outline_rounded,
                    color: state.isPro ? null : const Color(0xFFFFD700),
                  ),
                  onTap: () {
                    if (!state.canUseProVoiceAndMusic) {
                      openKinetoProScreen(
                        context,
                        state,
                        reason:
                            'Полный голосовой тренер во время тренировок доступен в подписке Kineto PRO.',
                      );
                      return;
                    }
                    _showVoiceSettingsDialog(context);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.music_note_outlined,
                      color: AppColors.xpBlue),
                  title: Row(
                    children: [
                      const Flexible(child: Text('Музыка на тренировках (без АП)')),
                      if (!state.isPro) ...[
                        const SizedBox(width: 6),
                        const Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFD700),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: state.isPro
                      ? DropdownButton<String>(
                          value: state.preferredMusicTrack,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: 'auto', child: Text('Авто')),
                            DropdownMenuItem(
                                value: 'pulse', child: Text('Kineto Pulse')),
                            DropdownMenuItem(
                                value: 'drive', child: Text('Iron Drive')),
                            DropdownMenuItem(
                                value: 'flow', child: Text('Alatau Flow')),
                            DropdownMenuItem(value: 'off', child: Text('Выкл')),
                          ],
                          onChanged: (v) {
                            if (v != null) state.setPreferredMusicTrack(v);
                          },
                        )
                      : TextButton(
                          onPressed: () => openKinetoProScreen(
                            context,
                            state,
                            reason:
                                'Фоновая музыка для тренировок доступна в подписке Kineto PRO.',
                          ),
                          child: const Text(
                            'Открыть PRO',
                            style: TextStyle(
                              color: Color(0xFFFFD700),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(AppStrings.t(lang, 'language')),
                  trailing: DropdownButton<String>(
                    value: state.language,
                    underline: const SizedBox(),
                    items: AppStrings.supportedLanguages
                        .map(
                          (l) => DropdownMenuItem(
                            value: l['code'],
                            child: Text('${l['flag']} ${l['name']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) state.setLanguage(v);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(AppStrings.t(lang, 'reminder')),
                  trailing: Text(
                    reminderStr,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryLime),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: state.reminderTime,
                    );
                    if (picked != null) state.setReminderTime(picked);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.straighten),
                  title: Text(AppStrings.t(lang, 'units')),
                  trailing: Text(
                    state.metricUnits ? 'кг / см' : 'lbs / ft',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: state.toggleUnits,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.sports_rounded),
                  title: const Text('Режим тренера (Импульс и ученики)'),
                  subtitle: Text(
                    state.isCoachMode
                        ? 'Активен: назначение тренировок и видеозвонки ученикам'
                        : 'Переключись, чтобы вести учеников и созваниваться',
                  ),
                  value: state.isCoachMode,
                  activeThumbColor: AppColors.primaryLime,
                  onChanged: (v) {
                    state.setCoachMode(v);
                    state.broadcastPresence();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.hub_rounded,
                      color: AppColors.xpBlue),
                  title: const Text('Открыть «Импульс» (живые люди и звонки)'),
                  subtitle: Text('${state.userHandle} • Код ${state.myInviteCode}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onOpenDirect,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.shield_rounded,
                      color: AppColors.primaryLime),
                  title: Row(
                    children: [
                      const Flexible(
                        child: Text('Кибербезопасность (Kineto Shield)'),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLime.withAlpha(32),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${state.securityScorePercent}%',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryLime,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    'E2EE ${state.e2eeEnabled ? "вкл" : "выкл"} • AEAD Сейф • ${KinetoSecurityService.instance.hasPinConfigured ? "PIN активен" : "Настроить PIN"}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openSecurityCenterScreen(context, state),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: const Text('Политика конфиденциальности и Условия'),
                  subtitle: const Text('Приватность ИИ-камеры, E2EE и отказ от ответственности'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showPrivacyAndTermsSheet(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.replay),
                  title: Text(AppStrings.t(lang, 'redo_onboarding')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: state.restartOnboarding,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded,
                      color: AppColors.streakCoral),
                  title: const Text(
                    'Удалить аккаунт и все данные',
                    style: TextStyle(
                      color: AppColors.streakCoral,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text('Полная очистка профиля и ключей (App Store / Google Play)'),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.streakCoral),
                  onTap: () => _confirmDeleteAccount(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Фирменный бейдж разработчиков из Казахстана
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF00AFCA).withAlpha(45),
                  const Color(0xFFFEC50C).withAlpha(35),
                ],
              ),
              border: Border.all(
                color: const Color(0xFF00AFCA).withAlpha(120),
              ),
            ),
            child: Row(
              children: const [
                Text('🇰🇿', style: TextStyle(fontSize: 28)),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Made in Kazakhstan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Kineto • Сделано с гордостью в Казахстане • v15.0',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                    ],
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
