import 'package:flutter/material.dart';
import 'workout_models.dart';

/// Один подход в дневнике зала (в стиле Hevy)
class GymSetLog {
  final int setNumber;
  final double weightKg;
  final int reps;
  final bool completed;

  const GymSetLog({
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.completed = false,
  });

  double get volume => completed ? weightKg * reps : 0.0;

  /// Оценка 1RM по формуле Эпли
  double get estimated1Rm => reps <= 1 ? weightKg : weightKg * (1 + reps / 30.0);

  GymSetLog copyWith({
    int? setNumber,
    double? weightKg,
    int? reps,
    bool? completed,
  }) =>
      GymSetLog(
        setNumber: setNumber ?? this.setNumber,
        weightKg: weightKg ?? this.weightKg,
        reps: reps ?? this.reps,
        completed: completed ?? this.completed,
      );

  Map<String, dynamic> toJson() => {
        'setNumber': setNumber,
        'weightKg': weightKg,
        'reps': reps,
        'completed': completed,
      };

  factory GymSetLog.fromJson(Map<String, dynamic> json) => GymSetLog(
        setNumber: (json['setNumber'] as num?)?.toInt() ?? 1,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 20.0,
        reps: (json['reps'] as num?)?.toInt() ?? 10,
        completed: json['completed'] == true,
      );
}

/// История рабочих весов и повторений конкретного упражнения (как в Hevy)
class GymExerciseRecord {
  final String exerciseKey;
  final String displayName;
  final String lastDateLabel;
  final List<GymSetLog> lastSets;
  final double bestWeightKg;
  final double best1RmKg;
  final int sessionsCount;

  const GymExerciseRecord({
    required this.exerciseKey,
    required this.displayName,
    required this.lastDateLabel,
    required this.lastSets,
    required this.bestWeightKg,
    required this.best1RmKg,
    required this.sessionsCount,
  });

  double get lastTotalVolume =>
      lastSets.fold(0.0, (s, item) => s + (item.weightKg * item.reps));

  Map<String, dynamic> toJson() => {
        'exerciseKey': exerciseKey,
        'displayName': displayName,
        'lastDateLabel': lastDateLabel,
        'lastSets': lastSets.map((e) => e.toJson()).toList(),
        'bestWeightKg': bestWeightKg,
        'best1RmKg': best1RmKg,
        'sessionsCount': sessionsCount,
      };

  factory GymExerciseRecord.fromJson(Map<String, dynamic> json) {
    final rawSets = (json['lastSets'] as List? ?? const [])
        .map((e) => GymSetLog.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return GymExerciseRecord(
      exerciseKey: json['exerciseKey']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      lastDateLabel: json['lastDateLabel']?.toString() ?? '',
      lastSets: rawSets,
      bestWeightKg: (json['bestWeightKg'] as num?)?.toDouble() ?? 0,
      best1RmKg: (json['best1RmKg'] as num?)?.toDouble() ?? 0,
      sessionsCount: (json['sessionsCount'] as num?)?.toInt() ?? 1,
    );
  }
}

/// История замеров тела (грудь / талия / бицепс / бёдра) для графиков Kineto PRO
class BodyMeasurementEntry {
  final String dateLabel;
  final double chestCm;
  final double waistCm;
  final double bicepsCm;
  final double hipsCm;

  const BodyMeasurementEntry({
    required this.dateLabel,
    required this.chestCm,
    required this.waistCm,
    required this.bicepsCm,
    required this.hipsCm,
  });

  Map<String, dynamic> toJson() => {
        'dateLabel': dateLabel,
        'chestCm': chestCm,
        'waistCm': waistCm,
        'bicepsCm': bicepsCm,
        'hipsCm': hipsCm,
      };

  factory BodyMeasurementEntry.fromJson(Map<String, dynamic> json) =>
      BodyMeasurementEntry(
        dateLabel: json['dateLabel']?.toString() ?? '',
        chestCm: (json['chestCm'] as num?)?.toDouble() ?? 98,
        waistCm: (json['waistCm'] as num?)?.toDouble() ?? 80,
        bicepsCm: (json['bicepsCm'] as num?)?.toDouble() ?? 34,
        hipsCm: (json['hipsCm'] as num?)?.toDouble() ?? 96,
      );
}

/// Эксклюзивные скины героя для Арены Батыра (включая «Алтын Адам» из Kineto PRO)
class HeroSkinSpec {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final bool isProOnly;
  final Color primaryColor;
  final Color secondaryColor;

  const HeroSkinSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.isProOnly,
    required this.primaryColor,
    required this.secondaryColor,
  });

  static const List<HeroSkinSpec> all = [
    HeroSkinSpec(
      id: 'default',
      title: 'Классик Батыр',
      subtitle: 'Фирменный стиль Kineto (Бесплатно)',
      emoji: '⚡',
      isProOnly: false,
      primaryColor: Color(0xFFC8FF00),
      secondaryColor: Color(0xFF38BDF8),
    ),
    HeroSkinSpec(
      id: 'altyn_adam',
      title: 'Алтын Адам',
      subtitle: 'Легендарные золотые доспехи и крылатая корона',
      emoji: '👑',
      isProOnly: true,
      primaryColor: Color(0xFFFFD700),
      secondaryColor: Color(0xFFF59E0B),
    ),
    HeroSkinSpec(
      id: 'snow_leopard',
      title: 'Барс Алатау',
      subtitle: 'Серебряная броня и ледяная аура пиков',
      emoji: '🐆',
      isProOnly: true,
      primaryColor: Color(0xFF38BDF8),
      secondaryColor: Color(0xFFE2E8F0),
    ),
    HeroSkinSpec(
      id: 'cyber_batyr',
      title: 'Кибер-Батыр',
      subtitle: 'Неоновый экзоскелет и плазменный клинок',
      emoji: '🦾',
      isProOnly: true,
      primaryColor: Color(0xFFA855F7),
      secondaryColor: Color(0xFFC8FF00),
    ),
  ];

  static HeroSkinSpec byId(String id) => all.firstWhere(
        (s) => s.id == id,
        orElse: () => all.first,
      );
}

/// PRO-контент: Профильные сборы (Бокс / Дзюдо / MMA) + Расширенные протоколы ЛФК и восстановления
class ProCatalogExtras {
  static List<ExerciseItem> _pickByKeywords(
    List<String> keywords, {
    String? sportFilter,
  }) {
    final result = <ExerciseItem>[];
    for (final kw in keywords) {
      final lowKw = kw.toLowerCase();
      final match = fullExerciseLibrary.where((item) {
        final sportOk = sportFilter == null || item.sport == sportFilter;
        return sportOk && item.exercise.name.toLowerCase().contains(lowKw);
      });
      if (match.isNotEmpty) {
        final ex = match.first.exercise;
        if (!result.any((e) => e.id == ex.id)) {
          result.add(ex);
        }
      }
    }
    return result;
  }

  /// Расширенные протоколы восстановления и ЛФК (Kineto PRO)
  static List<WorkoutItem> get lfkRecoveryProtocols {
    final kneeEx = _pickByKeywords([
      'ягодичный мостик',
      'растяжка сгибателей бедра',
      'растяжка икр',
      'растяжка квадрицепса стоя',
      'ноги вверх у стены',
      'дыхание 4-7-8',
    ]);
    final backEx = _pickByKeywords([
      'кошка-корова',
      'птица-собака',
      'мёртвый жук',
      'поза ребёнка',
      'поза сфинкса',
      'колени к груди',
    ]);
    final neckEx = _pickByKeywords([
      'вытяжение шеи',
      'вращения плеч',
      'грудных мышц',
      'поза щенка',
      'скручивание сидя',
      'дыхание уджайи',
    ]);
    final shoulderEx = _pickByKeywords([
      'лопаточные отжимания',
      'супермен с разведением рук',
      'растяжка плеч и груди',
      'растяжка трицепса',
      'поза ребёнка',
      'дыхание 4-7-8',
    ]);

    return [
      if (kneeEx.isNotEmpty)
        WorkoutItem(
          id: 'lfk_knees',
          title: 'ЛФК-протокол: Здоровые колени и связки',
          sport: 'Растяжка',
          slot: TimeOfDaySlot.evening,
          level: 'PRO',
          goal: 'Восстановление',
          equipment: 'Дома',
          rounds: 2,
          roundRestSec: 30,
          calories: 95,
          xpReward: 70,
          icon: Icons.medical_services_rounded,
          exercises: kneeEx,
        ),
      if (backEx.isNotEmpty)
        WorkoutItem(
          id: 'lfk_back',
          title: 'ЛФК-протокол: Здоровая поясница и декомпрессия',
          sport: 'Растяжка',
          slot: TimeOfDaySlot.evening,
          level: 'PRO',
          goal: 'Восстановление',
          equipment: 'Дома',
          rounds: 2,
          roundRestSec: 30,
          calories: 85,
          xpReward: 70,
          icon: Icons.healing_rounded,
          exercises: backEx,
        ),
      if (neckEx.isNotEmpty)
        WorkoutItem(
          id: 'lfk_neck',
          title: 'ЛФК-протокол: Шея, осанка и грудной отдел',
          sport: 'Йога',
          slot: TimeOfDaySlot.morning,
          level: 'PRO',
          goal: 'Восстановление',
          equipment: 'Дома',
          rounds: 2,
          roundRestSec: 25,
          calories: 75,
          xpReward: 65,
          icon: Icons.accessibility_new_rounded,
          exercises: neckEx,
        ),
      if (shoulderEx.isNotEmpty)
        WorkoutItem(
          id: 'lfk_shoulders',
          title: 'ЛФК-протокол: Плечи и ротаторная манжета',
          sport: 'Растяжка',
          slot: TimeOfDaySlot.day,
          level: 'PRO',
          goal: 'Восстановление',
          equipment: 'Дома',
          rounds: 2,
          roundRestSec: 25,
          calories: 80,
          xpReward: 65,
          icon: Icons.self_improvement_rounded,
          exercises: shoulderEx,
        ),
    ];
  }

  /// Профильные сборы (Бокс, Дзюдо, MMA) — Kineto PRO
  static List<WorkoutItem> get proCombatCamps {
    final boxCamp = _pickByKeywords([
      'боевая стойка',
      'челнок',
      'классическая двойка',
      'нырки под боковые',
      '4-ударная серия',
      'взрывные отжимания боксёра',
    ], sportFilter: 'Бокс');

    final judoCamp = _pickByKeywords([
      'сидзэн-тай',
      'о-госи',
      'иппон сэой-нагэ',
      'о-сото-гари',
      'ко-учи-гари',
      'креветка назад',
    ], sportFilter: 'Дзюдо');

    final mmaCamp = _pickByKeywords([
      'универсальная стойка mma',
      'джеб + кросс + лоу-кик',
      'удар коленом из тайского клинча',
      'джеб + проход в две ноги',
      'спрол + 2 удара коленями',
      'бёрпи бойца mma',
    ], sportFilter: 'MMA');

    return [
      if (boxCamp.isNotEmpty)
        WorkoutItem(
          id: 'camp_boxing',
          title: 'Сборы Бокс PRO: Тайминг, защита и взрыв',
          sport: 'Бокс',
          slot: TimeOfDaySlot.day,
          level: 'Продвинутый',
          goal: 'Выносливость',
          equipment: 'Дома',
          rounds: 4,
          roundRestSec: 45,
          calories: 380,
          xpReward: 160,
          icon: Icons.sports_mma_rounded,
          exercises: boxCamp,
        ),
      if (judoCamp.isNotEmpty)
        WorkoutItem(
          id: 'camp_judo',
          title: 'Сборы Дзюдо PRO: Кудзуси, броски и партер',
          sport: 'Дзюдо',
          slot: TimeOfDaySlot.day,
          level: 'Продвинутый',
          goal: 'Сила',
          equipment: 'Дома',
          rounds: 4,
          roundRestSec: 45,
          calories: 360,
          xpReward: 160,
          icon: Icons.sports_martial_arts_rounded,
          exercises: judoCamp,
        ),
      if (mmaCamp.isNotEmpty)
        WorkoutItem(
          id: 'camp_mma',
          title: 'Сборы MMA PRO: Клинч, проходы и кардио',
          sport: 'MMA',
          slot: TimeOfDaySlot.day,
          level: 'Продвинутый',
          goal: 'Выносливость',
          equipment: 'Дома',
          rounds: 4,
          roundRestSec: 45,
          calories: 410,
          xpReward: 180,
          icon: Icons.local_fire_department_rounded,
          exercises: mmaCamp,
        ),
    ];
  }
}
