import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/impulse_sync_service.dart';
import '../services/security_service.dart';
export '../services/security_service.dart';
import '../services/sound_service.dart';
import '../services/voice_service.dart';
import 'chat_models.dart';
export 'chat_models.dart';
import 'sport_media.dart';
export 'sport_media.dart';
import 'exercise_library.dart';
export 'exercise_library.dart';
import 'workout_catalog.dart';
export 'workout_catalog.dart';
import 'pro_and_gym_models.dart';
export 'pro_and_gym_models.dart';
import 'nutrition_models.dart';
export 'nutrition_models.dart';
export 'food_database.dart';
import 'coach_feed_models.dart';
export 'coach_feed_models.dart';
import 'kz_gyms_database.dart';
export 'kz_gyms_database.dart';
import 'recipes_and_fasting_models.dart';
export 'recipes_and_fasting_models.dart';
import 'ai_vbt_models.dart';
export 'ai_vbt_models.dart';
import 'bars_rpg_models.dart';
export 'bars_rpg_models.dart';
import 'package:flutter/material.dart';

enum TimeOfDaySlot { morning, day, evening }

enum ExerciseAnimType { boxing, squat, pushup, stretch, cardio, breath }

class ExerciseItem {
  final String id;
  final String name;
  final String phase; // warmup, main, cooldown
  final int durationSec;
  final int restSec;
  final IconData icon;
  final ExerciseAnimType animType;
  final String coachCue;
  final String? mediaAsset; // например: 'assets/exercises/str_pushup.webp'
  final String? mediaUrl; // опциональная ссылка на GIF/WebP из сети
  final List<String> targetMuscles;
  final List<String> techniqueSteps;
  final List<String> contraindications; // knees, back, shoulders, wrists
  final String? safeAltName;
  final ExerciseAnimType? safeAltAnim;

  const ExerciseItem({
    required this.id,
    required this.name,
    required this.phase,
    required this.durationSec,
    required this.restSec,
    required this.icon,
    required this.animType,
    required this.coachCue,
    this.mediaAsset,
    this.mediaUrl,
    this.targetMuscles = const ['Всё тело', 'Кор'],
    this.techniqueSteps = const [
      'Прими устойчивое исходное положение, спина прямая.',
      'Выполняй движение подконтрольно, без резких рывков.',
      'Выдох — на усилии, вдох — при возврате.',
    ],
    this.contraindications = const [],
    this.safeAltName,
    this.safeAltAnim,
  });

  ExerciseItem adaptForInjuries(Set<String> userInjuries) {
    final lower = name.toLowerCase();

    // 1. Прямое противопоказание по суставам/травмам
    final hasConflict = contraindications.any(userInjuries.contains);

    // 2. Ударная нагрузка (прыжки, бег) — лишний вес, варикоз, голеностоп, плоскостопие, артрит
    final isHighImpact = animType == ExerciseAnimType.cardio ||
        lower.contains('прыж') ||
        lower.contains('бёрпи') ||
        lower.contains('скакалк') ||
        lower.contains('бег');
    final needsLowImpact = isHighImpact &&
        (userInjuries.contains('overweight') ||
            userInjuries.contains('varicose') ||
            userInjuries.contains('ankles') ||
            userInjuries.contains('flatfeet') ||
            userInjuries.contains('arthritis'));

    // 3. Мигрень / Головокружение — убираем перевёрнутые позы, кувырки, мосты, резкие наклоны
    final isHeadDown = lower.contains('мост') ||
        lower.contains('кувыр') ||
        lower.contains('собака мордой') ||
        lower.contains('стойке на руках') ||
        lower.contains('берёзка') ||
        lower.contains('наклон');
    final needsHeadSafe = isHeadDown && userInjuries.contains('migraine');

    // 4. Сколиоз / Осанка — убираем осевые нагрузки со штангой и жёсткие скручивания
    final isSpineLoad = lower.contains('штангой') ||
        lower.contains('становая') ||
        lower.contains('прогиб') ||
        lower.contains('суплекс');
    final needsSpineSafe = isSpineLoad && userInjuries.contains('scoliosis');

    // 5. Диастаз / После родов — убираем классические скручивания, V-складки, сит-апы, бёрпи
    final isAbPressure = lower.contains('скручиван') ||
        lower.contains('сит-ап') ||
        lower.contains('v-складк') ||
        lower.contains('пресс') ||
        lower.contains('бёрпи');
    final needsCoreSafe = isAbPressure && userInjuries.contains('diastasis');

    // 6. Сердце / Давление / Астма / Диабет — ровный пульс и увеличенный отдых
    final needsGentleCardio = userInjuries.contains('heart') ||
        userInjuries.contains('asthma') ||
        userInjuries.contains('diabetes');

    final mustReplace = hasConflict ||
        needsLowImpact ||
        needsHeadSafe ||
        needsSpineSafe ||
        needsCoreSafe ||
        (userInjuries.contains('arthritis') &&
            (lower.contains('взрывн') || lower.contains('максимальн')));

    if (mustReplace) {
      final fallbackName = safeAltName ??
          (needsCoreSafe
              ? 'Дыхание животом и мягкая активация тазового дна'
              : needsHeadSafe
                  ? 'Плавная работа в вертикальной стойке без наклонов'
                  : 'Щадящее суставное движение в комфортной амплитуде');
      return ExerciseItem(
        id: '${id}_safe',
        name: '$fallbackName (щадящий)',
        phase: phase,
        durationSec: durationSec,
        restSec: needsGentleCardio ? restSec + 15 : restSec,
        icon: Icons.health_and_safety,
        animType: safeAltAnim ?? ExerciseAnimType.stretch,
        coachCue: 'Выполняй плавно, без боли, рывков и дискомфорта',
        mediaAsset: 'assets/exercises/${id}_safe.webp',
        targetMuscles: const ['Безопасная замена', 'Контроль'],
        techniqueSteps: const [
          'Держи ровное дыхание и не перегружай чувствительную зону.',
          'При малейшем дискомфорте или головокружении сделай паузу.',
        ],
        contraindications: const [],
      );
    }

    if (needsGentleCardio && phase == 'main') {
      final diabetesNote = userInjuries.contains('diabetes')
          ? ' Следи за самочувствием и держи воду рядом.'
          : '';
      return ExerciseItem(
        id: id,
        name: '$name (ровный темп)',
        phase: phase,
        durationSec: durationSec,
        restSec: restSec + 15,
        icon: icon,
        animType: animType,
        coachCue: 'Контролируй пульс и дыхание, без предельного ускорения!$diabetesNote',
        mediaAsset: mediaAsset,
        mediaUrl: mediaUrl,
        targetMuscles: targetMuscles,
        techniqueSteps: techniqueSteps,
        contraindications: contraindications,
      );
    }

    return this;
  }
}

class WorkoutItem {
  final String id;
  final String title;
  final String sport;
  final TimeOfDaySlot slot;
  final String level; // Новичок, Средний, Продвинутый
  final String goal; // Сила, Выносливость, Похудение, Техника, Гибкость
  final String equipment; // Без инвентаря, Дома, Зал
  final int rounds; // Количество кругов основной части
  final int roundRestSec; // Отдых между кругами
  final int calories;
  final int xpReward;
  final IconData icon;
  final List<ExerciseItem> exercises;

  const WorkoutItem({
    required this.id,
    required this.title,
    required this.sport,
    required this.slot,
    required this.level,
    required this.goal,
    required this.equipment,
    this.rounds = 3,
    this.roundRestSec = 45,
    required this.calories,
    required this.xpReward,
    required this.icon,
    required this.exercises,
  });

  /// Честный расчёт длительности тренировки в минутах по реальному таймеру
  int get durationMin {
    int totalSec = 0;
    for (final e in exercises) {
      if (e.phase == 'main') {
        totalSec += (e.durationSec + e.restSec) * rounds;
      } else {
        totalSec += e.durationSec + e.restSec;
      }
    }
    if (rounds > 1) {
      totalSec += (rounds - 1) * roundRestSec;
    }
    return (totalSec / 60).ceil();
  }

  /// Разворачивает тренировку в реальную очередь: Разминка + (Основная часть × круги) + Заминка
  List<ExerciseItem> buildSessionQueue({
    required bool includeWarmup,
    required Set<String> injuries,
  }) {
    final warmups = exercises
        .where((e) => e.phase == 'warmup')
        .map((e) => e.adaptForInjuries(injuries))
        .toList();
    final mains = exercises
        .where((e) => e.phase == 'main')
        .map((e) => e.adaptForInjuries(injuries))
        .toList();
    final cooldowns = exercises
        .where((e) => e.phase == 'cooldown')
        .map((e) => e.adaptForInjuries(injuries))
        .toList();

    final List<ExerciseItem> queue = [];
    if (includeWarmup) {
      queue.addAll(warmups);
    }
    for (int r = 1; r <= rounds; r++) {
      for (int i = 0; i < mains.length; i++) {
        final ex = mains[i];
        final isLastInRound = i == mains.length - 1;
        queue.add(
          ExerciseItem(
            id: '${ex.id}_r$r',
            name: rounds > 1 ? '${ex.name} (Круг $r/$rounds)' : ex.name,
            phase: ex.phase,
            durationSec: ex.durationSec,
            restSec: (isLastInRound && r < rounds) ? roundRestSec : ex.restSec,
            icon: ex.icon,
            animType: ex.animType,
            coachCue: ex.coachCue,
            mediaAsset: ex.mediaAsset,
            mediaUrl: ex.mediaUrl,
            targetMuscles: ex.targetMuscles,
            techniqueSteps: ex.techniqueSteps,
            contraindications: ex.contraindications,
          ),
        );
      }
    }
    queue.addAll(cooldowns);
    return queue;
  }
}

class WorkoutLog {
  final String title;
  final String sport;
  final int minutes;
  final int calories;
  final int xp;
  final String dateLabel;
  final int? rpe; // 1=Легко, 2=В самый раз, 3=Тяжело, 4=На пределе

  const WorkoutLog({
    required this.title,
    required this.sport,
    required this.minutes,
    required this.calories,
    required this.xp,
    required this.dateLabel,
    this.rpe,
  });

  WorkoutLog copyWith({int? rpe}) => WorkoutLog(
        title: title,
        sport: sport,
        minutes: minutes,
        calories: calories,
        xp: xp,
        dateLabel: dateLabel,
        rpe: rpe ?? this.rpe,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'sport': sport,
        'minutes': minutes,
        'calories': calories,
        'xp': xp,
        'dateLabel': dateLabel,
        'rpe': rpe,
      };

  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
        title: j['title'] ?? '',
        sport: j['sport'] ?? 'Функционал',
        minutes: (j['minutes'] as num?)?.toInt() ?? 15,
        calories: (j['calories'] as num?)?.toInt() ?? 100,
        xp: (j['xp'] as num?)?.toInt() ?? 50,
        dateLabel: j['dateLabel'] ?? '',
        rpe: (j['rpe'] as num?)?.toInt(),
      );
}

class BodyMetricEntry {
  final String dateLabel;
  final double weightKg;

  const BodyMetricEntry({required this.dateLabel, required this.weightKg});

  Map<String, dynamic> toJson() => {
        'dateLabel': dateLabel,
        'weightKg': weightKg,
      };

  factory BodyMetricEntry.fromJson(Map<String, dynamic> j) => BodyMetricEntry(
        dateLabel: j['dateLabel'] ?? '',
        weightKg: (j['weightKg'] as num?)?.toDouble() ?? 75.0,
      );
}


enum BossStyle { golem, wraith, mech, titan, berserk, overlord }

class BossInfo {
  final String name;
  final String title;
  final int maxHp;
  final Color color;
  final BossStyle style;
  const BossInfo({
    required this.name,
    required this.title,
    required this.maxHp,
    required this.color,
    required this.style,
  });
}

const List<BossInfo> kBossList = [
  BossInfo(
    name: 'Голем Лени',
    title: 'Страж дивана • Каменная броня',
    maxHp: 220,
    color: Color(0xFF8B5CF6),
    style: BossStyle.golem,
  ),
  BossInfo(
    name: 'Тень Прокрастинации',
    title: 'Призрак «начну с понедельника»',
    maxHp: 340,
    color: Color(0xFFEC4899),
    style: BossStyle.wraith,
  ),
  BossInfo(
    name: 'Железный Страж',
    title: 'Кибер-рыцарь тяжёлых весов',
    maxHp: 480,
    color: Color(0xFFF97316),
    style: BossStyle.mech,
  ),
  BossInfo(
    name: 'Алый Титан',
    title: 'Владыка выносливости и стали',
    maxHp: 640,
    color: Color(0xFFEF4444),
    style: BossStyle.titan,
  ),
  BossInfo(
    name: 'Грозовой Берсерк',
    title: 'Повелитель скорости и шторма',
    maxHp: 820,
    color: Color(0xFF00AFCA),
    style: BossStyle.berserk,
  ),
  BossInfo(
    name: 'Повелитель Гравитации',
    title: 'Финальный босс арены Kineto',
    maxHp: 1050,
    color: Color(0xFFFEC50C),
    style: BossStyle.overlord,
  ),
];

class Challenge30 {
  final String id;
  final String title;
  final String sport;
  final WorkoutItem sampleWorkout;
  final Set<int> completedDays;

  Challenge30({
    required this.id,
    required this.title,
    required this.sport,
    required this.sampleWorkout,
    required this.completedDays,
  });
}


const List<String> allInjuryKeys = [
  'knees',
  'back',
  'neck',
  'shoulders',
  'wrists',
  'ankles',
  'heart',
  'asthma',
  'varicose',
  'overweight',
  'scoliosis',
  'flatfeet',
  'diabetes',
  'arthritis',
  'migraine',
  'diastasis',
];

const List<String> allSportsList = [
  'Пресс и Кор',
  'Жиросжигание',
  'Ягодицы и Ноги',
  'Рельеф и Осанка',
  'Борьба',
  'Бокс',
  'Дзюдо',
  'MMA',
  'Кроссфит',
  'Функционал',
  'Силовые',
  'Кардио и HIIT',
  'Растяжка',
  'Йога',
];

class AppState extends ChangeNotifier {
  bool onboardingCompleted = false;
  bool isDark = true;
  bool soundEnabled = true;
  String language = 'ru';
  bool metricUnits = true;
  TimeOfDay reminderTime = const TimeOfDay(hour: 8, minute: 30);

  // Профиль атлета (пол, антропометрия, цели)
  String userName = 'Адильжан';
  String gender = 'male'; // 'male' | 'female'
  double heightCm = 178.0;
  int age = 23;
  double targetWeightKg = 74.0;
  double chestCm = 98.0;
  double waistCm = 80.0;
  double hipsCm = 96.0;
  double bicepsCm = 36.0;

  String userGoal = 'Сила';
  String userLevel = 'Новичок';
  int weeklyGoalDays = 4;
  String trainingLocation = 'Дома'; // 'Без инвентаря' | 'Дома' | 'Зал'
  String lifestyleActivity = 'moderate'; // 'sedentary' | 'moderate' | 'active'
  double avgSleepHours = 7.5;
  double currentWaterIntakeLiters = 1.5; // Сколько воды пьёт сейчас в день
  int currentCaloriesIntake = 2200; // Сколько калорий ест примерно в день
  String preferredMusicTrack = 'auto'; // 'auto' | 'pulse' | 'drive' | 'flow' | 'off'
  String geminiApiKey = '';
  String geminiVoiceName = 'Fenrir';
  double voiceSpeed = 1.12;
  final Set<String> favoriteSports = {'Бокс', 'MMA', 'Силовые'};

  // Индивидуальные планы от тренеров
  final List<CoachTrainingPlan> coachPlans = [];

  // Геймификация + RPG-герой и боссы (чистый честный старт)
  int streak = 0;
  int xp = 0;
  int dailyMinutesDone = 0;
  int dailyGoalMinutes = 30;
  int workoutsCompletedTotal = 0;
  int bossIndex = 0;
  int bossHp = 220;
  int bossesDefeated = 0;
  int heroEnergy = 3; // макс 10, тратится на удары, пополняется за тренировки (+3) и воду (+1)
  int comboCount = 0;
  int lastDamageDealt = 0;
  bool lastWasCrit = false;

  // Интерактивный трекер воды и честный календарь
  int waterDrunkMl = 0;
  bool waterGoalRewardedToday = false;
  String lastActiveDate = _todayKey();
  String lastWorkoutDate = '';
  String lastWeekKey = _currentWeekKey();

  // v18.0: Питание, КБЖУ и связка «Съел / Сжёг»
  final List<FoodLogEntry> todayFoodLogs = [];
  final List<ExtraBurnEntry> todayExtraBurns = [];
  int dailyWorkoutCaloriesBurned = 0;
  final List<FoodItem> customFoods = [];

  // v19.0: Лента тренеров (Instagram Explore + Reels)
  final Set<String> likedReelIds = {};
  final Set<String> savedReelIds = {};
  final Set<String> followedCoachIds = {'coach_arman'};
  final Set<String> bookedCoachIds = {};
  final List<CoachReelPost> userCoachReels = [];
  final Map<String, List<ReelComment>> reelComments =
      CoachFeedCatalog.buildDefaultComments();

  // v20.0: Залы и тренировочные сессии по всем 20 городам Казахстана
  String selectedKzCity = 'Алматы';
  final Set<String> favoriteGymIds = {};
  final Set<String> bookedSessionIds = {};
  final List<KzGym> customKzGyms = [];
  final List<KzTrainingSession> customKzSessions = [];

  // v21.0: YAZIO Дневник, Рецепты, Голодание, Шаги, Заметки + ИИ-VBT штанги
  int todaySteps = 0;
  int dailyStepsGoal = 8000;
  bool autoStepsTracking = false;
  final List<DailyMoodNote> dailyNotes = [];
  final Set<String> favoriteRecipeIds = {'rec_goulash', 'rec_honey_mustard_chicken'};
  final List<String> shoppingListItems = [];
  final Set<String> checkedShoppingItems = {};
  final List<String> recentFoodIds = [];
  final Set<String> favoriteFoodIds = {};
  String fastingPlanId = '16_8';
  DateTime? fastingStartedAt;
  int completedFastsCount = 0;
  final List<VbtSessionRecord> vbtHistory = [];

  // v22.0: «Путь Барса — 66 дней» (RPG-статы, 3D-Ядро, квесты и шаринг Stories/Threads)
  int barsResetCompletedDays = 0;
  String barsResetLastDayKey = '';
  bool barsHardMode = false;
  String barsQuestsDate = _todayKey();
  final Set<String> completedDailyQuestIds = {};
  final Map<String, int> bonusRpgAttrXp = {
    'strength': 0,
    'combat': 0,
    'stamina': 0,
    'discipline': 0,
    'nutrition': 0,
  };

  // Сохранённые пользовательские тренировки (шаблоны)
  final List<WorkoutItem> customWorkouts = [];

  // v17.0: Подписка Kineto PRO, Дневник зала (как в Hevy) и Графики замеров тела
  bool isPro = false;
  String proPlanType = 'free'; // 'free' | 'trial' | 'monthly' | 'yearly'
  String selectedHeroSkin = 'default'; // 'default' | 'altyn_adam' | 'snow_leopard' | 'cyber_batyr'
  String lastProEnergyBonusDate = '';
  final Map<String, GymExerciseRecord> gymJournal = {};
  final List<BodyMeasurementEntry> measurementHistory = [
    const BodyMeasurementEntry(
      dateLabel: 'Старт',
      chestCm: 98,
      waistCm: 80,
      bicepsCm: 34,
      hipsCm: 96,
    ),
  ];

  // v16.0: «Импульс» — реальная сетевая связь (Облачный сервер / свой сервер + WebRTC P2P)
  bool isCoachMode = false;
  String myInviteCode = _generateInviteCode();
  late String userHandle =
      '@kineto_${myInviteCode.replaceAll('KIN-', '').toLowerCase()}';
  ImpulseServerMode impulseServerMode =
      ImpulseTopicHelper.envProductionServerUrl.isNotEmpty
          ? ImpulseServerMode.customServer
          : ImpulseServerMode.cloudRelay;
  String customImpulseServerUrl = ImpulseTopicHelper.defaultCustomServerUrl;
  final String sessionPeerId =
      'peer_${KinetoSecurityService.secureTokenHex(12)}';

  // v22.0: Кибербезопасность Kineto Shield (E2EE, PIN-блокировка, Anti-Tamper, Privacy Shield)
  bool e2eeEnabled = true;
  bool privacyBlurEnabled = true;
  bool isSessionLocked = false;
  final Map<String, List<int>> _peerPacketRateWindow = {};

  IncomingCallEvent? incomingCall;
  StreamSubscription<Map<String, dynamic>>? _syncSub;
  final StreamController<Map<String, dynamic>> _callSignalCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get callSignals => _callSignalCtrl.stream;
  Timer? _saveDebounce;

  static final Map<String, ExerciseItem> _exerciseByIdCache = {
    for (final item in fullExerciseLibrary) item.exercise.id: item.exercise,
  };

  static String _generateInviteCode() =>
      KinetoSecurityService.generateSecureInviteCode();

  String dailyReadiness = 'normal'; // 'fresh' | 'normal' | 'tired'
  int streakFreezes = 2;
  String restDayDate = '';
  int bestStreak = 0;
  int lastRpe = 2;
  final Map<String, double> personalRecords = {
    'Жим лёжа': 70.0,
    'Присед со штангой': 90.0,
    'Подтягивания (+вес)': 10.0,
  };
  final Map<String, int> muscleRecovery = {
    'upper': 92,
    'core': 88,
    'lower': 95,
    'cardio': 90,
  };
  final List<DirectConversation> conversations = buildDefaultConversations();

  BossInfo get currentBoss => kBossList[bossIndex % kBossList.length];
  int get bossMaxHp => currentBoss.maxHp + (bossIndex ~/ kBossList.length) * 320;
  int get heroTier => (workoutsCompletedTotal ~/ 3).clamp(0, 4);
  int get heroPower => 48 + (level * 14) + (workoutsCompletedTotal * 10);
  int get heroStamina => 60 + (streak * 5) + (workoutsCompletedTotal * 4);
  int get heroCritPercent => (15 + heroTier * 6).clamp(15, 45);

  String get heroRankTitle {
    const titles = [
      'Новичок арены',
      'Уличный боец',
      'Железный атлет',
      'Батыр Kineto 🇰🇿',
      'Легенда Арены',
    ];
    return titles[heroTier];
  }

  /// Наносит урон текущему боссу. При consumeEnergy=true тратит 1 энергию героя.
  bool dealBossDamage(int baseDamage, {bool isSpecial = false, bool consumeEnergy = true}) {
    if (consumeEnergy) {
      if (heroEnergy <= 0) return false;
      heroEnergy -= 1;
    }
    comboCount = (comboCount + 1).clamp(1, 5);
    final critTrigger = isSpecial || (comboCount == 4);
    final mult = isSpecial ? 1.8 : (critTrigger ? 1.5 : 1.0);
    final dmg = (baseDamage * mult).round();
    lastDamageDealt = dmg;
    lastWasCrit = critTrigger;
    if (comboCount >= 5) comboCount = 0;

    bossHp -= dmg;
    bool defeated = false;
    if (bossHp <= 0) {
      defeated = true;
      bossesDefeated += 1;
      bossIndex += 1;
      bossHp = bossMaxHp;
      xp += 75;
    }
    notifyListeners();
    return defeated;
  }

  TimeOfDaySlot selectedSlot = _detectCurrentSlot();
  final Set<String> injuries = {};
  final Set<String> downloadedWorkoutIds = {'wk_boxing_day', 'wk_morning_mobility'};
  final List<int> weeklyMinutes = [0, 0, 0, 0, 0, 0, 0];

  // История и замеры тела (чистая история)
  final List<WorkoutLog> history = [];

  final List<BodyMetricEntry> weightHistory = [
    const BodyMetricEntry(dateLabel: '1 ноя', weightKg: 78.4),
    const BodyMetricEntry(dateLabel: '10 ноя', weightKg: 77.8),
    const BodyMetricEntry(dateLabel: '20 ноя', weightKg: 77.1),
    const BodyMetricEntry(dateLabel: 'Сегодня', weightKg: 76.5),
  ];

  late final List<Challenge30> challenges = [
    Challenge30(
      id: 'ch_abs',
      title: '🔥 Пресс за 30 дней: 6 кубиков и плоский живот',
      sport: 'Пресс и Кор',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'Пресс и Кор', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
    Challenge30(
      id: 'ch_fatburn',
      title: '⚡ Жиросжигание 30 дней: минус бока и калории',
      sport: 'Жиросжигание',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'Жиросжигание', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
    Challenge30(
      id: 'ch_glutes',
      title: '🍑 Ягодицы и стройные ноги за 30 дней',
      sport: 'Ягодицы и Ноги',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'Ягодицы и Ноги', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
    Challenge30(
      id: 'ch_mma',
      title: 'MMA: 30 дней выносливости',
      sport: 'MMA',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'MMA' && w.level == 'Средний', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
    Challenge30(
      id: 'ch_boxing',
      title: 'Бокс: 30 дней скорости рук',
      sport: 'Бокс',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'Бокс' && w.level == 'Средний', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
    Challenge30(
      id: 'ch_yoga',
      title: 'Йога и мобилити: 30 дней гибкости',
      sport: 'Йога',
      sampleWorkout: sampleWorkouts.firstWhere((w) => w.sport == 'Йога' && w.level == 'Новичок', orElse: () => sampleWorkouts.first),
      completedDays: {},
    ),
  ];


  static const String _storageKey = 'kineto_app_state_v13';
  bool _isLoading = false;
  String _lastSavedJson = '';

  Future<void> loadFromStorage() async {
    _isLoading = true;
    try {
      await KinetoSecurityService.instance.initialize();
      isSessionLocked = KinetoSecurityService.instance.hasPinConfigured;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final Map<String, dynamic> d = Map<String, dynamic>.from(jsonDecode(raw));
        // Расшифровываем AEAD-сейф чувствительных данных (чаты, API-ключ, здоровье, заметки, коды)
        final vaultStr = d['secureVault']?.toString() ?? '';
        if (vaultStr.isNotEmpty) {
          final unlocked =
              KinetoSecurityService.instance.decryptLocalVault(vaultStr);
          if (unlocked != null) {
            d.addAll(unlocked);
          }
        }
        e2eeEnabled = d['e2eeEnabled'] ?? true;
        privacyBlurEnabled = d['privacyBlurEnabled'] ?? true;
        onboardingCompleted = d['onboardingCompleted'] ?? false;
        isDark = d['isDark'] ?? true;
        soundEnabled = d['soundEnabled'] ?? true;
        SoundService.instance.enabled = soundEnabled;
        language = d['language'] ?? 'ru';
        metricUnits = d['metricUnits'] ?? true;
        reminderTime = TimeOfDay(
          hour: (d['reminderHour'] as num?)?.toInt() ?? 8,
          minute: (d['reminderMinute'] as num?)?.toInt() ?? 30,
        );

        userName = d['userName'] ?? userName;
        gender = d['gender'] ?? gender;
        heightCm = (d['heightCm'] as num?)?.toDouble() ?? heightCm;
        age = (d['age'] as num?)?.toInt() ?? age;
        targetWeightKg =
            (d['targetWeightKg'] as num?)?.toDouble() ?? targetWeightKg;
        chestCm = (d['chestCm'] as num?)?.toDouble() ?? chestCm;
        waistCm = (d['waistCm'] as num?)?.toDouble() ?? waistCm;
        hipsCm = (d['hipsCm'] as num?)?.toDouble() ?? hipsCm;
        bicepsCm = (d['bicepsCm'] as num?)?.toDouble() ?? bicepsCm;

        userGoal = d['userGoal'] ?? userGoal;
        userLevel = d['userLevel'] ?? userLevel;
        weeklyGoalDays = (d['weeklyGoalDays'] as num?)?.toInt() ?? weeklyGoalDays;
        trainingLocation = d['trainingLocation']?.toString() ?? trainingLocation;
        lifestyleActivity = d['lifestyleActivity']?.toString() ?? lifestyleActivity;
        avgSleepHours = (d['avgSleepHours'] as num?)?.toDouble() ?? avgSleepHours;
        currentWaterIntakeLiters =
            (d['currentWaterIntakeLiters'] as num?)?.toDouble() ??
                currentWaterIntakeLiters;
        currentCaloriesIntake =
            (d['currentCaloriesIntake'] as num?)?.toInt() ??
                currentCaloriesIntake;
        preferredMusicTrack =
            d['preferredMusicTrack']?.toString() ?? preferredMusicTrack;
        geminiApiKey = d['geminiApiKey']?.toString() ?? '';
        geminiVoiceName = d['geminiVoiceName']?.toString() ?? 'Fenrir';
        voiceSpeed = (d['voiceSpeed'] as num?)?.toDouble() ?? 1.12;
        VoiceService.instance.configure(
          apiKey: geminiApiKey,
          voiceName: geminiVoiceName,
          speed: voiceSpeed,
        );

        if (d['favoriteSports'] is List) {
          favoriteSports
            ..clear()
            ..addAll((d['favoriteSports'] as List).map((e) => e.toString()));
        }
        if (d['injuries'] is List) {
          injuries
            ..clear()
            ..addAll((d['injuries'] as List).map((e) => e.toString()));
        }
        if (d['downloadedWorkoutIds'] is List) {
          downloadedWorkoutIds
            ..clear()
            ..addAll((d['downloadedWorkoutIds'] as List).map((e) => e.toString()));
        }

        streak = (d['streak'] as num?)?.toInt() ?? streak;
        xp = (d['xp'] as num?)?.toInt() ?? xp;
        dailyMinutesDone =
            (d['dailyMinutesDone'] as num?)?.toInt() ?? dailyMinutesDone;
        dailyGoalMinutes =
            (d['dailyGoalMinutes'] as num?)?.toInt() ?? dailyGoalMinutes;
        workoutsCompletedTotal =
            (d['workoutsCompletedTotal'] as num?)?.toInt() ??
                workoutsCompletedTotal;
        bossIndex = (d['bossIndex'] as num?)?.toInt() ?? bossIndex;
        bossHp = (d['bossHp'] as num?)?.toInt() ?? bossHp;
        bossesDefeated = (d['bossesDefeated'] as num?)?.toInt() ?? bossesDefeated;
        heroEnergy = (d['heroEnergy'] as num?)?.toInt() ?? heroEnergy;
        waterDrunkMl = (d['waterDrunkMl'] as num?)?.toInt() ?? 0;
        waterGoalRewardedToday = d['waterGoalRewardedToday'] ?? false;
        lastActiveDate = d['lastActiveDate'] ?? _todayKey();
        lastWorkoutDate = d['lastWorkoutDate'] ?? '';
        lastWeekKey = d['lastWeekKey'] ?? _currentWeekKey();

        if (d['customWorkouts'] is List) {
          customWorkouts.clear();
          for (final cw in (d['customWorkouts'] as List)) {
            final map = Map<String, dynamic>.from(cw);
            final ids = (map['exerciseIds'] as List? ?? []).map((e) => e.toString()).toList();
            final exs = ids
                .where(_exerciseByIdCache.containsKey)
                .map((id) => _exerciseByIdCache[id]!)
                .toList();
            if (exs.isNotEmpty) {
              customWorkouts.add(WorkoutItem(
                id: map['id'] ?? 'wk_custom',
                title: map['title'] ?? 'Своя тренировка',
                sport: map['sport'] ?? 'Функционал',
                slot: TimeOfDaySlot.day,
                level: map['level'] ?? 'Средний',
                goal: map['goal'] ?? userGoal,
                equipment: 'Дома',
                rounds: (map['rounds'] as num?)?.toInt() ?? 3,
                roundRestSec: 45,
                calories: exs.length * 45,
                xpReward: exs.length * 15,
                icon: Icons.bolt,
                exercises: exs,
              ));
            }
          }
        }

        if (d['weeklyMinutes'] is List && (d['weeklyMinutes'] as List).length == 7) {
          for (int i = 0; i < 7; i++) {
            weeklyMinutes[i] = ((d['weeklyMinutes'] as List)[i] as num).toInt();
          }
        }

        if (d['history'] is List) {
          history
            ..clear()
            ..addAll((d['history'] as List)
                .map((e) => WorkoutLog.fromJson(Map<String, dynamic>.from(e))));
        }

        if (d['weightHistory'] is List && (d['weightHistory'] as List).isNotEmpty) {
          weightHistory
            ..clear()
            ..addAll((d['weightHistory'] as List).map(
                (e) => BodyMetricEntry.fromJson(Map<String, dynamic>.from(e))));
        }

        if (d['challengeDays'] is Map) {
          final chMap = Map<String, dynamic>.from(d['challengeDays']);
          for (final ch in challenges) {
            if (chMap[ch.id] is List) {
              ch.completedDays
                ..clear()
                ..addAll((chMap[ch.id] as List).map((e) => (e as num).toInt()));
            }
          }
        }

        // v14.0 / v15.0 / v16.0 / v17.0 поля
        isCoachMode = d['isCoachMode'] == true;
        userHandle = d['userHandle']?.toString() ?? userHandle;
        myInviteCode = d['myInviteCode']?.toString() ?? myInviteCode;
        impulseServerMode = d['impulseServerMode'] == 'customServer'
            ? ImpulseServerMode.customServer
            : ImpulseServerMode.cloudRelay;
        customImpulseServerUrl = d['customImpulseServerUrl']?.toString() ??
            customImpulseServerUrl;
        isPro = d['isPro'] == true;
        proPlanType = d['proPlanType']?.toString() ?? (isPro ? 'trial' : 'free');
        selectedHeroSkin = d['selectedHeroSkin']?.toString() ?? 'default';
        lastProEnergyBonusDate = d['lastProEnergyBonusDate']?.toString() ?? '';

        // Проверка криптографической печати целостности (защита от взлома PRO и XP через localStorage)
        if (d.containsKey('entitlementSeal')) {
          final seal = d['entitlementSeal']?.toString() ?? '';
          final validSeal = KinetoSecurityService.instance.verifyEntitlementSeal(
            seal: seal,
            isPro: isPro,
            proPlanType: proPlanType,
            xp: xp,
            streak: streak,
            workoutsCompletedTotal: workoutsCompletedTotal,
          );
          if (!validSeal) {
            isPro = false;
            proPlanType = 'free';
            selectedHeroSkin = 'default';
            xp = 0;
            streak = 0;
            KinetoSecurityService.instance.recordAudit(
              title: 'Обнаружена и заблокирована подмена статуса PRO / XP',
              detail:
                  'Нарушена HMAC-SHA256 подпись целостности в хранилище — поддельные привилегии сброшены.',
              severity: SecuritySeverity.critical,
            );
          }
        }

        if (d['gymJournal'] is Map) {
          gymJournal.clear();
          (d['gymJournal'] as Map).forEach((k, v) {
            if (v is Map) {
              gymJournal[k.toString()] =
                  GymExerciseRecord.fromJson(Map<String, dynamic>.from(v));
            }
          });
        }
        if (d['measurementHistory'] is List &&
            (d['measurementHistory'] as List).isNotEmpty) {
          measurementHistory
            ..clear()
            ..addAll((d['measurementHistory'] as List).map((e) =>
                BodyMeasurementEntry.fromJson(
                    Map<String, dynamic>.from(e as Map))));
        }
        dailyReadiness = d['dailyReadiness']?.toString() ?? 'normal';
        streakFreezes = (d['streakFreezes'] as num?)?.toInt() ?? streakFreezes;
        restDayDate = d['restDayDate']?.toString() ?? '';
        bestStreak = (d['bestStreak'] as num?)?.toInt() ?? streak;
        lastRpe = (d['lastRpe'] as num?)?.toInt() ?? 2;

        if (d['personalRecords'] is Map) {
          personalRecords.clear();
          final prMap = Map<String, dynamic>.from(d['personalRecords']);
          for (final entry in prMap.entries) {
            personalRecords[entry.key] = (entry.value as num).toDouble();
          }
        }
        if (d['muscleRecovery'] is Map) {
          final mrMap = Map<String, dynamic>.from(d['muscleRecovery']);
          for (final entry in mrMap.entries) {
            muscleRecovery[entry.key] = (entry.value as num).toInt().clamp(25, 100);
          }
        }
        if (d['conversations'] is List && (d['conversations'] as List).isNotEmpty) {
          conversations
            ..clear()
            ..addAll((d['conversations'] as List).map(
                (e) => DirectConversation.fromJson(Map<String, dynamic>.from(e))));
        }
        if (d['coachPlans'] is List) {
          coachPlans
            ..clear()
            ..addAll((d['coachPlans'] as List).map(
                (e) => CoachTrainingPlan.fromJson(Map<String, dynamic>.from(e))));
        }
        // v18.0: Питание КБЖУ и баланс «Съел / Сжёг»
        dailyWorkoutCaloriesBurned =
            (d['dailyWorkoutCaloriesBurned'] as num?)?.toInt() ?? 0;
        if (d['todayFoodLogs'] is List) {
          todayFoodLogs
            ..clear()
            ..addAll((d['todayFoodLogs'] as List).map(
                (e) => FoodLogEntry.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        if (d['todayExtraBurns'] is List) {
          todayExtraBurns
            ..clear()
            ..addAll((d['todayExtraBurns'] as List).map(
                (e) => ExtraBurnEntry.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        if (d['customFoods'] is List) {
          customFoods
            ..clear()
            ..addAll((d['customFoods'] as List).map(
                (e) => FoodItem.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        // v19.0: Лента тренеров
        if (d['likedReelIds'] is List) {
          likedReelIds
            ..clear()
            ..addAll((d['likedReelIds'] as List).map((e) => e.toString()));
        }
        if (d['savedReelIds'] is List) {
          savedReelIds
            ..clear()
            ..addAll((d['savedReelIds'] as List).map((e) => e.toString()));
        }
        if (d['followedCoachIds'] is List) {
          followedCoachIds
            ..clear()
            ..addAll((d['followedCoachIds'] as List).map((e) => e.toString()));
        }
        if (d['bookedCoachIds'] is List) {
          bookedCoachIds
            ..clear()
            ..addAll((d['bookedCoachIds'] as List).map((e) => e.toString()));
        }
        if (d['userCoachReels'] is List) {
          userCoachReels
            ..clear()
            ..addAll((d['userCoachReels'] as List).map((e) =>
                CoachReelPost.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        if (d['reelComments'] is Map) {
          (d['reelComments'] as Map).forEach((k, v) {
            if (v is List) {
              reelComments[k.toString()] = v
                  .map((e) =>
                      ReelComment.fromJson(Map<String, dynamic>.from(e as Map)))
                  .toList();
            }
          });
        }
        // v20.0: Залы и тренировочные сессии Казахстана
        selectedKzCity = d['selectedKzCity']?.toString() ?? selectedKzCity;
        if (d['favoriteGymIds'] is List) {
          favoriteGymIds
            ..clear()
            ..addAll((d['favoriteGymIds'] as List).map((e) => e.toString()));
        }
        if (d['bookedSessionIds'] is List) {
          bookedSessionIds
            ..clear()
            ..addAll((d['bookedSessionIds'] as List).map((e) => e.toString()));
        }
        if (d['customKzGyms'] is List) {
          customKzGyms
            ..clear()
            ..addAll((d['customKzGyms'] as List).map(
                (e) => KzGym.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        if (d['customKzSessions'] is List) {
          customKzSessions
            ..clear()
            ..addAll((d['customKzSessions'] as List).map((e) =>
                KzTrainingSession.fromJson(
                    Map<String, dynamic>.from(e as Map))));
        }
        // v21.0: YAZIO + ИИ-VBT
        todaySteps = (d['todaySteps'] as num?)?.toInt() ?? 0;
        dailyStepsGoal = (d['dailyStepsGoal'] as num?)?.toInt() ?? 8000;
        autoStepsTracking = d['autoStepsTracking'] == true;
        if (d['dailyNotes'] is List) {
          dailyNotes
            ..clear()
            ..addAll((d['dailyNotes'] as List).map((e) =>
                DailyMoodNote.fromJson(Map<String, dynamic>.from(e as Map))));
        }
        if (d['favoriteRecipeIds'] is List) {
          favoriteRecipeIds
            ..clear()
            ..addAll((d['favoriteRecipeIds'] as List).map((e) => e.toString()));
        }
        if (d['shoppingListItems'] is List) {
          shoppingListItems
            ..clear()
            ..addAll((d['shoppingListItems'] as List).map((e) => e.toString()));
        }
        if (d['checkedShoppingItems'] is List) {
          checkedShoppingItems
            ..clear()
            ..addAll(
                (d['checkedShoppingItems'] as List).map((e) => e.toString()));
        }
        if (d['recentFoodIds'] is List) {
          recentFoodIds
            ..clear()
            ..addAll((d['recentFoodIds'] as List).map((e) => e.toString()));
        }
        if (d['favoriteFoodIds'] is List) {
          favoriteFoodIds
            ..clear()
            ..addAll((d['favoriteFoodIds'] as List).map((e) => e.toString()));
        }
        fastingPlanId = d['fastingPlanId']?.toString() ?? '16_8';
        final rawFastStart = d['fastingStartedAt']?.toString();
        fastingStartedAt = (rawFastStart != null && rawFastStart.isNotEmpty)
            ? DateTime.tryParse(rawFastStart)
            : null;
        completedFastsCount =
            (d['completedFastsCount'] as num?)?.toInt() ?? 0;
        if (d['vbtHistory'] is List) {
          vbtHistory
            ..clear()
            ..addAll((d['vbtHistory'] as List).map((e) =>
                VbtSessionRecord.fromJson(
                    Map<String, dynamic>.from(e as Map))));
        }
        // v22.0: «Путь Барса — 66 дней»
        barsResetCompletedDays =
            (d['barsResetCompletedDays'] as num?)?.toInt().clamp(0, 66) ?? 0;
        barsResetLastDayKey = d['barsResetLastDayKey']?.toString() ?? '';
        barsHardMode = d['barsHardMode'] == true;
        barsQuestsDate = d['barsQuestsDate']?.toString() ?? _todayKey();
        if (d['completedDailyQuestIds'] is List &&
            barsQuestsDate == _todayKey()) {
          completedDailyQuestIds
            ..clear()
            ..addAll((d['completedDailyQuestIds'] as List)
                .map((e) => e.toString()));
        } else {
          completedDailyQuestIds.clear();
          barsQuestsDate = _todayKey();
        }
        if (d['bonusRpgAttrXp'] is Map) {
          (d['bonusRpgAttrXp'] as Map).forEach((k, v) {
            final key = k.toString();
            if (bonusRpgAttrXp.containsKey(key)) {
              bonusRpgAttrXp[key] = (v as num?)?.toInt() ?? 0;
            }
          });
        }
      }
      _ensureDateFreshness();
    } catch (_) {
      // Если хранилище пустое или повреждено — работаем с дефолтными значениями
      _ensureDateFreshness();
      VoiceService.instance.setLanguage(language);
    } finally {
      _isLoading = false;
      super.notifyListeners();
    }
  }

  Future<void> _saveToStorage() async {
    if (_isLoading) return;
    try {
      await KinetoSecurityService.instance.initialize();
      final prefs = await SharedPreferences.getInstance();

      // Все конфиденциальные данные (ключи, личные переписки, медицинские травмы, заметки, замеры)
      // шифруются в AEAD-сейф ChaCha20-HMAC-SHA256 и НЕ хранятся открытым текстом!
      final encryptedVault = KinetoSecurityService.instance.encryptLocalVault({
        'geminiApiKey': geminiApiKey,
        'injuries': injuries.toList(),
        'userHandle': userHandle,
        'myInviteCode': myInviteCode,
        'conversations': conversations.map((c) => c.toJson()).toList(),
        'coachPlans': coachPlans.map((p) => p.toJson()).toList(),
        'dailyNotes': dailyNotes.take(40).map((e) => e.toJson()).toList(),
        'weightHistory': weightHistory.map((e) => e.toJson()).toList(),
        'measurementHistory':
            measurementHistory.take(24).map((e) => e.toJson()).toList(),
      });

      final entitlementSeal =
          KinetoSecurityService.instance.computeEntitlementSeal(
        isPro: isPro,
        proPlanType: proPlanType,
        xp: xp,
        streak: streak,
        workoutsCompletedTotal: workoutsCompletedTotal,
      );

      final payload = {
        'onboardingCompleted': onboardingCompleted,
        'isDark': isDark,
        'soundEnabled': soundEnabled,
        'language': language,
        'metricUnits': metricUnits,
        'reminderHour': reminderTime.hour,
        'reminderMinute': reminderTime.minute,
        'userName': userName,
        'gender': gender,
        'heightCm': heightCm,
        'age': age,
        'targetWeightKg': targetWeightKg,
        'chestCm': chestCm,
        'waistCm': waistCm,
        'hipsCm': hipsCm,
        'bicepsCm': bicepsCm,
        'userGoal': userGoal,
        'userLevel': userLevel,
        'weeklyGoalDays': weeklyGoalDays,
        'trainingLocation': trainingLocation,
        'lifestyleActivity': lifestyleActivity,
        'avgSleepHours': avgSleepHours,
        'currentWaterIntakeLiters': currentWaterIntakeLiters,
        'currentCaloriesIntake': currentCaloriesIntake,
        'preferredMusicTrack': preferredMusicTrack,
        'geminiVoiceName': geminiVoiceName,
        'voiceSpeed': voiceSpeed,
        'favoriteSports': favoriteSports.toList(),
        'downloadedWorkoutIds': downloadedWorkoutIds.toList(),
        'streak': streak,
        'xp': xp,
        'dailyMinutesDone': dailyMinutesDone,
        'dailyGoalMinutes': dailyGoalMinutes,
        'workoutsCompletedTotal': workoutsCompletedTotal,
        'bossIndex': bossIndex,
        'bossHp': bossHp,
        'bossesDefeated': bossesDefeated,
        'heroEnergy': heroEnergy,
        'waterDrunkMl': waterDrunkMl,
        'waterGoalRewardedToday': waterGoalRewardedToday,
        'lastActiveDate': lastActiveDate,
        'lastWorkoutDate': lastWorkoutDate,
        'lastWeekKey': lastWeekKey,
        'customWorkouts': customWorkouts.map((w) => {
          'id': w.id,
          'title': w.title,
          'sport': w.sport,
          'level': w.level,
          'goal': w.goal,
          'rounds': w.rounds,
          'exerciseIds': w.exercises.map((e) => e.id).toList(),
        }).toList(),
        'weeklyMinutes': weeklyMinutes,
        'history': history.take(50).map((e) => e.toJson()).toList(),
        'challengeDays': {
          for (final ch in challenges) ch.id: ch.completedDays.toList(),
        },
        'isCoachMode': isCoachMode,
        'impulseServerMode': impulseServerMode == ImpulseServerMode.customServer
            ? 'customServer'
            : 'cloudRelay',
        'customImpulseServerUrl': customImpulseServerUrl,
        'isPro': isPro,
        'proPlanType': proPlanType,
        'selectedHeroSkin': selectedHeroSkin,
        'lastProEnergyBonusDate': lastProEnergyBonusDate,
        'entitlementSeal': entitlementSeal,
        'e2eeEnabled': e2eeEnabled,
        'privacyBlurEnabled': privacyBlurEnabled,
        'secureVault': encryptedVault,
        'gymJournal': {
          for (final e in gymJournal.entries) e.key: e.value.toJson(),
        },
        'dailyReadiness': dailyReadiness,
        'streakFreezes': streakFreezes,
        'restDayDate': restDayDate,
        'bestStreak': bestStreak,
        'lastRpe': lastRpe,
        'personalRecords': personalRecords,
        'muscleRecovery': muscleRecovery,
        'dailyWorkoutCaloriesBurned': dailyWorkoutCaloriesBurned,
        'todayFoodLogs': todayFoodLogs.map((e) => e.toJson()).toList(),
        'todayExtraBurns': todayExtraBurns.map((e) => e.toJson()).toList(),
        'customFoods': customFoods.map((e) => e.toJson()).toList(),
        'likedReelIds': likedReelIds.toList(),
        'savedReelIds': savedReelIds.toList(),
        'followedCoachIds': followedCoachIds.toList(),
        'bookedCoachIds': bookedCoachIds.toList(),
        'userCoachReels': userCoachReels.map((e) => e.toJson()).toList(),
        'reelComments': {
          for (final entry in reelComments.entries)
            entry.key: entry.value.map((c) => c.toJson()).toList(),
        },
        'selectedKzCity': selectedKzCity,
        'favoriteGymIds': favoriteGymIds.toList(),
        'bookedSessionIds': bookedSessionIds.toList(),
        'customKzGyms': customKzGyms.map((e) => e.toJson()).toList(),
        'customKzSessions': customKzSessions.map((e) => e.toJson()).toList(),
        'todaySteps': todaySteps,
        'dailyStepsGoal': dailyStepsGoal,
        'autoStepsTracking': autoStepsTracking,
        'favoriteRecipeIds': favoriteRecipeIds.toList(),
        'shoppingListItems': shoppingListItems.take(80).toList(),
        'checkedShoppingItems': checkedShoppingItems.toList(),
        'recentFoodIds': recentFoodIds.take(30).toList(),
        'favoriteFoodIds': favoriteFoodIds.toList(),
        'fastingPlanId': fastingPlanId,
        'fastingStartedAt': fastingStartedAt?.toIso8601String() ?? '',
        'completedFastsCount': completedFastsCount,
        'vbtHistory': vbtHistory.take(30).map((e) => e.toJson()).toList(),
        'barsResetCompletedDays': barsResetCompletedDays,
        'barsResetLastDayKey': barsResetLastDayKey,
        'barsHardMode': barsHardMode,
        'barsQuestsDate': barsQuestsDate,
        'completedDailyQuestIds': completedDailyQuestIds.toList(),
        'bonusRpgAttrXp': bonusRpgAttrXp,
      };
      final encoded = jsonEncode(payload);
      if (encoded == _lastSavedJson) return;
      _lastSavedJson = encoded;
      await prefs.setString(_storageKey, encoded);
    } catch (_) {}
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _scheduleSave();
  }

  /// Дебаунс сохранения (1200 мс) + дедупликация JSON — убирает фризы localStorage на Web и мобильных
  void _scheduleSave() {
    if (_isLoading) return;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 1200), _saveToStorage);
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _syncSub?.cancel();
    ImpulseSyncService.instance.statusNotifier.removeListener(_onImpulseStatusChanged);
    _callSignalCtrl.close();
    super.dispose();
  }

  void setInitialWeight(double kg) {
    if (kg < 30 || kg > 250) return;
    if (weightHistory.isEmpty) {
      weightHistory.add(BodyMetricEntry(dateLabel: 'Старт', weightKg: kg));
    } else {
      weightHistory[weightHistory.length - 1] =
          BodyMetricEntry(dateLabel: 'Сегодня', weightKg: kg);
    }
    notifyListeners();
  }


  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static String _yesterdayKey() {
    final y = DateTime.now().subtract(const Duration(days: 1));
    return '${y.year}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
  }

  static String _currentWeekKey() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
  }

  void _ensureDateFreshness() {
    final today = _todayKey();
    final week = _currentWeekKey();
    if (lastActiveDate != today) {
      dailyMinutesDone = 0;
      waterDrunkMl = 0;
      waterGoalRewardedToday = false;
      todayFoodLogs.clear();
      todayExtraBurns.clear();
      dailyWorkoutCaloriesBurned = 0;
      todaySteps = 0;
      // Естественное восстановление мышц за ночь (+18%)
      for (final key in muscleRecovery.keys) {
        muscleRecovery[key] = ((muscleRecovery[key] ?? 85) + 18).clamp(35, 100);
      }
      lastActiveDate = today;
    }
    // Ежедневный бонус энергии +2 ⚡ для подписчиков Kineto PRO
    if (isPro && lastProEnergyBonusDate != today) {
      heroEnergy = (heroEnergy + 2).clamp(0, 10);
      lastProEnergyBonusDate = today;
    }
    if (lastWeekKey != week) {
      for (int i = 0; i < 7; i++) {
        weeklyMinutes[i] = 0;
      }
      lastWeekKey = week;
    }
  }

  int get xpMultiplier => isPro ? 2 : 1;

  int get dailyWaterGoalMl => (dailyWaterLiters * 1000).round();
  double get waterProgress =>
      (waterDrunkMl / dailyWaterGoalMl).clamp(0.0, 1.0);

  /// Добавляет воду (мл). Возвращает true, если дневная норма выполнена впервые за сегодня (+1 ⚡)
  bool addWater(int ml) {
    _ensureDateFreshness();
    waterDrunkMl = (waterDrunkMl + ml).clamp(0, 6000);
    bool justCompleted = false;
    if (!waterGoalRewardedToday && waterDrunkMl >= dailyWaterGoalMl) {
      waterGoalRewardedToday = true;
      heroEnergy = (heroEnergy + 1).clamp(0, 10);
      xp += 15 * xpMultiplier;
      justCompleted = true;
    }
    notifyListeners();
    return justCompleted;
  }

  void saveCustomWorkout(WorkoutItem workout) {
    customWorkouts.insert(0, workout);
    notifyListeners();
  }

  void deleteCustomWorkout(String id) {
    customWorkouts.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  static TimeOfDaySlot _detectCurrentSlot() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return TimeOfDaySlot.morning;
    if (hour >= 12 && hour < 18) return TimeOfDaySlot.day;
    return TimeOfDaySlot.evening;
  }

  int get level => (xp ~/ 300) + 1;
  double get levelProgress => (xp % 300) / 300.0;
  double get dailyGoalProgress =>
      (dailyMinutesDone / dailyGoalMinutes).clamp(0.0, 1.0);

  double get currentWeightKg =>
      weightHistory.isNotEmpty ? weightHistory.last.weightKg : 75.0;

  double get bmi {
    final hM = heightCm / 100.0;
    if (hM <= 0) return 22.0;
    return currentWeightKg / (hM * hM);
  }

  String get bmiStatus {
    if (bmi < 18.5) return 'Дефицит массы';
    if (bmi < 25.0) return 'Норма (отлично)';
    if (bmi < 30.0) return 'Избыточный вес';
    return 'Высокий ИМТ';
  }

  /// Дневная норма калорий (Миффлин-Сан Жеор × активность в быту и тренировках)
  int get dailyCaloriesNorm {
    final base = 10 * currentWeightKg + 6.25 * heightCm - 5 * age;
    final bmr = gender == 'female' ? base - 161 : base + 5;
    final lifeBonus = lifestyleActivity == 'active'
        ? 0.14
        : lifestyleActivity == 'sedentary'
            ? -0.05
            : 0.04;
    final activity = 1.25 + lifeBonus + (weeklyGoalDays * 0.055);
    double tdee = bmr * activity;
    if (userGoal == 'Похудение') tdee -= 350;
    if (userGoal == 'Сила') tdee += 200;
    return tdee.round().clamp(1300, 4400);
  }

  /// Дневная норма воды в литрах
  double get dailyWaterLiters => ((currentWeightKg * 33) / 1000.0);

  // --- v18.0: КБЖУ и связка «Съел / Сжёг» ---

  /// Авто-расчёт дневной цели по белку (г) в зависимости от цели и веса тела
  int get proteinGoalG {
    final perKg = userGoal == 'Сила'
        ? 2.0
        : userGoal == 'Похудение'
            ? 1.9
            : 1.6;
    return (currentWeightKg * perKg).round().clamp(75, 240);
  }

  /// Авто-расчёт дневной цели по жирам (г)
  int get fatGoalG {
    final perKg = userGoal == 'Похудение' ? 0.85 : 0.95;
    return (currentWeightKg * perKg).round().clamp(45, 130);
  }

  /// Авто-расчёт дневной цели по углеводам (г) с учётом сожжённых калорий сегодня
  int get carbsGoalG {
    final remainingForCarbs =
        effectiveCalorieBudget - (proteinGoalG * 4) - (fatGoalG * 9);
    return (remainingForCarbs / 4).round().clamp(90, 520);
  }

  int get eatenKcalToday =>
      todayFoodLogs.fold(0.0, (sum, e) => sum + e.kcal).round();

  double get eatenProteinToday =>
      todayFoodLogs.fold(0.0, (sum, e) => sum + e.protein);

  double get eatenFatToday =>
      todayFoodLogs.fold(0.0, (sum, e) => sum + e.fat);

  double get eatenCarbsToday =>
      todayFoodLogs.fold(0.0, (sum, e) => sum + e.carbs);

  int get extraBurnKcalToday =>
      todayExtraBurns.fold(0, (sum, e) => sum + e.kcal);

  /// Сожжённые калории от шагов за сегодня (учитывает вес атлета)
  int get stepsBurnKcalToday {
    if (todaySteps <= 0) return 0;
    final weightFactor = (currentWeightKg / 75.0).clamp(0.65, 1.75);
    return (todaySteps * 0.042 * weightFactor).round();
  }

  /// Всего сожжено сегодня: тренировки Kineto + шаги + ручная активность
  int get burnedKcalToday =>
      dailyWorkoutCaloriesBurned + extraBurnKcalToday + stepsBurnKcalToday;

  /// Рекомендуемый бюджет калорий для каждого приёма пищи (в стиле YAZIO)
  int mealCalorieTarget(MealType meal) {
    final share = switch (meal) {
      MealType.breakfast => 0.30,
      MealType.lunch => 0.40,
      MealType.dinner => 0.25,
      MealType.snack => 0.05,
    };
    return (effectiveCalorieBudget * share).round();
  }

  /// Оценочная вода, полученная из съеденных продуктов за сегодня («+ вода из пищи: X мл»)
  int get waterFromFoodMl =>
      todayFoodLogs.fold(0, (sum, entry) => sum + estimateFoodWaterMl(entry));

  /// Количество выпитых стаканов воды (по 250 мл) и целевое число стаканов
  int get waterGlassesDrunk => (waterDrunkMl / 250.0).round().clamp(0, 24);
  int get waterGlassesGoal => (dailyWaterGoalMl / 250.0).ceil().clamp(6, 12);

  /// Прямая установка выпитой воды по нажатию на стакан в интерактивной сетке
  bool setWaterGlasses(int glassesCount) {
    _ensureDateFreshness();
    final targetMl = (glassesCount.clamp(0, 24) * 250).clamp(0, 6000);
    waterDrunkMl = targetMl;
    bool justCompleted = false;
    if (!waterGoalRewardedToday && waterDrunkMl >= dailyWaterGoalMl) {
      waterGoalRewardedToday = true;
      heroEnergy = (heroEnergy + 1).clamp(0, 10);
      xp += 15 * xpMultiplier;
      justCompleted = true;
    }
    notifyListeners();
    return justCompleted;
  }

  /// Быстрая корректировка веса на ±0.1 кг (как на карточке «Измерения тела» YAZIO)
  void adjustWeightBy(double deltaKg) {
    final next = ((currentWeightKg + deltaKg) * 10).round() / 10.0;
    setInitialWeight(next.clamp(35.0, 220.0));
  }

  // --- Шаги (автотрекинг / ручной ввод) ---
  void setTodaySteps(int steps) {
    _ensureDateFreshness();
    todaySteps = steps.clamp(0, 100000);
    notifyListeners();
  }

  void addTodaySteps(int delta) {
    setTodaySteps(todaySteps + delta);
  }

  void toggleAutoStepsTracking() {
    autoStepsTracking = !autoStepsTracking;
    if (autoStepsTracking && todaySteps == 0) {
      todaySteps = 3420; // стартовая синхронизация датчика шагов за сегодня
    }
    notifyListeners();
  }

  // --- Дневник заметок и самочувствия («Как прошёл ваш день?») ---
  List<DailyMoodNote> get todayMoodNotes {
    final today = _todayKey();
    return dailyNotes.where((n) => n.dateKey == today).toList();
  }

  void addDailyMoodNote({
    required String moodEmoji,
    required String moodLabel,
    required String text,
    List<String> tags = const [],
  }) {
    _ensureDateFreshness();
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    dailyNotes.insert(
      0,
      DailyMoodNote(
        id: 'dn_${now.microsecondsSinceEpoch}',
        dateKey: _todayKey(),
        moodEmoji: moodEmoji,
        moodLabel: moodLabel,
        text: text.trim().isEmpty ? 'Отметил(а) состояние: $moodLabel' : text.trim(),
        tags: tags,
        timeLabel: timeStr,
      ),
    );
    xp += 5 * xpMultiplier;
    notifyListeners();
  }

  void removeDailyMoodNote(String id) {
    dailyNotes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // --- Избранные рецепты и список покупок ---
  bool isRecipeFavorite(String recipeId) => favoriteRecipeIds.contains(recipeId);

  void toggleFavoriteRecipe(String recipeId) {
    if (favoriteRecipeIds.contains(recipeId)) {
      favoriteRecipeIds.remove(recipeId);
    } else {
      favoriteRecipeIds.add(recipeId);
    }
    notifyListeners();
  }

  void addRecipeIngredientsToShoppingList(RecipeItem recipe) {
    for (final ing in recipe.ingredients) {
      if (!shoppingListItems.contains(ing)) {
        shoppingListItems.insert(0, ing);
      }
    }
    notifyListeners();
  }

  void toggleShoppingItem(String item) {
    if (checkedShoppingItems.contains(item)) {
      checkedShoppingItems.remove(item);
    } else {
      checkedShoppingItems.add(item);
    }
    notifyListeners();
  }

  void clearCheckedShoppingItems() {
    shoppingListItems.removeWhere((i) => checkedShoppingItems.contains(i));
    checkedShoppingItems.clear();
    notifyListeners();
  }

  // --- Частые и избранные продукты в поиске ---
  bool isFoodFavorite(String foodId) => favoriteFoodIds.contains(foodId);

  void toggleFavoriteFood(String foodId) {
    if (favoriteFoodIds.contains(foodId)) {
      favoriteFoodIds.remove(foodId);
    } else {
      favoriteFoodIds.add(foodId);
    }
    notifyListeners();
  }

  // --- Интервальное голодание (вкладка «Голодание») ---
  FastingPlan get currentFastingPlan => FastingCatalog.planById(fastingPlanId);
  bool get isFastingActive => fastingStartedAt != null;

  Duration get fastingElapsed => fastingStartedAt == null
      ? Duration.zero
      : DateTime.now().difference(fastingStartedAt!);

  Duration get fastingTargetDuration =>
      Duration(hours: currentFastingPlan.fastHours);

  double get fastingProgress {
    if (!isFastingActive) return 0.0;
    final totalSec = fastingTargetDuration.inSeconds;
    if (totalSec <= 0) return 0.0;
    return (fastingElapsed.inSeconds / totalSec).clamp(0.0, 1.0);
  }

  FastingStage get currentFastingStage =>
      FastingCatalog.currentStageForHours(fastingElapsed.inMinutes / 60.0);

  void setFastingPlan(String planId) {
    fastingPlanId = planId;
    notifyListeners();
  }

  void startFasting({int startedHoursAgo = 0}) {
    fastingStartedAt = DateTime.now().subtract(Duration(hours: startedHoursAgo));
    notifyListeners();
  }

  bool stopFasting() {
    if (fastingStartedAt == null) return false;
    final reachedGoal = fastingElapsed.inHours >= currentFastingPlan.fastHours;
    if (reachedGoal || fastingElapsed.inMinutes >= 60) {
      completedFastsCount += 1;
      xp += (reachedGoal ? 25 : 10) * xpMultiplier;
    }
    fastingStartedAt = null;
    notifyListeners();
    return reachedGoal;
  }

  // --- ИИ-Биомеханика и VBT-трекер штанги (по Reels @cqvalie) ---
  void _syncDailyQuestDate() {
    final today = _todayKey();
    if (barsQuestsDate != today) {
      barsQuestsDate = today;
      completedDailyQuestIds.clear();
    }
  }

  /// Актуальный снимок RPG-прокачки «Путь Барса — 66 дней» + 5-осевого радара статов.
  BarsResetSnapshot get barsRpgSnapshot {
    final today = _todayKey();
    final autoDone = <String>{
      if (barsQuestsDate == today) ...completedDailyQuestIds,
      if (lastWorkoutDate == today || vbtHistory.isNotEmpty && dailyWorkoutCaloriesBurned > 0)
        'q_workout',
      if (waterDrunkMl >= 2000) 'q_water',
      if (todayFoodLogs.isNotEmpty) 'q_kbju',
      if (todaySteps >= 8000) 'q_stamina',
    };

    final quests = BarsDailyQuest.catalog
        .map((q) => q.copyWith(completed: autoDone.contains(q.id)))
        .toList();

    final weeklyTotalMin =
        weeklyMinutes.fold<int>(0, (sum, m) => sum + m);
    final totalPrCount = personalRecords.length + gymJournal.length;

    int calcLevel(int rawXp) => (1 + rawXp ~/ 100).clamp(1, 99);
    int calcXpRem(int rawXp) => rawXp % 100;

    final strengthXp = workoutsCompletedTotal * 45 +
        totalPrCount * 40 +
        vbtHistory.length * 35 +
        (bonusRpgAttrXp['strength'] ?? 0);
    final combatXp = workoutsCompletedTotal * 35 +
        bossesDefeated * 55 +
        vbtHistory.length * 30 +
        (bonusRpgAttrXp['combat'] ?? 0);
    final staminaXp = weeklyTotalMin * 3 +
        (todaySteps ~/ 400) * 8 +
        workoutsCompletedTotal * 25 +
        (bonusRpgAttrXp['stamina'] ?? 0);
    final disciplineXp = streak * 55 +
        bestStreak * 20 +
        barsResetCompletedDays * 45 +
        (barsHardMode ? 80 : 0) +
        (bonusRpgAttrXp['discipline'] ?? 0);
    final nutritionXp = (waterDrunkMl ~/ 250) * 12 +
        todayFoodLogs.length * 25 +
        completedFastsCount * 50 +
        (bonusRpgAttrXp['nutrition'] ?? 0);

    final rawLevels = [
      calcLevel(strengthXp),
      calcLevel(combatXp),
      calcLevel(staminaXp),
      calcLevel(disciplineXp),
      calcLevel(nutritionXp),
    ];
    final maxLvl = math.max(10, rawLevels.reduce(math.max));

    double norm(int lvl) => (0.22 + (lvl / maxLvl) * 0.78).clamp(0.22, 1.0);

    final attrs = [
      BarsRpgAttribute(
        id: 'strength',
        label: 'Сила',
        shortLabel: 'Сила',
        level: rawLevels[0],
        xpInLevel: calcXpRem(strengthXp),
        radarNormalized: norm(rawLevels[0]),
        color: const Color(0xFFCDFF00),
        icon: Icons.fitness_center_rounded,
      ),
      BarsRpgAttribute(
        id: 'combat',
        label: 'Бой',
        shortLabel: 'Бой',
        level: rawLevels[1],
        xpInLevel: calcXpRem(combatXp),
        radarNormalized: norm(rawLevels[1]),
        color: const Color(0xFFFF5A5F),
        icon: Icons.sports_mma_rounded,
      ),
      BarsRpgAttribute(
        id: 'stamina',
        label: 'Выносливость',
        shortLabel: 'Выносл.',
        level: rawLevels[2],
        xpInLevel: calcXpRem(staminaXp),
        radarNormalized: norm(rawLevels[2]),
        color: const Color(0xFF38BDF8),
        icon: Icons.bolt_rounded,
      ),
      BarsRpgAttribute(
        id: 'discipline',
        label: 'Дисциплина',
        shortLabel: 'Дисципл.',
        level: rawLevels[3],
        xpInLevel: calcXpRem(disciplineXp),
        radarNormalized: norm(rawLevels[3]),
        color: const Color(0xFFA855F7),
        icon: Icons.shield_rounded,
      ),
      BarsRpgAttribute(
        id: 'nutrition',
        label: 'Питание',
        shortLabel: 'Питание',
        level: rawLevels[4],
        xpInLevel: calcXpRem(nutritionXp),
        radarNormalized: norm(rawLevels[4]),
        color: const Color(0xFF22C55E),
        icon: Icons.eco_rounded,
      ),
    ];

    final effectiveDays = math.max(barsResetCompletedDays, streak.clamp(0, 66));
    final avgLvl = rawLevels.reduce((a, b) => a + b) / rawLevels.length;
    final rank = BarsRpgRank.fromAverageLevel(avgLvl, effectiveDays);
    final powerScore =
        rawLevels.fold<int>(0, (s, l) => s + l * 48) + xp ~/ 2 + effectiveDays * 15;

    return BarsResetSnapshot(
      currentDay: (effectiveDays + (barsResetLastDayKey == today ? 0 : 1))
          .clamp(1, BarsResetSnapshot.totalCycleDays),
      completedDays: effectiveDays.clamp(0, BarsResetSnapshot.totalCycleDays),
      hardMode: barsHardMode,
      rank: rank,
      attributes: attrs,
      quests: quests,
      overallPowerScore: powerScore,
      streak: streak,
      totalXp: xp,
      athleteName: userName,
    );
  }

  /// Отметить или снять ежедневный RPG-квест (начисляет XP, качает статы и двигает 66-дневный цикл).
  bool toggleDailyQuest(String questId) {
    _syncDailyQuestDate();
    final quest = BarsDailyQuest.catalog.firstWhere(
      (q) => q.id == questId,
      orElse: () => BarsDailyQuest.catalog.first,
    );
    final already = completedDailyQuestIds.contains(questId);
    final mult = (barsHardMode ? 1.5 : 1.0) * xpMultiplier;
    final xpDelta = (quest.xpReward * mult).round();
    final attrDelta = barsHardMode ? 45 : 30;

    if (already) {
      completedDailyQuestIds.remove(questId);
      xp = math.max(0, xp - xpDelta);
      bonusRpgAttrXp[quest.attrId] =
          math.max(0, (bonusRpgAttrXp[quest.attrId] ?? 0) - attrDelta);
      notifyListeners();
      return false;
    }

    completedDailyQuestIds.add(questId);
    xp += xpDelta;
    bonusRpgAttrXp[quest.attrId] =
        (bonusRpgAttrXp[quest.attrId] ?? 0) + attrDelta;

    final today = _todayKey();
    final snap = barsRpgSnapshot;
    if (snap.completedQuestsToday >= 3 && barsResetLastDayKey != today) {
      barsResetLastDayKey = today;
      barsResetCompletedDays = (barsResetCompletedDays + 1).clamp(0, 66);
      if (streak == 0) streak = 1;
      if (streak > bestStreak) bestStreak = streak;
      heroEnergy = (heroEnergy + 1).clamp(0, 10);
    }
    notifyListeners();
    return true;
  }

  void toggleBarsHardMode() {
    barsHardMode = !barsHardMode;
    notifyListeners();
  }

  void recordVbtSession({
    required VbtExerciseType exercise,
    required double weightKg,
    required int reps,
    required int avgScore,
    required double peakVelocityMs,
    required double velocityLossPct,
  }) {
    final now = DateTime.now();
    final dateLabel =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    vbtHistory.insert(
      0,
      VbtSessionRecord(
        id: 'vbt_${now.microsecondsSinceEpoch}',
        exerciseName: exercise.title,
        exerciseCode: exercise.englishCode,
        weightKg: weightKg,
        reps: reps,
        avgScore: avgScore,
        peakVelocityMs: peakVelocityMs,
        velocityLossPct: velocityLossPct,
        dateLabel: dateLabel,
      ),
    );
    // Сразу сохраняем подход в дневник весов зала (Hevy) и даём XP!
    final sets = [
      GymSetLog(
        setNumber: 1,
        weightKg: weightKg,
        reps: reps,
        completed: true,
      ),
    ];
    final prev = gymJournal[exercise.gymJournalKey];
    final bestWeight = math.max(prev?.bestWeightKg ?? 0.0, weightKg);
    final est1Rm = sets.first.estimated1Rm;
    final best1Rm = math.max(prev?.best1RmKg ?? 0.0, est1Rm);
    gymJournal[exercise.gymJournalKey] = GymExerciseRecord(
      exerciseKey: exercise.gymJournalKey,
      displayName: exercise.gymJournalKey,
      lastDateLabel: 'Сегодня (ИИ-VBT)',
      lastSets: sets,
      bestWeightKg: bestWeight,
      best1RmKg: best1Rm,
      sessionsCount: (prev?.sessionsCount ?? 0) + 1,
    );
    xp += 20 * xpMultiplier;
    notifyListeners();
  }

  /// Динамический дневной бюджет: базовая норма + всё, что сжёг сегодня на тренировках!
  int get effectiveCalorieBudget => dailyCaloriesNorm + burnedKcalToday;

  /// Чистые калории («Съел − Сжёг»)
  int get netCaloriesToday => eatenKcalToday - burnedKcalToday;

  /// Сколько калорий ещё можно съесть сегодня до цели (может быть отрицательным при профиците)
  int get remainingCaloriesToday => effectiveCalorieBudget - eatenKcalToday;

  double get nutritionProgress =>
      effectiveCalorieBudget <= 0
          ? 0.0
          : (eatenKcalToday / effectiveCalorieBudget).clamp(0.0, 1.5);

  List<FoodLogEntry> foodLogsForMeal(MealType meal) =>
      todayFoodLogs.where((e) => e.mealType == meal).toList();

  int mealKcal(MealType meal) =>
      foodLogsForMeal(meal).fold(0.0, (s, e) => s + e.kcal).round();

  void addFoodLog(FoodItem food, double grams, MealType meal) {
    _ensureDateFreshness();
    final safeGrams = grams.clamp(1.0, 5000.0);
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    todayFoodLogs.insert(
      0,
      FoodLogEntry(
        id: 'fl_${now.microsecondsSinceEpoch}_${math.Random().nextInt(999)}',
        foodId: food.id,
        foodName: food.name,
        emoji: food.emoji,
        mealType: meal,
        grams: safeGrams,
        kcal: food.kcalFor(safeGrams),
        protein: food.proteinFor(safeGrams),
        fat: food.fatFor(safeGrams),
        carbs: food.carbsFor(safeGrams),
        timeLabel: timeStr,
      ),
    );
    recentFoodIds.remove(food.id);
    recentFoodIds.insert(0, food.id);
    if (recentFoodIds.length > 30) {
      recentFoodIds.removeRange(30, recentFoodIds.length);
    }
    notifyListeners();
  }

  void removeFoodLog(String id) {
    todayFoodLogs.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void addExtraBurn({
    required String title,
    required int kcal,
    required int minutes,
    String emoji = '🔥',
  }) {
    _ensureDateFreshness();
    if (kcal <= 0) return;
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    todayExtraBurns.insert(
      0,
      ExtraBurnEntry(
        id: 'eb_${now.microsecondsSinceEpoch}_${math.Random().nextInt(999)}',
        title: title.trim().isEmpty ? 'Активность' : title.trim(),
        emoji: emoji,
        minutes: minutes.clamp(1, 600),
        kcal: kcal.clamp(1, 4000),
        timeLabel: timeStr,
      ),
    );
    notifyListeners();
  }

  void removeExtraBurn(String id) {
    todayExtraBurns.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  void addCustomFood(FoodItem food) {
    customFoods.insert(0, food);
    notifyListeners();
  }

  void removeCustomFood(String id) {
    customFoods.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  // --- v19.0: Лента тренеров (Instagram Explore + Reels) ---

  List<CoachReelPost> get allCoachReels => [
        ...userCoachReels,
        ...CoachFeedCatalog.initialReels,
      ];

  bool isReelLiked(String reelId) => likedReelIds.contains(reelId);
  bool isReelSaved(String reelId) => savedReelIds.contains(reelId);
  bool isFollowingCoach(String coachId) => followedCoachIds.contains(coachId);
  bool isCoachBooked(String coachId) => bookedCoachIds.contains(coachId);

  int likesForReel(CoachReelPost post) =>
      post.likesCount + (isReelLiked(post.id) ? 1 : 0);

  List<ReelComment> commentsForReel(String reelId) =>
      reelComments[reelId] ?? const [];

  void toggleLikeReel(String reelId) {
    if (likedReelIds.contains(reelId)) {
      likedReelIds.remove(reelId);
    } else {
      likedReelIds.add(reelId);
    }
    notifyListeners();
  }

  void toggleSaveReel(String reelId) {
    if (savedReelIds.contains(reelId)) {
      savedReelIds.remove(reelId);
    } else {
      savedReelIds.add(reelId);
    }
    notifyListeners();
  }

  void toggleFollowCoach(String coachId) {
    if (followedCoachIds.contains(coachId)) {
      followedCoachIds.remove(coachId);
    } else {
      followedCoachIds.add(coachId);
    }
    notifyListeners();
  }

  void addReelComment(String reelId, String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) return;
    final list = List<ReelComment>.from(reelComments[reelId] ?? const []);
    list.insert(
      0,
      ReelComment(
        id: 'rc_${DateTime.now().microsecondsSinceEpoch}',
        authorName: userName,
        authorHandle: userHandle,
        text: text,
        timeLabel: 'только что',
      ),
    );
    reelComments[reelId] = list;
    notifyListeners();
  }

  /// Подбирает реальное упражнение для живого 3D-демо прямо внутри Reels тренера
  ExerciseItem resolveReelDemoExercise(CoachReelPost post) {
    final q = post.demoExerciseQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      for (final item in fullExerciseLibrary) {
        if (item.exercise.name.toLowerCase().contains(q)) {
          return item.exercise;
        }
      }
    }
    for (final item in fullExerciseLibrary) {
      if (item.sport == post.sport) return item.exercise;
    }
    return fullExerciseLibrary.first.exercise;
  }

  /// Публикация собственного навыка / ролика тренера прямо в общую 3-колоночную ленту
  CoachReelPost publishCoachReel({
    required String title,
    required String description,
    required String sport,
    required String city,
    required String demoExerciseQuery,
    String? thumbnailUrl,
    List<String>? skillTags,
  }) {
    final visual = SportMedia.of(sport);
    final cover = (thumbnailUrl != null && thumbnailUrl.trim().isNotEmpty)
        ? thumbnailUrl.trim()
        : visual.imageForGender(gender);
    final post = CoachReelPost(
      id: 'reel_u_${DateTime.now().microsecondsSinceEpoch}',
      coachId: 'coach_user_me',
      coachName: userName,
      coachHandle: userHandle,
      coachEmoji: isCoachMode ? '🏆' : '⚡',
      city: city.trim().isEmpty ? 'Алматы' : city.trim(),
      sport: sport,
      title: title.trim(),
      description: description.trim(),
      skillTags: skillTags ?? ['#${sport.toLowerCase().replaceAll(' ', '')}', '#kineto', '#тренер'],
      thumbnailUrl: cover,
      viewsCount: 142,
      likesCount: 18,
      durationLabel: '0:25',
      demoExerciseQuery: demoExerciseQuery,
      isUserPublished: true,
    );
    userCoachReels.insert(0, post);
    xp += 20 * xpMultiplier;
    notifyListeners();
    return post;
  }

  /// Профиль текущего пользователя (для просмотра его роликов из ленты)
  CoachProfile get myCoachProfile => CoachProfile(
        id: 'coach_user_me',
        name: userName,
        handle: userHandle,
        roomCode: myInviteCode,
        city: 'Алматы',
        sport: favoriteSports.isNotEmpty ? favoriteSports.first : 'Функционал',
        specialty: isCoachMode
            ? 'Тренер Kineto • Индивидуальное ведение'
            : 'Атлет Kineto • Делюсь техникой и прогрессом',
        avatarEmoji: isCoachMode ? '🏆' : '⚡',
        avatarImageUrl: SportMedia.of(
                favoriteSports.isNotEmpty ? favoriteSports.first : 'Бокс')
            .imageForGender(gender),
        accentColorValue: 0xFFC8FF00,
        isVerified: isCoachMode || isPro,
        rating: 5.0,
        studentsCount: workoutsCompletedTotal + 12,
        experienceYears: 3,
        priceLabel: isCoachMode ? 'По договорённости • 1-я бесплатно' : 'Открыт к спаррингу',
        formatTags: const ['Импульс 1-на-1', 'Видео-разбор', 'Онлайн'],
        achievements: [
          'Серия $streak дн.',
          'Уровень $level',
          if (isCoachMode) 'Режим тренера',
        ],
        bio: 'Профиль в Kineto «Импульс». Код для связи и видеозвонков: $myInviteCode.',
      );

  CoachProfile resolveCoachProfile(CoachReelPost post) {
    if (post.coachId == 'coach_user_me') return myCoachProfile;
    return CoachFeedCatalog.coachById(post.coachId) ??
        CoachProfile(
          id: post.coachId,
          name: post.coachName,
          handle: post.coachHandle,
          roomCode: 'KIN-COACH',
          city: post.city,
          sport: post.sport,
          specialty: '${post.sport} • Тренер Kineto',
          avatarEmoji: post.coachEmoji,
          avatarImageUrl: post.thumbnailUrl,
          accentColorValue: 0xFFC8FF00,
          priceLabel: '14 000 ₸ / мес',
          formatTags: const ['Онлайн 1-на-1', 'Видео-разбор'],
          achievements: const ['Проверенный тренер Kineto'],
          bio: post.description,
        );
  }

  /// Открывает существующий или создаёт новый чат с тренером в «Импульсе»
  DirectConversation openOrCreateCoachConversation(CoachProfile coach) {
    for (final c in conversations) {
      if (c.id == coach.linkedConversationId ||
          c.id == coach.id ||
          c.roomCode.toUpperCase() == coach.roomCode.toUpperCase() ||
          c.handle.toLowerCase() == coach.handle.toLowerCase()) {
        return c;
      }
    }
    final conv = DirectConversation(
      id: coach.id,
      name: coach.name,
      handle: coach.handle,
      roomCode: coach.roomCode,
      avatarEmoji: coach.avatarEmoji,
      accentColorValue: coach.accentColorValue,
      role: ContactRole.coach,
      specialty: coach.specialty,
      city: coach.city,
      rating: coach.rating,
      isOnline: true,
      isVerified: coach.isVerified,
      bio: coach.bio,
      unreadCount: 0,
      messages: [
        ChatMessage(
          id: 'm_welc_${DateTime.now().microsecondsSinceEpoch}',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Салем! Рад видеть тебя из «Ленты тренеров» 👋 Напиши свою цель и удобный формат (${coach.formatTags.join(', ')}) — проведём вводный созвон или составим план!',
          timeLabel: 'Сейчас',
        ),
      ],
    );
    conversations.insert(1.clamp(0, conversations.length), conv);
    _syncAllChannelSubscriptions();
    notifyListeners();
    return conv;
  }

  /// Записывает пользователя к выбранному тренеру и отправляет заявку в «Импульс»
  DirectConversation bookTrainingWithCoach(
    CoachProfile coach, {
    required String format,
    required String goalNote,
  }) {
    final conv = openOrCreateCoachConversation(coach);
    followedCoachIds.add(coach.id);
    bookedCoachIds.add(coach.id);
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final msgText =
        '⚡ Заявка на тренировку (из Ленты тренеров)\nФормат: $format\nМоя цель: ${goalNote.trim().isEmpty ? userGoal : goalNote.trim()}\nУровень: $userLevel • Хочу тренироваться с тобой!';
    conv.messages.add(
      ChatMessage(
        id: 'm_book_${now.microsecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.text,
        text: msgText,
        timeLabel: timeStr,
      ),
    );
    xp += 10 * xpMultiplier;
    _publishSecureImpulse(
      {
        'type': 'chat',
        'senderPeerId': sessionPeerId,
        'senderName': userName,
        'senderHandle': userHandle,
        'senderEmoji': isCoachMode ? '🏆' : '⚡',
        'roomCode': conv.roomCode,
        'text': msgText,
      },
      channels: _channelsForConversation(conv),
    );
    notifyListeners();
    return conv;
  }

  // --- v20.0: Залы и тренировочные сессии Казахстана (20 городов) ---

  List<KzGym> get allKzGyms => [...customKzGyms, ...KzGymsDatabase.gyms];

  List<KzTrainingSession> get allKzSessions => [
        ...customKzSessions,
        ...KzGymsDatabase.sessions,
      ];

  void setSelectedKzCity(String city) {
    selectedKzCity = city;
    notifyListeners();
  }

  bool isGymFavorite(String gymId) => favoriteGymIds.contains(gymId);

  void toggleFavoriteGym(String gymId) {
    if (favoriteGymIds.contains(gymId)) {
      favoriteGymIds.remove(gymId);
    } else {
      favoriteGymIds.add(gymId);
    }
    notifyListeners();
  }

  bool isSessionBooked(String sessionId) =>
      bookedSessionIds.contains(sessionId);

  /// Записывает или отменяет запись на тренировочную сессию в зале РК.
  /// Возвращает true при новой записи (+10 XP).
  bool toggleBookKzSession(KzTrainingSession session) {
    if (bookedSessionIds.contains(session.id)) {
      bookedSessionIds.remove(session.id);
      notifyListeners();
      return false;
    }
    bookedSessionIds.add(session.id);
    xp += 10 * xpMultiplier;
    notifyListeners();
    return true;
  }

  void addCustomKzGym(KzGym gym) {
    customKzGyms.insert(0, gym);
    selectedKzCity = gym.city;
    notifyListeners();
  }

  void addCustomKzSession(KzTrainingSession session) {
    customKzSessions.insert(0, session);
    selectedKzCity = session.city;
    notifyListeners();
  }

  void setGender(String g) {
    gender = g;
    if (g == 'female' && favoriteSports.contains('Борьба')) {
      favoriteSports.remove('Борьба');
      favoriteSports.add('Растяжка');
    }
    notifyListeners();
  }

  void updateBodyProfile({
    String? name,
    double? height,
    int? newAge,
    double? targetWeight,
    double? chest,
    double? waist,
    double? hips,
    double? biceps,
  }) {
    if (name != null && name.trim().isNotEmpty) {
      userName = KinetoSecurityService.sanitizeText(name, maxLength: 48);
    }
    if (height != null && height >= 120 && height <= 230) heightCm = height;
    if (newAge != null && newAge >= 12 && newAge <= 90) age = newAge;
    if (targetWeight != null && targetWeight >= 35 && targetWeight <= 200) {
      targetWeightKg = targetWeight;
    }
    final measurementsChanged = (chest != null && chest != chestCm) ||
        (waist != null && waist != waistCm) ||
        (hips != null && hips != hipsCm) ||
        (biceps != null && biceps != bicepsCm);
    if (chest != null) chestCm = chest;
    if (waist != null) waistCm = waist;
    if (hips != null) hipsCm = hips;
    if (biceps != null) bicepsCm = biceps;
    if (measurementsChanged) {
      final now = DateTime.now();
      final label =
          '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}';
      measurementHistory.add(BodyMeasurementEntry(
        dateLabel: label,
        chestCm: chestCm,
        waistCm: waistCm,
        bicepsCm: bicepsCm,
        hipsCm: hipsCm,
      ));
      if (measurementHistory.length > 20) {
        measurementHistory.removeAt(0);
      }
    }
    notifyListeners();
  }

  void finishOnboarding() {
    onboardingCompleted = true;
    notifyListeners();
  }

  void restartOnboarding() {
    onboardingCompleted = false;
    notifyListeners();
  }

  void setGoal(String goal) {
    userGoal = goal;
    notifyListeners();
  }

  void setLevel(String level) {
    userLevel = level;
    notifyListeners();
  }

  void setWeeklyGoalDays(int days) {
    weeklyGoalDays = days;
    notifyListeners();
  }

  void setTrainingLocation(String loc) {
    trainingLocation = loc;
    notifyListeners();
  }

  void setLifestyleActivity(String act) {
    lifestyleActivity = act;
    notifyListeners();
  }

  void setAvgSleepHours(double h) {
    avgSleepHours = h.clamp(4.0, 11.0);
    notifyListeners();
  }

  void setDailyGoalMinutes(int min) {
    dailyGoalMinutes = min.clamp(10, 120);
    notifyListeners();
  }

  void setPreferredMusicTrack(String id) {
    preferredMusicTrack = id;
    notifyListeners();
  }

  void setCurrentWaterIntake(double liters) {
    currentWaterIntakeLiters = liters.clamp(0.3, 5.0);
    notifyListeners();
  }

  void setCurrentCaloriesIntake(int kcal) {
    currentCaloriesIntake = kcal.clamp(1000, 4500);
    notifyListeners();
  }

  void updateVoiceSettings({
    String? apiKey,
    String? voiceName,
    double? speed,
  }) {
    if (apiKey != null) geminiApiKey = apiKey.trim();
    if (voiceName != null && voiceName.isNotEmpty) geminiVoiceName = voiceName;
    if (speed != null) voiceSpeed = speed.clamp(0.85, 1.45);
    VoiceService.instance.configure(
      apiKey: geminiApiKey,
      voiceName: geminiVoiceName,
      speed: voiceSpeed,
    );
    notifyListeners();
  }

  bool get trainedToday => lastWorkoutDate == _todayKey();

  void toggleFavoriteSport(String sport) {
    if (favoriteSports.contains(sport)) {
      if (favoriteSports.length > 1) favoriteSports.remove(sport);
    } else {
      favoriteSports.add(sport);
    }
    notifyListeners();
  }

  void toggleTheme(bool value) {
    isDark = value;
    notifyListeners();
  }

  void toggleSound(bool value) {
    soundEnabled = value;
    SoundService.instance.enabled = value;
    if (!value) SoundService.instance.stopBackgroundMusic();
    notifyListeners();
  }

  void setLanguage(String code) {
    language = code;
    VoiceService.instance.setLanguage(code);
    notifyListeners();
  }

  void toggleUnits() {
    metricUnits = !metricUnits;
    notifyListeners();
  }

  void setReminderTime(TimeOfDay time) {
    reminderTime = time;
    notifyListeners();
  }

  void setTimeSlot(TimeOfDaySlot slot) {
    selectedSlot = slot;
    notifyListeners();
  }

  void toggleInjury(String key) {
    if (injuries.contains(key)) {
      injuries.remove(key);
    } else {
      injuries.add(key);
    }
    notifyListeners();
  }

  void toggleDownload(String workoutId) {
    if (downloadedWorkoutIds.contains(workoutId)) {
      downloadedWorkoutIds.remove(workoutId);
    } else {
      downloadedWorkoutIds.add(workoutId);
    }
    notifyListeners();
  }

  void addWeight(double kg) {
    weightHistory.add(BodyMetricEntry(dateLabel: 'Сейчас', weightKg: kg));
    if (weightHistory.length > 7) {
      weightHistory.removeAt(0);
    }
    notifyListeners();
  }

  void completeWorkout(
    WorkoutItem workout, {
    Challenge30? challenge,
    int? challengeDay,
    String? coachPlanId,
    int? coachPlanDayIndex,
  }) {
    _ensureDateFreshness();
    final today = _todayKey();
    final yesterday = _yesterdayKey();

    // Серия (стрик) увеличивается строго 1 раз в календарный день (с учётом дня восстановления)
    if (lastWorkoutDate != today) {
      if (lastWorkoutDate == yesterday || restDayDate == yesterday) {
        streak += 1;
      } else {
        streak = 1;
      }
      if (streak > bestStreak) bestStreak = streak;
      if (streak > 0 && streak % 7 == 0 && streakFreezes < 5) {
        streakFreezes += 1;
      }
      lastWorkoutDate = today;
    }

    // Обновляем карту восстановления мышц в зависимости от вида спорта
    _applyMuscleLoadForSport(workout.sport);

    final earnedXp = workout.xpReward * xpMultiplier;
    xp += earnedXp;
    workoutsCompletedTotal += 1;
    dailyMinutesDone += workout.durationMin;
    dailyWorkoutCaloriesBurned += workout.calories;
    heroEnergy = (heroEnergy + 3).clamp(0, 10);

    // Бонусный супер-удар по боссу за завершённую тренировку (без траты энергии)
    dealBossDamage(heroPower + earnedXp, isSpecial: true, consumeEnergy: false);

    // Записываем минуты в реальный день недели (0=Пн .. 6=Вс)
    final weekdayIdx = (DateTime.now().weekday - 1).clamp(0, 6);
    weeklyMinutes[weekdayIdx] += workout.durationMin;

    final now = DateTime.now();
    final timeStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} • ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    history.insert(
      0,
      WorkoutLog(
        title: workout.title,
        sport: workout.sport,
        minutes: workout.durationMin,
        calories: workout.calories,
        xp: earnedXp,
        dateLabel: timeStr,
      ),
    );
    if (challenge != null && challengeDay != null) {
      challenge.completedDays.add(challengeDay);
    }
    if (coachPlanId != null && coachPlanDayIndex != null) {
      for (final p in coachPlans) {
        if (p.id == coachPlanId) {
          p.completedDayIndices.add(coachPlanDayIndex);
          break;
        }
      }
    }
    notifyListeners();
  }

  WorkoutItem get recommendedWorkout {
    // 0. Адаптация по чек-ину самочувствия: при усталости — восстановление / растяжка / йога
    if (dailyReadiness == 'tired') {
      final recovery = sampleWorkouts.where(
        (w) => w.sport == 'Растяжка' || w.sport == 'Йога',
      );
      if (recovery.isNotEmpty) return recovery.first;
    }

    // 1. Время суток + любимый спорт + уровень пользователя
    final targetLevel = (dailyReadiness == 'fresh' && lastRpe <= 1 && userLevel == 'Новичок')
        ? 'Средний'
        : userLevel;

    final perfect = sampleWorkouts.where(
      (w) =>
          w.slot == selectedSlot &&
          favoriteSports.contains(w.sport) &&
          w.level == targetLevel &&
          w.equipment == trainingLocation,
    );
    if (perfect.isNotEmpty) return perfect.first;

    final perfectNoEquip = sampleWorkouts.where(
      (w) =>
          w.slot == selectedSlot &&
          favoriteSports.contains(w.sport) &&
          w.level == targetLevel,
    );
    if (perfectNoEquip.isNotEmpty) return perfectNoEquip.first;

    // 2. Любимый спорт + уровень пользователя
    final byLevel = sampleWorkouts.where(
      (w) => favoriteSports.contains(w.sport) && w.level == userLevel,
    );
    if (byLevel.isNotEmpty) return byLevel.first;

    // 3. Время суток
    return sampleWorkouts.firstWhere(
      (w) => w.slot == selectedSlot,
      orElse: () => sampleWorkouts.first,
    );
  }

  // --- v14.0: Самочувствие, восстановление мышц, PR, заморозка серии, замена упражнений ---

  void setCoachMode(bool value) {
    isCoachMode = value;
    notifyListeners();
  }

  void setDailyReadiness(String value) {
    dailyReadiness = value;
    notifyListeners();
  }

  bool get isRecoveryDayToday => restDayDate == _todayKey();

  /// Активирует осознанный День восстановления (сохраняет серию без штрафа)
  bool activateRecoveryDay() {
    _ensureDateFreshness();
    final today = _todayKey();
    if (restDayDate == today) return false;
    if (streakFreezes <= 0 && lastWorkoutDate != today) return false;
    if (lastWorkoutDate != today && streakFreezes > 0) {
      streakFreezes -= 1;
    }
    restDayDate = today;
    for (final k in muscleRecovery.keys) {
      muscleRecovery[k] = ((muscleRecovery[k] ?? 80) + 15).clamp(40, 100);
    }
    xp += 15;
    notifyListeners();
    return true;
  }

  void _applyMuscleLoadForSport(String sport) {
    void drop(String key, int amount) {
      muscleRecovery[key] = ((muscleRecovery[key] ?? 90) - amount).clamp(25, 100);
    }

    if (sport == 'Бокс' || sport == 'MMA' || sport == 'Борьба' || sport == 'Дзюдо') {
      drop('upper', 28);
      drop('core', 22);
      drop('cardio', 25);
    } else if (sport == 'Силовые') {
      drop('upper', 30);
      drop('lower', 26);
      drop('core', 18);
    } else if (sport == 'Кроссфит' || sport == 'Кардио и HIIT') {
      drop('cardio', 32);
      drop('lower', 24);
      drop('core', 20);
    } else if (sport == 'Растяжка' || sport == 'Йога') {
      for (final k in muscleRecovery.keys) {
        muscleRecovery[k] = ((muscleRecovery[k] ?? 85) + 10).clamp(35, 100);
      }
    } else {
      drop('core', 20);
      drop('lower', 18);
      drop('upper', 16);
    }
  }

  void rateLastWorkout(int rpe) {
    lastRpe = rpe.clamp(1, 4);
    if (history.isNotEmpty) {
      history[0] = history[0].copyWith(rpe: lastRpe);
    }
    notifyListeners();
  }

  void logPersonalRecord(String exerciseName, double weightKg) {
    final clean = exerciseName.trim();
    if (clean.isEmpty || weightKg <= 0) return;
    final prev = personalRecords[clean] ?? 0;
    if (weightKg >= prev) {
      personalRecords[clean] = weightKg;
      xp += 10 * xpMultiplier;
    } else {
      personalRecords[clean] = weightKg;
    }
    notifyListeners();
  }

  // --- v17.0: Kineto PRO (Free vs PRO разделение) + Дневник зала (как в Hevy) ---

  bool isWorkoutProLocked(WorkoutItem w) {
    if (isPro) return false;
    // Главное правило: базовые тренировки (Новичок / Средний) по всем 10 видам спорта — ВСЕГДА БЕСПЛАТНО!
    // В PRO: Продвинутый / PRO-уровень, профильные сборы (бокс/дзюдо/MMA) и ЛФК-протоколы.
    return w.level == 'Продвинутый' ||
        w.level == 'PRO' ||
        w.id.startsWith('lfk_') ||
        w.id.startsWith('camp_');
  }

  /// 30-дневные челленджи: первые 3 дня БЕСПЛАТНО, дни 4–30 — в Kineto PRO
  bool isChallengeDayProLocked(int day) => !isPro && day > 3;

  /// Конструктор: в Free — 1 сохранённая своя тренировка, в PRO — безлимит
  bool get canSaveMoreCustomWorkouts => isPro || customWorkouts.isEmpty;

  /// Комфорт: Офлайн-загрузка, полный голосовой тренер и фоновая музыка — в Kineto PRO
  bool get canUseOfflineDownload => isPro;
  bool get canUseProVoiceAndMusic => isPro;

  /// Прогресс: полная история, графики замеров (грудь/талия/бицепс) и экспорт — в Kineto PRO
  bool get canUseProProgressAnalytics => isPro;

  void activatePro({String plan = 'yearly'}) {
    isPro = true;
    proPlanType = plan;
    final today = _todayKey();
    if (lastProEnergyBonusDate != today) {
      heroEnergy = (heroEnergy + 2).clamp(0, 10);
      lastProEnergyBonusDate = today;
    }
    notifyListeners();
  }

  void setFreeMode() {
    isPro = false;
    proPlanType = 'free';
    if (HeroSkinSpec.byId(selectedHeroSkin).isProOnly) {
      selectedHeroSkin = 'default';
    }
    notifyListeners();
  }

  bool setHeroSkin(String skinId) {
    final spec = HeroSkinSpec.byId(skinId);
    if (spec.isProOnly && !isPro) return false;
    selectedHeroSkin = spec.id;
    notifyListeners();
    return true;
  }

  /// Нормализация ключа упражнения для дневника рабочих весов (объединяет варианты Лайт/PRO)
  static String normalizeGymKey(String rawName) {
    return rawName
        .split(' (')
        .first
        .trim()
        .toLowerCase();
  }

  GymExerciseRecord? getGymRecord(String exerciseName) {
    return gymJournal[normalizeGymKey(exerciseName)];
  }

  /// Сохраняет рабочие подходы (как в Hevy) и автоматически обновляет личные рекорды PR!
  /// Возвращает true, если побит личный рекорд веса.
  bool saveGymExerciseSets(String exerciseName, List<GymSetLog> sets) {
    final completed = sets.where((s) => s.completed && s.reps > 0).toList();
    if (completed.isEmpty) return false;

    final displayName = exerciseName.split(' (').first.trim();
    final key = normalizeGymKey(exerciseName);
    final prev = gymJournal[key];

    double sessionMaxW = 0;
    double sessionMax1Rm = 0;
    for (final s in completed) {
      if (s.weightKg > sessionMaxW) sessionMaxW = s.weightKg;
      if (s.estimated1Rm > sessionMax1Rm) sessionMax1Rm = s.estimated1Rm;
    }

    final prevBestW = prev?.bestWeightKg ?? (personalRecords[displayName] ?? 0);
    final isNewPr = sessionMaxW > 0 && sessionMaxW > prevBestW;
    final bestW = math.max(prevBestW, sessionMaxW);
    final best1Rm = math.max(prev?.best1RmKg ?? 0, sessionMax1Rm);

    final now = DateTime.now();
    final dateLabel =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}';

    gymJournal[key] = GymExerciseRecord(
      exerciseKey: key,
      displayName: displayName,
      lastDateLabel: dateLabel,
      lastSets: completed,
      bestWeightKg: bestW,
      best1RmKg: best1Rm,
      sessionsCount: (prev?.sessionsCount ?? 0) + 1,
    );

    if (sessionMaxW > 0) {
      if (isNewPr || !personalRecords.containsKey(displayName)) {
        personalRecords[displayName] = bestW;
      }
      xp += (isNewPr ? 15 : 5) * xpMultiplier;
    }
    notifyListeners();
    return isNewPr;
  }

  /// Полный экспорт данных прогресса, замеров и дневника зала (Kineto PRO)
  String buildFullExportReport() {
    final buf = StringBuffer()
      ..writeln('=== KINETO PRO — ЭКСПОРТ ДАННЫХ АТЛЕТА ===')
      ..writeln('Атлет: $userName ($userHandle) • Тариф: ${isPro ? "Kineto PRO" : "Free"}')
      ..writeln('Рост: ${heightCm.round()} см • Вес: ${currentWeightKg.toStringAsFixed(1)} кг (цель ${targetWeightKg.toStringAsFixed(1)} кг) • ИМТ: ${bmi.toStringAsFixed(1)}')
      ..writeln('Серия: $streak дн. (рекорд $bestStreak) • XP: $xp • Тренировок: $workoutsCompletedTotal')
      ..writeln('Питание сегодня: Съел $eatenKcalToday ккал • Сжёг $burnedKcalToday ккал • Чистые $netCaloriesToday / $dailyCaloriesNorm ккал (Б ${eatenProteinToday.round()}/$proteinGoalG г • Ж ${eatenFatToday.round()}/$fatGoalG г • У ${eatenCarbsToday.round()}/$carbsGoalG г)')
      ..writeln('')
      ..writeln('--- ЗАМЕРЫ ТЕЛА (см) ---');
    for (final m in measurementHistory) {
      buf.writeln('${m.dateLabel}: Грудь ${m.chestCm.round()} | Талия ${m.waistCm.round()} | Бицепс ${m.bicepsCm.round()} | Бёдра ${m.hipsCm.round()}');
    }
    buf.writeln('');
    buf.writeln('--- ДНЕВНИК ЗАЛА (РАБОЧИЕ ВЕСА) ---');
    if (gymJournal.isEmpty) {
      buf.writeln('Пока нет сохранённых подходов.');
    } else {
      for (final rec in gymJournal.values) {
        final setsStr = rec.lastSets
            .map((s) => '${s.weightKg.toStringAsFixed(s.weightKg % 1 == 0 ? 0 : 1)}кг×${s.reps}')
            .join(', ');
        buf.writeln('${rec.displayName} (${rec.lastDateLabel}): $setsStr | Лучший вес: ${rec.bestWeightKg.toStringAsFixed(1)} кг | 1RM ~${rec.best1RmKg.toStringAsFixed(1)} кг');
      }
    }
    buf.writeln('');
    buf.writeln('--- ИСТОРИЯ ТРЕНИРОВОК (${history.length}) ---');
    for (final h in history) {
      buf.writeln('${h.dateLabel} | ${h.sport} | ${h.title} | ${h.minutes} мин | ${h.calories} ккал | +${h.xp} XP');
    }
    return buf.toString();
  }

  WorkoutItem? findWorkoutById(String? id) {
    if (id == null) return null;
    for (final w in customWorkouts) {
      if (w.id == id) return w;
    }
    for (final w in ProCatalogExtras.lfkRecoveryProtocols) {
      if (w.id == id) return w;
    }
    for (final w in ProCatalogExtras.proCombatCamps) {
      if (w.id == id) return w;
    }
    for (final w in sampleWorkouts) {
      if (w.id == id) return w;
    }
    return sampleWorkouts.isNotEmpty ? sampleWorkouts.first : null;
  }

  /// Подбирает умные и безопасные альтернативы для замены упражнения (с фильтром по спорту и поиску)
  List<ExerciseItem> getSwapAlternatives(
    ExerciseItem current, {
    String? sport,
    String query = '',
    int limit = 12,
  }) {
    final baseName = current.name.split(' (').first.toLowerCase();
    final q = query.trim().toLowerCase();
    final seenNames = <String>{baseName};
    final primary = <ExerciseItem>[];
    final secondary = <ExerciseItem>[];

    for (final item in fullExerciseLibrary) {
      final ex = item.exercise;
      final cleanLower = ex.name.split(' (').first.toLowerCase();
      if (seenNames.contains(cleanLower)) continue;
      if (ex.contraindications.any(injuries.contains)) continue;

      if (q.isNotEmpty) {
        final matchQ = ex.name.toLowerCase().contains(q) ||
            item.sport.toLowerCase().contains(q) ||
            ex.targetMuscles.any((m) => m.toLowerCase().contains(q));
        if (!matchQ) continue;
        seenNames.add(cleanLower);
        primary.add(ex);
        if (primary.length >= limit) break;
        continue;
      }

      final sameSport = sport != null && item.sport == sport;
      final sameAnim = ex.animType == current.animType;
      if (sameSport && sameAnim) {
        seenNames.add(cleanLower);
        primary.add(ex);
      } else if (sameSport || sameAnim) {
        seenNames.add(cleanLower);
        secondary.add(ex);
      }
    }

    final merged = [...primary, ...secondary];
    if (merged.length < limit && q.isEmpty) {
      for (final item in fullExerciseLibrary) {
        final ex = item.exercise;
        final cleanLower = ex.name.split(' (').first.toLowerCase();
        if (seenNames.contains(cleanLower)) continue;
        if (ex.contraindications.any(injuries.contains)) continue;
        seenNames.add(cleanLower);
        merged.add(ex);
        if (merged.length >= limit) break;
      }
    }
    return merged.take(limit).toList();
  }

  // --- v15.0: «Импульс» (живые люди, Live-синк, реальные комнаты и звонки) ---

  int get totalUnreadMessages =>
      conversations.fold(0, (sum, c) => sum + c.unreadCount);

  int get livePeersCount =>
      conversations.where((c) => c.isLivePeer && c.isOnline).length;

  String buildVideoRoomUrl(DirectConversation conv) {
    final cleanCode =
        conv.roomCode.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    return 'https://meet.jit.si/KinetoImpulse${cleanCode.isEmpty ? 'LIVE' : cleanCode}';
  }

  void setUserHandle(String raw) {
    final clean = KinetoSecurityService.sanitizeHandle(raw);
    if (clean.isEmpty) return;
    userHandle = clean;
    ImpulseSyncService.instance.subscribeChannels([userHandle, myInviteCode]);
    broadcastPresence();
    notifyListeners();
  }

  String? setImpulseServerConfig({
    required ImpulseServerMode mode,
    String? customUrl,
  }) {
    if (mode == ImpulseServerMode.customServer &&
        customUrl != null &&
        customUrl.trim().isNotEmpty) {
      final check =
          KinetoSecurityService.validateWebSocketEndpoint(customUrl.trim());
      if (!check.ok) {
        KinetoSecurityService.instance.recordAudit(
          title: 'Отклонён небезопасный URL сервера',
          detail: check.error ?? customUrl,
          severity: SecuritySeverity.warning,
        );
        return check.error;
      }
      customImpulseServerUrl = check.normalizedUrl;
    }
    impulseServerMode = mode;
    ImpulseSyncService.instance.configure(
      mode: impulseServerMode,
      customServerUrl: customImpulseServerUrl,
    );
    notifyListeners();
    return null;
  }

  // --- v22.0: Управление защитой Kineto Shield ---

  int get securityScorePercent {
    int score = 55; // Базовое AEAD-шифрование сейфа + Anti-Tamper HMAC + TLS/SSRF защита
    if (e2eeEnabled) score += 20;
    if (privacyBlurEnabled) score += 10;
    if (KinetoSecurityService.instance.hasPinConfigured) score += 15;
    return score.clamp(0, 100);
  }

  void setE2eeEnabled(bool enabled) {
    e2eeEnabled = enabled;
    KinetoSecurityService.instance.recordAudit(
      title: enabled
          ? 'Включено сквозное шифрование (E2EE) чатов и звонков'
          : 'Сквозное шифрование (E2EE) временно отключено',
      detail: 'Протокол ChaCha20-HMAC-SHA256 для сообщений, планов и WebRTC.',
      severity: enabled ? SecuritySeverity.info : SecuritySeverity.warning,
    );
    notifyListeners();
  }

  void setPrivacyBlurEnabled(bool enabled) {
    privacyBlurEnabled = enabled;
    notifyListeners();
  }

  void lockSessionNow() {
    if (KinetoSecurityService.instance.hasPinConfigured) {
      isSessionLocked = true;
      super.notifyListeners();
    }
  }

  bool unlockSessionWithPin(String candidatePin) {
    final ok = KinetoSecurityService.instance.verifyAppPin(candidatePin);
    if (ok) {
      isSessionLocked = false;
      super.notifyListeners();
    } else {
      super.notifyListeners();
    }
    return ok;
  }

  Future<void> rotateSecurityIdentityAndInviteCode() async {
    await KinetoSecurityService.instance.rotateIdentityKeys();
    myInviteCode = _generateInviteCode();
    _syncAllChannelSubscriptions();
    broadcastPresence();
    notifyListeners();
  }

  Future<void> emergencyZeroizeAllData() async {
    await KinetoSecurityService.instance.emergencyZeroizeAllStorage();
    geminiApiKey = '';
    VoiceService.instance.configure(apiKey: '');
    injuries.clear();
    dailyNotes.clear();
    coachPlans.clear();
    conversations
      ..clear()
      ..addAll(buildDefaultConversations());
    myInviteCode = _generateInviteCode();
    isPro = false;
    proPlanType = 'free';
    xp = 0;
    streak = 0;
    barsResetCompletedDays = 0;
    barsResetLastDayKey = '';
    barsHardMode = false;
    completedDailyQuestIds.clear();
    for (final k in bonusRpgAttrXp.keys.toList()) {
      bonusRpgAttrXp[k] = 0;
    }
    isSessionLocked = false;
    await _saveToStorage();
    super.notifyListeners();
  }

  void _publishSecureImpulse(
    Map<String, dynamic> packet, {
    List<String>? channels,
  }) {
    final protected = KinetoSecurityService.instance.protectOutgoingImpulsePacket(
      packet,
      enableE2ee: e2eeEnabled,
    );
    ImpulseSyncService.instance.publish(protected, channels: channels);
  }

  bool _allowPeerPacketRate(String senderPeerId, {bool isRtcSignal = false}) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final window = _peerPacketRateWindow.putIfAbsent(senderPeerId, () => []);
    window.removeWhere((t) => nowMs - t > 5000);
    // Для WebRTC ICE/SDP-пакетов разрешаем всплеск до 120 пакетов / 5 сек,
    // чтобы глобальные звонки через STUN/TURN не теряли ICE-кандидаты!
    final limit = isRtcSignal ? 120 : 35;
    if (window.length >= limit) {
      return false; // Rate-limit: защита клиента от флуд-атаки пакетами
    }
    window.add(nowMs);
    if (_peerPacketRateWindow.length > 200) {
      _peerPacketRateWindow.remove(_peerPacketRateWindow.keys.first);
    }
    return true;
  }

  void reconnectImpulse() {
    ImpulseSyncService.instance.reconnect();
  }

  String buildAppInviteLink() =>
      ImpulseSyncService.instance.buildAppInviteLink(myInviteCode, userName);

  List<String> _channelsForConversation(DirectConversation conv) {
    final out = <String>{
      if (conv.roomCode.isNotEmpty) conv.roomCode,
      if (conv.handle.isNotEmpty) conv.handle,
      if (conv.id.startsWith('peer_')) conv.id,
      myInviteCode,
    };
    return out.toList();
  }

  void _syncAllChannelSubscriptions() {
    final channels = <String>{
      'lobby',
      myInviteCode,
      userHandle,
      sessionPeerId,
    };
    for (final c in conversations) {
      if (c.isAiAssistant) continue;
      if (c.roomCode.isNotEmpty) channels.add(c.roomCode);
      if (c.handle.isNotEmpty) channels.add(c.handle);
      if (c.id.startsWith('peer_')) channels.add(c.id);
    }
    ImpulseSyncService.instance.subscribeChannels(channels);
  }

  void _onImpulseStatusChanged() {
    if (ImpulseSyncService.instance.status.isOnline) {
      _syncAllChannelSubscriptions();
      broadcastPresence();
      super.notifyListeners();
    }
  }

  void startImpulseSync() {
    if (_syncSub != null) return;
    ImpulseSyncService.instance.configure(
      mode: impulseServerMode,
      customServerUrl: customImpulseServerUrl,
    );
    ImpulseSyncService.instance.statusNotifier
        .addListener(_onImpulseStatusChanged);
    ImpulseSyncService.instance.start();
    _syncSub = ImpulseSyncService.instance.events.listen(_handleImpulsePacket);
    _syncAllChannelSubscriptions();

    // Если друг открыл нашу ссылку-приглашение (?invite=KIN-XXXX&name=...)
    final urlInvite = ImpulseSyncService.instance.getInitialInviteFromUrl();
    if (urlInvite != null &&
        urlInvite.toUpperCase() != myInviteCode.toUpperCase()) {
      final urlName = ImpulseSyncService.instance.getInitialInviteNameFromUrl();
      joinByInviteCode(
        urlInvite,
        customName: urlName,
        role: ContactRole.buddy,
      );
    }

    broadcastPresence();
  }

  void broadcastPresence({List<String>? extraChannels}) {
    // 1. В публичное лобби НЕ отправляем приватный инвайт-код myInviteCode (защита от перехвата комнат!)
    _publishSecureImpulse(
      {
        'type': 'presence',
        'senderPeerId': sessionPeerId,
        'name': userName,
        'handle': userHandle,
        'isCoach': isCoachMode,
        'streak': streak,
        'goal': userGoal,
      },
      channels: const ['lobby'],
    );

    // 2. В закрытые каналы приглашённых контактов передаём полный пакет синхронизации
    final privateTargets = <String>{
      myInviteCode,
      ...?extraChannels,
    }..remove('lobby');
    for (final c in conversations) {
      if (!c.isAiAssistant && c.roomCode.isNotEmpty) {
        privateTargets.add(c.roomCode);
      }
    }
    if (privateTargets.isNotEmpty) {
      _publishSecureImpulse(
        {
          'type': 'presence',
          'senderPeerId': sessionPeerId,
          'name': userName,
          'handle': userHandle,
          'roomCode': myInviteCode,
          'isCoach': isCoachMode,
          'streak': streak,
          'goal': userGoal,
        },
        channels: privateTargets.toList(),
      );
    }
  }

  DirectConversation? _findPeerConversation({
    String? peerId,
    String? roomCode,
    String? handle,
  }) {
    if (peerId != null && peerId.isNotEmpty) {
      final byId = getConversation(peerId);
      if (byId != null) return byId;
    }
    final rcUp = (roomCode ?? '').trim().toUpperCase();
    final hLow = (handle ?? '').trim().toLowerCase();
    for (final c in conversations) {
      if (c.isAiAssistant) continue;
      if (rcUp.isNotEmpty && c.roomCode.toUpperCase() == rcUp) return c;
      if (hLow.isNotEmpty && c.handle.toLowerCase() == hLow) return c;
    }
    return null;
  }

  void _handleImpulsePacket(Map<String, dynamic> rawPacket) {
    final rawSender = rawPacket['senderPeerId']?.toString() ?? '';
    if (rawSender.isEmpty || rawSender == sessionPeerId) return;
    final rawType = rawPacket['type']?.toString() ?? '';
    final isRtcSignal = rawPacket['_ephemeral'] == true ||
        rawType == 'rtc_ice' ||
        rawType == 'rtc_offer' ||
        rawType == 'rtc_answer' ||
        rawType == 'call_ring' ||
        rawType == 'call_accept';
    if (!_allowPeerPacketRate(rawSender, isRtcSignal: isRtcSignal)) return;

    final unpacked = KinetoSecurityService.instance.verifyAndUnpackImpulsePacket(
      rawPacket,
      candidateRoomSecrets: [
        myInviteCode,
        'KIN-LIVE',
        if (incomingCall != null && incomingCall!.roomCode.isNotEmpty)
          incomingCall!.roomCode,
        for (final c in conversations)
          if (!c.isAiAssistant && c.roomCode.isNotEmpty) c.roomCode,
      ],
    );
    if (unpacked == null) return;
    final packet = unpacked;
    final senderPeerId = packet['senderPeerId']?.toString() ?? '';
    if (senderPeerId.isEmpty || senderPeerId == sessionPeerId) return;

    final type = packet['type']?.toString() ?? '';

    if (type == 'peer_offline') {
      final existing = getConversation(senderPeerId);
      if (existing != null) {
        existing.isOnline = false;
        super.notifyListeners();
      }
      return;
    }

    if (type == 'presence' || type == 'presence_ack') {
      final peerName = packet['name']?.toString() ?? 'Атлет Kineto';
      final peerHandle = packet['handle']?.toString() ?? '@athlete';
      final peerRoom = packet['roomCode']?.toString() ?? 'KIN-LIVE';
      final peerIsCoach = packet['isCoach'] == true;
      final peerStreak = (packet['streak'] as num?)?.toInt() ?? 0;
      final peerGoal = packet['goal']?.toString() ?? 'Сила';

      final existing = _findPeerConversation(
        peerId: senderPeerId,
        roomCode: peerRoom,
        handle: peerHandle,
      );
      if (existing == null) {
        conversations.insert(
          0,
          DirectConversation(
            id: senderPeerId,
            name: peerName,
            handle: peerHandle,
            roomCode: peerRoom,
            avatarEmoji: peerIsCoach ? '🏆' : '⚡',
            accentColorValue: peerIsCoach ? 0xFFC8FF00 : 0xFF38BDF8,
            role: peerIsCoach ? ContactRole.coach : ContactRole.student,
            specialty: peerIsCoach
                ? 'Живой тренер в сети • $peerRoom'
                : 'Реальный атлет в сети • Цель: $peerGoal',
            city: 'В сети сейчас',
            isOnline: true,
            isVerified: peerIsCoach,
            isLivePeer: true,
            bio: 'Подключён в реальном времени через Импульс ($peerHandle).',
            studentStreak: peerStreak,
            studentGoal: peerGoal,
            messages: [
              ChatMessage(
                id: 'live_join_${DateTime.now().millisecondsSinceEpoch}',
                isMe: false,
                type: ChatMessageType.text,
                text: '⚡ $peerName ($peerHandle) сейчас в сети в Импульсе — можно общаться и созвониться!',
                timeLabel: nowTimeLabel(),
              ),
            ],
          ),
        );
        ImpulseSyncService.instance
            .subscribeChannels([peerRoom, peerHandle, senderPeerId]);
      } else {
        existing.isOnline = true;
        existing.isLivePeer = true;
      }

      if (type == 'presence') {
        final isPrivatePeer = peerRoom != 'KIN-LIVE' && peerRoom.isNotEmpty;
        _publishSecureImpulse(
          {
            'type': 'presence_ack',
            'senderPeerId': sessionPeerId,
            'name': userName,
            'handle': userHandle,
            if (isPrivatePeer) 'roomCode': myInviteCode,
            'isCoach': isCoachMode,
            'streak': streak,
            'goal': userGoal,
          },
          channels: [
            if (isPrivatePeer) peerRoom,
            peerHandle,
            senderPeerId,
          ],
        );
      }
      super.notifyListeners();
    } else if (type == 'message' || type == 'chat') {
      final targetId = packet['targetConversationId']?.toString() ?? '';
      final roomCode = packet['roomCode']?.toString() ?? '';
      final senderHandle = packet['senderHandle']?.toString() ?? '';
      final targetHandle = packet['targetHandle']?.toString() ?? '';

      final isAddressedToMe = targetId == sessionPeerId ||
          roomCode.toUpperCase() == myInviteCode.toUpperCase() ||
          targetHandle.toLowerCase() == userHandle.toLowerCase();

      DirectConversation? conv = _findPeerConversation(
        peerId: senderPeerId,
        roomCode: roomCode,
        handle: senderHandle,
      );

      if (conv == null && isAddressedToMe) {
        conv = addNewContact(
          name: packet['senderName']?.toString() ?? 'Пользователь',
          role: packet['senderIsCoach'] == true
              ? ContactRole.coach
              : ContactRole.student,
          specialty: 'Реальный участник Импульса',
          city: 'Онлайн',
          customId: senderPeerId,
          customHandle: senderHandle.isNotEmpty ? senderHandle : null,
          customRoomCode: roomCode.isNotEmpty ? roomCode : null,
          isLivePeer: true,
        );
      }
      if (conv != null && (packet['message'] is Map || packet['text'] is String)) {
        final rawMsg = packet['message'] is Map
            ? Map<String, dynamic>.from(packet['message'])
            : <String, dynamic>{
                'id': 'm_${DateTime.now().microsecondsSinceEpoch}',
                'type': 'text',
                'text': packet['text']?.toString() ?? '',
                'timeLabel': nowTimeLabel(),
              };
        rawMsg['isMe'] = false;
        final msg = ChatMessage.fromJson(rawMsg);
        if (!conv.messages.any((m) => m.id == msg.id)) {
          conv.messages.add(msg);
          conv.unreadCount += 1;
          conv.isOnline = true;
          conv.isLivePeer = true;
          conversations.remove(conv);
          conversations.insert(0, conv);
          SoundService.instance.playCountdownBeep();
          notifyListeners();
        }
      }
    } else if (type == 'coach_plan') {
      if (packet['plan'] is Map) {
        final plan =
            CoachTrainingPlan.fromJson(Map<String, dynamic>.from(packet['plan']));
        if (!coachPlans.any((p) => p.id == plan.id)) {
          coachPlans.insert(0, plan);
          SoundService.instance.playExerciseStart('Функционал');
          notifyListeners();
        }
      }
    } else if (type == 'call_ring') {
      final targetId = packet['targetPeerId']?.toString() ?? '';
      final roomCode = packet['roomCode']?.toString() ?? '';
      final targetHandle = packet['targetHandle']?.toString() ?? '';
      final callId = packet['callId']?.toString() ??
          'call_${DateTime.now().millisecondsSinceEpoch}';

      final isForMe = targetId == sessionPeerId ||
          roomCode.toUpperCase() == myInviteCode.toUpperCase() ||
          (targetHandle.isNotEmpty &&
              targetHandle.toLowerCase() == userHandle.toLowerCase()) ||
          conversations.any((c) =>
              !c.isAiAssistant &&
              (c.id == senderPeerId ||
                  c.roomCode.toUpperCase() == roomCode.toUpperCase()));
      if (isForMe) {
        // Не дублируем баннер для того же callId
        if (incomingCall?.callId != callId) {
          incomingCall = IncomingCallEvent(
            callId: callId,
            callerPeerId: senderPeerId,
            callerName: packet['callerName']?.toString() ?? 'Участник Импульса',
            callerHandle: packet['callerHandle']?.toString() ?? '@kineto',
            callerEmoji: packet['callerEmoji']?.toString() ?? '📞',
            roomCode: roomCode.isEmpty ? myInviteCode : roomCode,
            isVideo: packet['isVideo'] == true,
          );
          SoundService.instance.playExerciseStart('Функционал');
          super.notifyListeners();
        }
      }
    } else if (type == 'call_accept' ||
        type == 'call_decline' ||
        type == 'call_end' ||
        type == 'rtc_offer' ||
        type == 'rtc_answer' ||
        type == 'rtc_ice' ||
        type == 'call_timer_sync') {
      final callId = packet['callId']?.toString() ?? '';
      if ((type == 'call_end' || type == 'call_decline') &&
          incomingCall != null &&
          (callId.isEmpty || incomingCall!.callId == callId)) {
        incomingCall = null;
        super.notifyListeners();
      }
      _callSignalCtrl.add(packet);
    }
  }

  void sendLiveCallRing(
    DirectConversation conv, {
    required bool isVideo,
    required String callId,
  }) {
    _publishSecureImpulse(
      {
        'type': 'call_ring',
        'callId': callId,
        'senderPeerId': sessionPeerId,
        'targetPeerId': conv.id,
        'targetHandle': conv.handle,
        'roomCode': conv.roomCode,
        'callerName': userName,
        'callerHandle': userHandle,
        'callerEmoji': isCoachMode ? '🏆' : '⚡',
        'isVideo': isVideo,
      },
      channels: _channelsForConversation(conv),
    );
  }

  void sendCallSignal(
    DirectConversation conv, {
    required String type,
    required String callId,
    Map<String, dynamic>? extra,
  }) {
    _publishSecureImpulse(
      {
        'type': type,
        'callId': callId,
        'senderPeerId': sessionPeerId,
        'targetPeerId': conv.id,
        'targetHandle': conv.handle,
        'roomCode': conv.roomCode,
        'senderName': userName,
        ...?extra,
      },
      channels: _channelsForConversation(conv),
    );
  }

  void declineIncomingCall() {
    final call = incomingCall;
    if (call != null) {
      _publishSecureImpulse(
        {
          'type': 'call_decline',
          'callId': call.callId,
          'senderPeerId': sessionPeerId,
          'targetPeerId': call.callerPeerId,
          'targetHandle': call.callerHandle,
          'roomCode': call.roomCode,
        },
        channels: [call.roomCode, call.callerHandle, call.callerPeerId, myInviteCode],
      );
    }
    incomingCall = null;
    super.notifyListeners();
  }

  void dismissIncomingCall() {
    incomingCall = null;
    super.notifyListeners();
  }

  DirectConversation? getConversation(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  static String nowTimeLabel() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void markConversationRead(String conversationId) {
    final conv = getConversation(conversationId);
    if (conv != null && conv.unreadCount > 0) {
      conv.unreadCount = 0;
      notifyListeners();
    }
  }

  void sendDirectMessage(String conversationId, ChatMessage msg) {
    final conv = getConversation(conversationId);
    if (conv == null) return;
    conv.messages.add(msg);
    // Переносим активный диалог наверх списка (AI-помощника не смещаем выше живых)
    conversations.remove(conv);
    conversations.insert(0, conv);

    if (!conv.isAiAssistant) {
      _publishSecureImpulse(
        {
          'type': 'message',
          'senderPeerId': sessionPeerId,
          'senderName': userName,
          'senderHandle': userHandle,
          'senderIsCoach': isCoachMode,
          'targetConversationId': conv.id,
          'targetHandle': conv.handle,
          'roomCode': conv.roomCode,
          'message': msg.toJson(),
        },
        channels: _channelsForConversation(conv),
      );
    }
    notifyListeners();
  }

  void receiveDirectReply(String conversationId, ChatMessage msg,
      {bool markUnread = false}) {
    final conv = getConversation(conversationId);
    if (conv == null) return;
    conv.messages.add(msg);
    if (markUnread) conv.unreadCount += 1;
    notifyListeners();
  }

  DirectConversation joinByInviteCode(
    String codeOrHandle, {
    String? customName,
    ContactRole role = ContactRole.buddy,
  }) {
    final trimmed = codeOrHandle.trim();
    final upper = trimmed.toUpperCase();
    for (final c in conversations) {
      if (c.roomCode.toUpperCase() == upper ||
          c.handle.toLowerCase() == trimmed.toLowerCase()) {
        ImpulseSyncService.instance
            .subscribeChannels([c.roomCode, c.handle, c.id]);
        broadcastPresence(extraChannels: [c.roomCode, c.handle]);
        return c;
      }
    }
    final isHandle = trimmed.startsWith('@');
    final cleanCode = isHandle
        ? 'KIN-${trimmed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase().padRight(4, 'X').substring(0, 4)}'
        : (upper.startsWith('KIN-') ? upper : 'KIN-$upper');
    final displayName = (customName != null && customName.trim().isNotEmpty)
        ? customName.trim()
        : (isHandle ? trimmed.substring(1) : 'Участник $cleanCode');
    final conv = addNewContact(
      name: displayName,
      role: role,
      specialty: 'Комната $cleanCode • Реальный контакт',
      city: 'Импульс Сеть',
      customHandle: isHandle ? trimmed : '@${cleanCode.toLowerCase().replaceAll('-', '_')}',
      customRoomCode: cleanCode,
      isLivePeer: true,
    );
    ImpulseSyncService.instance.subscribeChannels([conv.roomCode, conv.handle]);
    broadcastPresence(extraChannels: [conv.roomCode, conv.handle]);
    return conv;
  }

  DirectConversation addNewContact({
    required String name,
    required ContactRole role,
    required String specialty,
    required String city,
    String? customId,
    String? customHandle,
    String? customRoomCode,
    bool isLivePeer = false,
  }) {
    final id = customId ?? 'contact_${DateTime.now().millisecondsSinceEpoch}';
    final cleanSlug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-zа-я0-9]'), '')
        .padRight(4, 'k');
    final handle = customHandle ?? '@${cleanSlug.substring(0, math.min(12, cleanSlug.length))}';
    final roomCode = customRoomCode ?? _generateInviteCode();
    final emoji = role == ContactRole.coach
        ? '🏆'
        : role == ContactRole.student
            ? '🔥'
            : '⚡';
    final colorVal = role == ContactRole.coach
        ? 0xFFC8FF00
        : role == ContactRole.student
            ? 0xFF38BDF8
            : 0xFFFF5E3A;
    final conv = DirectConversation(
      id: id,
      name: name.trim(),
      handle: handle,
      roomCode: roomCode,
      avatarEmoji: emoji,
      accentColorValue: colorVal,
      role: role,
      specialty: specialty.trim().isEmpty ? 'Функциональный тренинг' : specialty.trim(),
      city: city.trim().isEmpty ? 'Алматы' : city.trim(),
      isOnline: true,
      isVerified: role == ContactRole.coach,
      isLivePeer: isLivePeer,
      bio: role == ContactRole.coach
          ? 'Персональный тренер в Импульсе • Комната $roomCode'
          : 'Атлет в Импульсе • Комната $roomCode',
      studentStreak: 1,
      studentGoal: userGoal,
      messages: [
        ChatMessage(
          id: 'welcome_$id',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Контакт $name ($handle) добавлен в «Импульс»! Код комнаты: $roomCode — отправляй сообщения или запускай реальную видеокомнату 📹',
          timeLabel: nowTimeLabel(),
        ),
      ],
    );
    conversations.insert(0, conv);
    notifyListeners();
    return conv;
  }

  String shareWorkoutToCoach(WorkoutItem workout,
      {int? rpe, String? conversationId}) {
    final target = (conversationId != null
            ? getConversation(conversationId)
            : null) ??
        conversations.firstWhere(
          (c) => c.role == ContactRole.coach && !c.isAiAssistant,
          orElse: () => conversations.first,
        );
    final rpeLabel = switch (rpe) {
      1 => 'Ощущения: Легко 😌',
      2 => 'Ощущения: В самый раз 💪',
      3 => 'Ощущения: Тяжело 🔥',
      4 => 'Ощущения: На пределе 🥵',
      _ => 'Тренировка завершена! 💪',
    };
    sendDirectMessage(
      target.id,
      ChatMessage(
        id: 'sh_${DateTime.now().millisecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.workout,
        text: 'Выполнено! $rpeLabel • +${workout.xpReward} XP • Серия $streak дн.',
        workoutId: workout.id,
        workoutTitle: workout.title,
        workoutSport: workout.sport,
        workoutMinutes: workout.durationMin,
        timeLabel: nowTimeLabel(),
      ),
    );
    return target.name;
  }

  WorkoutItem buildWorkoutFromCoachPlanDay(
    CoachTrainingPlan plan,
    int dayIndex,
  ) {
    final day = plan.days[dayIndex.clamp(0, plan.days.length - 1)];
    final exs = day.exerciseIds
        .where(_exerciseByIdCache.containsKey)
        .map((id) => _exerciseByIdCache[id]!)
        .toList();
    final fallbackExs = exs.isNotEmpty
        ? exs
        : sampleWorkouts.first.exercises.take(5).toList();
    return WorkoutItem(
      id: 'cp_${plan.id}_d$dayIndex',
      title: '${day.dayLabel}: ${day.title}',
      sport: day.sport,
      slot: selectedSlot,
      level: userLevel,
      goal: plan.goal,
      equipment: trainingLocation,
      rounds: day.rounds,
      roundRestSec: day.roundRestSec,
      calories: fallbackExs.length * 48 * day.rounds ~/ 2,
      xpReward: fallbackExs.length * 18,
      icon: Icons.workspace_premium_rounded,
      exercises: fallbackExs,
    );
  }

  void assignCoachPlan(CoachTrainingPlan plan) {
    coachPlans.removeWhere((p) => p.id == plan.id);
    coachPlans.insert(0, plan);

    final firstWorkout = plan.days.isNotEmpty
        ? buildWorkoutFromCoachPlanDay(plan, 0)
        : recommendedWorkout;
    // Сохраняем первый день в customWorkouts чтобы кнопка «Начать» из чата работала мгновенно
    customWorkouts.removeWhere((w) => w.id == firstWorkout.id);
    customWorkouts.insert(0, firstWorkout);

    // Отправляем индивидуальный план в чат ученика в «Импульсе»
    final daysSummary = plan.days
        .asMap()
        .entries
        .map((e) => '${e.key + 1}. ${e.value.dayLabel} — ${e.value.title} (${e.value.exerciseIds.length} упр.)')
        .join('\n');
    sendDirectMessage(
      plan.studentId,
      ChatMessage(
        id: 'planmsg_${DateTime.now().millisecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.workout,
        text:
            '📋 Назначил индивидуальный план «${plan.title}» (${plan.days.length} дн.):\n$daysSummary${plan.notes.isNotEmpty ? '\n💬 Заметка: ${plan.notes}' : ''}',
        workoutId: firstWorkout.id,
        workoutTitle: '${plan.title} (${plan.days.first.dayLabel})',
        workoutSport: plan.days.first.sport,
        workoutMinutes: firstWorkout.durationMin,
        timeLabel: nowTimeLabel(),
      ),
    );

    final studentConv = getConversation(plan.studentId);
    _publishSecureImpulse(
      {
        'type': 'coach_plan',
        'senderPeerId': sessionPeerId,
        if (studentConv != null) 'roomCode': studentConv.roomCode,
        if (studentConv != null) 'targetHandle': studentConv.handle,
        'plan': plan.toJson(),
      },
      channels: studentConv != null
          ? _channelsForConversation(studentConv)
          : const ['lobby'],
    );
    notifyListeners();
  }

  void deleteCoachPlan(String planId) {
    coachPlans.removeWhere((p) => p.id == planId);
    notifyListeners();
  }

  String shareProgressToCoach({String? conversationId}) {
    final target = (conversationId != null
            ? getConversation(conversationId)
            : null) ??
        conversations.firstWhere(
          (c) => c.role == ContactRole.coach && !c.isAiAssistant,
          orElse: () => conversations.first,
        );
    final topPr = personalRecords.entries.isNotEmpty
        ? '${personalRecords.entries.first.key}: ${personalRecords.entries.first.value.toStringAsFixed(1)} кг'
        : '—';
    sendDirectMessage(
      target.id,
      ChatMessage(
        id: 'pr_${DateTime.now().millisecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.text,
        text:
            '📊 Мой отчёт прогресса Kineto:\n• Вес: ${currentWeightKg.toStringAsFixed(1)} кг (цель ${targetWeightKg.toStringAsFixed(1)} кг)\n• Серия: $streak дн. (рекорд $bestStreak) • $xp XP\n• Тренировок всего: $workoutsCompletedTotal\n• Рекорд PR: $topPr',
        timeLabel: nowTimeLabel(),
      ),
    );
    return target.name;
  }
}

