import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

Future<void> openBarsRpgResetScreen(
  BuildContext context,
  AppState state,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => BarsRpgResetScreen(state: state),
    ),
  );
}

/// Экран вирусной RPG-прокачки «Путь Барса — 66 дней»:
/// - Интерактивное 3D-Ядро Энергии (с вращением пальцем)
/// - 5-осевой радар статов (Сила / Бой / Выносливость / Дисциплина / Питание)
/// - Ежедневные RPG-квесты + Hard Mode («Режим Барса x1.5 XP»)
/// - Карточка «Поделиться в Stories / Threads»
class BarsRpgResetScreen extends StatefulWidget {
  final AppState state;

  const BarsRpgResetScreen({super.key, required this.state});

  @override
  State<BarsRpgResetScreen> createState() => _BarsRpgResetScreenState();
}

class _BarsRpgResetScreenState extends State<BarsRpgResetScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbCtrl;
  int _tabIndex = 0; // 0 = 3D-Ядро, 1 = Радар статов, 2 = Квесты 66 дней
  double _yawOffset = 0.0;
  double _pitchOffset = 0.28;
  bool _autoRotate = true;
  bool _goldShareTheme = false;

  @override
  void initState() {
    super.initState();
    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
    widget.state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _orbCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _toggleQuest(BarsDailyQuest quest) {
    HapticFeedback.mediumImpact();
    final completed = widget.state.toggleDailyQuest(quest.id);
    if (completed) {
      SoundService.instance.playWorkoutComplete();
      final snap = widget.state.barsRpgSnapshot;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            snap.completedQuestsToday == 3
                ? '🔥 День ${snap.completedDays}/66 засчитан! +${quest.xpReward} XP (${quest.attrBadge})'
                : '⚡ Квест выполнен: ${quest.title} (${quest.attrBadge})',
          ),
        ),
      );
    }
  }

  void _showShareCardSheet(BarsResetSnapshot snap) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0A0D14),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final accent = _goldShareTheme
              ? const Color(0xFFFFD700)
              : AppColors.primaryLime;
          final secondary = _goldShareTheme
              ? const Color(0xFFF59E0B)
              : const Color(0xFF38BDF8);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Карточка для Stories и Threads',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: Text(
                          _goldShareTheme ? 'Алтын Адам' : 'Неон Барс',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: _goldShareTheme
                                ? const Color(0xFF0A0D14)
                                : Colors.white,
                          ),
                        ),
                        selected: _goldShareTheme,
                        selectedColor: const Color(0xFFFFD700),
                        onSelected: (v) =>
                            setModalState(() => _goldShareTheme = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Вертикальная превью-карточка (идеальна под скриншот Stories / Threads)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFF0D1320),
                          accent.withAlpha(24),
                          secondary.withAlpha(26),
                          const Color(0xFF090C12),
                        ],
                      ),
                      border: Border.all(
                        color: accent.withAlpha(170),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'KINETO 🇰🇿 • ПУТЬ БАРСА',
                                style: TextStyle(
                                  color: Color(0xFF090C12),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            Text(
                              'ДЕНЬ ${snap.currentDay} / 66',
                              style: TextStyle(
                                color: secondary,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: snap.rank.color.withAlpha(32),
                                border: Border.all(
                                  color: snap.rank.color,
                                  width: 2.2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                snap.rank.code,
                                style: TextStyle(
                                  color: snap.rank.color,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    snap.athleteName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '${snap.rank.title} • ${snap.overallPowerScore} CP',
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 190,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _RpgRadarPainter(
                              attributes: snap.attributes,
                              accentColor: accent,
                              secondaryColor: secondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _ShareStatPill(
                              label: 'СЕРИЯ',
                              value: '🔥 ${snap.streak} дн.',
                            ),
                            _ShareStatPill(
                              label: 'КВЕСТЫ',
                              value:
                                  '⚡ ${snap.completedQuestsToday}/${snap.totalQuestsToday}',
                            ),
                            _ShareStatPill(
                              label: 'ОПЫТ',
                              value: '${snap.totalXp} XP',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Сделано в Казахстане • @kineto_app01',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: const Color(0xFF0A0D14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(
                          ClipboardData(text: snap.shareCaption),
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              '📋 Текст прогресса скопирован! Сделай скрин карточки и выкладывай в Stories или Threads.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text(
                        'Скопировать текст для Threads / Stories',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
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

  @override
  Widget build(BuildContext context) {
    final snap = widget.state.barsRpgSnapshot;

    return Scaffold(
      backgroundColor: const Color(0xFF080B10),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: snap.rank.color.withAlpha(36),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: snap.rank.color.withAlpha(180)),
              ),
              child: Text(
                '${snap.rank.code}-РАНГ',
                style: TextStyle(
                  color: snap.rank.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Путь Барса • 66',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Поделиться в Stories / Threads',
            onPressed: () => _showShareCardSheet(snap),
            icon: const Icon(
              Icons.ios_share_rounded,
              color: AppColors.primaryLime,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 32),
            children: [
              // Верхняя сводка: День X из 66 + XP + Прогресс дня
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF101726),
                      snap.rank.color.withAlpha(24),
                    ],
                  ),
                  border: Border.all(color: snap.rank.color.withAlpha(110)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ДЕНЬ ${snap.currentDay} ИЗ ${BarsResetSnapshot.totalCycleDays}',
                                style: const TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                snap.rank.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                snap.rank.subtitle,
                                style: const TextStyle(
                                  color: AppColors.textSecondaryDark,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black38,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.primaryLime.withAlpha(120),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${snap.overallPowerScore}',
                                style: const TextStyle(
                                  color: AppColors.primaryLime,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Text(
                                'POWER CP',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: snap.cycleProgressRatio.clamp(0.03, 1.0),
                              minHeight: 8,
                              backgroundColor: Colors.white12,
                              color: AppColors.primaryLime,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${(snap.cycleProgressRatio * 100).round()}%',
                          style: const TextStyle(
                            color: AppColors.primaryLime,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3 вкладки в стиле премиального RPG-дашборда
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.blur_circular_rounded, size: 17),
                    label: Text('3D-Ядро'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.radar_rounded, size: 17),
                    label: Text('Статы RPG'),
                  ),
                  ButtonSegment(
                    value: 2,
                    icon: Icon(Icons.checklist_rounded, size: 17),
                    label: Text('Квесты'),
                  ),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() => _tabIndex = s.first);
                },
              ),
              const SizedBox(height: 16),

              if (_tabIndex == 0) _buildOrbCoreTab(snap),
              if (_tabIndex == 1) _buildRadarStatsTab(snap),
              if (_tabIndex == 2) _buildDailyQuestsTab(snap),

              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: const Color(0xFF080B10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => _showShareCardSheet(snap),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text(
                    'Карточка прогресса для Stories и Threads',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrbCoreTab(BarsResetSnapshot snap) {
    return Column(
      children: [
        GestureDetector(
          onPanUpdate: (details) {
            setState(() {
              _yawOffset += details.delta.dx * 0.012;
              _pitchOffset = (_pitchOffset + details.delta.dy * 0.01)
                  .clamp(-1.1, 1.1);
            });
          },
          child: Container(
            height: 310,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const RadialGradient(
                center: Alignment.center,
                radius: 0.9,
                colors: [
                  Color(0xFF132234),
                  Color(0xFF0A0F18),
                  Color(0xFF07090E),
                ],
              ),
              border: Border.all(color: Colors.white12),
            ),
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: _orbCtrl,
                  builder: (_, __) {
                    final angle = _autoRotate
                        ? _orbCtrl.value * math.pi * 2 + _yawOffset
                        : _yawOffset;
                    return CustomPaint(
                      size: Size.infinite,
                      painter: _Bars3DCorePainter(
                        yaw: angle,
                        pitch: _pitchOffset,
                        energyRatio:
                            (0.28 + snap.todayCompletionRatio * 0.72),
                        primaryColor: snap.hardMode
                            ? const Color(0xFFFF5A5F)
                            : AppColors.primaryLime,
                        secondaryColor: const Color(0xFF38BDF8),
                        rankCode: snap.rank.code,
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      'СЕГОДНЯ • ${snap.completedQuestsToday} / ${snap.totalQuestsToday} КВЕСТОВ',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: IconButton.filledTonal(
                    tooltip: _autoRotate ? 'Пауза вращения' : 'Вращать',
                    onPressed: () =>
                        setState(() => _autoRotate = !_autoRotate),
                    icon: Icon(
                      _autoRotate
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                  ),
                ),
                const Positioned(
                  bottom: 12,
                  left: 0,
                  right: 0,
                  child: Text(
                    'Крути ядро пальцем • каждый квест усиливает свечение Барса',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Переключатель «Hard Mode — Режим Барса»
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: snap.hardMode
                ? AppColors.streakCoral.withAlpha(24)
                : const Color(0xFF12161F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: snap.hardMode
                  ? AppColors.streakCoral.withAlpha(150)
                  : Colors.white12,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.whatshot_rounded,
                color: snap.hardMode
                    ? AppColors.streakCoral
                    : AppColors.textSecondaryDark,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hard Mode «Режим Барса» (1.5x XP)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'Усиленный бонус к Дисциплине и красный импульс Ядра',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: snap.hardMode,
                activeThumbColor: AppColors.streakCoral,
                onChanged: (_) {
                  HapticFeedback.selectionClick();
                  widget.state.toggleBarsHardMode();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRadarStatsTab(BarsResetSnapshot snap) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF101521),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              const Text(
                '5-ОСЕВОЙ РАДАР ХАРАКТЕРИСТИК',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 250,
                width: double.infinity,
                child: CustomPaint(
                  painter: _RpgRadarPainter(
                    attributes: snap.attributes,
                    accentColor: AppColors.primaryLime,
                    secondaryColor: const Color(0xFF38BDF8),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final attr in snap.attributes) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF12161F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: attr.color.withAlpha(80)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(attr.icon, color: attr.color, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        attr.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Text(
                      'Ур. ${attr.level}',
                      style: TextStyle(
                        color: attr.color,
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (attr.xpInLevel / 100.0).clamp(0.05, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white10,
                    color: attr.color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDailyQuestsTab(BarsResetSnapshot snap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryLime.withAlpha(18),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primaryLime.withAlpha(100)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.flag_rounded,
                color: AppColors.primaryLime,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Закрой минимум 3 из ${snap.totalQuestsToday} квестов сегодня — и День ${snap.currentDay} из 66 пойдёт в зачёт (+1 ⚡ энергия Батыра)!',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final quest in snap.quests)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: quest.completed
                  ? AppColors.primaryLime.withAlpha(20)
                  : const Color(0xFF12161F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: quest.completed
                    ? AppColors.primaryLime.withAlpha(150)
                    : Colors.white12,
              ),
            ),
            child: ListTile(
              onTap: () => _toggleQuest(quest),
              leading: CircleAvatar(
                backgroundColor: quest.completed
                    ? AppColors.primaryLime
                    : Colors.white10,
                child: Icon(
                  quest.completed ? Icons.check_rounded : quest.icon,
                  color: quest.completed
                      ? const Color(0xFF080B10)
                      : AppColors.primaryLime,
                  size: 20,
                ),
              ),
              title: Text(
                quest.title,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                  decoration:
                      quest.completed ? TextDecoration.lineThrough : null,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  '${quest.subtitle}\n${quest.attrBadge} • +${quest.xpReward} XP • ${quest.durationMin} мин',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondaryDark,
                    height: 1.35,
                  ),
                ),
              ),
              isThreeLine: true,
              trailing: Checkbox(
                value: quest.completed,
                activeColor: AppColors.primaryLime,
                checkColor: const Color(0xFF080B10),
                onChanged: (_) => _toggleQuest(quest),
              ),
            ),
          ),
      ],
    );
  }
}

class _ShareStatPill extends StatelessWidget {
  final String label;
  final String value;

  const _ShareStatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Интерактивная 3D-сфера частиц «Ядро Барса» (Фибоначчи-решётка + 3 орбиты).
class _Bars3DCorePainter extends CustomPainter {
  final double yaw;
  final double pitch;
  final double energyRatio;
  final Color primaryColor;
  final Color secondaryColor;
  final String rankCode;

  const _Bars3DCorePainter({
    required this.yaw,
    required this.pitch,
    required this.energyRatio,
    required this.primaryColor,
    required this.secondaryColor,
    required this.rankCode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.34;

    // Свечение ядра
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          primaryColor.withAlpha((75 * energyRatio).round()),
          secondaryColor.withAlpha((40 * energyRatio).round()),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.35));
    canvas.drawCircle(center, radius * 1.35, glowPaint);

    // 3 орбитальных кольца
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    for (int r = 0; r < 3; r++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(yaw * (r.isEven ? 0.5 : -0.35) + r * 1.05);
      ringPaint.color = (r == 0 ? primaryColor : secondaryColor)
          .withAlpha(70 + r * 20);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 2.25,
          height: radius * (0.65 + r * 0.22),
        ),
        ringPaint,
      );
      canvas.restore();
    }

    // 110 3D-частиц по спирали Фибоначчи с проекцией глубины
    const count = 110;
    final goldenAngle = math.pi * (3 - math.sqrt(5));
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    final pts = <({double x, double y, double z, bool isLime})>[];
    for (int i = 0; i < count; i++) {
      final y0 = 1 - (i / (count - 1)) * 2;
      final radAtY = math.sqrt(math.max(0.0, 1 - y0 * y0));
      final theta = goldenAngle * i;
      final x0 = math.cos(theta) * radAtY;
      final z0 = math.sin(theta) * radAtY;

      // Поворот по Y (yaw) и X (pitch)
      final x1 = x0 * cosY - z0 * sinY;
      final z1 = x0 * sinY + z0 * cosY;
      final y2 = y0 * cosP - z1 * sinP;
      final z2 = y0 * sinP + z1 * cosP;

      pts.add((x: x1, y: y2, z: z2, isLime: i % 3 == 0));
    }
    pts.sort((a, b) => a.z.compareTo(b.z));

    final dotPaint = Paint();
    for (final p in pts) {
      final depth = ((p.z + 1.0) / 2.0).clamp(0.0, 1.0);
      final scale = 0.72 + depth * 0.42;
      final pos = Offset(
        center.dx + p.x * radius * scale,
        center.dy + p.y * radius * scale,
      );
      dotPaint.color = (p.isLime ? primaryColor : secondaryColor)
          .withAlpha((45 + depth * 205).round());
      canvas.drawCircle(pos, 1.4 + depth * 2.5, dotPaint);
    }

    // Центральный знак ранга
    final coreRing = Paint()
      ..color = primaryColor.withAlpha(200)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, 26, Paint()..color = const Color(0xCC0A0F18));
    canvas.drawCircle(center, 26, coreRing);

    final tp = TextPainter(
      text: TextSpan(
        text: rankCode,
        style: TextStyle(
          color: primaryColor,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _Bars3DCorePainter oldDelegate) =>
      oldDelegate.yaw != yaw ||
      oldDelegate.pitch != pitch ||
      oldDelegate.energyRatio != energyRatio ||
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.rankCode != rankCode;
}

/// 5-осевой RPG-радар характеристик (Сила / Бой / Выносливость / Дисциплина / Питание).
class _RpgRadarPainter extends CustomPainter {
  final List<BarsRpgAttribute> attributes;
  final Color accentColor;
  final Color secondaryColor;

  const _RpgRadarPainter({
    required this.attributes,
    required this.accentColor,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (attributes.length < 3) return;
    final n = attributes.length;
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final maxR = math.min(size.width, size.height) * 0.34;

    final gridPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 4 концентрических пятиугольника
    for (int ring = 1; ring <= 4; ring++) {
      final r = maxR * (ring / 4.0);
      final path = Path();
      for (int i = 0; i < n; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i / n);
        final pt = Offset(
          center.dx + math.cos(angle) * r,
          center.dy + math.sin(angle) * r,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Оси и подписи
    final dataPath = Path();
    final vertexPoints = <Offset>[];
    for (int i = 0; i < n; i++) {
      final attr = attributes[i];
      final angle = -math.pi / 2 + (2 * math.pi * i / n);
      final axisEnd = Offset(
        center.dx + math.cos(angle) * maxR,
        center.dy + math.sin(angle) * maxR,
      );
      canvas.drawLine(center, axisEnd, gridPaint);

      final vPt = Offset(
        center.dx + math.cos(angle) * maxR * attr.radarNormalized,
        center.dy + math.sin(angle) * maxR * attr.radarNormalized,
      );
      vertexPoints.add(vPt);
      if (i == 0) {
        dataPath.moveTo(vPt.dx, vPt.dy);
      } else {
        dataPath.lineTo(vPt.dx, vPt.dy);
      }

      // Подпись оси + уровень
      final labelOffset = Offset(
        center.dx + math.cos(angle) * (maxR + 26),
        center.dy + math.sin(angle) * (maxR + 22),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${attr.shortLabel}\nУр.${attr.level}',
          style: TextStyle(
            color: attr.color,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          labelOffset.dx - tp.width / 2,
          labelOffset.dy - tp.height / 2,
        ),
      );
    }
    dataPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withAlpha(95),
          secondaryColor.withAlpha(65),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawPath(dataPath, fillPaint);

    final strokePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawPath(dataPath, strokePaint);

    for (int i = 0; i < vertexPoints.length; i++) {
      canvas.drawCircle(
        vertexPoints[i],
        4.2,
        Paint()..color = attributes[i].color,
      );
      canvas.drawCircle(
        vertexPoints[i],
        4.2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RpgRadarPainter oldDelegate) =>
      oldDelegate.attributes != attributes ||
      oldDelegate.accentColor != accentColor;
}
