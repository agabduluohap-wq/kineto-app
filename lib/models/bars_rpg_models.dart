import 'package:flutter/material.dart';

/// Один из 5 RPG-атрибутов атлета (для 5-осевого радара статов в стиле Solo Leveling / EVOLVE).
class BarsRpgAttribute {
  final String id; // 'strength' | 'combat' | 'stamina' | 'discipline' | 'nutrition'
  final String label;
  final String shortLabel;
  final int level;
  final int xpInLevel; // 0..99
  final double radarNormalized; // 0.18..1.0
  final Color color;
  final IconData icon;

  const BarsRpgAttribute({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.level,
    required this.xpInLevel,
    required this.radarNormalized,
    required this.color,
    required this.icon,
  });
}

/// Ранг атлета на «Пути Барса 66 дней» (E → SS Алтын Адам).
class BarsRpgRank {
  final String code; // 'E' | 'D' | 'C' | 'B' | 'A' | 'S' | 'SS'
  final String title;
  final String subtitle;
  final Color color;

  const BarsRpgRank({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  static BarsRpgRank fromAverageLevel(double avgLevel, int completedDays) {
    final score = avgLevel + completedDays * 0.25;
    if (score >= 38) {
      return const BarsRpgRank(
        code: 'SS',
        title: 'Алтын Адам • Легенда',
        subtitle: 'Высшая форма • абсолютный контроль тела и духа',
        color: Color(0xFFFFD700),
      );
    }
    if (score >= 27) {
      return const BarsRpgRank(
        code: 'S',
        title: 'Батыр S-Ранга',
        subtitle: 'Элитный уровень — дисциплина сильнее настроения',
        color: Color(0xFFCDFF00),
      );
    }
    if (score >= 19) {
      return const BarsRpgRank(
        code: 'A',
        title: 'Снежный Барс',
        subtitle: 'Хищник Алатау — стабильный ритм и взрывная сила',
        color: Color(0xFF38BDF8),
      );
    }
    if (score >= 13) {
      return const BarsRpgRank(
        code: 'B',
        title: 'Мастер Татами',
        subtitle: 'Выверенный баланс техники, режима и восстановления',
        color: Color(0xFFA855F7),
      );
    }
    if (score >= 8) {
      return const BarsRpgRank(
        code: 'C',
        title: 'Воин Алатау',
        subtitle: 'Привычки закрепляются — переход на новый уровень',
        color: Color(0xFF22C55E),
      );
    }
    if (score >= 4) {
      return const BarsRpgRank(
        code: 'D',
        title: 'Сарбаз',
        subtitle: 'Старт сделан — держи серию и качай статы каждый день',
        color: Color(0xFFF59E0B),
      );
    }
    return const BarsRpgRank(
      code: 'E',
      title: 'Новичок Степи',
      subtitle: 'День 1 — пробуждение Барса и старт 66-дневного цикла',
      color: Color(0xFF94A3B8),
    );
  }
}

/// Ежедневный RPG-квест системы «Путь Барса — 66 дней».
class BarsDailyQuest {
  final String id;
  final String title;
  final String subtitle;
  final String attrId;
  final String attrBadge;
  final int xpReward;
  final int durationMin;
  final IconData icon;
  final bool completed;

  const BarsDailyQuest({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.attrId,
    required this.attrBadge,
    required this.xpReward,
    required this.durationMin,
    required this.icon,
    this.completed = false,
  });

  BarsDailyQuest copyWith({bool? completed}) => BarsDailyQuest(
        id: id,
        title: title,
        subtitle: subtitle,
        attrId: attrId,
        attrBadge: attrBadge,
        xpReward: xpReward,
        durationMin: durationMin,
        icon: icon,
        completed: completed ?? this.completed,
      );

  static const List<BarsDailyQuest> catalog = [
    BarsDailyQuest(
      id: 'q_workout',
      title: 'Тренировка дня или ИИ-камера',
      subtitle: 'Любая программа Kineto или 10 мин разбора техники',
      attrId: 'strength',
      attrBadge: '+2 Сила',
      xpReward: 35,
      durationMin: 20,
      icon: Icons.fitness_center_rounded,
    ),
    BarsDailyQuest(
      id: 'q_combat_drill',
      title: 'Бой с тенью / 50 отжиманий',
      subtitle: '3 раунда в стойке или силовая база без пропусков',
      attrId: 'combat',
      attrBadge: '+2 Бой',
      xpReward: 25,
      durationMin: 10,
      icon: Icons.sports_mma_rounded,
    ),
    BarsDailyQuest(
      id: 'q_water',
      title: 'Водный баланс (2 000+ мл)',
      subtitle: 'Гидратация для суставов, выносливости и рельефа',
      attrId: 'nutrition',
      attrBadge: '+2 Питание',
      xpReward: 20,
      durationMin: 5,
      icon: Icons.water_drop_rounded,
    ),
    BarsDailyQuest(
      id: 'q_kbju',
      title: 'Дневник КБЖУ без пробелов',
      subtitle: 'Запиши приёмы пищи и держи баланс Съел / Сжёг',
      attrId: 'nutrition',
      attrBadge: '+2 Питание',
      xpReward: 20,
      durationMin: 5,
      icon: Icons.restaurant_rounded,
    ),
    BarsDailyQuest(
      id: 'q_stamina',
      title: '8 000 шагов или растяжка 10 мин',
      subtitle: 'Восстановление спины, коленей и кардио-база',
      attrId: 'stamina',
      attrBadge: '+2 Выносл.',
      xpReward: 20,
      durationMin: 15,
      icon: Icons.directions_run_rounded,
    ),
    BarsDailyQuest(
      id: 'q_discipline',
      title: 'Режим Барса: без сахара и ранний сон',
      subtitle: 'Ноль сладкого/фастфуда и сон до 23:30',
      attrId: 'discipline',
      attrBadge: '+3 Дисципл.',
      xpReward: 30,
      durationMin: 15,
      icon: Icons.shield_moon_rounded,
    ),
  ];
}

/// Полный снимок состояния «Путь Барса — 66 дней» для 3D-Ядра, 5-осевого радара и карточки Stories/Threads.
class BarsResetSnapshot {
  static const int totalCycleDays = 66;

  final int currentDay; // 1..66
  final int completedDays; // 0..66
  final bool hardMode;
  final BarsRpgRank rank;
  final List<BarsRpgAttribute> attributes;
  final List<BarsDailyQuest> quests;
  final int overallPowerScore;
  final int streak;
  final int totalXp;
  final String athleteName;

  const BarsResetSnapshot({
    required this.currentDay,
    required this.completedDays,
    required this.hardMode,
    required this.rank,
    required this.attributes,
    required this.quests,
    required this.overallPowerScore,
    required this.streak,
    required this.totalXp,
    required this.athleteName,
  });

  int get completedQuestsToday => quests.where((q) => q.completed).length;
  int get totalQuestsToday => quests.length;

  double get todayCompletionRatio =>
      totalQuestsToday == 0 ? 0.0 : completedQuestsToday / totalQuestsToday;

  double get cycleProgressRatio =>
      (completedDays / totalCycleDays).clamp(0.0, 1.0);

  /// Готовый текст для репоста в Threads / Stories / Telegram.
  String get shareCaption {
    final statsLine = attributes
        .map((a) => '${a.shortLabel} Ур.${a.level}')
        .join(' • ');
    return '🇰🇿 KINETO • Путь Барса: День $currentDay из $totalCycleDays\n'
        'Ранг: [${rank.code}] ${rank.title} ($overallPowerScore CP)\n'
        '🔥 Серия: $streak дн. • Квесты сегодня: $completedQuestsToday/$totalQuestsToday\n'
        '📊 $statsLine\n'
        '#KinetoKZ #ПутьБарса66 #СделаноВКазахстане';
  }
}
