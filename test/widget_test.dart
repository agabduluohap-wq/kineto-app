import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kineto/main.dart';
import 'package:kineto/models/exercise_3d_choreography.dart';
import 'package:kineto/models/exercise_guide.dart';
import 'package:kineto/models/workout_models.dart';
import 'package:kineto/services/billing_service.dart';
import 'package:kineto/services/impulse_network_types.dart';
import 'package:kineto/services/mqtt_codec.dart';

void main() {
  testWidgets('Kineto app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(KinetoApp(state: AppState()));
    expect(find.byType(KinetoApp), findsOneWidget);
  });

  test('All 98 3D choreographies (incl. stretching, yoga & partner scenes) evaluate cleanly', () {
    for (final m in Motion3DType.values) {
      for (final t in [0.0, 0.25, 0.5, 0.75, 0.99]) {
        final scene = Exercise3DChoreography.evaluateScene(m, t);
        final sk = scene.athlete;
        expect(sk.head.y.isFinite, isTrue, reason: 'Failed for $m at $t');
        expect(sk.pelvis.y.isFinite, isTrue, reason: 'Failed for $m at $t');
        expect(sk.lWrist.z.isFinite, isTrue, reason: 'Failed for $m at $t');
        expect(sk.rAnkle.y.isFinite, isTrue, reason: 'Failed for $m at $t');
        if (scene.partner != null) {
          expect(scene.partner!.head.y.isFinite, isTrue);
          expect(scene.partner!.lAnkle.y.isFinite, isTrue);
        }
      }
    }
  });

  test('Boxing stance maps accurately to boxingStance & no bogus stretch GIF', () {
    final stance = fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.contains('Боевая стойка'))
        .exercise;
    final choreo = Exercise3DChoreography.resolve(stance, 'Бокс');
    final guide = ExerciseGuide.forExercise(stance, sport: 'Бокс');

    expect(choreo.motion, Motion3DType.boxingStance);
    expect(choreo.prop, Prop3D.boxingGloves);
    expect(choreo.arena, Arena3D.combatRing);
    expect(guide.verifiedGifAsset, 'assets/exercises/box_stance_footwork.webp');
    expect(guide.startPosition.toLowerCase(), contains('боевую стойку'));
  });

  test('Wrestling ankle pick, single & double leg include 3D sparring partner', () {
    final anklePick = fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.contains('Проход в пятку'))
        .exercise;
    final doubleLeg = fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.contains('Проход в две ноги'))
        .exercise;
    final singleLeg = fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.contains('Проход в одну ногу'))
        .exercise;

    final cAnkle = Exercise3DChoreography.resolve(anklePick, 'Борьба');
    final cDouble = Exercise3DChoreography.resolve(doubleLeg, 'Борьба');
    final cSingle = Exercise3DChoreography.resolve(singleLeg, 'Борьба');

    expect(cAnkle.motion, Motion3DType.wrestlingAnklePick);
    expect(cAnkle.hasPartner, isTrue);
    final sAnkle = Exercise3DChoreography.evaluateScene(cAnkle.motion, 0.50);
    expect(sAnkle.partner, isNotNull);
    expect(sAnkle.gripPoint, isNotNull);

    expect(cDouble.motion, Motion3DType.wrestlingDoubleLeg);
    expect(cDouble.hasPartner, isTrue);
    expect(
      Exercise3DChoreography.evaluateScene(cDouble.motion, 0.50).partner,
      isNotNull,
    );

    expect(cSingle.motion, Motion3DType.wrestlingSingleLeg);
    expect(cSingle.hasPartner, isTrue);
    expect(
      Exercise3DChoreography.evaluateScene(cSingle.motion, 0.50).partner,
      isNotNull,
    );
  });

  test('Yoga Warrior I/II/III, Tree, Triangle, Pigeon resolve to exact 3D poses', () {
    ExerciseItem findEx(String sub) =>
        fullExerciseLibrary.firstWhere((e) => e.exercise.name.contains(sub)).exercise;

    expect(
      Exercise3DChoreography.resolve(findEx('Поза Воина I '), 'Йога').motion,
      Motion3DType.yogaWarrior1,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Воина II '), 'Йога').motion,
      Motion3DType.yogaWarrior2,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Воина III'), 'Йога').motion,
      Motion3DType.yogaWarrior3,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Дерева'), 'Йога').motion,
      Motion3DType.yogaTree,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Треугольника'), 'Йога').motion,
      Motion3DType.yogaTriangle,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза голубя'), 'Растяжка').motion,
      Motion3DType.yogaPigeon,
    );
  });

  test('MqttCodec handles multi-KB WebRTC SDP payloads across fragmented chunks', () {
    final hugeSdp = '{"type":"rtc_offer","sdp":"${'v=0\\r\\na=candidate:1234567890\\r\\n' * 160}"}';
    final pkt1 = MqttCodec.buildPublish('kineto/v2/ch/kin-9xlb', hugeSdp);
    final pkt2 = MqttCodec.buildPublish('kineto/v2/ch/kin-9xlb', '{"type":"call_accept"}');
    final combined = [...pkt1, ...pkt2];

    final parser = MqttStreamParser();
    final out = <MqttIncomingMessage>[];
    // Передаём рваными кусками по 113 байт — имитация фрагментации сети
    for (int i = 0; i < combined.length; i += 113) {
      final end = (i + 113 > combined.length) ? combined.length : i + 113;
      out.addAll(parser.feed(combined.sublist(i, end)));
    }

    expect(out.length, 2);
    expect(out[0].topic, 'kineto/v2/ch/kin-9xlb');
    expect(out[0].payload, hugeSdp);
    expect(out[1].payload, '{"type":"call_accept"}');
  });

  test('Free vs Kineto PRO rules match specification (2x XP, +2 energy, skins, gates)', () {
    final s = AppState();
    // Free по умолчанию
    expect(s.isPro, isFalse);
    expect(s.xpMultiplier, 1);
    expect(s.isChallengeDayProLocked(1), isFalse);
    expect(s.isChallengeDayProLocked(3), isFalse);
    expect(s.isChallengeDayProLocked(4), isTrue);
    expect(s.canSaveMoreCustomWorkouts, isTrue);
    expect(s.setHeroSkin('altyn_adam'), isFalse);

    // Базовые Новичок/Средний — всегда бесплатно, LFK / Сборы — в PRO
    final basic = sampleWorkouts.firstWhere((w) => w.level == 'Новичок');
    expect(s.isWorkoutProLocked(basic), isFalse);
    expect(s.isWorkoutProLocked(ProCatalogExtras.lfkRecoveryProtocols.first), isTrue);
    expect(s.isWorkoutProLocked(ProCatalogExtras.proCombatCamps.first), isTrue);

    // Активация Kineto PRO
    final energyBefore = s.heroEnergy;
    s.activatePro(plan: 'yearly');
    expect(s.isPro, isTrue);
    expect(s.xpMultiplier, 2);
    expect(s.heroEnergy, (energyBefore + 2).clamp(0, 10));
    expect(s.isChallengeDayProLocked(30), isFalse);
    expect(s.isWorkoutProLocked(ProCatalogExtras.lfkRecoveryProtocols.first), isFalse);
    expect(s.setHeroSkin('altyn_adam'), isTrue);
    expect(s.selectedHeroSkin, 'altyn_adam');
  });

  test('Hevy gym logger saves previous working weights, tonnage & detects PR', () {
    final s = AppState();
    final sets1 = [
      const GymSetLog(setNumber: 1, weightKg: 60, reps: 10, completed: true),
      const GymSetLog(setNumber: 2, weightKg: 65, reps: 8, completed: true),
    ];
    s.saveGymExerciseSets('Жим штанги лёжа (PRO)', sets1);
    final rec = s.getGymRecord('Жим штанги лёжа');
    expect(rec, isNotNull);
    expect(rec!.lastSets.length, 2);
    expect(rec.lastSets.first.weightKg, 60);
    expect(rec.lastTotalVolume, 60 * 10 + 65 * 8);

    // Повышаем рабочий вес — ловим новый PR!
    final sets2 = [
      const GymSetLog(setNumber: 1, weightKg: 80, reps: 6, completed: true),
    ];
    final isPr = s.saveGymExerciseSets('Жим штанги лёжа', sets2);
    expect(isPr, isTrue);
    expect(s.getGymRecord('Жим штанги лёжа')!.bestWeightKg, 80);
  });

  test('Smart Replace Exercise respects injuries and returns safe alternatives', () {
    final s = AppState();
    s.toggleInjury('knees');
    final bench = fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.contains('Приседания'))
        .exercise;
    final alts = s.getSwapAlternatives(bench, sport: 'Силовые');
    expect(alts, isNotEmpty);
    for (final a in alts) {
      expect(a.contraindications.contains('knees'), isFalse);
    }
  });

  test('All stretching animations, missing yoga poses & fixed routing bugs resolve accurately', () {
    ExerciseItem findEx(String sub, {String? sport}) => fullExerciseLibrary
        .firstWhere((e) =>
            e.exercise.name.contains(sub) && (sport == null || e.sport == sport))
        .exercise;

    // Растяжка — все новые точные позы
    expect(
      Exercise3DChoreography.resolve(findEx('вытяжение шеи', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchNeckTilt,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('вращения плеч', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchShoulderCircles,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('грудных мышц', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchChestDoorway,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('трицепса за головой', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchTricepOverhead,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Книжка» лёжа', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchSideBookOpen,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза щенка', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchPuppyPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Колени к груди', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchKneesToChest,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Четвёрка', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchSupineFigureFour,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Лягушки', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchFrogPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Растяжка икр', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchCalfWall,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Маласана', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchMalasana,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('90/90', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretch9090Hips,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Скорпиона', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchScorpionProne,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('ролле', sport: 'Растяжка'), 'Растяжка').motion,
      Motion3DType.stretchFoamRoller,
    );

    // Новые асаны йоги и исправленные подстроковые коллизии
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Горы', sport: 'Йога'), 'Йога').motion,
      Motion3DType.yogaMountainPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Вороны', sport: 'Йога'), 'Йога').motion,
      Motion3DType.yogaCrowPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Верблюда', sport: 'Йога'), 'Йога').motion,
      Motion3DType.yogaCamelPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Лука', sport: 'Йога'), 'Йога').motion,
      Motion3DType.yogaBowPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Поза Танцора', sport: 'Йога'), 'Йога').motion,
      Motion3DType.yogaDancerPose,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Счастливого ребёнка', sport: 'Йога'), 'Йога').motion,
      Motion3DType.stretchHappyBaby,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Йога с блоками', sport: 'Йога'), 'Йога').motion,
      Motion3DType.seatedStretchSplit,
    );

    // Исправленные баги кардио, силовых, кроссфита, борьбы и MMA
    expect(
      Exercise3DChoreography.resolve(findEx('Заминка Кроссфит', sport: 'Кроссфит'), 'Кроссфит').motion,
      Motion3DType.standingStretch,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Бёрпи без отжимания', sport: 'Кроссфит'), 'Кроссфит').motion,
      Motion3DType.burpeeFull,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Кросс-скалолаз', sport: 'Кардио и HIIT'), 'Кардио и HIIT').motion,
      Motion3DType.mountainClimbers,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Concept2', sport: 'Кардио и HIIT'), 'Кардио и HIIT').motion,
      Motion3DType.cardioRowingMachine,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Assault AirBike', sport: 'Кардио и HIIT'), 'Кардио и HIIT').motion,
      Motion3DType.cardioAirBike,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Тяга верхнего блока', sport: 'Силовые'), 'Силовые').motion,
      Motion3DType.strengthLatPulldown,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Ягодичный мостик на одной ноге', sport: 'Функционал'), 'Функционал').motion,
      Motion3DType.gluteBridge,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Забегания на борцовском мосту', sport: 'Борьба'), 'Борьба').motion,
      Motion3DType.wrestlingBridge,
    );
    expect(
      Exercise3DChoreography.resolve(findEx('Джеб + Проход в две ноги', sport: 'MMA'), 'MMA').motion,
      Motion3DType.wrestlingDoubleLeg,
    );
    final gnp = Exercise3DChoreography.resolve(findEx('Граунд-энд-паунд: удары из маунта', sport: 'MMA'), 'MMA');
    expect(gnp.motion, Motion3DType.mmaGroundAndPound);
    expect(gnp.hasPartner, isTrue);
    expect(Exercise3DChoreography.evaluateScene(gnp.motion, 0.5).partner, isNotNull);
  });

  test('FoodDatabase contains 220+ real foods & accurate KZ/CIS/Sport search', () {
    expect(FoodDatabase.items.length, greaterThanOrEqualTo(220));
    final besh = FoodDatabase.search(query: 'бешбармак');
    expect(besh.length, greaterThanOrEqualTo(2));
    final chicken = FoodDatabase.search(query: 'куриная грудка');
    expect(chicken, isNotEmpty);
    final protein = FoodDatabase.search(query: 'протеин', category: FoodDatabase.catSports);
    expect(protein.length, greaterThanOrEqualTo(3));
  });

  test('KBJU & Eat/Burn energy balance links eaten food with Kineto workouts + extra burns', () {
    final s = AppState();
    final baseNorm = s.dailyCaloriesNorm;
    expect(s.eatenKcalToday, 0);
    expect(s.burnedKcalToday, 0);
    expect(s.effectiveCalorieBudget, baseNorm);

    // 1. Съедаем 200 г куриной грудки (138 ккал/100г → 276 ккал, 54.4 г белка)
    final chicken = FoodDatabase.items.firstWhere((f) => f.id == 'meat_chicken_breast');
    s.addFoodLog(chicken, 200, MealType.lunch);
    expect(s.eatenKcalToday, 276);
    expect(s.eatenProteinToday, closeTo(54.4, 0.2));
    expect(s.mealKcal(MealType.lunch), 276);

    // 2. Завершаем тренировку Kineto → сожжённые калории автоматически увеличивают бюджет!
    final wk = sampleWorkouts.first;
    s.completeWorkout(wk);
    expect(s.dailyWorkoutCaloriesBurned, wk.calories);

    // 3. Добавляем вечернюю ходьбу (-180 ккал)
    s.addExtraBurn(title: 'Вечерняя ходьба', kcal: 180, minutes: 35);
    expect(s.burnedKcalToday, wk.calories + 180);
    expect(s.effectiveCalorieBudget, baseNorm + wk.calories + 180);
    expect(s.netCaloriesToday, 276 - (wk.calories + 180));
    expect(s.remainingCaloriesToday, (baseNorm + wk.calories + 180) - 276);
  });

  test('Coach Feed (Instagram Explore + Reels) supports 18+ reels, likes, saves, comments, publishing & booking', () {
    final s = AppState();
    expect(CoachFeedCatalog.coaches.length, greaterThanOrEqualTo(10));
    expect(s.allCoachReels.length, greaterThanOrEqualTo(18));

    // Форматирование просмотров как в Instagram
    expect(CoachReelPost.formatCount(414000), '414 тыс.');
    expect(CoachReelPost.formatCount(1200000), '1,2 млн');
    expect(CoachReelPost.formatCount(26500), '26,5 тыс.');

    final firstReel = s.allCoachReels.first;
    final likesBefore = s.likesForReel(firstReel);
    s.toggleLikeReel(firstReel.id);
    expect(s.isReelLiked(firstReel.id), isTrue);
    expect(s.likesForReel(firstReel), likesBefore + 1);

    s.toggleSaveReel(firstReel.id);
    expect(s.isReelSaved(firstReel.id), isTrue);

    s.addReelComment(firstReel.id, 'Огонь техника, хочу на тренировку!');
    expect(s.commentsForReel(firstReel.id).first.text, contains('Огонь'));

    // Каждый ролик резолвится к реальному упражнению для 3D-разбора
    for (final reel in s.allCoachReels) {
      final ex = s.resolveReelDemoExercise(reel);
      expect(ex.name, isNotEmpty);
    }

    // Публикация собственного ролика тренера
    final published = s.publishCoachReel(
      title: 'Мой фирменный апперкот',
      description: 'Учу бить быстро и точно',
      sport: 'Бокс',
      city: 'Алматы',
      demoExerciseQuery: 'Апперкот',
    );
    expect(s.allCoachReels.first.id, published.id);

    // Запись к тренеру из ленты → авто-чат в «Импульсе» с заявкой
    final bekzat = CoachFeedCatalog.coachById('coach_bekzat')!;
    final conv = s.bookTrainingWithCoach(
      bekzat,
      format: 'Ковёр / Зал',
      goalNote: 'Поставить проход в пятку',
    );
    expect(s.isCoachBooked(bekzat.id), isTrue);
    expect(s.isFollowingCoach(bekzat.id), isTrue);
    expect(conv.messages.last.text, contains('Заявка на тренировку'));
    expect(s.conversations.any((c) => c.id == bekzat.id), isTrue);
  });

  test('Kazakhstan Gyms & Sessions covers ALL 20 cities with gyms, sessions, favorites & booking', () {
    final s = AppState();
    expect(KzGymsDatabase.cities.length, 20);
    expect(s.allKzGyms.length, greaterThanOrEqualTo(75));
    expect(s.allKzSessions.length, greaterThanOrEqualTo(48));

    // В КАЖДОМ из 20 городов Казахстана есть минимум 2 зала и минимум 2 тренировочные сессии!
    for (final city in KzGymsDatabase.cities) {
      final cityGyms = s.allKzGyms.where((g) => g.city == city).toList();
      final citySessions = s.allKzSessions.where((ss) => ss.city == city).toList();
      expect(cityGyms.length, greaterThanOrEqualTo(2), reason: 'Too few gyms in $city');
      expect(citySessions.length, greaterThanOrEqualTo(2), reason: 'Too few sessions in $city');
    }

    // Избранное и запись на тренировочную сессию (+10 XP)
    final gym = s.allKzGyms.first;
    s.toggleFavoriteGym(gym.id);
    expect(s.isGymFavorite(gym.id), isTrue);

    final xpBefore = s.xp;
    final sess = s.allKzSessions.first;
    final booked = s.toggleBookKzSession(sess);
    expect(booked, isTrue);
    expect(s.isSessionBooked(sess.id), isTrue);
    expect(s.xp, greaterThan(xpBefore));
  });

  test('YAZIO Nutrition Hub: Recipes, Kcal buckets, Barcode, Steps, Water-from-food, Weight & Fasting', () {
    final s = AppState();
    // Рецепты, избранное, список покупок и фильтры по калорийности
    expect(RecipesDatabase.recipes.length, greaterThanOrEqualTo(18));
    expect(RecipesDatabase.kcalBuckets.length, 6);
    for (final bucket in RecipesDatabase.kcalBuckets) {
      final matches = RecipesDatabase.filter(kcalBucket: bucket);
      expect(matches, isNotEmpty, reason: 'Empty kcal bucket ${bucket.label}');
    }
    final goulash = RecipesDatabase.recipes.firstWhere((r) => r.id == 'rec_goulash');
    s.addRecipeIngredientsToShoppingList(goulash);
    expect(s.shoppingListItems.length, greaterThanOrEqualTo(4));

    // Штрих-код Казахстана (487...)
    final bc = KzBarcodeDatabase.findByCode('4870002510124');
    expect(bc, isNotNull);
    expect(bc!.brand, contains('FoodMaster'));

    // Вода стаканами + вода из съеденной пищи
    s.setWaterGlasses(4);
    expect(s.waterDrunkMl, 1000);
    s.addFoodLog(
      RecipesDatabase.recipes.firstWhere((r) => r.id == 'rec_watermelon_mint').toFoodItem(),
      250,
      MealType.snack,
    );
    expect(s.waterFromFoodMl, greaterThan(150));

    // Шаги автоматически увеличивают сожжённые калории и дневной бюджет
    final burnedBefore = s.burnedKcalToday;
    s.setTodaySteps(8000);
    expect(s.stepsBurnKcalToday, greaterThan(200));
    expect(s.burnedKcalToday, greaterThan(burnedBefore));

    // Быстрая корректировка веса ±0.1 кг
    final wBefore = s.currentWeightKg;
    s.adjustWeightBy(-0.1);
    expect(s.currentWeightKg, closeTo(wBefore - 0.1, 0.01));

    // Заметки самочувствия
    s.addDailyMoodNote(moodEmoji: '☀️', moodLabel: 'Отлично', text: 'Бодрый день');
    expect(s.todayMoodNotes, isNotEmpty);

    // Интервальное голодание 16:8
    s.setFastingPlan('16_8');
    s.startFasting(startedHoursAgo: 13);
    expect(s.isFastingActive, isTrue);
    expect(s.currentFastingStage.title, contains('жиросжигание'));
    s.stopFasting();
    expect(s.isFastingActive, isFalse);
    expect(s.completedFastsCount, 1);
  });

  test('AI Barbell VBT Kinematics Engine (Push Press, Squat, Deadlift) & Gym Journal link', () {
    final s = AppState();
    for (final ex in VbtExerciseType.values) {
      final frame = VbtKinematicsEngine.evaluate(
        exercise: ex,
        repIndex: 1,
        t: 0.48,
        weightKg: ex.defaultWeightKg,
      );
      expect(frame.score, inInclusiveRange(70, 100));
      expect(frame.liveMetrics, isNotEmpty);
      expect(frame.repChecks, isNotEmpty);
      final curve = VbtKinematicsEngine.buildCurveSamples(ex, 1, 1.0);
      expect(curve.length, 40);
    }

    // Присед в нижней точке выдаёт вердикт параллели
    final squatBottom = VbtKinematicsEngine.evaluate(
      exercise: VbtExerciseType.backSquat,
      repIndex: 1,
      t: 0.50,
      weightKg: 100,
    );
    expect(squatBottom.isAtBottomVerdict, isTrue);
    expect(squatBottom.parallelMet, isTrue);

    // Авто-определение режима камеры по упражнению в плеере
    expect(VbtExerciseType.inferFromExercise('Приседания со штангой', 'Силовые'), VbtExerciseType.backSquat);
    expect(VbtExerciseType.inferFromExercise('Становая тяга', 'Силовые'), VbtExerciseType.deadlift);
    expect(VbtExerciseType.inferFromExercise('Отжимания классические', 'Функционал'), VbtExerciseType.pushUps);
    expect(VbtExerciseType.inferFromExercise('Джеб + кросс', 'Бокс'), VbtExerciseType.boxing);

    // Парсинг живой телеметрии от MediaPipe JS-движка
    final initSnap = LiveCameraPoseSnapshot.initial(VbtExerciseType.backSquat);
    final parsed = LiveCameraPoseSnapshot.tryParseJson(
      '{"status":"tracking","personDetected":true,"reps":4,"repScores":[94,92,90],"score":93,"phaseIndex":1,"phaseBadge":"LIVE · НИЖНЯЯ ТОЧКА","velocityMs":0.42,"direction":1,"barDepthCm":54,"degreesToParallel":3,"parallelMet":true,"isAtBottomVerdict":true,"verdictCues":["параллель пройдена!"],"liveMetrics":[{"pin":1,"label":"Глубина","value":"54 см","warn":false}],"repChecks":[{"label":"Глубина","status":"ok","detail":"3°"}],"curveSamples":[0.1,0.5,0.9,0.4]}',
      VbtExerciseType.backSquat,
      initSnap,
    );
    expect(parsed, isNotNull);
    expect(parsed!.personDetected, isTrue);
    expect(parsed.repsCount, 4);
    expect(parsed.telemetry.parallelMet, isTrue);
    expect(parsed.telemetry.velocityMs, closeTo(0.42, 0.001));

    // Сохранение VBT-сета записывает в историю и в Дневник зала (Hevy)
    final xpBefore = s.xp;
    s.recordVbtSession(
      exercise: VbtExerciseType.pushPress,
      weightKg: 65,
      reps: 3,
      avgScore: 94,
      peakVelocityMs: 1.05,
      velocityLossPct: -11,
    );
    expect(s.vbtHistory.length, 1);
    expect(s.gymJournal.containsKey(VbtExerciseType.pushPress.gymJournalKey), isTrue);
    expect(s.xp, greaterThan(xpBefore));
  });

  test('Abs, Fat Burn, Glutes & Posture categories have curated programs, 30-day challenges & exact 3D poses', () {
    final s = AppState();
    const newSports = [
      'Пресс и Кор',
      'Жиросжигание',
      'Ягодицы и Ноги',
      'Рельеф и Осанка',
    ];
    for (final sp in newSports) {
      expect(allSportsList.contains(sp), isTrue, reason: 'Missing $sp in allSportsList');
      expect(SportMedia.bySport.containsKey(sp), isTrue, reason: 'Missing $sp in SportMedia');
      final exList = fullExerciseLibrary.where((e) => e.sport == sp).toList();
      expect(exList.length, greaterThanOrEqualTo(36), reason: 'Too few exercises for $sp');
      final wkList = sampleWorkouts.where((w) => w.sport == sp).toList();
      expect(wkList.length, greaterThanOrEqualTo(9), reason: 'Too few workouts for $sp');
      // Все новые упражнения корректно резолвятся в 3D-позу без падений
      for (final item in exList) {
        final spec = Exercise3DChoreography.resolve(item.exercise, sp);
        final scene = Exercise3DChoreography.evaluateScene(spec.motion, 0.5);
        expect(scene.athlete.head.y.isFinite, isTrue);
      }
    }

    // Фирменные программы и 30-дневные челленджи присутствуют
    expect(sampleWorkouts.any((w) => w.id == 'wk_curated_abs_7min'), isTrue);
    expect(sampleWorkouts.any((w) => w.id == 'wk_curated_fat_tabata12'), isTrue);
    expect(sampleWorkouts.any((w) => w.id == 'wk_curated_fat_nojump'), isTrue);
    expect(sampleWorkouts.any((w) => w.id == 'wk_curated_glutes_15'), isTrue);
    expect(sampleWorkouts.any((w) => w.id == 'wk_curated_posture_arms'), isTrue);
    expect(s.challenges.any((c) => c.id == 'ch_abs'), isTrue);
    expect(s.challenges.any((c) => c.id == 'ch_fatburn'), isTrue);
    expect(s.challenges.any((c) => c.id == 'ch_glutes'), isTrue);

    // Проверка точного 1-к-1 маппинга новых анатомических GIF (и что на боксе/борьбе нет фейковых GIF!)
    ExerciseItem byName(String q) => fullExerciseLibrary
        .firstWhere((e) => e.exercise.name.toLowerCase().contains(q.toLowerCase()))
        .exercise;
    expect(ExerciseGuide.verifiedGifFor(byName('Бёрпи жиросжигающие')), 'assets/exercises/fat_burpee.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Планка на предплечьях')), 'assets/exercises/abs_plank.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Велосипед на пресс')), 'assets/exercises/abs_bicycle.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Ягодичный мостик с паузой')), 'assets/exercises/glute_bridge.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Классические отжимания от пола')), 'assets/exercises/str_pushup.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Жим штанги лёжа')), 'assets/exercises/str_barbell_bench.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Нырки-отжимания')), 'assets/exercises/str_pushup_hindu.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Подъём корпуса на пресс')), 'assets/exercises/abs_situp.webp');
    // Точный 1-к-1 маппинг GIF для ВСЕХ видов спорта (Дзюдо, Борьба, Бокс, MMA, Йога, Растяжка, Фитнес)!
    expect(ExerciseGuide.verifiedGifFor(byName('Продольный шпагат')), 'assets/exercises/yoga_splits.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Проход в пятку')), 'assets/exercises/wrest_ankle_pick.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Проход в две ноги')), 'assets/exercises/wrest_double_leg.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Проход в одну ногу')), 'assets/exercises/wrest_single_leg.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('О-госи')), 'assets/exercises/judo_ogoshi.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Иппон Сэой-нагэ')), 'assets/exercises/judo_seoi_nage.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('О-сото-гари')), 'assets/exercises/judo_osoto_gari.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Учи-мата')), 'assets/exercises/judo_uchi_mata.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Граунд-энд-паунд: удары из маунта')), 'assets/exercises/mma_ground_pound.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Мидл-кик')), 'assets/exercises/mma_round_kick.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Поза Воина I')), 'assets/exercises/yoga_warrior1.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Прыжки с подтягиванием коленей')), 'assets/exercises/fat_tuck_jump.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Приставные шаги с хлопком')), 'assets/exercises/fat_jumping_jacks.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Супермен-панч')), 'assets/exercises/mma_clinch_knee_elbow.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Лодочка на спине')), 'assets/exercises/yoga_boat_hollow.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Чатуранга Дандасана')), 'assets/exercises/str_pushup.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Обратная планка')), 'assets/exercises/func_reverse_plank.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Поза Голубя — глубокая растяжка ягодиц')), 'assets/exercises/yoga_pigeon.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Глубокий присед «Маласана»')), 'assets/exercises/strch_malasana.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Австралийские подтягивания')), 'assets/exercises/str_inverted_row.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Канаты (Battle Ropes)')), 'assets/exercises/mma_battle_ropes.webp');
    expect(ExerciseGuide.verifiedGifFor(byName('Удары кувалдой по покрышке')), 'assets/exercises/mma_sledgehammer.webp');

    // Проверяем, что 100% упражнений во всей библиотеке Kineto теперь имеют свой проверенный GIF!
    final unmapped = fullExerciseLibrary
        .where((e) => ExerciseGuide.verifiedGifFor(e.exercise) == null)
        .map((e) => '${e.sport}: ${e.exercise.name}')
        .toSet()
        .toList();
    expect(unmapped, isEmpty, reason: 'Unmapped exercises: ${unmapped.take(10).join(", ")}');

    // Защита 3D-хореографии и текстовых инструкций от ложных перехватов подстрок
    final forearmPlank = byName('Планка на предплечьях');
    expect(Exercise3DChoreography.resolve(forearmPlank, 'Пресс и Кор').motion, Motion3DType.plankHold);
    expect(ExerciseGuide.forExercise(forearmPlank, sport: 'Пресс и Кор').startPosition, contains('предплечья'));
    expect(Exercise3DChoreography.resolve(byName('Растяжка предплечий и кистей'), 'Растяжка').motion, Motion3DType.stretchWristsForearms);
    expect(Exercise3DChoreography.resolve(byName('Поза Ребёнка — расслабление'), 'Рельеф и Осанка').motion, Motion3DType.yogaChildPose);
    expect(Exercise3DChoreography.resolve(byName('энергичные шаги с высоким коленом'), 'Жиросжигание').motion, Motion3DType.cardioJacksRun);
    expect(Exercise3DChoreography.resolve(byName('Зашагивания на тумбу'), 'Ягодицы и Ноги').motion, Motion3DType.lungeStandard);
    expect(Exercise3DChoreography.resolve(byName('Лодочка на спине'), 'Кроссфит').motion, Motion3DType.yogaBoat);
    expect(Exercise3DChoreography.resolve(byName('Поза Полумоста'), 'Йога').motion, Motion3DType.gluteBridge);
    expect(Exercise3DChoreography.resolve(byName('Челнок-спринт на месте'), 'Кроссфит').motion, Motion3DType.cardioJacksRun);

    // Проверка новых выделенных 3D-поз и точных инструкций пресса / ягодиц (Dead Bug, Вис, Подъём ног, Русские скручивания, Гидрант)
    final deadBug = byName('Мёртвый жук');
    expect(Exercise3DChoreography.resolve(deadBug, 'Пресс и Кор').motion, Motion3DType.deadBug);
    expect(ExerciseGuide.verifiedGifFor(deadBug), 'assets/exercises/abs_dead_bug.webp');
    expect(ExerciseGuide.forExercise(deadBug, sport: 'Пресс и Кор').startPosition, contains('Голова и лопатки'));
    expect(Exercise3DChoreography.resolve(byName('Подъём ног в висе'), 'Пресс и Кор').motion, Motion3DType.hangingLegRaise);
    expect(Exercise3DChoreography.resolve(byName('Подъём прямых ног лёжа'), 'Пресс и Кор').motion, Motion3DType.lyingLegRaise);
    expect(Exercise3DChoreography.resolve(byName('Русские скручивания'), 'Пресс и Кор').motion, Motion3DType.russianTwist);
    expect(Exercise3DChoreography.resolve(byName('Пожарный гидрант'), 'Ягодицы и Ноги').motion, Motion3DType.quadrupedGluteKick);
  });

  test('Kineto Shield: ChaCha20-HMAC-SHA256 AEAD vault, Anti-Tamper seal & PBKDF2 PIN lockout', () async {
    SharedPreferences.setMockInitialValues({});
    final sec = KinetoSecurityService.instance;
    await sec.initialize();

    // 1. AEAD Encrypt-then-MAC шифрование локального сейфа + обнаружение 1-битной подмены
    final encrypted = sec.encryptLocalVault({
      'geminiApiKey': 'AIzaSySUPER_SECRET_KEY_999',
      'injuries': ['knees', 'back'],
    });
    expect(encrypted.startsWith('kv1.'), isTrue);
    expect(encrypted.contains('SUPER_SECRET'), isFalse);

    final decrypted = sec.decryptLocalVault(encrypted);
    expect(decrypted, isNotNull);
    expect(decrypted!['geminiApiKey'], 'AIzaSySUPER_SECRET_KEY_999');

    // Подменяем 1 символ в шифротексте — HMAC обязан заблокировать расшифровку!
    final parts = encrypted.split('.');
    final badCipher = parts[2].endsWith('A')
        ? '${parts[2].substring(0, parts[2].length - 1)}B'
        : '${parts[2].substring(0, parts[2].length - 1)}A';
    final tampered = '${parts[0]}.${parts[1]}.$badCipher.${parts[3]}';
    expect(sec.decryptLocalVault(tampered), isNull);

    // 2. Криптографическая печать целостности (Anti-Tamper PRO / XP)
    final validSeal = sec.computeEntitlementSeal(
      isPro: false,
      proPlanType: 'free',
      xp: 120,
      streak: 3,
      workoutsCompletedTotal: 4,
    );
    expect(
      sec.verifyEntitlementSeal(
        seal: validSeal,
        isPro: false,
        proPlanType: 'free',
        xp: 120,
        streak: 3,
        workoutsCompletedTotal: 4,
      ),
      isTrue,
    );
    // Злоумышленник правит localStorage: "isPro": true, "xp": 999999 -> подпись не сходится!
    expect(
      sec.verifyEntitlementSeal(
        seal: validSeal,
        isPro: true,
        proPlanType: 'yearly',
        xp: 999999,
        streak: 3,
        workoutsCompletedTotal: 4,
      ),
      isFalse,
    );

    // 3. PBKDF2-HMAC-SHA256 PIN-код + Anti-Bruteforce блокировка после 5 ошибок
    expect(await sec.setAppPin('2580'), isTrue);
    expect(sec.hasPinConfigured, isTrue);
    expect(sec.verifyAppPin('2580'), isTrue);
    for (int i = 0; i < 5; i++) {
      expect(sec.verifyAppPin('0000'), isFalse);
    }
    expect(sec.isPinTemporarilyLocked, isTrue);
    // Даже верный PIN не проходит во время временной блокировки перебора
    expect(sec.verifyAppPin('2580'), isFalse);
    await sec.disableAppPin();
    expect(sec.hasPinConfigured, isFalse);
  });

  test('Kineto Shield: E2EE Impulse encryption, Anti-Replay, MQTT topic blinding & SSRF/DoS firewall', () async {
    SharedPreferences.setMockInitialValues({});
    final sec = KinetoSecurityService.instance;
    await sec.initialize();

    // 1. E2EE сквозное шифрование сообщений «Импульса»
    final plainPacket = {
      'type': 'message',
      'senderPeerId': 'peer_sender_123456',
      'roomCode': 'KIN-7X9Q-4M2P',
      'message': {'id': 'm1', 'text': 'Секретный план подготовки к бою!'},
    };
    final wirePacket = sec.protectOutgoingImpulsePacket(
      plainPacket,
      enableE2ee: true,
    );
    expect(wirePacket['type'], 'e2ee_v1');
    expect(jsonEncode(wirePacket).contains('Секретный план'), isFalse);
    expect(jsonEncode(wirePacket).contains('KIN-7X9Q-4M2P'), isFalse);

    // Законный собеседник с кодом комнаты расшифровывает пакет
    final unpacked = sec.verifyAndUnpackImpulsePacket(
      wirePacket,
      candidateRoomSecrets: ['KIN-7X9Q-4M2P'],
    );
    expect(unpacked, isNotNull);
    expect(unpacked!['type'], 'message');
    expect((unpacked['message'] as Map)['text'], 'Секретный план подготовки к бою!');
    expect(unpacked['_e2eeVerified'], isTrue);

    // Чужой пользователь без ключа комнаты НЕ может прочитать сообщение
    expect(
      sec.verifyAndUnpackImpulsePacket(
        wirePacket,
        candidateRoomSecrets: ['KIN-WRONG-CODE'],
      ),
      isNull,
    );

    // 2. Защита от Replay-атак (устаревший пакет > 5 минут отклоняется)
    final stalePacket = Map<String, dynamic>.from(wirePacket)
      ..['_ts'] = DateTime.now().millisecondsSinceEpoch - (10 * 60 * 1000);
    expect(
      sec.verifyAndUnpackImpulsePacket(
        stalePacket,
        candidateRoomSecrets: ['KIN-7X9Q-4M2P'],
      ),
      isNull,
    );

    // 3. SHA-256 ослепление MQTT-топиков (ник и код комнаты не светятся в сети)
    final topic = ImpulseTopicHelper.mqttTopicFor('@adilzhan');
    expect(topic.contains('adilzhan'), isFalse);
    expect(topic.startsWith('kineto/v2/ch/t_'), isTrue);

    // 4. SSRF / Downgrade / XSS URL-файрвол
    expect(KinetoSecurityService.validateWebSocketEndpoint('wss://impulse.kineto.kz/ws').ok, isTrue);
    expect(KinetoSecurityService.validateWebSocketEndpoint('ws://localhost:8787/ws').ok, isTrue);
    expect(KinetoSecurityService.validateWebSocketEndpoint('ws://evil.example.com/ws').ok, isFalse);
    expect(KinetoSecurityService.validateWebSocketEndpoint('ws://169.254.169.254/latest').ok, isFalse);
    expect(KinetoSecurityService.validateExternalHttpsUrl('javascript:alert(1)'), isNull);
    expect(KinetoSecurityService.validateExternalHttpsUrl('http://insecure.site'), isNull);
    expect(KinetoSecurityService.validateExternalHttpsUrl('https://meet.jit.si/Kineto'), isNotNull);

    // 5. Защита парсера MQTT от гигантских DoS-кадров (> 256 КБ)
    final dosParser = MqttStreamParser();
    final hugeLenPacket = [0x30, 0xFF, 0xFF, 0x1F, 0x00]; // Remaining Length > 500 КБ
    expect(dosParser.feed(hugeLenPacket), isEmpty);
  });

  test('Store Readiness: KinetoBillingService product IDs, Founder v1.0 mode & legal URLs', () async {
    final billing = KinetoBillingService.instance;
    await billing.initialize();
    expect(billing.isInitialized, isTrue);
    expect(KinetoBillingService.allProductIds, contains('kineto_pro_monthly'));
    expect(KinetoBillingService.allProductIds, contains('kineto_pro_yearly'));
    expect(billing.planKeyForProductId('kineto_pro_yearly'), 'yearly');
    expect(billing.planKeyForProductId('kineto_pro_monthly'), 'monthly');
    expect(billing.runtimeMode, BillingRuntimeMode.founderFreeRelease);
    expect(
      KinetoSecurityService.validateExternalHttpsUrl(
        KinetoBillingService.privacyPolicyUrl,
      ),
      isNotNull,
    );
    expect(
      KinetoSecurityService.validateExternalHttpsUrl(
        KinetoBillingService.termsOfUseUrl,
      ),
      isNotNull,
    );
  });

  test('Global Impulse Calls: effectiveIceServers includes STUN + TURN 443 TLS & dynamic server ICE', () {
    final ice = ImpulseTopicHelper.effectiveIceServers;
    expect(ice.any((s) => s.urls.startsWith('stun:')), isTrue);
    expect(ice.any((s) => s.isTurn), isTrue);
    expect(ice.any((s) => s.urls.startsWith('turns:') && s.urls.contains(':443')), isTrue);

    ImpulseTopicHelper.setDynamicIceServers(const [
      IceServerDescriptor(
        urls: 'turns:turn.kineto.kz:5349?transport=tcp',
        username: 'kineto_turn',
        credential: 'secret',
      ),
    ]);
    final updated = ImpulseTopicHelper.effectiveIceServers;
    expect(updated.first.urls, 'turns:turn.kineto.kz:5349?transport=tcp');
    ImpulseTopicHelper.setDynamicIceServers(const []);
  });

  test('Bars RPG 66-Day Reset: 5-axis radar, daily quests, Hard Mode & viral share caption', () {
    final s = AppState();
    final initial = s.barsRpgSnapshot;
    expect(initial.attributes.length, 5);
    expect(initial.quests.length, 6);
    expect(initial.currentDay, 1);
    expect(initial.completedDays, 0);

    // Включаем Hard Mode («Режим Барса» 1.5x XP) и закрываем 3 квеста дня
    s.toggleBarsHardMode();
    expect(s.barsHardMode, isTrue);
    expect(s.toggleDailyQuest('q_workout'), isTrue);
    expect(s.toggleDailyQuest('q_combat_drill'), isTrue);
    expect(s.toggleDailyQuest('q_discipline'), isTrue);

    final after = s.barsRpgSnapshot;
    expect(after.completedQuestsToday, 3);
    expect(after.completedDays, 1);
    expect(after.overallPowerScore, greaterThan(initial.overallPowerScore));
    expect(after.shareCaption, contains('Путь Барса'));
    expect(after.shareCaption, contains('#KinetoKZ'));
  });
}
