import 'package:flutter/material.dart';
import 'workout_models.dart';

List<WorkoutItem>? _cachedWorkouts;

List<WorkoutItem> get sampleWorkouts {
  if (_cachedWorkouts != null) return _cachedWorkouts!;
  final lib = fullExerciseLibrary;
  final List<WorkoutItem> workouts = [];

  final configs = [
    ('Пресс и Кор', TimeOfDaySlot.day, Icons.view_module_rounded, 'Похудение', 'Сила'),
    ('Жиросжигание', TimeOfDaySlot.morning, Icons.local_fire_department_rounded, 'Похудение', 'Выносливость'),
    ('Ягодицы и Ноги', TimeOfDaySlot.day, Icons.accessibility_new_rounded, 'Похудение', 'Сила'),
    ('Рельеф и Осанка', TimeOfDaySlot.morning, Icons.auto_awesome_rounded, 'Выносливость', 'Гибкость'),
    ('Дзюдо', TimeOfDaySlot.day, Icons.sports_martial_arts, 'Техника', 'Выносливость'),
    ('Бокс', TimeOfDaySlot.day, Icons.sports_mma, 'Техника', 'Выносливость'),
    ('Борьба', TimeOfDaySlot.day, Icons.sports_martial_arts, 'Сила', 'Выносливость'),
    ('MMA', TimeOfDaySlot.day, Icons.sports_kabaddi, 'Техника', 'Выносливость'),
    ('Кроссфит', TimeOfDaySlot.day, Icons.local_fire_department, 'Похудение', 'Выносливость'),
    ('Функционал', TimeOfDaySlot.morning, Icons.bolt, 'Выносливость', 'Сила'),
    ('Силовые', TimeOfDaySlot.day, Icons.fitness_center, 'Сила', 'Сила'),
    ('Кардио и HIIT', TimeOfDaySlot.morning, Icons.directions_run, 'Похудение', 'Выносливость'),
    ('Растяжка', TimeOfDaySlot.morning, Icons.self_improvement, 'Гибкость', 'Гибкость'),
    ('Йога', TimeOfDaySlot.evening, Icons.nights_stay_rounded, 'Гибкость', 'Сила'),
  ];

  const levels = [
    ('Новичок', 2, 35, 190, 65),
    ('Средний', 3, 45, 330, 95),
    ('Продвинутый', 4, 50, 470, 135),
  ];

  const locations = [
    ('Без инвентаря', 'Везде (без инвентаря)'),
    ('Дома', 'Дома (коврик / гантели)'),
    ('Зал', 'В зале (снаряды / татами)'),
  ];

  for (final cfg in configs) {
    final sport = cfg.$1;
    final slot = cfg.$2;
    final icon = cfg.$3;
    final goalA = cfg.$4;
    final goalB = cfg.$5;

    for (final lvl in levels) {
      final levelName = lvl.$1;
      final rounds = lvl.$2;
      final roundRest = lvl.$3;
      final cal = lvl.$4;
      final xp = lvl.$5;

      final pool = lib
          .where((e) => e.sport == sport && e.level == levelName)
          .toList();
      final warmups = pool.where((e) => e.exercise.phase == 'warmup').toList();
      final cools = pool.where((e) => e.exercise.phase == 'cooldown').toList();
      final allMains = pool.where((e) => e.exercise.phase == 'main').toList();

      for (final loc in locations) {
        final equipKey = loc.$1;
        final locTitle = loc.$2;

        List<LibraryExercise> mainsForLoc;
        if (equipKey == 'Без инвентаря') {
          mainsForLoc =
              allMains.where((e) => e.equipment == 'Без инвентаря').toList();
          if (mainsForLoc.length < 6) {
            mainsForLoc = [
              ...mainsForLoc,
              ...allMains.where((e) => e.equipment == 'Дома'),
            ];
          }
        } else if (equipKey == 'Дома') {
          mainsForLoc = [
            ...allMains.where((e) => e.equipment == 'Дома'),
            ...allMains.where((e) => e.equipment == 'Без инвентаря'),
          ];
        } else {
          // В зале: сначала приоритетно упражнения именно для Зала, затем дополняем профильными
          mainsForLoc = [
            ...allMains.where((e) => e.equipment == 'Зал'),
            ...allMains.where((e) => e.equipment != 'Зал'),
          ];
        }

        final selectedMains = mainsForLoc.take(7).map((e) => e.exercise).toList();
        final exList = <ExerciseItem>[
          if (warmups.isNotEmpty) warmups.first.exercise,
          ...selectedMains,
          if (cools.isNotEmpty) cools.first.exercise,
        ];

        final isGym = equipKey == 'Зал';
        workouts.add(
          WorkoutItem(
            id: 'wk_${sport}_${levelName}_$equipKey',
            title: '$sport ($levelName): $locTitle',
            sport: sport,
            slot: slot,
            level: levelName,
            goal: isGym ? goalB : goalA,
            equipment: equipKey,
            rounds: isGym ? rounds + 1 : rounds,
            roundRestSec: roundRest,
            calories: isGym ? cal + 70 : cal,
            xpReward: isGym ? xp + 25 : xp,
            icon: icon,
            exercises: exList,
          ),
        );
      }
    }
  }

  // Фирменные тематические программы (Пресс, Жиросжигание, Ягодицы, Осанка) — сразу в топе!
  ExerciseItem pick(String query, String sport, {String level = 'Новичок'}) {
    final q = query.toLowerCase();
    for (final item in lib) {
      if (item.sport == sport &&
          item.level == level &&
          item.exercise.name.toLowerCase().contains(q)) {
        return item.exercise;
      }
    }
    return lib
        .firstWhere((e) => e.sport == sport, orElse: () => lib.first)
        .exercise;
  }

  final curatedWorkouts = <WorkoutItem>[
    WorkoutItem(
      id: 'wk_curated_abs_7min',
      title: '🔥 Стальной пресс за 7 минут (дома)',
      sport: 'Пресс и Кор',
      slot: TimeOfDaySlot.day,
      level: 'Новичок',
      goal: 'Похудение',
      equipment: 'Без инвентаря',
      rounds: 2,
      roundRestSec: 30,
      calories: 145,
      xpReward: 75,
      icon: Icons.view_module_rounded,
      exercises: [
        pick('Вакуум', 'Пресс и Кор'),
        pick('Классические скручивания', 'Пресс и Кор'),
        pick('Велосипед', 'Пресс и Кор'),
        pick('Подъём прямых ног', 'Пресс и Кор'),
        pick('Русские скручивания', 'Пресс и Кор'),
        pick('Планка на предплечьях', 'Пресс и Кор'),
        pick('Поза Кобры', 'Пресс и Кор'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_abs_flat_belly',
      title: '💎 Плоский живот и нижний пресс (без прыжков)',
      sport: 'Пресс и Кор',
      slot: TimeOfDaySlot.evening,
      level: 'Средний',
      goal: 'Похудение',
      equipment: 'Дома',
      rounds: 3,
      roundRestSec: 35,
      calories: 220,
      xpReward: 95,
      icon: Icons.view_module_rounded,
      exercises: [
        pick('Вакуум', 'Пресс и Кор', level: 'Средний'),
        pick('Мёртвый жук', 'Пресс и Кор', level: 'Средний'),
        pick('Ножницы', 'Пресс и Кор', level: 'Средний'),
        pick('Касание пяток', 'Пресс и Кор', level: 'Средний'),
        pick('Боковая планка', 'Пресс и Кор', level: 'Средний'),
        pick('Складка V-Up', 'Пресс и Кор', level: 'Средний'),
        pick('Поза Кобры', 'Пресс и Кор', level: 'Средний'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_fat_tabata12',
      title: '⚡ Табата-жиросжигатель 12 мин (−340 ккал)',
      sport: 'Жиросжигание',
      slot: TimeOfDaySlot.morning,
      level: 'Средний',
      goal: 'Похудение',
      equipment: 'Без инвентаря',
      rounds: 3,
      roundRestSec: 40,
      calories: 340,
      xpReward: 115,
      icon: Icons.local_fire_department_rounded,
      exercises: [
        pick('Разгон пульса', 'Жиросжигание', level: 'Средний'),
        pick('Бёрпи жиросжигающие', 'Жиросжигание', level: 'Средний'),
        pick('Джампинг-джеки', 'Жиросжигание', level: 'Средний'),
        pick('Спринт-скалолаз', 'Жиросжигание', level: 'Средний'),
        pick('Конькобежец', 'Жиросжигание', level: 'Средний'),
        pick('Присед с выпрыгиванием', 'Жиросжигание', level: 'Средний'),
        pick('Заминка после жиросжигания', 'Жиросжигание', level: 'Средний'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_fat_nojump',
      title: '🌿 Сжигание жира без прыжков (для суставов)',
      sport: 'Жиросжигание',
      slot: TimeOfDaySlot.day,
      level: 'Новичок',
      goal: 'Похудение',
      equipment: 'Без инвентаря',
      rounds: 2,
      roundRestSec: 40,
      calories: 245,
      xpReward: 85,
      icon: Icons.local_fire_department_rounded,
      exercises: [
        pick('Разгон пульса', 'Жиросжигание'),
        pick('Бёрпи без прыжка', 'Жиросжигание'),
        pick('Присед + колено к локтю', 'Жиросжигание'),
        pick('Боксёрский кардио-спурт', 'Жиросжигание'),
        pick('Шаги-выпады', 'Жиросжигание'),
        pick('Медвежья проходка', 'Жиросжигание'),
        pick('Заминка после жиросжигания', 'Жиросжигание'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_fat_pro520',
      title: '🚀 Адский жиросжигатель: всё тело (−520 ккал)',
      sport: 'Жиросжигание',
      slot: TimeOfDaySlot.day,
      level: 'Продвинутый',
      goal: 'Похудение',
      equipment: 'Дома',
      rounds: 4,
      roundRestSec: 45,
      calories: 520,
      xpReward: 155,
      icon: Icons.local_fire_department_rounded,
      exercises: [
        pick('Разгон пульса', 'Жиросжигание', level: 'Продвинутый'),
        pick('Бёрпи жиросжигающие', 'Жиросжигание', level: 'Продвинутый'),
        pick('Бег на месте', 'Жиросжигание', level: 'Продвинутый'),
        pick('Спринт-скалолаз', 'Жиросжигание', level: 'Продвинутый'),
        pick('Присед с выпрыгиванием', 'Жиросжигание', level: 'Продвинутый'),
        pick('Конькобежец', 'Жиросжигание', level: 'Продвинутый'),
        pick('Медвежья проходка', 'Жиросжигание', level: 'Продвинутый'),
        pick('Заминка после жиросжигания', 'Жиросжигание', level: 'Продвинутый'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_glutes_15',
      title: '🍑 Упругие ягодицы и стройные ноги за 15 мин',
      sport: 'Ягодицы и Ноги',
      slot: TimeOfDaySlot.day,
      level: 'Средний',
      goal: 'Похудение',
      equipment: 'Дома',
      rounds: 3,
      roundRestSec: 35,
      calories: 270,
      xpReward: 105,
      icon: Icons.accessibility_new_rounded,
      exercises: [
        pick('Активация ягодиц', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Ягодичный мостик с паузой', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Приседания Плие', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Выпады назад', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Махи ногой назад', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Пожарный гидрант', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Поза Голубя', 'Ягодицы и Ноги', level: 'Средний'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_posture_arms',
      title: '✨ Красивые руки, спина и королевская осанка',
      sport: 'Рельеф и Осанка',
      slot: TimeOfDaySlot.morning,
      level: 'Новичок',
      goal: 'Гибкость',
      equipment: 'Без инвентаря',
      rounds: 2,
      roundRestSec: 30,
      calories: 185,
      xpReward: 85,
      icon: Icons.auto_awesome_rounded,
      exercises: [
        pick('Раскрытие грудного', 'Рельеф и Осанка'),
        pick('Сведение лопаток', 'Рельеф и Осанка'),
        pick('Отжимания на тонус', 'Рельеф и Осанка'),
        pick('Лодочка', 'Рельеф и Осанка'),
        pick('Птица-собака', 'Рельеф и Осанка'),
        pick('Планка с касанием плеч', 'Рельеф и Осанка'),
        pick('Поза Ребёнка', 'Рельеф и Осанка'),
      ],
    ),
    WorkoutItem(
      id: 'wk_curated_combo_full',
      title: '🔥 Комбо: Жиросжигание + Пресс + Ягодицы',
      sport: 'Жиросжигание',
      slot: TimeOfDaySlot.day,
      level: 'Средний',
      goal: 'Похудение',
      equipment: 'Без инвентаря',
      rounds: 3,
      roundRestSec: 40,
      calories: 390,
      xpReward: 125,
      icon: Icons.local_fire_department_rounded,
      exercises: [
        pick('Разгон пульса', 'Жиросжигание', level: 'Средний'),
        pick('Джампинг-джеки', 'Жиросжигание', level: 'Средний'),
        pick('Приседания Плие', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Ягодичный мостик с паузой', 'Ягодицы и Ноги', level: 'Средний'),
        pick('Велосипед', 'Пресс и Кор', level: 'Средний'),
        pick('Спринт-скалолаз', 'Жиросжигание', level: 'Средний'),
        pick('Планка на предплечьях', 'Пресс и Кор', level: 'Средний'),
        pick('Заминка после жиросжигания', 'Жиросжигание', level: 'Средний'),
      ],
    ),
  ];

  workouts.insertAll(0, curatedWorkouts);

  _cachedWorkouts = workouts;
  return workouts;
}
