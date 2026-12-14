import 'dart:math' as math;
import 'exercise_3d_poses_extra.dart';
import 'exercise_3d_poses_stretch_more.dart';
import 'workout_models.dart';

/// 3D вектор в метрах: X = вправо, Y = вверх от пола (0 = пол), Z = вперёд к зрителю
class Vec3 {
  final double x;
  final double y;
  final double z;

  const Vec3(this.x, this.y, this.z);

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);

  static Vec3 lerp(Vec3 a, Vec3 b, double t) => Vec3(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t,
      );

  /// Поворот точки вокруг вертикальной оси Y (в радианах)
  Vec3 rotateY(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return Vec3(x * c + z * s, y, -x * s + z * c);
  }
}

enum Motion3DType {
  boxingStance,
  boxingFootwork,
  boxingJabCross,
  boxingHooksUppercuts,
  boxingDefense,
  mmaKick,
  mmaFrontKick,
  mmaKneeElbow,
  mmaSprawl,
  wrestlingStanceShot,
  wrestlingDoubleLeg,
  wrestlingSingleLeg,
  wrestlingAnklePick,
  wrestlingArmDragDuck,
  judoUchikomi,
  judoFootSweep,
  judoGroundShrimp,
  wrestlingBridge,
  bearCrabCrawl,
  divePushup,
  pushupStandard,
  pikeHandstandPushup,
  dipsBenchBars,
  squatStandard,
  squatJump,
  pistolSingleLeg,
  lungeStandard,
  benchPress,
  overheadPress,
  deadliftHinge,
  bentOverRow,
  pullupBar,
  bicepCurl,
  kettlebellSwing,
  gluteBridge,
  plankHold,
  sidePlank,
  mountainClimbers,
  crunchSitup,
  bicycleLegRaise,
  deadBug,
  lyingLegRaise,
  hangingLegRaise,
  russianTwist,
  quadrupedGluteKick,
  supermanBirdDog,
  burpeeFull,
  cardioJacksRun,
  yogaCatCow,
  yogaChildCobra,
  yogaChildPose,
  yogaCobra,
  yogaDownDog,
  yogaWarriorTree,
  yogaWarrior1,
  yogaWarrior2,
  yogaWarrior3,
  yogaTree,
  yogaTriangle,
  yogaChair,
  yogaPigeon,
  yogaButterfly,
  yogaSeatedTwist,
  yogaBoat,
  yogaLegsUp,
  stretchHipFlexorLunge,
  stretchSplitHamstring,
  stretchStandingQuad,
  stretchNeckTilt,
  stretchShoulderCircles,
  stretchChestDoorway,
  stretchTricepOverhead,
  stretchWristsForearms,
  stretchSideBookOpen,
  stretchPuppyPose,
  stretchKneesToChest,
  stretchSupineFigureFour,
  stretchSeatedSingleLeg,
  stretchSupineHamstring,
  stretchStraddlePancake,
  stretchFrogPose,
  stretchCalfWall,
  stretchMalasana,
  stretch9090Hips,
  stretchScorpionProne,
  stretchFoamRoller,
  stretchHappyBaby,
  yogaMountainPose,
  yogaForwardFold,
  yogaCrowPose,
  yogaCamelPose,
  yogaBowPose,
  yogaDancerPose,
  cardioRowingMachine,
  cardioAirBike,
  cardioSkaterHops,
  strengthCalfRaise,
  strengthLatPulldown,
  medBallChestPass,
  mmaGroundAndPound,
  seatedStretchSplit,
  standingStretch,
  breathingLotus,
}

enum Prop3D {
  none,
  boxingGloves,
  heavyBag,
  barbell,
  dumbbells,
  kettlebell,
  pullupBar,
  bench,
  mat,
  jumpRope,
  battleRopes,
}

enum Arena3D {
  combatRing,
  tatami,
  gymFloor,
  yogaStudio,
}

enum ActiveZone3D { chest, back, shoulders, arms, core, legs, fullBody }

class ChoreographySpec {
  final Motion3DType motion;
  final Prop3D prop;
  final Arena3D arena;
  final Set<ActiveZone3D> activeZones;
  final int cycleMs;
  final double defaultYaw; // оптимальный стартовый ракурс камеры (радианы)
  final String phaseA;
  final String phaseB;
  final bool hasPartner;
  final bool isYogaOrStretch;

  const ChoreographySpec({
    required this.motion,
    required this.prop,
    required this.arena,
    required this.activeZones,
    this.cycleMs = 2000,
    this.defaultYaw = 0.52,
    required this.phaseA,
    required this.phaseB,
    this.hasPartner = false,
    this.isYogaOrStretch = false,
  });
}

/// Полная 3D-сцена кадра: основной атлет + опциональный 3D спарринг-партнёр + точка захвата + траектория
class Scene3DPose {
  final Skeleton3D athlete;
  final Skeleton3D? partner;
  final Vec3? gripPoint;
  final Vec3? arrowFrom;
  final Vec3? arrowTo;
  final String? liveStepHint;

  const Scene3DPose({
    required this.athlete,
    this.partner,
    this.gripPoint,
    this.arrowFrom,
    this.arrowTo,
    this.liveStepHint,
  });
}

/// Полный 17-суставной 3D-скелет человека
class Skeleton3D {
  final Vec3 pelvis;
  final Vec3 chest;
  final Vec3 neck;
  final Vec3 head;
  final Vec3 lShoulder;
  final Vec3 rShoulder;
  final Vec3 lElbow;
  final Vec3 rElbow;
  final Vec3 lWrist;
  final Vec3 rWrist;
  final Vec3 lHip;
  final Vec3 rHip;
  final Vec3 lKnee;
  final Vec3 rKnee;
  final Vec3 lAnkle;
  final Vec3 rAnkle;
  final double torsoYaw;
  final bool impactFlash;
  final Vec3? impactPos;

  const Skeleton3D({
    required this.pelvis,
    required this.chest,
    required this.neck,
    required this.head,
    required this.lShoulder,
    required this.rShoulder,
    required this.lElbow,
    required this.rElbow,
    required this.lWrist,
    required this.rWrist,
    required this.lHip,
    required this.rHip,
    required this.lKnee,
    required this.rKnee,
    required this.lAnkle,
    required this.rAnkle,
    this.torsoYaw = 0.0,
    this.impactFlash = false,
    this.impactPos,
  });

  Skeleton3D withImpact(Vec3 pos) => Skeleton3D(
        pelvis: pelvis,
        chest: chest,
        neck: neck,
        head: head,
        lShoulder: lShoulder,
        rShoulder: rShoulder,
        lElbow: lElbow,
        rElbow: rElbow,
        lWrist: lWrist,
        rWrist: rWrist,
        lHip: lHip,
        rHip: rHip,
        lKnee: lKnee,
        rKnee: rKnee,
        lAnkle: lAnkle,
        rAnkle: rAnkle,
        torsoYaw: torsoYaw,
        impactFlash: true,
        impactPos: pos,
      );

  static Skeleton3D lerp(Skeleton3D a, Skeleton3D b, double t) => Skeleton3D(
        pelvis: Vec3.lerp(a.pelvis, b.pelvis, t),
        chest: Vec3.lerp(a.chest, b.chest, t),
        neck: Vec3.lerp(a.neck, b.neck, t),
        head: Vec3.lerp(a.head, b.head, t),
        lShoulder: Vec3.lerp(a.lShoulder, b.lShoulder, t),
        rShoulder: Vec3.lerp(a.rShoulder, b.rShoulder, t),
        lElbow: Vec3.lerp(a.lElbow, b.lElbow, t),
        rElbow: Vec3.lerp(a.rElbow, b.rElbow, t),
        lWrist: Vec3.lerp(a.lWrist, b.lWrist, t),
        rWrist: Vec3.lerp(a.rWrist, b.rWrist, t),
        lHip: Vec3.lerp(a.lHip, b.lHip, t),
        rHip: Vec3.lerp(a.rHip, b.rHip, t),
        lKnee: Vec3.lerp(a.lKnee, b.lKnee, t),
        rKnee: Vec3.lerp(a.rKnee, b.rKnee, t),
        lAnkle: Vec3.lerp(a.lAnkle, b.lAnkle, t),
        rAnkle: Vec3.lerp(a.rAnkle, b.rAnkle, t),
        torsoYaw: a.torsoYaw + (b.torsoYaw - a.torsoYaw) * t,
      );
}

class Exercise3DChoreography {
  static final Map<String, ChoreographySpec> _resolveCache = {};

  /// Точный подбор 3D-хореографии, инвентаря и зала для ВСЕХ 500+ упражнений Kineto (O(1) с кэшем!)
  static ChoreographySpec resolve(ExerciseItem ex, String sport) {
    final cacheKey = '${ex.id}|${ex.name}|$sport';
    final cached = _resolveCache[cacheKey];
    if (cached != null) return cached;
    final computed = _resolveUncached(ex, sport);
    if (_resolveCache.length < 1800) {
      _resolveCache[cacheKey] = computed;
    }
    return computed;
  }

  static ChoreographySpec _resolveUncached(ExerciseItem ex, String sport) {
    final low = ex.name.toLowerCase();
    final sp = sport.toLowerCase();

    final arena = (sp.contains('бокс') || sp.contains('mma'))
        ? Arena3D.combatRing
        : (sp.contains('дзюдо') || sp.contains('борьб'))
            ? Arena3D.tatami
            : (sp.contains('йога') || sp.contains('растяж'))
                ? Arena3D.yogaStudio
                : Arena3D.gymFloor;

    final hasBarbell = low.contains('штангой') || low.contains('штанги');
    final hasDumbbells = low.contains('гантел') || low.contains('блина');
    final hasKettlebell = low.contains('гир');
    final hasHeavyBag = low.contains('мешк') || low.contains('груш');

    // === 1. ДЫХАНИЕ / ПРАНАЯМА / МЕДИТАЦИЯ / ВАКУУМ ===
    if ((low.contains('дыхан') && (sp.contains('йога') || sp.contains('растяж'))) ||
        low.contains('вакуум живота') ||
        low.contains('пранаям') ||
        low.contains('уджайи') ||
        low.contains('нади шодх') ||
        low.contains('медитац') ||
        (low.contains('расслаблен') && !low.contains('поза ребёнк'))) {
      return const ChoreographySpec(
        motion: Motion3DType.breathingLotus,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.core},
        cycleMs: 4200,
        defaultYaw: 0.15,
        phaseA: 'Глубокий вдох (4 сек)',
        phaseB: 'Спокойный выдох (6 сек)',
        isYogaOrStretch: true,
      );
    }

    // === 1A. ЗАМИНКИ И ЙОГА-БЛОКИ (до ударных, чтобы «Кроссфит»/«отстройка» не уходили в бокс!) ===
    if (low.contains('заминка')) {
      if (low.contains('икр')) {
        return const ChoreographySpec(
          motion: Motion3DType.stretchCalfWall,
          prop: Prop3D.mat,
          arena: Arena3D.yogaStudio,
          activeZones: {ActiveZone3D.legs},
          cycleMs: 3000,
          defaultYaw: 1.05,
          phaseA: 'Упор руками • Задняя нога прямая, пятка к полу',
          phaseB: 'Мягкое вытяжение икр и снижение пульса',
          isYogaOrStretch: true,
        );
      }
      if (low.contains('шеи')) {
        return const ChoreographySpec(
          motion: Motion3DType.stretchNeckTilt,
          prop: Prop3D.mat,
          arena: Arena3D.yogaStudio,
          activeZones: {ActiveZone3D.shoulders, ActiveZone3D.back},
          cycleMs: 3200,
          defaultYaw: 0.16,
          phaseA: 'Мягкий наклон головы • Плечи опущены вниз',
          phaseB: 'Плавная разгрузка шеи и глубокое дыхание',
          isYogaOrStretch: true,
        );
      }
      if (low.contains('груди') || low.contains('плеч')) {
        return const ChoreographySpec(
          motion: Motion3DType.stretchChestDoorway,
          prop: Prop3D.mat,
          arena: Arena3D.yogaStudio,
          activeZones: {ActiveZone3D.chest, ActiveZone3D.shoulders},
          cycleMs: 3200,
          defaultYaw: 0.45,
          phaseA: 'Широкое раскрытие груди и плеч назад',
          phaseB: 'Спокойный длинный выдох и восстановление',
          isYogaOrStretch: true,
        );
      }
      return const ChoreographySpec(
        motion: Motion3DType.standingStretch,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 3200,
        defaultYaw: 0.45,
        phaseA: 'Плавное вытяжение всего тела после нагрузки',
        phaseB: 'Замедление пульса • Глубокий выдох',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('йога с блоками') || low.contains('блоками и ремн')) {
      return const ChoreographySpec(
        motion: Motion3DType.seatedStretchSplit,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.85,
        phaseA: 'Глубокая отстройка асаны с ремнём/блоком',
        phaseB: 'Плавное вытяжение спины и ног на выдохе',
        isYogaOrStretch: true,
      );
    }

    // === 1B. ПОЛНЫЕ 3D-АНИМАЦИИ РАСТЯЖКИ (ВСЕ 37 УПРАЖНЕНИЙ) И ЙОГИ ===
    if (low.contains('вытяжение шеи') ||
        low.contains('наклоны и вытяжение шеи') ||
        low.contains('укрепление шеи')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchNeckTilt,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.14,
        phaseA: 'Мягкий наклон головы в сторону • Без рывков',
        phaseB: 'Противоположное плечо тянется вниз к полу',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('вращения плеч') || low.contains('суставная разминка')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchShoulderCircles,
        prop: Prop3D.none,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.back},
        cycleMs: 2600,
        defaultYaw: 0.48,
        phaseA: 'Большой плавный круг плечами вверх и назад',
        phaseB: 'Сведение лопаток и мягкий разогрев суставов',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('грудных мышц') ||
        low.contains('замок рук за спин') ||
        low.contains('плеч и груди у шведской') ||
        low.contains('раскрытие груди на фитболе') ||
        low.contains('раскрытие грудного отдела и круги') ||
        low.contains('сведение лопаток')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchChestDoorway,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.shoulders},
        cycleMs: 3200,
        defaultYaw: 0.56,
        phaseA: 'Локти/руки отведены назад • Грудь вперёд',
        phaseB: 'Глубокое раскрытие грудной клетки на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('трицепса за головой') || low.contains('гомукхасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchTricepOverhead,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.arms, ActiveZone3D.shoulders},
        cycleMs: 3200,
        defaultYaw: 0.25,
        phaseA: 'Ладонь между лопаток • Локоть направлен вверх',
        phaseB: 'Вторая рука мягко углубляет вытяжение трицепса',
        isYogaOrStretch: true,
      );
    }
    if ((low.contains('растяжка предплеч') ||
            low.contains('кистей') ||
            low.contains('изометрика хвата')) &&
        !low.contains('планк')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchWristsForearms,
        prop: Prop3D.none,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.arms},
        cycleMs: 3000,
        defaultYaw: 0.65,
        phaseA: 'Прямая рука вперёд • Ладонь раскрыта',
        phaseB: 'Мягкое натяжение пальцев и предплечья на себя',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('книжка» лёжа') || low.contains('грудного отдела «книжка')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchSideBookOpen,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.chest},
        cycleMs: 3600,
        defaultYaw: 0.55,
        phaseA: 'Лёжа на боку • Колени прижаты вместе на полу',
        phaseB: 'Раскрытие верхней руки «книжкой» назад на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза щенк') || low.contains('шишосан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchPuppyPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.shoulders},
        cycleMs: 3400,
        defaultYaw: 1.05,
        phaseA: 'Таз строго над коленями • Руки вытянуты вперёд',
        phaseB: 'Грудь и подмышки мягко тают к коврику',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('счастливого ребёнк') || low.contains('ананда баласан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchHappyBaby,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.58,
        phaseA: 'Лёжа на спине • Колени широко, ладони на стопах',
        phaseB: 'Мягкое покачивание и раскрытие таза',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('колени к груди')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchKneesToChest,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 3200,
        defaultYaw: 0.98,
        phaseA: 'Лёжа на спине • Обними оба колена руками',
        phaseB: 'Мягкое подтягивание к груди — разгрузка поясницы',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('четвёрк') || (low.contains('ягодиц') && low.contains('лёжа'))) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchSupineFigureFour,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 0.72,
        phaseA: 'Щиколотка на колене («четвёрка») лёжа на спине',
        phaseB: 'Подтягивание бедра к себе • Вытяжение ягодиц',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('наклон к одной ноге сидя') || low.contains('джану ширш')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchSeatedSingleLeg,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.88,
        phaseA: 'Одна нога прямая, стопа второй у бедра',
        phaseB: 'Плавный наклон ровной спиной к прямой ноге',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('задней поверхности бедра лёжа')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchSupineHamstring,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 1.02,
        phaseA: 'Лёжа на спине • Подними прямую ногу вверх',
        phaseB: 'Мягкая тяга к себе с полотенцем/руками',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('широко разведённ') || low.contains('поперечный шпагат')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchStraddlePancake,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3600,
        defaultYaw: 0.25,
        phaseA: 'Ноги максимально широко • Носки направлены вверх',
        phaseB: 'Плавный наклон вперёд на выдохе (без сутулости)',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('лягушк') || low.contains('мандукасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchFrogPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3600,
        defaultYaw: 0.55,
        phaseA: 'Колени широко 90° на коврике • Опора на предплечья',
        phaseB: 'Мягкая подача таза назад — раскрытие паха',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('растяжка икр') || low.contains('мобилити голеностоп')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchCalfWall,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3200,
        defaultYaw: 1.04,
        phaseA: 'Упор руками • Задняя нога прямая, пятка на полу',
        phaseB: 'Подай таз и переднее колено мягко вперёд',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('маласан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchMalasana,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.28,
        phaseA: 'Глубокий присед на полных стопах • Спина ровная',
        phaseB: 'Локти мягко раскрывают колени • Ладони в Намасте',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('90/90')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretch9090Hips,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 0.35,
        phaseA: 'Сидя на коврике • Оба колена под 90°',
        phaseB: 'Плавные перекаты коленей влево ↔ вправо',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('скорпион')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchScorpionProne,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs, ActiveZone3D.chest},
        cycleMs: 3600,
        defaultYaw: 0.65,
        phaseA: 'Лёжа на животе • Руки широко в стороны («Т»)',
        phaseB: 'Мягкий закид стопы за спину на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('миофасциальн') || low.contains('массажном ролле') || low.contains('мфр')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchFoamRoller,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 1.02,
        phaseA: 'Медленная прокатка грудного отдела по роллу',
        phaseB: 'Плавный откат и глубокое расслабление мышц',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза горы') || low.contains('тадасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaMountainPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3800,
        defaultYaw: 0.16,
        phaseA: 'Идеальная вертикаль • Макушка тянется к небу',
        phaseB: 'Плечи опущены • Глубокое спокойное дыхание',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('наклон вперёд') || low.contains('уттанасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaForwardFold,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 1.02,
        phaseA: 'Сгибание в тазобедренных • Живот к бёдрам',
        phaseB: 'Шея и руки свободно стекают к стопам',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза ворон') || low.contains('бакасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaCrowPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.arms, ActiveZone3D.core, ActiveZone3D.shoulders},
        cycleMs: 3400,
        defaultYaw: 1.04,
        phaseA: 'Колени на трицепсах • Перенос веса на ладони',
        phaseB: 'Взгляд вперёд • Отрыв стоп и баланс на руках!',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('верблюд') || low.contains('уштрасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaCamelPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 3600,
        defaultYaw: 1.06,
        phaseA: 'Стоя на коленях • Бёдра строго вертикально',
        phaseB: 'Раскрытие груди вверх • Ладони опускаются к пяткам',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза лука') ||
        (low.contains('дханурасан') && !low.contains('урдхва') && !low.contains('мост'))) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaBowPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.chest, ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 1.06,
        phaseA: 'Лёжа на животе • Захват обеих щиколоток руками',
        phaseB: 'Толчок стопами назад-вверх — тело натянуто луком!',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза танцора') || low.contains('натараджасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaDancerPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 3600,
        defaultYaw: 1.04,
        phaseA: 'Баланс на опорной ноге • Захват задней стопы',
        phaseB: 'Толчок стопы вверх-назад • Свободная рука вперёд',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('воина iii') ||
        low.contains('вирабхадрасана iii') ||
        low.contains('полумесяц') ||
        low.contains('ласточк')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaWarrior3,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core, ActiveZone3D.back},
        cycleMs: 3600,
        defaultYaw: 1.15,
        phaseA: 'Вытяжение в горизонтальную «Т» на опорной ноге',
        phaseB: 'Баланс корпуса, рук и задней ноги в одну линию',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('воина ii') ||
        low.contains('вирабхадрасана ii') ||
        low.contains('обратный воин')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaWarrior2,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.shoulders, ActiveZone3D.core},
        cycleMs: 3600,
        defaultYaw: 0.18,
        phaseA: 'Широкая стойка • Переднее колено 90° над пяткой',
        phaseB: 'Руки в ровную линию 180° • Взгляд поверх кисти',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('воина i') ||
        low.contains('вирабхадрасана i') ||
        low.contains('поза воина') ||
        low.contains('сурья намаскар')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaWarrior1,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.shoulders, ActiveZone3D.core},
        cycleMs: 3600,
        defaultYaw: 1.05,
        phaseA: 'Глубокий выпад вперёд • Колено 90°, таз закрыт',
        phaseB: 'Руки тянутся вверх к небу • Задняя нога прямая',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза дерева') ||
        low.contains('врикшасан') ||
        low.contains('поза орла')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaTree,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 3600,
        defaultYaw: 0.16,
        phaseA: 'Стопа на внутреннем бедре • Колено раскрыто вбок',
        phaseB: 'Руки вверх над головой • Спокойный фокус взгляда',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('треугольник') && (sp.contains('йога') || low.contains('триконасан')) ||
        low.contains('бокового угла') ||
        low.contains('паршваконасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaTriangle,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core, ActiveZone3D.back},
        cycleMs: 3600,
        defaultYaw: 0.14,
        phaseA: 'Прямые ноги • Наклон корпуса строго вбок',
        phaseB: 'Нижняя ладонь к голени • Верхняя рука в небо!',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза стула') || low.contains('уткатасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaChair,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.shoulders},
        cycleMs: 3400,
        defaultYaw: 1.02,
        phaseA: 'Таз назад как на стул • Вес в пятках',
        phaseB: 'Руки вытянуты вверх в продолжение прямой спины',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('голуб')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaPigeon,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 3400,
        defaultYaw: 0.92,
        phaseA: 'Передняя голень поперёк коврика • Задняя прямая',
        phaseB: 'Глубокое раскрытие ягодиц и тазобедренных на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('бабочк') && !low.contains('сит-ап')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaButterfly,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3000,
        defaultYaw: 0.35,
        phaseA: 'Стопы сомкнуты вместе • Спина прямая',
        phaseB: 'Мягкое раскрытие коленей к полу на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза лодки') ||
        low.contains('навасан') ||
        low.contains('лодочка на спине') ||
        low.contains('покачивания в лодочке') ||
        low.contains('hollow')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaBoat,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs},
        cycleMs: 3000,
        defaultYaw: 1.05,
        phaseA: 'V-баланс на седалищных костях • Спина ровная',
        phaseB: 'Ноги 45° вверх • Руки параллельно коврику',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('поза ребёнк') || low.contains('баласан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaChildPose,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.shoulders},
        cycleMs: 3400,
        defaultYaw: 1.02,
        phaseA: 'Таз опущен на пятки • Руки вытянуты вперёд',
        phaseB: 'Глубокое дыхание в поясницу и расслабление',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('кобр') ||
        low.contains('сфинкс') ||
        low.contains('собака мордой вверх')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaCobra,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.chest},
        cycleMs: 3200,
        defaultYaw: 1.04,
        phaseA: 'Ладони под плечами • Плавный подъём груди',
        phaseB: 'Плечи вниз от ушей • Мягкий прогиб и выдох',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('сгибателей бедра') ||
        low.contains('лучшая растяжка в мире') ||
        (low.contains('низком выпаде') && (sp.contains('растяж') || low.contains('растяж')))) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchHipFlexorLunge,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 3200,
        defaultYaw: 1.08,
        phaseA: 'Заднее колено на коврике • Передняя голень 90°',
        phaseB: 'Подай таз мягко вперёд-вниз • Раскрытие бедра',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('шпагат') || low.contains('хануманасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchSplitHamstring,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3400,
        defaultYaw: 1.06,
        phaseA: 'Передняя нога выпрямлена на пятке • Опора руками',
        phaseB: 'Плавное опускание таза в шпагат на выдохе',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('квадрицепса стоя') || low.contains('пятка к ягодице')) {
      return const ChoreographySpec(
        motion: Motion3DType.stretchStandingQuad,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 3000,
        defaultYaw: 0.92,
        phaseA: 'Колени строго рядом • Осанка ровная',
        phaseB: 'Подтяни пятку к ягодице, таз мягко вперёд',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('скручивание сидя') ||
        low.contains('скручивание лёжа') ||
        low.contains('матсиендрасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaSeatedTwist,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 3200,
        defaultYaw: 0.62,
        phaseA: 'Вдох — вытяни позвоночник вертикально вверх',
        phaseB: 'Выдох — мягкое скручивание грудного отдела',
        isYogaOrStretch: true,
      );
    }
    if (low.contains('берёзк') ||
        low.contains('ноги вверх у стены') ||
        low.contains('випарита карани') ||
        low.contains('шавасан')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaLegsUp,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 3600,
        defaultYaw: 1.04,
        phaseA: 'Спина расслаблена на коврике • Прямые ноги вверх',
        phaseB: 'Спокойное дыхание и разгрузка ног',
        isYogaOrStretch: true,
      );
    }

    // === 1C. ПРИОРИТЕТНЫЕ ДВИЖЕНИЯ (до ударных, чтобы не перехватывались подстроками) ===
    if (low.contains('скалолаз') ||
        low.contains('альпинист') ||
        low.contains('прыжки в планке') ||
        low.contains('смена ног из упора')) {
      return ChoreographySpec(
        motion: Motion3DType.mountainClimbers,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs},
        cycleMs: 1100,
        defaultYaw: 1.0,
        phaseA: 'Быстрый вынос колена к груди',
        phaseB: 'Смена ноги • Таз не подпрыгивает',
      );
    }
    if (low.contains('граунд-энд-паунд')) {
      return const ChoreographySpec(
        motion: Motion3DType.mmaGroundAndPound,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.arms, ActiveZone3D.core},
        cycleMs: 1650,
        defaultYaw: 0.96,
        phaseA: 'Контроль в маунте сверху над партнёром',
        phaseB: 'Серия коротких жёстких ударов с переносом веса!',
        hasPartner: true,
      );
    }
    if (low.contains('медицинбол') && low.contains('груди')) {
      return const ChoreographySpec(
        motion: Motion3DType.medBallChestPass,
        prop: Prop3D.none,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.arms, ActiveZone3D.core},
        cycleMs: 1550,
        defaultYaw: 0.92,
        phaseA: 'Заряд ног • Медбол плотно у груди',
        phaseB: 'Взрывной толчок вперёд всей массой!',
      );
    }
    if (low.contains('проход в пятку') || low.contains('ankle pick')) {
      return const ChoreographySpec(
        motion: Motion3DType.wrestlingAnklePick,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 3000,
        defaultYaw: 1.18,
        phaseA: 'Захват шеи • Смена уровня и подхват ПЯТКИ',
        phaseB: 'Рычаг: пятка на себя + толчок плечом назад!',
        hasPartner: true,
      );
    }
    if (low.contains('проход в две ноги') || low.contains('double leg')) {
      return ChoreographySpec(
        motion: Motion3DType.wrestlingDoubleLeg,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core, ActiveZone3D.back},
        cycleMs: 2950,
        defaultYaw: 1.16,
        phaseA: 'Выстрел коленом • Обхват двух коленей (голова снаружи)',
        phaseB: 'Взрывной подъём и сбивание партнёра на ковёр!',
        hasPartner: true,
      );
    }
    if (low.contains('проход в одну ногу') ||
        low.contains('single leg') ||
        low.contains('проход у клетки')) {
      return ChoreographySpec(
        motion: Motion3DType.wrestlingSingleLeg,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 2900,
        defaultYaw: 1.14,
        phaseA: 'Шаг к ноге • Голова ВНУТРИ у груди партнёра',
        phaseB: 'Замок вокруг одной ноги и подъём до пояса!',
        hasPartner: true,
      );
    }

    // === 2. БОКС И УДАРНАЯ ТЕХНИКА ===
    if (low.contains('боевая стойка') ||
        low.contains('удержание рук в защите')) {
      return const ChoreographySpec(
        motion: Motion3DType.boxingStance,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.shoulders},
        cycleMs: 1350,
        defaultYaw: 0.65,
        phaseA: 'Баланс на носках • Пружина',
        phaseB: 'Кулаки у подбородка • Защита',
      );
    }
    if ((low.contains('челнок') && !low.contains('спринт') && !low.contains('бег')) ||
        low.contains('сайд-степ') ||
        low.contains('смещения') ||
        low.contains('циркуль') ||
        low.contains('универсальная стойка mma')) {
      return const ChoreographySpec(
        motion: Motion3DType.boxingFootwork,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1200,
        defaultYaw: 0.72,
        phaseA: 'Шаг-отскок на передней стопе',
        phaseB: 'Возврат в стойку без скрещивания ног',
      );
    }
    if (low.contains('уклон') ||
        low.contains('нырки под') ||
        low.contains('оттяжк') ||
        low.contains('подставка плеч') ||
        low.contains('сбив джеба') ||
        low.contains('груша на растяжках')) {
      return const ChoreographySpec(
        motion: Motion3DType.boxingDefense,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs, ActiveZone3D.arms},
        cycleMs: 2500,
        defaultYaw: 1.08,
        phaseA: 'Уклон / нырок от удара партнёра',
        phaseB: 'Взрывная контратака встречным Кроссом!',
        hasPartner: true,
      );
    }
    if (low.contains('хук') ||
        low.contains('апперкот') ||
        low.contains('печени') ||
        (low.contains('тройка') && !low.contains('отстройк')) ||
        low.contains('серия') ||
        low.contains('серии') ||
        low.contains('ближний бой') ||
        low.contains('бой с тень')) {
      return ChoreographySpec(
        motion: Motion3DType.boxingHooksUppercuts,
        prop: hasDumbbells
            ? Prop3D.dumbbells
            : (hasHeavyBag ? Prop3D.heavyBag : Prop3D.boxingGloves),
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.core, ActiveZone3D.arms},
        cycleMs: 1750,
        defaultYaw: 0.58,
        phaseA: 'Боковой Хук • Доворот бедра',
        phaseB: 'Апперкот снизу • Рука у челюсти',
      );
    }
    if (low.contains('джеб') ||
        (low.contains('кросс') && !low.contains('кроссфит')) ||
        low.contains('двойка') ||
        low.contains('спурт прямых') ||
        low.contains('прямой удар') ||
        low.contains('пневматическая груша') ||
        ((low.contains('мешок') || low.contains('мешке')) && !low.contains('кик')) ||
        low.contains('боксёрский кардио')) {
      return ChoreographySpec(
        motion: Motion3DType.boxingJabCross,
        prop: hasHeavyBag ? Prop3D.heavyBag : Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.arms, ActiveZone3D.core},
        cycleMs: 1450,
        defaultYaw: 0.62,
        phaseA: 'Левый Джеб — резкий выдох!',
        phaseB: 'Правый Кросс — разворот пятки и таза',
      );
    }

    // === 3. MMA: УДАРЫ НОГАМИ, КОЛЕНИ, СПРОЛ ===
    if (low.contains('фронт-кик') ||
        (low.contains('присед') && low.contains('удар ногой'))) {
      return const ChoreographySpec(
        motion: Motion3DType.mmaFrontKick,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1550,
        defaultYaw: 0.85,
        phaseA: 'Вынос колена вверх (замах)',
        phaseB: 'Толчок стопой вперёд • Руки в защите',
      );
    }
    if (low.contains('кик') ||
        low.contains('чек голен') ||
        low.contains('махи ногами')) {
      return const ChoreographySpec(
        motion: Motion3DType.mmaKick,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1650,
        defaultYaw: 0.62,
        phaseA: 'Разворот опорной стопы',
        phaseB: 'Хлёсткий удар голенью • Баланс',
      );
    }
    if ((low.contains('коленом') && !low.contains('высоким коленом') && !low.contains('шаги')) ||
        low.contains('колен') && sp.contains('mma') ||
        low.contains('локтем') ||
        low.contains('бэк-фист') ||
        low.contains('супермен-панч') ||
        low.contains('у сетки')) {
      return const ChoreographySpec(
        motion: Motion3DType.mmaKneeElbow,
        prop: Prop3D.boxingGloves,
        arena: Arena3D.combatRing,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs, ActiveZone3D.shoulders},
        cycleMs: 2300,
        defaultYaw: 1.12,
        phaseA: 'Тайский клинч • Натяжка шеи партнёра вниз',
        phaseB: 'Взрывной удар коленом в корпус на носке!',
        hasPartner: true,
      );
    }
    if (low.contains('спрол') || low.contains('вставание из партера')) {
      return ChoreographySpec(
        motion: Motion3DType.mmaSprawl,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.fullBody, ActiveZone3D.legs},
        cycleMs: 2600,
        defaultYaw: 1.16,
        phaseA: 'Партнёр ныряет в ноги • Отброс ног назад!',
        phaseB: 'Тяжёлый таз на спину атакующего и контроль',
        hasPartner: true,
      );
    }

    // === 4. БОРЬБА И ДЗЮДО (С 3D СПАРРИНГ-ПАРТНЁРОМ!) ===
    if (low.contains('проход в пятку') || low.contains('ankle pick')) {
      return const ChoreographySpec(
        motion: Motion3DType.wrestlingAnklePick,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 3000,
        defaultYaw: 1.18,
        phaseA: 'Захват шеи • Смена уровня и подхват ПЯТКИ',
        phaseB: 'Рычаг: пятка на себя + толчок плечом назад!',
        hasPartner: true,
      );
    }
    if (low.contains('проход в две ноги') || low.contains('double leg')) {
      return ChoreographySpec(
        motion: Motion3DType.wrestlingDoubleLeg,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core, ActiveZone3D.back},
        cycleMs: 2950,
        defaultYaw: 1.16,
        phaseA: 'Выстрел коленом • Обхват двух коленей (голова снаружи)',
        phaseB: 'Взрывной подъём и сбивание партнёра на ковёр!',
        hasPartner: true,
      );
    }
    if (low.contains('проход в одну ногу') ||
        low.contains('single leg') ||
        low.contains('проход в') ||
        low.contains('проход у клетки')) {
      return ChoreographySpec(
        motion: Motion3DType.wrestlingSingleLeg,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 2900,
        defaultYaw: 1.14,
        phaseA: 'Шаг к ноге • Голова ВНУТРИ у груди партнёра',
        phaseB: 'Замок вокруг одной ноги и подъём до пояса!',
        hasPartner: true,
      );
    }
    if (low.contains('поднырив') ||
        low.contains('duck under') ||
        low.contains('заход за руку') ||
        low.contains('arm drag') ||
        low.contains('швунг') ||
        low.contains('срыв захват')) {
      return const ChoreographySpec(
        motion: Motion3DType.wrestlingArmDragDuck,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.arms, ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 2800,
        defaultYaw: 1.10,
        phaseA: 'Срыв руки и быстрое подныривание под локоть',
        phaseB: 'Заход за спину партнёра и контроль пояса!',
        hasPartner: true,
      );
    }
    if (low.contains('подсечк') ||
        low.contains('зацеп') ||
        low.contains('отхват') ||
        low.contains('о-сото') ||
        low.contains('о-учи') ||
        low.contains('ко-учи') ||
        low.contains('дэ-аси')) {
      return const ChoreographySpec(
        motion: Motion3DType.judoFootSweep,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 2850,
        defaultYaw: 1.16,
        phaseA: 'Тяга на пятку партнёра • Замах рабочей ногой',
        phaseB: 'Резкая подсечка / отхват под опорную ногу!',
        hasPartner: true,
      );
    }
    if (low.contains('учи-коми') ||
        low.contains('тандоку') ||
        low.contains('связка:') ||
        low.contains('мельниц') ||
        low.contains('суплекс') ||
        low.contains('броск') && (sp.contains('дзюдо') || sp.contains('борьб'))) {
      return const ChoreographySpec(
        motion: Motion3DType.judoUchikomi,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 2950,
        defaultYaw: 1.16,
        phaseA: 'Кудзуси и подворот бёдер 180° под партнёра',
        phaseB: 'Подбив бедром и чистый бросок на татами!',
        hasPartner: true,
      );
    }
    if (low.contains('сидзэн-тай') ||
        low.contains('цуги-аси') ||
        low.contains('аюми-аси') ||
        low.contains('тай-сабаки')) {
      return const ChoreographySpec(
        motion: Motion3DType.judoUchikomi,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 2500,
        defaultYaw: 1.06,
        phaseA: 'Баланс в стойке и перенос веса',
        phaseB: 'Вход и разворот корпуса с партнёром',
        hasPartner: true,
      );
    }
    if (low.contains('борцовский мост') ||
        low.contains('борцовском мосту') ||
        low.contains('на мосту') ||
        low.contains('уход мостом') ||
        low.contains('поза моста')) {
      return ChoreographySpec(
        motion: Motion3DType.wrestlingBridge,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 2200,
        defaultYaw: 0.95,
        phaseA: 'Подъём таза и прогиб в мосту',
        phaseB: 'Контроль шеи и опора на стопы',
      );
    }
    if (low.contains('укэми') ||
        low.contains('креветк') ||
        low.contains('нэ-вадза') ||
        low.contains('гарда') ||
        low.contains('гарде') ||
        low.contains('гильотин') ||
        low.contains('удушение') ||
        low.contains('кимур') ||
        low.contains('ситуаут') ||
        low.contains('гранби') ||
        low.contains('накат') ||
        low.contains('защита в партере')) {
      return ChoreographySpec(
        motion: Motion3DType.judoGroundShrimp,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs},
        cycleMs: 2700,
        defaultYaw: 1.02,
        phaseA: 'Рама предплечьями в партнёра • Уход тазом (креветка)',
        phaseB: 'Вставка колена-щита и возврат контроля в партере',
        hasPartner: true,
      );
    }
    if (low.contains('борцовская стойка') ||
        low.contains('смена уровня') ||
        low.contains('толкание саней')) {
      return const ChoreographySpec(
        motion: Motion3DType.wrestlingStanceShot,
        prop: Prop3D.none,
        arena: Arena3D.tatami,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 1700,
        defaultYaw: 0.86,
        phaseA: 'Низкая стойка • Смена уровня',
        phaseB: 'Взрывной выстрел вперёд!',
      );
    }

    // === 5. БЁРПИ, ПОХОДКИ, ОТЖИМАНИЯ, БРУСЬЯ, ЖИМЫ ===
    if (low.contains('бёрпи') || low.contains('берпи') || low.contains('squat thrust')) {
      return ChoreographySpec(
        motion: Motion3DType.burpeeFull,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.fullBody},
        cycleMs: 2400,
        defaultYaw: 0.92,
        phaseA: 'Упор лёжа → Прыжок в планку',
        phaseB: 'Прыжок к рукам → Выпрыгивание вверх!',
      );
    }
    if (low.contains('медвеж') ||
        low.contains('краб') ||
        low.contains('крокодил') ||
        low.contains('инчворм') ||
        low.contains('червячок')) {
      return ChoreographySpec(
        motion: Motion3DType.bearCrabCrawl,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.shoulders, ActiveZone3D.legs},
        cycleMs: 1700,
        defaultYaw: 0.95,
        phaseA: 'Координация руки и противоположной ноги',
        phaseB: 'Ровная спина • Стабильный корпус',
      );
    }
    if (low.contains('нырк') && low.contains('отжим') ||
        low.contains('индийские отжим') ||
        low.contains('проныриван')) {
      return ChoreographySpec(
        motion: Motion3DType.divePushup,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.shoulders, ActiveZone3D.back},
        cycleMs: 2200,
        defaultYaw: 1.05,
        phaseA: 'Нырок грудью над полом',
        phaseB: 'Выход в прогиб и возврат таза вверх',
      );
    }
    if (low.contains('стойке на руках') ||
        (low.contains('уголком') && low.contains('отжим')) ||
        low.contains('щукой')) {
      return const ChoreographySpec(
        motion: Motion3DType.pikeHandstandPushup,
        prop: Prop3D.mat,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.arms},
        cycleMs: 1950,
        defaultYaw: 1.0,
        phaseA: 'Опускание макушки к полу (таз высоко)',
        phaseB: 'Мощный жим плечами вверх',
      );
    }
    if (low.contains('брусь') || low.contains('обратные отжимания')) {
      return const ChoreographySpec(
        motion: Motion3DType.dipsBenchBars,
        prop: Prop3D.bench,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.arms, ActiveZone3D.chest},
        cycleMs: 1800,
        defaultYaw: 0.78,
        phaseA: 'Опускание до угла 90° в локтях',
        phaseB: 'Выжим на трицепс вверх',
      );
    }
    if (low.contains('жим') && (low.contains('лёжа') || low.contains('от груди'))) {
      return ChoreographySpec(
        motion: Motion3DType.benchPress,
        prop: hasBarbell ? Prop3D.barbell : Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.arms},
        cycleMs: 1950,
        defaultYaw: 0.85,
        phaseA: 'Плавное опускание к середине груди',
        phaseB: 'Мощный жим вверх на выдохе',
      );
    }
    if (low.contains('отжим') || low.contains('чатуранг')) {
      return ChoreographySpec(
        motion: Motion3DType.pushupStandard,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.chest, ActiveZone3D.arms, ActiveZone3D.core},
        cycleMs: 1750,
        defaultYaw: 1.05,
        phaseA: 'Опускание груди • Локти 45°',
        phaseB: 'Выжим вверх • Спина прямая',
      );
    }
    if (low.contains('жим') &&
            (low.contains('плеч') || low.contains('сидя') || low.contains('вверх') || low.contains('жимы')) ||
        low.contains('halo')) {
      return const ChoreographySpec(
        motion: Motion3DType.overheadPress,
        prop: Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.arms},
        cycleMs: 1800,
        defaultYaw: 0.42,
        phaseA: 'Жим веса строго вверх над головой',
        phaseB: 'Подконтрольный возврат к плечам',
      );
    }

    // === 6. ПРИСЕДАНИЯ, ВЫПАДЫ, ИКРЫ, ЯГОДИЦЫ ===
    if (low.contains('махи ногой назад') || low.contains('гидрант')) {
      return const ChoreographySpec(
        motion: Motion3DType.quadrupedGluteKick,
        prop: Prop3D.mat,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1800,
        defaultYaw: 0.96,
        phaseA: 'Упор на ладони и колени • Спина ровно без прогиба',
        phaseB: 'Плавный мах/отведение ноги за счёт ягодицы!',
      );
    }
    if (low.contains('ягодичн') ||
        low.contains('hip thrust') ||
        low.contains('полумост') ||
        low.contains('сету бандхасан') ||
        low.contains('сгибание ног лёжа')) {
      return ChoreographySpec(
        motion: Motion3DType.gluteBridge,
        prop: hasBarbell ? Prop3D.barbell : Prop3D.mat,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1850,
        defaultYaw: 0.95,
        phaseA: 'Подъём таза вверх • Сжатие ягодиц',
        phaseB: 'Плавное опускание на коврик',
      );
    }
    if (low.contains('подъём на носки') || low.contains('подъёмы на носки')) {
      return const ChoreographySpec(
        motion: Motion3DType.strengthCalfRaise,
        prop: Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 1650,
        defaultYaw: 0.78,
        phaseA: 'Высокий выход на носки • Пауза в пике',
        phaseB: 'Плавное опускание пяток вниз',
      );
    }
    if ((low.contains('прыжков') && low.contains('присед')) ||
        low.contains('выпрыгив') ||
        low.contains('запрыгивания на тумбу') ||
        low.contains('box jump') ||
        (low.contains('звезда') && !low.contains('джампинг')) ||
        low.contains('tuck jump') ||
        low.contains('разворотом на 90') ||
        low.contains('в сумо-присед')) {
      return ChoreographySpec(
        motion: Motion3DType.squatJump,
        prop: Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.fullBody},
        cycleMs: 1550,
        defaultYaw: 0.85,
        phaseA: 'Глубокий заряд в приседе',
        phaseB: 'Взрывной прыжок и мягкое приземление!',
      );
    }
    if (low.contains('пистолет') ||
        low.contains('болгарск') ||
        low.contains('на одной ноге') ||
        low.contains('ласточк')) {
      return ChoreographySpec(
        motion: Motion3DType.pistolSingleLeg,
        prop: hasDumbbells ? Prop3D.dumbbells : Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 2050,
        defaultYaw: 0.82,
        phaseA: 'Баланс и опускание на опорной ноге',
        phaseB: 'Уверенный подъём без завала колена',
      );
    }
    if (low.contains('выпад') ||
        low.contains('сплит-присед') ||
        low.contains('зашагиван')) {
      return ChoreographySpec(
        motion: Motion3DType.lungeStandard,
        prop: hasDumbbells ? Prop3D.dumbbells : Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs},
        cycleMs: 1850,
        defaultYaw: 0.92,
        phaseA: 'Шаг и вертикальный спуск (90°/90°)',
        phaseB: 'Толчок передней пяткой в стойку',
      );
    }
    if (low.contains('присед') ||
        low.contains('трастер') ||
        low.contains('wall ball') ||
        low.contains('стульчик') ||
        low.contains('monster walk')) {
      return ChoreographySpec(
        motion: Motion3DType.squatStandard,
        prop: hasBarbell
            ? Prop3D.barbell
            : (hasDumbbells || low.contains('гоблет') || low.contains('трастер'))
                ? Prop3D.dumbbells
                : Prop3D.none,
        arena: arena,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1950,
        defaultYaw: 0.88,
        phaseA: 'Таз назад • Спина прямая (вдох)',
        phaseB: 'Мощный подъём через пятки (выдох)',
      );
    }

    // === 7. ТЯГИ, ПОДТЯГИВАНИЯ, БИЦЕПС, ГИРИ ===
    if (low.contains('верхнего блока')) {
      return const ChoreographySpec(
        motion: Motion3DType.strengthLatPulldown,
        prop: Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 2000,
        defaultYaw: 0.42,
        phaseA: 'Тяга широким хватом к верху груди',
        phaseB: 'Сведение лопаток и плавный возврат вверх',
      );
    }
    if (low.contains('подтягив') || low.contains('лазание по канату') || low.contains('подъём по канату')) {
      return const ChoreographySpec(
        motion: Motion3DType.pullupBar,
        prop: Prop3D.pullupBar,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 2050,
        defaultYaw: 0.45,
        phaseA: 'Тяга грудью к перекладине • Лопатки вниз',
        phaseB: 'Плавное опускание в полный вис',
      );
    }
    if (low.contains('становая') ||
        low.contains('румынск') ||
        low.contains('взятие на грудь') ||
        low.contains('рывок') ||
        low.contains('дьявольский')) {
      return ChoreographySpec(
        motion: Motion3DType.deadliftHinge,
        prop: hasBarbell ? Prop3D.barbell : Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 2050,
        defaultYaw: 0.96,
        phaseA: 'Отведение таза назад • Спина струна',
        phaseB: 'Мощное выпрямление за счёт ягодиц',
      );
    }
    if (low.contains('тяга') || low.contains('trx')) {
      return ChoreographySpec(
        motion: Motion3DType.bentOverRow,
        prop: hasBarbell ? Prop3D.barbell : Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.back, ActiveZone3D.arms},
        cycleMs: 1800,
        defaultYaw: 0.92,
        phaseA: 'Тяга локтей к поясу • Сведение лопаток',
        phaseB: 'Подконтрольное возвращение вниз',
      );
    }
    if (low.contains('бицепс') || low.contains('изометрия')) {
      return const ChoreographySpec(
        motion: Motion3DType.bicepCurl,
        prop: Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.arms},
        cycleMs: 1750,
        defaultYaw: 0.55,
        phaseA: 'Сгибание на бицепс • Локти прижаты',
        phaseB: 'Плавное разгибание без раскачки',
      );
    }
    if (low.contains('гир') ||
        low.contains('мах') ||
        low.contains('дровосек') ||
        low.contains('медбол') ||
        low.contains('кувалд')) {
      return ChoreographySpec(
        motion: Motion3DType.kettlebellSwing,
        prop: hasKettlebell ? Prop3D.kettlebell : Prop3D.dumbbells,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 1450,
        defaultYaw: 0.95,
        phaseA: 'Замах между ног • Прямая спина',
        phaseB: 'Взрывной импульс тазом вперёд!',
      );
    }

    // === 8. КОР, ПЛАНКА, ПРЕСС, ПОХОДКИ ===
    if (low.contains('боковая планка') || low.contains('васиштхасан')) {
      return ChoreographySpec(
        motion: Motion3DType.sidePlank,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.shoulders},
        cycleMs: 2200,
        defaultYaw: 0.28,
        phaseA: 'Удержание ровной боковой линии',
        phaseB: 'Таз высоко • Косые мышцы в работе',
      );
    }
    if (low.contains('скалолаз') ||
        low.contains('альпинист') ||
        low.contains('прыжки в планке') ||
        low.contains('смена ног из упора')) {
      return ChoreographySpec(
        motion: Motion3DType.mountainClimbers,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs},
        cycleMs: 1100,
        defaultYaw: 1.0,
        phaseA: 'Быстрый вынос колена к груди',
        phaseB: 'Смена ноги • Таз не подпрыгивает',
      );
    }
    if (low.contains('медвеж') ||
        low.contains('краб') ||
        low.contains('крокодил') ||
        low.contains('инчворм') ||
        low.contains('червячок')) {
      return ChoreographySpec(
        motion: Motion3DType.bearCrabCrawl,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.shoulders, ActiveZone3D.legs},
        cycleMs: 1700,
        defaultYaw: 0.95,
        phaseA: 'Координация руки и противоположной ноги',
        phaseB: 'Ровная спина • Стабильный корпус',
      );
    }
    if (low.contains('планк')) {
      return ChoreographySpec(
        motion: Motion3DType.plankHold,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.shoulders},
        cycleMs: 2000,
        defaultYaw: 1.02,
        phaseA: 'Тело — прямая струна • Пресс сжат',
        phaseB: 'Дыши ровно • Без прогиба в пояснице',
      );
    }
    if (low.contains('мёртвый жук') || low.contains('dead bug')) {
      return ChoreographySpec(
        motion: Motion3DType.deadBug,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core},
        cycleMs: 2600,
        defaultYaw: 0.94,
        phaseA: 'Поясница прижата к полу • Руки вверх, колени 90°',
        phaseB: 'Плавное вытяжение разноимённой руки и ноги!',
      );
    }
    if (low.contains('подъём ног в висе') ||
        low.contains('к перекладине') ||
        low.contains('toes-to-bar')) {
      return const ChoreographySpec(
        motion: Motion3DType.hangingLegRaise,
        prop: Prop3D.pullupBar,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.core, ActiveZone3D.arms},
        cycleMs: 2100,
        defaultYaw: 0.88,
        phaseA: 'Вис на турнике без раскачки • Плечи вниз',
        phaseB: 'Мощный подъём ног с подкручиванием таза!',
      );
    }
    if (low.contains('подъём прямых ног') ||
        low.contains('подъём ног лёжа') ||
        low.contains('ножниц')) {
      return ChoreographySpec(
        motion: Motion3DType.lyingLegRaise,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core, ActiveZone3D.legs},
        cycleMs: 2100,
        defaultYaw: 0.94,
        phaseA: 'Голова и поясница на коврике • Ноги вверх',
        phaseB: 'Плавное опускание без отрыва поясницы!',
      );
    }
    if (low.contains('русские скручиван')) {
      return ChoreographySpec(
        motion: Motion3DType.russianTwist,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core},
        cycleMs: 1650,
        defaultYaw: 0.42,
        phaseA: 'Отклони спину на 45° • Колени согнуты',
        phaseB: 'Скручивание плечами влево ↔ вправо!',
      );
    }
    if (low.contains('велосипед') ||
        low.contains('подъём ног') ||
        low.contains('v-складк') ||
        low.contains('складка v-up') ||
        low.contains('уголок') ||
        low.contains('поза лодки') ||
        low.contains('турецкий подъём')) {
      return ChoreographySpec(
        motion: Motion3DType.bicycleLegRaise,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core},
        cycleMs: 1500,
        defaultYaw: 0.92,
        phaseA: 'Работа ног и пресса • Поясница прижата',
        phaseB: 'Чёткий контроль без рывков шеей',
      );
    }
    if (low.contains('скручиван') ||
        low.contains('сит-ап') ||
        low.contains('подъём корпуса') ||
        low.contains('пресс') ||
        low.contains('колени к груди')) {
      return ChoreographySpec(
        motion: Motion3DType.crunchSitup,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.core},
        cycleMs: 1750,
        defaultYaw: 0.92,
        phaseA: 'Скручивание на выдохе • Лопатки вверх',
        phaseB: 'Плавный возврат на вдох',
      );
    }
    if (low.contains('супермен') ||
        low.contains('лодочк') ||
        low.contains('птица-собака') ||
        low.contains('мёртвый жук') ||
        low.contains('пловец') ||
        low.contains('арка') ||
        low.contains('саранч') ||
        low.contains('поза лука')) {
      return ChoreographySpec(
        motion: Motion3DType.supermanBirdDog,
        prop: Prop3D.mat,
        arena: arena,
        activeZones: {ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 2000,
        defaultYaw: 0.98,
        phaseA: 'Вытяжение рук и ног • Спина сильная',
        phaseB: 'Пауза в пике и плавный возврат',
      );
    }

    // === 9. КАРДИО, ГРЕБЛЯ, ВЕЛОТРЕНАЖЁР, КОНЬКОБЕЖЕЦ, СКАКАЛКА, КАНАТЫ ===
    if (low.contains('гребн') || low.contains('concept2')) {
      return const ChoreographySpec(
        motion: Motion3DType.cardioRowingMachine,
        prop: Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs, ActiveZone3D.arms},
        cycleMs: 1750,
        defaultYaw: 0.96,
        phaseA: 'Мощный толчок ногами • Прямая спина',
        phaseB: 'Доводка рукояти к нижним рёбрам и плавный откат',
      );
    }
    if (low.contains('велотренаж') || low.contains('airbike')) {
      return const ChoreographySpec(
        motion: Motion3DType.cardioAirBike,
        prop: Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.arms, ActiveZone3D.fullBody},
        cycleMs: 900,
        defaultYaw: 0.88,
        phaseA: 'Синхронная работа ногами и руками на пульсе!',
        phaseB: 'Ровный каденс и мощный ритм дыхания',
      );
    }
    if (low.contains('конькобеж')) {
      return const ChoreographySpec(
        motion: Motion3DType.cardioSkaterHops,
        prop: Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core},
        cycleMs: 1300,
        defaultYaw: 0.25,
        phaseA: 'Боковой прыжок • Задняя нога уходит крестом назад',
        phaseB: 'Мягкое приземление и взрывной толчок в другую сторону!',
      );
    }
    if (low.contains('скакалк') || low.contains('double unders')) {
      return const ChoreographySpec(
        motion: Motion3DType.cardioJacksRun,
        prop: Prop3D.jumpRope,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.fullBody},
        cycleMs: 780,
        defaultYaw: 0.55,
        phaseA: 'Лёгкий пружинистый прыжок на носках',
        phaseB: 'Вращение кистями • Локти у корпуса',
      );
    }
    if (low.contains('канат')) {
      return const ChoreographySpec(
        motion: Motion3DType.cardioJacksRun,
        prop: Prop3D.battleRopes,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.shoulders, ActiveZone3D.arms, ActiveZone3D.core},
        cycleMs: 880,
        defaultYaw: 0.65,
        phaseA: 'Мощная волна канатами в полуприседе',
        phaseB: 'Стабильный корпус • Ритмичное дыхание',
      );
    }
    if (sp.contains('кардио') ||
        sp.contains('hiit') ||
        low.contains('джампинг') ||
        low.contains('бег') ||
        low.contains('марш') ||
        low.contains('высоким коленом') ||
        low.contains('разгон пульса') ||
        low.contains('челнок-спринт') ||
        low.contains('shuttle') ||
        low.contains('конькобеж') ||
        low.contains('лыжник') ||
        low.contains('хайсман') ||
        low.contains('гребн') ||
        low.contains('велотренаж') ||
        low.contains('фермер') ||
        low.contains('на носки')) {
      return ChoreographySpec(
        motion: Motion3DType.cardioJacksRun,
        prop: low.contains('фермер') ? Prop3D.dumbbells : Prop3D.none,
        arena: Arena3D.gymFloor,
        activeZones: {ActiveZone3D.fullBody, ActiveZone3D.legs},
        cycleMs: 1050,
        defaultYaw: 0.45,
        phaseA: 'Высокий темп • Активная работа рук и ног',
        phaseB: 'Мягкая постановка стоп • Ровный ритм',
      );
    }

    // === 10. ЙОГА И РАСТЯЖКА ===
    if (low.contains('кошка')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaCatCow,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.core},
        cycleMs: 2600,
        defaultYaw: 1.05,
        phaseA: 'Вдох — мягкий прогиб, грудь вперёд',
        phaseB: 'Выдох — округление спины вверх',
      );
    }
    if (low.contains('собака мордой вниз')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaDownDog,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.legs},
        cycleMs: 2600,
        defaultYaw: 1.02,
        phaseA: 'Таз высоко вверх • Спина вытянута',
        phaseB: 'Пятки мягко тянутся к коврику',
      );
    }
    if (low.contains('ребёнк') ||
        low.contains('баласан') ||
        low.contains('кобр') ||
        low.contains('сфинкс') ||
        low.contains('щенк') ||
        low.contains('собака мордой вверх') ||
        low.contains('верблюд') ||
        low.contains('скорпион') ||
        low.contains('мфр')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaChildCobra,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.back, ActiveZone3D.shoulders},
        cycleMs: 2800,
        defaultYaw: 1.02,
        phaseA: 'Плавное раскрытие и вытяжение спины',
        phaseB: 'Глубокий выдох • Снятие напряжения',
      );
    }
    if (low.contains('сидя') ||
        low.contains('шпагат') ||
        low.contains('бабочк') ||
        low.contains('лягушк') ||
        low.contains('голуб') ||
        low.contains('четвёрк') ||
        low.contains('90/90') ||
        low.contains('задней поверхности') ||
        low.contains('книжка» лёжа') ||
        low.contains('берёзк') ||
        low.contains('ноги вверх')) {
      return const ChoreographySpec(
        motion: Motion3DType.seatedStretchSplit,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.back},
        cycleMs: 2800,
        defaultYaw: 0.78,
        phaseA: 'Плавный наклон на выдохе (без рывков)',
        phaseB: 'Приятное вытяжение 6 из 10',
      );
    }
    if (sp.contains('йога') ||
        low.contains('воин') ||
        low.contains('дерев') ||
        low.contains('орла') ||
        low.contains('треугольник') ||
        low.contains('полумесяц') ||
        low.contains('танцор') ||
        low.contains('сурья') ||
        low.contains('горы')) {
      return const ChoreographySpec(
        motion: Motion3DType.yogaWarriorTree,
        prop: Prop3D.mat,
        arena: Arena3D.yogaStudio,
        activeZones: {ActiveZone3D.legs, ActiveZone3D.core, ActiveZone3D.shoulders},
        cycleMs: 2700,
        defaultYaw: 0.52,
        phaseA: 'Выравнивание корпуса и баланс',
        phaseB: 'Глубокое ровное дыхание в асане',
      );
    }

    // Растяжка стоя / суставная разминка / заминка
    return ChoreographySpec(
      motion: Motion3DType.standingStretch,
      prop: Prop3D.mat,
      arena: arena,
      activeZones: const {ActiveZone3D.shoulders, ActiveZone3D.back, ActiveZone3D.legs},
      cycleMs: 2400,
      defaultYaw: 0.45,
      phaseA: 'Плавное вытяжение и раскрытие груди',
      phaseB: 'Спокойный длинный выдох',
    );
  }

  /// Вычисляет полную 3D-сцену (основной атлет + 3D спарринг-партнёр + точки контакта/стрелки)
  static Scene3DPose evaluateScene(Motion3DType motion, double t) {
    final extra = Extra3DChoreographies.evaluateScene(motion, t);
    if (extra != null) return extra;
    final stretchMore = StretchAndMore3DChoreographies.evaluateScene(motion, t);
    if (stretchMore != null) return stretchMore;
    return Scene3DPose(athlete: _evaluateSinglePose(motion, t));
  }

  /// Вычисляет точную 3D-позу 17 суставов основного атлета в момент фазы t (0.0 .. 1.0)
  static Skeleton3D evaluatePose(Motion3DType motion, double t) {
    return evaluateScene(motion, t).athlete;
  }

  static Skeleton3D _evaluateSinglePose(Motion3DType motion, double t) {
    final s = 0.5 - 0.5 * math.cos(t * math.pi * 2); // плавная волна 0→1→0
    final wave = math.sin(t * math.pi * 2); // -1..+1
    final alt = math.sin(t * math.pi * 2); // поочерёдно левая/правая

    switch (motion) {
      case Motion3DType.boxingStance:
        // Боевая стойка боксёра: пружинка на носках, кулаки плотно у подбородка
        final bounce = math.sin(t * math.pi * 4).abs() * 0.045;
        final shift = wave * 0.05;
        return Skeleton3D(
          pelvis: Vec3(shift, 0.90 + bounce, 0.0),
          chest: Vec3(shift, 1.32 + bounce, 0.03),
          neck: Vec3(shift, 1.46 + bounce, 0.05),
          head: Vec3(shift, 1.60 + bounce, 0.07),
          lShoulder: Vec3(-0.18 + shift, 1.38 + bounce, 0.14),
          rShoulder: Vec3(0.18 + shift, 1.36 + bounce, -0.08),
          lElbow: Vec3(-0.14 + shift, 1.15 + bounce, 0.28),
          rElbow: Vec3(0.20 + shift, 1.12 + bounce, 0.08),
          lWrist: Vec3(-0.08 + shift, 1.44 + bounce, 0.32),
          rWrist: Vec3(0.11 + shift, 1.47 + bounce, 0.20),
          lHip: Vec3(-0.12 + shift, 0.88 + bounce, 0.08),
          rHip: Vec3(0.12 + shift, 0.88 + bounce, -0.08),
          lKnee: Vec3(-0.15 + shift * 0.6, 0.48 + bounce * 0.6, 0.24),
          rKnee: Vec3(0.16 + shift * 0.6, 0.48 + bounce * 0.6, -0.14),
          lAnkle: Vec3(-0.16, 0.06 + bounce * 0.35, 0.26),
          rAnkle: Vec3(0.18, 0.06 + bounce * 0.35, -0.24),
          torsoYaw: -0.45,
        );

      case Motion3DType.boxingFootwork:
        // Челнок вперёд-назад в боевой стойке
        final stepZ = wave * 0.24;
        final hop = math.sin(t * math.pi * 4).abs() * 0.055;
        return Skeleton3D(
          pelvis: Vec3(0, 0.90 + hop, stepZ),
          chest: Vec3(0, 1.32 + hop, stepZ + 0.04),
          neck: Vec3(0, 1.46 + hop, stepZ + 0.06),
          head: Vec3(0, 1.60 + hop, stepZ + 0.08),
          lShoulder: Vec3(-0.18, 1.38 + hop, stepZ + 0.15),
          rShoulder: Vec3(0.18, 1.36 + hop, stepZ - 0.07),
          lElbow: Vec3(-0.14, 1.14 + hop, stepZ + 0.28),
          rElbow: Vec3(0.19, 1.12 + hop, stepZ + 0.08),
          lWrist: Vec3(-0.08, 1.44 + hop, stepZ + 0.33),
          rWrist: Vec3(0.11, 1.47 + hop, stepZ + 0.20),
          lHip: Vec3(-0.12, 0.88 + hop, stepZ + 0.08),
          rHip: Vec3(0.12, 0.88 + hop, stepZ - 0.08),
          lKnee: Vec3(-0.15, 0.48 + hop * 0.7, stepZ + 0.24),
          rKnee: Vec3(0.16, 0.48 + hop * 0.7, stepZ - 0.14),
          lAnkle: Vec3(-0.16, 0.05 + hop * 0.6, stepZ + 0.26),
          rAnkle: Vec3(0.18, 0.05 + hop * 0.6, stepZ - 0.24),
          torsoYaw: -0.45,
        );

      case Motion3DType.boxingJabCross:
        // Классическая двойка: фаза 0..0.5 = Левый джеб, фаза 0.5..1.0 = Правый кросс
        final jab = t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
        final cross = t >= 0.5 ? math.sin((t - 0.5) * 2 * math.pi) : 0.0;
        final twist = -0.42 - jab * 0.22 + cross * 0.65;
        final lHand = Vec3(-0.06, 1.43, 0.30 + jab * 0.52);
        final rHand = Vec3(0.11 - cross * 0.08, 1.45, 0.20 + cross * 0.62);
        final flash = jab > 0.82 || cross > 0.82;
        return Skeleton3D(
          pelvis: Vec3(0, 0.88, cross * 0.06),
          chest: Vec3(0, 1.31, 0.04 + cross * 0.08),
          neck: Vec3(0, 1.45, 0.06 + cross * 0.07),
          head: Vec3(0, 1.59, 0.08 + cross * 0.06),
          lShoulder: Vec3(-0.18, 1.37, 0.14 + jab * 0.12 - cross * 0.08),
          rShoulder: Vec3(0.18, 1.36, -0.06 + cross * 0.24),
          lElbow: Vec3(-0.14, 1.24 + jab * 0.15, 0.26 + jab * 0.28),
          rElbow: Vec3(0.19 - cross * 0.06, 1.18 + cross * 0.20, 0.10 + cross * 0.34),
          lWrist: lHand,
          rWrist: rHand,
          lHip: const Vec3(-0.12, 0.87, 0.08),
          rHip: const Vec3(0.12, 0.87, -0.08),
          lKnee: const Vec3(-0.15, 0.47, 0.24),
          rKnee: Vec3(0.14, 0.46, -0.12 + cross * 0.08),
          lAnkle: const Vec3(-0.16, 0.05, 0.26),
          rAnkle: Vec3(0.18, 0.05 + cross * 0.04, -0.24),
          torsoYaw: twist,
          impactFlash: flash,
          impactPos: jab > 0.82 ? lHand : (cross > 0.82 ? rHand : null),
        );

      case Motion3DType.boxingHooksUppercuts:
        // Левый хук (0..0.5) + Правый апперкот (0.5..1.0)
        final hook = t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
        final upper = t >= 0.5 ? math.sin((t - 0.5) * 2 * math.pi) : 0.0;
        final lHand = Vec3(-0.22 + hook * 0.34, 1.44, 0.26 + hook * 0.32);
        final rHand = Vec3(0.12 - upper * 0.08, 1.20 + upper * 0.38, 0.20 + upper * 0.36);
        return Skeleton3D(
          pelvis: Vec3(0, 0.86 - upper * 0.05, 0.02),
          chest: Vec3(0, 1.29 - upper * 0.04, 0.05),
          neck: Vec3(0, 1.43 - upper * 0.04, 0.07),
          head: Vec3(0, 1.57 - upper * 0.04, 0.08),
          lShoulder: Vec3(-0.18 + hook * 0.08, 1.35, 0.14 + hook * 0.08),
          rShoulder: Vec3(0.18 - upper * 0.05, 1.33, -0.04 + upper * 0.14),
          lElbow: Vec3(-0.34 + hook * 0.08, 1.38, 0.24 + hook * 0.20),
          rElbow: Vec3(0.22, 1.05 + upper * 0.14, 0.16 + upper * 0.20),
          lWrist: lHand,
          rWrist: rHand,
          lHip: const Vec3(-0.12, 0.85, 0.08),
          rHip: const Vec3(0.12, 0.85, -0.08),
          lKnee: const Vec3(-0.16, 0.45, 0.24),
          rKnee: const Vec3(0.16, 0.45, -0.14),
          lAnkle: const Vec3(-0.16, 0.05, 0.26),
          rAnkle: const Vec3(0.18, 0.05, -0.24),
          torsoYaw: -0.3 + hook * 0.55 - upper * 0.35,
          impactFlash: hook > 0.85 || upper > 0.85,
          impactPos: hook > 0.85 ? lHand : (upper > 0.85 ? rHand : null),
        );

      case Motion3DType.boxingDefense:
        // Уклоны влево/вправо + U-образный нырок
        final slipX = wave * 0.24;
        final dipY = (1.0 - wave.abs()) * 0.24;
        return Skeleton3D(
          pelvis: Vec3(slipX * 0.4, 0.88 - dipY * 0.7, 0),
          chest: Vec3(slipX * 0.85, 1.28 - dipY, 0.06),
          neck: Vec3(slipX, 1.41 - dipY, 0.08),
          head: Vec3(slipX * 1.1, 1.54 - dipY, 0.10),
          lShoulder: Vec3(-0.18 + slipX * 0.85, 1.34 - dipY, 0.14),
          rShoulder: Vec3(0.18 + slipX * 0.85, 1.34 - dipY, -0.04),
          lElbow: Vec3(-0.14 + slipX * 0.9, 1.12 - dipY, 0.26),
          rElbow: Vec3(0.18 + slipX * 0.9, 1.12 - dipY, 0.12),
          lWrist: Vec3(-0.08 + slipX, 1.40 - dipY, 0.30),
          rWrist: Vec3(0.10 + slipX, 1.42 - dipY, 0.22),
          lHip: Vec3(-0.13 + slipX * 0.3, 0.86 - dipY * 0.7, 0.06),
          rHip: Vec3(0.13 + slipX * 0.3, 0.86 - dipY * 0.7, -0.06),
          lKnee: Vec3(-0.17, 0.45 - dipY * 0.2, 0.24),
          rKnee: Vec3(0.17, 0.45 - dipY * 0.2, -0.14),
          lAnkle: const Vec3(-0.18, 0.05, 0.24),
          rAnkle: const Vec3(0.18, 0.05, -0.22),
          torsoYaw: slipX * 1.1,
        );

      case Motion3DType.mmaFrontKick:
        // Фронт-кик (Тип): вынос колена и толчок стопой вперёд
        final kick = s;
        final leanBack = kick * 0.14;
        final kickFoot = Vec3(0.10, 0.08 + kick * 1.02, -0.18 + kick * 0.96);
        return Skeleton3D(
          pelvis: Vec3(0, 0.92, -leanBack * 0.3),
          chest: Vec3(0, 1.34, -leanBack),
          neck: Vec3(0, 1.48, -leanBack * 1.1),
          head: Vec3(0, 1.62, -leanBack * 1.2),
          lShoulder: Vec3(-0.19, 1.38, -leanBack + 0.04),
          rShoulder: Vec3(0.19, 1.38, -leanBack - 0.04),
          lElbow: Vec3(-0.20, 1.16, 0.18 - leanBack),
          rElbow: Vec3(0.24, 1.16, 0.10 - leanBack),
          lWrist: Vec3(-0.10, 1.46, 0.22 - leanBack),
          rWrist: Vec3(0.14, 1.46, 0.18 - leanBack),
          lHip: const Vec3(-0.11, 0.90, 0.0),
          rHip: const Vec3(0.11, 0.90, 0.04),
          lKnee: const Vec3(-0.12, 0.48, 0.04),
          rKnee: Vec3(0.11, 0.50 + kick * 0.54, 0.05 + kick * 0.42),
          lAnkle: const Vec3(-0.12, 0.05, 0.0),
          rAnkle: kickFoot,
          impactFlash: kick > 0.88,
          impactPos: kick > 0.88 ? kickFoot : null,
        );

      case Motion3DType.mmaKick:
        // Круговой кик (мидл/хай-кик) с разворотом таза
        final k = s;
        final leanX = -k * 0.22;
        final foot = Vec3(0.16 + k * 0.48, 0.06 + k * 1.12, -0.18 + k * 0.62);
        return Skeleton3D(
          pelvis: Vec3(leanX * 0.4, 0.92, 0),
          chest: Vec3(leanX, 1.32 - k * 0.08, -k * 0.05),
          neck: Vec3(leanX * 1.2, 1.46 - k * 0.10, -k * 0.06),
          head: Vec3(leanX * 1.35, 1.60 - k * 0.12, -k * 0.06),
          lShoulder: Vec3(-0.18 + leanX, 1.36 - k * 0.06, 0.06),
          rShoulder: Vec3(0.18 + leanX, 1.34 - k * 0.08, -0.04),
          lElbow: Vec3(-0.22 + leanX, 1.18, 0.22),
          rElbow: Vec3(0.24 + leanX, 1.06 - k * 0.10, -0.10 - k * 0.16),
          lWrist: Vec3(-0.10 + leanX, 1.45, 0.26),
          rWrist: Vec3(0.22 + leanX, 1.22 - k * 0.28, -0.12 - k * 0.22),
          lHip: Vec3(-0.10 + leanX * 0.3, 0.90, 0),
          rHip: Vec3(0.12 + leanX * 0.3, 0.91 + k * 0.04, 0.04),
          lKnee: const Vec3(-0.11, 0.48, 0.02),
          rKnee: Vec3(0.15 + k * 0.24, 0.50 + k * 0.52, 0.0 + k * 0.36),
          lAnkle: const Vec3(-0.11, 0.05, 0),
          rAnkle: foot,
          torsoYaw: -k * 0.9,
          impactFlash: k > 0.88,
          impactPos: k > 0.88 ? foot : null,
        );

      case Motion3DType.mmaKneeElbow:
        // Удар коленом из клинча
        final k = s;
        final knee = Vec3(0.10, 0.48 + k * 0.64, 0.06 + k * 0.36);
        return Skeleton3D(
          pelvis: Vec3(0, 0.92, k * 0.06),
          chest: Vec3(0, 1.34, -k * 0.06),
          neck: Vec3(0, 1.48, -k * 0.08),
          head: Vec3(0, 1.62, -k * 0.08),
          lShoulder: const Vec3(-0.19, 1.38, 0.02),
          rShoulder: const Vec3(0.19, 1.38, 0.02),
          lElbow: Vec3(-0.18, 1.28 - k * 0.14, 0.28 - k * 0.06),
          rElbow: Vec3(0.18, 1.28 - k * 0.14, 0.28 - k * 0.06),
          lWrist: Vec3(-0.06, 1.44 - k * 0.22, 0.42 - k * 0.18),
          rWrist: Vec3(0.06, 1.44 - k * 0.22, 0.42 - k * 0.18),
          lHip: const Vec3(-0.11, 0.90, 0),
          rHip: const Vec3(0.11, 0.92, 0.05),
          lKnee: const Vec3(-0.12, 0.48, 0.03),
          rKnee: knee,
          lAnkle: Vec3(-0.12, 0.05 + k * 0.05, 0),
          rAnkle: Vec3(0.10, 0.06 + k * 0.44, -0.10 + k * 0.12),
          impactFlash: k > 0.86,
          impactPos: k > 0.86 ? knee : null,
        );

      case Motion3DType.mmaSprawl:
        // Спрол: из стойки в сброс бёдер к полу и обратно
        final drop = s;
        return Skeleton3D(
          pelvis: Vec3(0, 0.88 - drop * 0.68, -drop * 0.18),
          chest: Vec3(0, 1.30 - drop * 0.78, 0.06 + drop * 0.18),
          neck: Vec3(0, 1.44 - drop * 0.80, 0.08 + drop * 0.24),
          head: Vec3(0, 1.58 - drop * 0.80, 0.10 + drop * 0.30),
          lShoulder: Vec3(-0.20, 1.34 - drop * 0.80, 0.06 + drop * 0.22),
          rShoulder: Vec3(0.20, 1.34 - drop * 0.80, 0.06 + drop * 0.22),
          lElbow: Vec3(-0.22, 1.12 - drop * 0.82, 0.22 + drop * 0.12),
          rElbow: Vec3(0.22, 1.12 - drop * 0.82, 0.22 + drop * 0.12),
          lWrist: Vec3(-0.20, 1.34 - drop * 1.29, 0.28 + drop * 0.08),
          rWrist: Vec3(0.20, 1.34 - drop * 1.29, 0.28 + drop * 0.08),
          lHip: Vec3(-0.13, 0.86 - drop * 0.66, -drop * 0.20),
          rHip: Vec3(0.13, 0.86 - drop * 0.66, -drop * 0.20),
          lKnee: Vec3(-0.18 - drop * 0.10, 0.46 - drop * 0.34, 0.12 - drop * 0.62),
          rKnee: Vec3(0.18 + drop * 0.10, 0.46 - drop * 0.34, -0.10 - drop * 0.42),
          lAnkle: Vec3(-0.22 - drop * 0.14, 0.05, 0.14 - drop * 0.96),
          rAnkle: Vec3(0.22 + drop * 0.14, 0.05, -0.16 - drop * 0.74),
        );

      case Motion3DType.wrestlingStanceShot:
        // Борцовская стойка → смена уровня → проход в ноги
        final shot = s;
        return Skeleton3D(
          pelvis: Vec3(0, 0.78 - shot * 0.26, -0.06 + shot * 0.28),
          chest: Vec3(0, 1.14 - shot * 0.34, 0.14 + shot * 0.36),
          neck: Vec3(0, 1.26 - shot * 0.34, 0.22 + shot * 0.40),
          head: Vec3(0, 1.40 - shot * 0.32, 0.26 + shot * 0.42),
          lShoulder: Vec3(-0.20, 1.16 - shot * 0.34, 0.16 + shot * 0.36),
          rShoulder: Vec3(0.20, 1.16 - shot * 0.34, 0.12 + shot * 0.36),
          lElbow: Vec3(-0.22, 0.94 - shot * 0.30, 0.34 + shot * 0.42),
          rElbow: Vec3(0.22, 0.94 - shot * 0.30, 0.30 + shot * 0.42),
          lWrist: Vec3(-0.16, 0.96 - shot * 0.30, 0.50 + shot * 0.48),
          rWrist: Vec3(0.16, 0.96 - shot * 0.30, 0.48 + shot * 0.48),
          lHip: Vec3(-0.13, 0.76 - shot * 0.26, -0.02 + shot * 0.28),
          rHip: Vec3(0.13, 0.76 - shot * 0.26, -0.08 + shot * 0.24),
          lKnee: Vec3(-0.16, 0.40 - shot * 0.34, 0.20 + shot * 0.34),
          rKnee: Vec3(0.18, 0.40 - shot * 0.12, -0.14 + shot * 0.08),
          lAnkle: Vec3(-0.16, 0.05, 0.22 + shot * 0.06),
          rAnkle: Vec3(0.20, 0.05, -0.28 - shot * 0.10),
        );

      case Motion3DType.judoUchikomi:
        // Учи-коми дзюдо: тяга рукава/отворота + подворот бёдрами на 180°
        final turn = s;
        final yaw = turn * math.pi * 0.85;
        final drop = turn * 0.16;
        final raw = Skeleton3D(
          pelvis: Vec3(0, 0.88 - drop, 0),
          chest: Vec3(0, 1.30 - drop, 0.08 * turn),
          neck: Vec3(0, 1.44 - drop, 0.10 * turn),
          head: Vec3(0, 1.58 - drop, 0.12 * turn),
          lShoulder: Vec3(-0.20, 1.34 - drop, 0.06),
          rShoulder: Vec3(0.20, 1.34 - drop, 0.06),
          lElbow: Vec3(-0.22, 1.24 - drop, 0.30),
          rElbow: Vec3(0.22, 1.32 - drop, 0.28),
          lWrist: Vec3(-0.14, 1.32 - drop, 0.48),
          rWrist: Vec3(0.10, 1.48 - drop, 0.44),
          lHip: Vec3(-0.13, 0.86 - drop, 0),
          rHip: Vec3(0.13, 0.86 - drop, 0),
          lKnee: Vec3(-0.15, 0.44 - drop * 0.3, 0.14 + turn * 0.10),
          rKnee: Vec3(0.15, 0.44 - drop * 0.3, 0.10 + turn * 0.12),
          lAnkle: const Vec3(-0.16, 0.05, 0.06),
          rAnkle: const Vec3(0.16, 0.05, -0.06),
        );
        return _rotateSkeletonY(raw, yaw);

      case Motion3DType.judoGroundShrimp:
        // Креветка / уход тазом на татами (Нэ-вадза)
        final hipOut = s * 0.30;
        return Skeleton3D(
          pelvis: Vec3(-hipOut, 0.16, 0.05),
          chest: Vec3(0.08, 0.22, 0.44),
          neck: Vec3(0.10, 0.26, 0.56),
          head: Vec3(0.12, 0.30, 0.68),
          lShoulder: Vec3(-0.06, 0.32, 0.46),
          rShoulder: Vec3(0.18, 0.14, 0.42),
          lElbow: Vec3(-0.14, 0.42, 0.28),
          rElbow: Vec3(0.14, 0.24, 0.22),
          lWrist: Vec3(-0.08, 0.48, 0.12),
          rWrist: Vec3(0.06, 0.36, 0.10),
          lHip: Vec3(-hipOut - 0.05, 0.22, 0.02),
          rHip: Vec3(-hipOut + 0.06, 0.11, 0.02),
          lKnee: Vec3(-0.10, 0.36, -0.26),
          rKnee: Vec3(0.06, 0.24, -0.30),
          lAnkle: const Vec3(0.02, 0.06, -0.52),
          rAnkle: const Vec3(0.16, 0.05, -0.54),
        );

      case Motion3DType.wrestlingBridge:
        // Борцовский мост на ковре
        final arch = 0.25 + s * 0.38;
        return Skeleton3D(
          pelvis: Vec3(0, 0.16 + arch, 0.02),
          chest: Vec3(0, 0.18 + arch * 0.82, 0.36),
          neck: Vec3(0, 0.16 + arch * 0.42, 0.48),
          head: Vec3(0, 0.12, 0.58),
          lShoulder: Vec3(-0.19, 0.18 + arch * 0.78, 0.38),
          rShoulder: Vec3(0.19, 0.18 + arch * 0.78, 0.38),
          lElbow: Vec3(-0.24, 0.26 + arch * 0.3, 0.54),
          rElbow: Vec3(0.24, 0.26 + arch * 0.3, 0.54),
          lWrist: const Vec3(-0.22, 0.05, 0.64),
          rWrist: const Vec3(0.22, 0.05, 0.64),
          lHip: Vec3(-0.12, 0.16 + arch, -0.02),
          rHip: Vec3(0.12, 0.16 + arch, -0.02),
          lKnee: Vec3(-0.15, 0.36 + arch * 0.25, -0.34),
          rKnee: Vec3(0.15, 0.36 + arch * 0.25, -0.34),
          lAnkle: const Vec3(-0.16, 0.05, -0.46),
          rAnkle: const Vec3(0.16, 0.05, -0.46),
        );

      case Motion3DType.bearCrabCrawl:
        // Медвежья походка на 4 точках
        final stride = wave * 0.16;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.54, -0.26),
          chest: const Vec3(0, 0.52, 0.22),
          neck: const Vec3(0, 0.54, 0.36),
          head: const Vec3(0, 0.58, 0.48),
          lShoulder: const Vec3(-0.19, 0.50, 0.24),
          rShoulder: const Vec3(0.19, 0.50, 0.24),
          lElbow: Vec3(-0.20, 0.28, 0.24 + stride),
          rElbow: Vec3(0.20, 0.28, 0.24 - stride),
          lWrist: Vec3(-0.20, 0.05 + math.max(0, stride * 0.3), 0.26 + stride),
          rWrist: Vec3(0.20, 0.05 + math.max(0, -stride * 0.3), 0.26 - stride),
          lHip: const Vec3(-0.13, 0.52, -0.26),
          rHip: const Vec3(0.13, 0.52, -0.26),
          lKnee: Vec3(-0.15, 0.22, -0.24 - stride),
          rKnee: Vec3(0.15, 0.22, -0.24 + stride),
          lAnkle: Vec3(-0.15, 0.05 + math.max(0, -stride * 0.3), -0.42 - stride),
          rAnkle: Vec3(0.15, 0.05 + math.max(0, stride * 0.3), -0.42 + stride),
        );

      case Motion3DType.divePushup:
        // Нырки-отжимания (индийские): Собака мордой вниз → нырок → Кобра
        final downDog = const Skeleton3D(
          pelvis: Vec3(0, 0.88, -0.12),
          chest: Vec3(0, 0.54, 0.24),
          neck: Vec3(0, 0.46, 0.34),
          head: Vec3(0, 0.38, 0.42),
          lShoulder: Vec3(-0.20, 0.52, 0.26),
          rShoulder: Vec3(0.20, 0.52, 0.26),
          lElbow: Vec3(-0.21, 0.28, 0.44),
          rElbow: Vec3(0.21, 0.28, 0.44),
          lWrist: Vec3(-0.22, 0.05, 0.60),
          rWrist: Vec3(0.22, 0.05, 0.60),
          lHip: Vec3(-0.13, 0.86, -0.14),
          rHip: Vec3(0.13, 0.86, -0.14),
          lKnee: Vec3(-0.14, 0.46, -0.42),
          rKnee: Vec3(0.14, 0.46, -0.42),
          lAnkle: Vec3(-0.15, 0.05, -0.66),
          rAnkle: Vec3(0.15, 0.05, -0.66),
        );
        final cobra = const Skeleton3D(
          pelvis: Vec3(0, 0.16, -0.05),
          chest: Vec3(0, 0.52, 0.32),
          neck: Vec3(0, 0.66, 0.38),
          head: Vec3(0, 0.80, 0.40),
          lShoulder: Vec3(-0.20, 0.52, 0.34),
          rShoulder: Vec3(0.20, 0.52, 0.34),
          lElbow: Vec3(-0.22, 0.28, 0.44),
          rElbow: Vec3(0.22, 0.28, 0.44),
          lWrist: Vec3(-0.22, 0.05, 0.52),
          rWrist: Vec3(0.22, 0.05, 0.52),
          lHip: Vec3(-0.13, 0.16, -0.08),
          rHip: Vec3(0.13, 0.16, -0.08),
          lKnee: Vec3(-0.14, 0.10, -0.42),
          rKnee: Vec3(0.14, 0.10, -0.42),
          lAnkle: Vec3(-0.15, 0.05, -0.74),
          rAnkle: Vec3(0.15, 0.05, -0.74),
        );
        return Skeleton3D.lerp(downDog, cobra, s);

      case Motion3DType.pushupStandard:
        // Классические отжимания в 3D: ровное тело, локти под 45°
        final d = s;
        final chestY = 0.54 - d * 0.30;
        final pelvisY = 0.38 - d * 0.16;
        return Skeleton3D(
          pelvis: Vec3(0, pelvisY, -0.14),
          chest: Vec3(0, chestY, 0.34),
          neck: Vec3(0, chestY + 0.06, 0.48),
          head: Vec3(0, chestY + 0.10, 0.62),
          lShoulder: Vec3(-0.21, chestY, 0.36),
          rShoulder: Vec3(0.21, chestY, 0.36),
          lElbow: Vec3(-0.26 - d * 0.10, 0.28 - d * 0.06, 0.34 - d * 0.12),
          rElbow: Vec3(0.26 + d * 0.10, 0.28 - d * 0.06, 0.34 - d * 0.12),
          lWrist: const Vec3(-0.25, 0.05, 0.38),
          rWrist: const Vec3(0.25, 0.05, 0.38),
          lHip: Vec3(-0.12, pelvisY, -0.16),
          rHip: Vec3(0.12, pelvisY, -0.16),
          lKnee: Vec3(-0.13, 0.21 - d * 0.08, -0.48),
          rKnee: Vec3(0.13, 0.21 - d * 0.08, -0.48),
          lAnkle: const Vec3(-0.14, 0.05, -0.78),
          rAnkle: const Vec3(0.14, 0.05, -0.78),
        );

      case Motion3DType.pikeHandstandPushup:
        // Отжимания «Уголком» (Pike Push-up)
        final d = s;
        return Skeleton3D(
          pelvis: Vec3(0, 0.94 - d * 0.08, -0.06),
          chest: Vec3(0, 0.56 - d * 0.24, 0.24 + d * 0.12),
          neck: Vec3(0, 0.44 - d * 0.24, 0.32 + d * 0.14),
          head: Vec3(0, 0.34 - d * 0.22, 0.38 + d * 0.16),
          lShoulder: Vec3(-0.20, 0.54 - d * 0.24, 0.26 + d * 0.10),
          rShoulder: Vec3(0.20, 0.54 - d * 0.24, 0.26 + d * 0.10),
          lElbow: Vec3(-0.26 - d * 0.08, 0.28 - d * 0.04, 0.36 - d * 0.04),
          rElbow: Vec3(0.26 + d * 0.08, 0.28 - d * 0.04, 0.36 - d * 0.04),
          lWrist: const Vec3(-0.24, 0.05, 0.44),
          rWrist: const Vec3(0.24, 0.05, 0.44),
          lHip: Vec3(-0.13, 0.92 - d * 0.08, -0.08),
          rHip: Vec3(0.13, 0.92 - d * 0.08, -0.08),
          lKnee: const Vec3(-0.15, 0.48, -0.34),
          rKnee: const Vec3(0.15, 0.48, -0.34),
          lAnkle: const Vec3(-0.15, 0.05, -0.56),
          rAnkle: const Vec3(0.15, 0.05, -0.56),
        );

      case Motion3DType.dipsBenchBars:
        // Обратные отжимания на трицепс от скамьи / брусьев
        final d = s;
        final drop = d * 0.28;
        return Skeleton3D(
          pelvis: Vec3(0, 0.54 - drop, 0.18),
          chest: Vec3(0, 0.92 - drop, 0.06),
          neck: Vec3(0, 1.06 - drop, 0.05),
          head: Vec3(0, 1.20 - drop, 0.06),
          lShoulder: Vec3(-0.21, 0.92 - drop, 0.04),
          rShoulder: Vec3(0.21, 0.92 - drop, 0.04),
          lElbow: Vec3(-0.23, 0.72 - drop * 0.4, -0.18 - d * 0.10),
          rElbow: Vec3(0.23, 0.72 - drop * 0.4, -0.18 - d * 0.10),
          lWrist: const Vec3(-0.22, 0.54, -0.16),
          rWrist: const Vec3(0.22, 0.54, -0.16),
          lHip: Vec3(-0.12, 0.52 - drop, 0.20),
          rHip: Vec3(0.12, 0.52 - drop, 0.20),
          lKnee: Vec3(-0.13, 0.42 - drop * 0.4, 0.52),
          rKnee: Vec3(0.13, 0.42 - drop * 0.4, 0.52),
          lAnkle: const Vec3(-0.13, 0.05, 0.72),
          rAnkle: const Vec3(0.13, 0.05, 0.72),
        );

      case Motion3DType.squatStandard:
        // Классический глубокий присед с ровной спиной
        final d = s;
        final drop = d * 0.42;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 - drop, -d * 0.26),
          chest: Vec3(0, 1.34 - drop * 0.96, d * 0.06),
          neck: Vec3(0, 1.48 - drop * 0.96, d * 0.09),
          head: Vec3(0, 1.62 - drop * 0.96, d * 0.11),
          lShoulder: Vec3(-0.20, 1.36 - drop * 0.96, d * 0.06),
          rShoulder: Vec3(0.20, 1.36 - drop * 0.96, d * 0.06),
          lElbow: Vec3(-0.22, 1.18 - drop * 0.82, 0.18 + d * 0.22),
          rElbow: Vec3(0.22, 1.18 - drop * 0.82, 0.18 + d * 0.22),
          lWrist: Vec3(-0.18, 1.24 - drop * 0.72, 0.26 + d * 0.34),
          rWrist: Vec3(0.18, 1.24 - drop * 0.72, 0.26 + d * 0.34),
          lHip: Vec3(-0.14, 0.90 - drop, -d * 0.26),
          rHip: Vec3(0.14, 0.90 - drop, -d * 0.26),
          lKnee: Vec3(-0.19 - d * 0.04, 0.48 - drop * 0.06, 0.04 + d * 0.22),
          rKnee: Vec3(0.19 + d * 0.04, 0.48 - drop * 0.06, 0.04 + d * 0.22),
          lAnkle: const Vec3(-0.18, 0.05, 0),
          rAnkle: const Vec3(0.18, 0.05, 0),
        );

      case Motion3DType.squatJump:
        // Присед + взрывной прыжок вверх
        final jump = t > 0.55 ? math.sin((t - 0.55) / 0.45 * math.pi) : 0.0;
        final sq = t <= 0.55 ? math.sin(t / 0.55 * math.pi) : 0.0;
        final dy = -sq * 0.38 + jump * 0.36;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 + dy, -sq * 0.24),
          chest: Vec3(0, 1.34 + dy, sq * 0.08),
          neck: Vec3(0, 1.48 + dy, sq * 0.10),
          head: Vec3(0, 1.62 + dy, sq * 0.12),
          lShoulder: Vec3(-0.20, 1.36 + dy, sq * 0.06),
          rShoulder: Vec3(0.20, 1.36 + dy, sq * 0.06),
          lElbow: Vec3(-0.24, 1.12 + dy + jump * 0.36, -sq * 0.18 + jump * 0.10),
          rElbow: Vec3(0.24, 1.12 + dy + jump * 0.36, -sq * 0.18 + jump * 0.10),
          lWrist: Vec3(-0.22, 0.94 + dy + jump * 0.72, -sq * 0.28 + jump * 0.12),
          rWrist: Vec3(0.22, 0.94 + dy + jump * 0.72, -sq * 0.28 + jump * 0.12),
          lHip: Vec3(-0.13, 0.90 + dy, -sq * 0.24),
          rHip: Vec3(0.13, 0.90 + dy, -sq * 0.24),
          lKnee: Vec3(-0.18, 0.48 + jump * 0.36, sq * 0.22),
          rKnee: Vec3(0.18, 0.48 + jump * 0.36, sq * 0.22),
          lAnkle: Vec3(-0.17, 0.05 + jump * 0.34, 0),
          rAnkle: Vec3(0.17, 0.05 + jump * 0.34, 0),
        );

      case Motion3DType.pistolSingleLeg:
        // Присед «Пистолетик» на одной ноге
        final d = s;
        final drop = d * 0.44;
        return Skeleton3D(
          pelvis: Vec3(-0.04, 0.92 - drop, -d * 0.22),
          chest: Vec3(-0.04, 1.34 - drop * 0.95, d * 0.08),
          neck: Vec3(-0.04, 1.48 - drop * 0.95, d * 0.12),
          head: Vec3(-0.04, 1.62 - drop * 0.95, d * 0.14),
          lShoulder: Vec3(-0.22, 1.36 - drop * 0.95, d * 0.08),
          rShoulder: Vec3(0.16, 1.36 - drop * 0.95, d * 0.08),
          lElbow: Vec3(-0.22, 1.24 - drop * 0.9, 0.24 + d * 0.20),
          rElbow: Vec3(0.16, 1.24 - drop * 0.9, 0.24 + d * 0.20),
          lWrist: Vec3(-0.18, 1.26 - drop * 0.85, 0.44 + d * 0.24),
          rWrist: Vec3(0.14, 1.26 - drop * 0.85, 0.44 + d * 0.24),
          lHip: Vec3(-0.13, 0.90 - drop, -d * 0.22),
          rHip: Vec3(0.08, 0.90 - drop, -d * 0.18),
          lKnee: Vec3(-0.14, 0.48 - drop * 0.08, 0.04 + d * 0.20),
          rKnee: Vec3(0.10, 0.52 - drop * 0.32, 0.16 + d * 0.28),
          lAnkle: const Vec3(-0.14, 0.05, 0),
          rAnkle: Vec3(0.10, 0.22 + d * 0.16, 0.34 + d * 0.46),
        );

      case Motion3DType.lungeStandard:
        // Выпад вперёд (90°/90°)
        final d = s;
        final drop = d * 0.34;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 - drop, 0),
          chest: Vec3(0, 1.35 - drop, 0.04),
          neck: Vec3(0, 1.49 - drop, 0.05),
          head: Vec3(0, 1.63 - drop, 0.06),
          lShoulder: Vec3(-0.20, 1.37 - drop, 0.04),
          rShoulder: Vec3(0.20, 1.37 - drop, 0.04),
          lElbow: Vec3(-0.24, 1.10 - drop, 0.02),
          rElbow: Vec3(0.24, 1.10 - drop, 0.02),
          lWrist: Vec3(-0.20, 0.88 - drop, 0.06),
          rWrist: Vec3(0.20, 0.88 - drop, 0.06),
          lHip: Vec3(-0.12, 0.90 - drop, 0.04),
          rHip: Vec3(0.12, 0.90 - drop, -0.04),
          lKnee: Vec3(-0.14, 0.50 - drop * 0.12, 0.38 + d * 0.06),
          rKnee: Vec3(0.14, 0.46 - drop * 0.92, -0.22 - d * 0.08),
          lAnkle: const Vec3(-0.14, 0.05, 0.44),
          rAnkle: const Vec3(0.14, 0.07, -0.52),
        );

      case Motion3DType.benchPress:
        // Жим лёжа на скамье
        final press = s;
        final hY = 0.56 + press * 0.40;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.46, -0.14),
          chest: const Vec3(0, 0.48, 0.30),
          neck: const Vec3(0, 0.48, 0.44),
          head: const Vec3(0, 0.50, 0.56),
          lShoulder: const Vec3(-0.22, 0.46, 0.32),
          rShoulder: const Vec3(0.22, 0.46, 0.32),
          lElbow: Vec3(-0.34 + press * 0.06, 0.42 + press * 0.30, 0.28),
          rElbow: Vec3(0.34 - press * 0.06, 0.42 + press * 0.30, 0.28),
          lWrist: Vec3(-0.30, hY, 0.30),
          rWrist: Vec3(0.30, hY, 0.30),
          lHip: const Vec3(-0.13, 0.45, -0.16),
          rHip: const Vec3(0.13, 0.45, -0.16),
          lKnee: const Vec3(-0.18, 0.44, -0.54),
          rKnee: const Vec3(0.18, 0.44, -0.54),
          lAnkle: const Vec3(-0.20, 0.05, -0.58),
          rAnkle: const Vec3(0.20, 0.05, -0.58),
        );

      case Motion3DType.overheadPress:
        // Армейский жим гантелей вверх
        final p = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.92, 0),
          chest: const Vec3(0, 1.35, 0),
          neck: const Vec3(0, 1.49, 0),
          head: const Vec3(0, 1.63, 0),
          lShoulder: const Vec3(-0.21, 1.37, 0),
          rShoulder: const Vec3(0.21, 1.37, 0),
          lElbow: Vec3(-0.34 + p * 0.08, 1.24 + p * 0.36, 0.06),
          rElbow: Vec3(0.34 - p * 0.08, 1.24 + p * 0.36, 0.06),
          lWrist: Vec3(-0.28 + p * 0.04, 1.44 + p * 0.46, 0.06),
          rWrist: Vec3(0.28 - p * 0.04, 1.44 + p * 0.46, 0.06),
          lHip: const Vec3(-0.13, 0.90, 0),
          rHip: const Vec3(0.13, 0.90, 0),
          lKnee: const Vec3(-0.14, 0.48, 0.02),
          rKnee: const Vec3(0.14, 0.48, 0.02),
          lAnkle: const Vec3(-0.15, 0.05, 0),
          rAnkle: const Vec3(0.15, 0.05, 0),
        );

      case Motion3DType.deadliftHinge:
        // Становая / румынская тяга с прямой спиной
        final h = s;
        final chestY = 1.34 - h * 0.42;
        final chestZ = h * 0.38;
        final barY = 0.82 - h * 0.48;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 - h * 0.14, -h * 0.24),
          chest: Vec3(0, chestY, chestZ),
          neck: Vec3(0, chestY + 0.12 - h * 0.08, chestZ + 0.08 + h * 0.06),
          head: Vec3(0, chestY + 0.24 - h * 0.14, chestZ + 0.14 + h * 0.10),
          lShoulder: Vec3(-0.21, chestY, chestZ),
          rShoulder: Vec3(0.21, chestY, chestZ),
          lElbow: Vec3(-0.22, (chestY + barY) / 2, chestZ * 0.75 + 0.06),
          rElbow: Vec3(0.22, (chestY + barY) / 2, chestZ * 0.75 + 0.06),
          lWrist: Vec3(-0.22, barY, 0.16),
          rWrist: Vec3(0.22, barY, 0.16),
          lHip: Vec3(-0.13, 0.90 - h * 0.14, -h * 0.24),
          rHip: Vec3(0.13, 0.90 - h * 0.14, -h * 0.24),
          lKnee: Vec3(-0.14, 0.47, 0.02 + h * 0.08),
          rKnee: Vec3(0.14, 0.47, 0.02 + h * 0.08),
          lAnkle: const Vec3(-0.15, 0.05, 0),
          rAnkle: const Vec3(0.15, 0.05, 0),
        );

      case Motion3DType.bentOverRow:
        // Тяга в наклоне к поясу
        final pull = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.82, -0.22),
          chest: const Vec3(0, 1.06, 0.24),
          neck: const Vec3(0, 1.14, 0.36),
          head: const Vec3(0, 1.22, 0.46),
          lShoulder: const Vec3(-0.21, 1.06, 0.24),
          rShoulder: const Vec3(0.21, 1.06, 0.24),
          lElbow: Vec3(-0.24, 0.80 + pull * 0.32, 0.24 - pull * 0.24),
          rElbow: Vec3(0.24, 0.80 + pull * 0.32, 0.24 - pull * 0.24),
          lWrist: Vec3(-0.22, 0.54 + pull * 0.34, 0.26 - pull * 0.18),
          rWrist: Vec3(0.22, 0.54 + pull * 0.34, 0.26 - pull * 0.18),
          lHip: const Vec3(-0.13, 0.80, -0.22),
          rHip: const Vec3(0.13, 0.80, -0.22),
          lKnee: const Vec3(-0.15, 0.45, 0.04),
          rKnee: const Vec3(0.15, 0.45, 0.04),
          lAnkle: const Vec3(-0.16, 0.05, 0),
          rAnkle: const Vec3(0.16, 0.05, 0),
        );

      case Motion3DType.pullupBar:
        // Подтягивания на турнике (перекладина на Y = 2.02)
        final up = s * 0.42;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 + up, 0),
          chest: Vec3(0, 1.34 + up, 0.02),
          neck: Vec3(0, 1.48 + up, 0.02),
          head: Vec3(0, 1.62 + up, 0.02),
          lShoulder: Vec3(-0.21, 1.38 + up, 0),
          rShoulder: Vec3(0.21, 1.38 + up, 0),
          lElbow: Vec3(-0.34 - s * 0.08, 1.72 + up * 0.2, 0.04),
          rElbow: Vec3(0.34 + s * 0.08, 1.72 + up * 0.2, 0.04),
          lWrist: const Vec3(-0.34, 2.00, 0),
          rWrist: const Vec3(0.34, 2.00, 0),
          lHip: Vec3(-0.12, 0.90 + up, 0),
          rHip: Vec3(0.12, 0.90 + up, 0),
          lKnee: Vec3(-0.12, 0.48 + up, -0.06),
          rKnee: Vec3(0.12, 0.48 + up, -0.06),
          lAnkle: Vec3(-0.10, 0.12 + up, -0.22),
          rAnkle: Vec3(0.10, 0.12 + up, -0.22),
        );

      case Motion3DType.bicepCurl:
        // Сгибание рук с гантелями на бицепс
        final c = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.92, 0),
          chest: const Vec3(0, 1.35, 0),
          neck: const Vec3(0, 1.49, 0),
          head: const Vec3(0, 1.63, 0),
          lShoulder: const Vec3(-0.21, 1.37, 0),
          rShoulder: const Vec3(0.21, 1.37, 0),
          lElbow: const Vec3(-0.22, 1.06, 0.04),
          rElbow: const Vec3(0.22, 1.06, 0.04),
          lWrist: Vec3(-0.21, 0.78 + c * 0.56, 0.08 + math.sin(c * math.pi) * 0.22),
          rWrist: Vec3(0.21, 0.78 + c * 0.56, 0.08 + math.sin(c * math.pi) * 0.22),
          lHip: const Vec3(-0.13, 0.90, 0),
          rHip: const Vec3(0.13, 0.90, 0),
          lKnee: const Vec3(-0.14, 0.48, 0.02),
          rKnee: const Vec3(0.14, 0.48, 0.02),
          lAnkle: const Vec3(-0.15, 0.05, 0),
          rAnkle: const Vec3(0.15, 0.05, 0),
        );

      case Motion3DType.kettlebellSwing:
        // Взрывные махи гирей
        final sw = s;
        final hinge = 1.0 - sw;
        final kbY = 0.48 + sw * 0.84;
        final kbZ = -0.10 + sw * 0.78;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 - hinge * 0.14, -hinge * 0.24),
          chest: Vec3(0, 1.34 - hinge * 0.28, hinge * 0.24),
          neck: Vec3(0, 1.48 - hinge * 0.30, hinge * 0.30),
          head: Vec3(0, 1.62 - hinge * 0.32, hinge * 0.34),
          lShoulder: Vec3(-0.20, 1.35 - hinge * 0.28, hinge * 0.24),
          rShoulder: Vec3(0.20, 1.35 - hinge * 0.28, hinge * 0.24),
          lElbow: Vec3(-0.14, (1.30 - hinge * 0.28 + kbY) / 2, (hinge * 0.2 + kbZ) / 2),
          rElbow: Vec3(0.14, (1.30 - hinge * 0.28 + kbY) / 2, (hinge * 0.2 + kbZ) / 2),
          lWrist: Vec3(-0.05, kbY, kbZ),
          rWrist: Vec3(0.05, kbY, kbZ),
          lHip: Vec3(-0.14, 0.90 - hinge * 0.14, -hinge * 0.24),
          rHip: Vec3(0.14, 0.90 - hinge * 0.14, -hinge * 0.24),
          lKnee: Vec3(-0.17, 0.47, 0.04 + hinge * 0.06),
          rKnee: Vec3(0.17, 0.47, 0.04 + hinge * 0.06),
          lAnkle: const Vec3(-0.18, 0.05, 0),
          rAnkle: const Vec3(0.18, 0.05, 0),
        );

      case Motion3DType.gluteBridge:
        // Ягодичный мост лёжа на коврике
        final lift = s * 0.34;
        return Skeleton3D(
          pelvis: Vec3(0, 0.12 + lift, -0.04),
          chest: const Vec3(0, 0.13, 0.38),
          neck: const Vec3(0, 0.13, 0.50),
          head: const Vec3(0, 0.14, 0.62),
          lShoulder: const Vec3(-0.20, 0.13, 0.40),
          rShoulder: const Vec3(0.20, 0.13, 0.40),
          lElbow: const Vec3(-0.26, 0.08, 0.16),
          rElbow: const Vec3(0.26, 0.08, 0.16),
          lWrist: const Vec3(-0.26, 0.06, -0.06),
          rWrist: const Vec3(0.26, 0.06, -0.06),
          lHip: Vec3(-0.13, 0.12 + lift, -0.06),
          rHip: Vec3(0.13, 0.12 + lift, -0.06),
          lKnee: Vec3(-0.14, 0.40 + lift * 0.2, -0.38),
          rKnee: Vec3(0.14, 0.40 + lift * 0.2, -0.38),
          lAnkle: const Vec3(-0.15, 0.05, -0.50),
          rAnkle: const Vec3(0.15, 0.05, -0.50),
        );

      case Motion3DType.plankHold:
        // Планка с мягким касанием плеча / ровная статика
        final tapL = t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
        final breathe = math.sin(t * math.pi * 2) * 0.015;
        return Skeleton3D(
          pelvis: Vec3(0, 0.34 + breathe, -0.14),
          chest: Vec3(0, 0.46 + breathe, 0.34),
          neck: Vec3(0, 0.48 + breathe, 0.48),
          head: Vec3(0, 0.50 + breathe, 0.62),
          lShoulder: Vec3(-0.20, 0.44 + breathe, 0.36),
          rShoulder: Vec3(0.20, 0.44 + breathe, 0.36),
          lElbow: Vec3(-0.22 + tapL * 0.14, 0.22 + tapL * 0.14, 0.36),
          rElbow: const Vec3(0.22, 0.22, 0.36),
          lWrist: Vec3(-0.22 + tapL * 0.34, 0.05 + tapL * 0.36, 0.38),
          rWrist: const Vec3(0.22, 0.05, 0.38),
          lHip: Vec3(-0.12, 0.33 + breathe, -0.16),
          rHip: Vec3(0.12, 0.33 + breathe, -0.16),
          lKnee: const Vec3(-0.13, 0.19, -0.48),
          rKnee: const Vec3(0.13, 0.19, -0.48),
          lAnkle: const Vec3(-0.14, 0.05, -0.78),
          rAnkle: const Vec3(0.14, 0.05, -0.78),
        );

      case Motion3DType.sidePlank:
        // Боковая планка с подъёмом таза
        final lift = s * 0.12;
        return Skeleton3D(
          pelvis: Vec3(0, 0.32 + lift, 0),
          chest: Vec3(-0.42, 0.44 + lift * 0.6, 0),
          neck: Vec3(-0.56, 0.48 + lift * 0.5, 0),
          head: Vec3(-0.68, 0.52 + lift * 0.4, 0),
          lShoulder: Vec3(-0.42, 0.34 + lift * 0.5, 0),
          rShoulder: Vec3(-0.42, 0.60 + lift * 0.7, 0),
          lElbow: const Vec3(-0.44, 0.08, 0),
          rElbow: Vec3(-0.42, 0.88 + lift * 0.7, 0),
          lWrist: const Vec3(-0.44, 0.06, 0.22),
          rWrist: Vec3(-0.42, 1.14 + lift * 0.7, 0),
          lHip: Vec3(0, 0.24 + lift, 0),
          rHip: Vec3(0, 0.42 + lift, 0),
          lKnee: Vec3(0.36, 0.16 + lift * 0.4, 0),
          rKnee: Vec3(0.36, 0.26 + lift * 0.4, 0),
          lAnkle: const Vec3(0.72, 0.06, 0),
          rAnkle: const Vec3(0.72, 0.12, 0),
        );

      case Motion3DType.mountainClimbers:
        // Скалолаз (альпинист) в высоком темпе
        final lDrive = math.max(0.0, alt);
        final rDrive = math.max(0.0, -alt);
        return Skeleton3D(
          pelvis: const Vec3(0, 0.42, -0.14),
          chest: const Vec3(0, 0.54, 0.34),
          neck: const Vec3(0, 0.58, 0.48),
          head: const Vec3(0, 0.62, 0.60),
          lShoulder: const Vec3(-0.20, 0.54, 0.36),
          rShoulder: const Vec3(0.20, 0.54, 0.36),
          lElbow: const Vec3(-0.21, 0.30, 0.38),
          rElbow: const Vec3(0.21, 0.30, 0.38),
          lWrist: const Vec3(-0.21, 0.05, 0.40),
          rWrist: const Vec3(0.21, 0.05, 0.40),
          lHip: const Vec3(-0.12, 0.41, -0.16),
          rHip: const Vec3(0.12, 0.41, -0.16),
          lKnee: Vec3(-0.14, 0.20 + lDrive * 0.12, -0.46 + lDrive * 0.62),
          rKnee: Vec3(0.14, 0.20 + rDrive * 0.12, -0.46 + rDrive * 0.62),
          lAnkle: Vec3(-0.14, 0.05 + lDrive * 0.08, -0.78 + lDrive * 0.44),
          rAnkle: Vec3(0.14, 0.05 + rDrive * 0.08, -0.78 + rDrive * 0.44),
        );

      case Motion3DType.crunchSitup:
        // Скручивания / сит-апы на коврике
        final up = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.12, -0.04),
          chest: Vec3(0, 0.14 + up * 0.38, 0.38 - up * 0.20),
          neck: Vec3(0, 0.16 + up * 0.48, 0.50 - up * 0.24),
          head: Vec3(0, 0.20 + up * 0.56, 0.60 - up * 0.26),
          lShoulder: Vec3(-0.20, 0.15 + up * 0.38, 0.40 - up * 0.20),
          rShoulder: Vec3(0.20, 0.15 + up * 0.38, 0.40 - up * 0.20),
          lElbow: Vec3(-0.30, 0.22 + up * 0.46, 0.44 - up * 0.30),
          rElbow: Vec3(0.30, 0.22 + up * 0.46, 0.44 - up * 0.30),
          lWrist: Vec3(-0.16, 0.22 + up * 0.54, 0.54 - up * 0.28),
          rWrist: Vec3(0.16, 0.22 + up * 0.54, 0.54 - up * 0.28),
          lHip: const Vec3(-0.13, 0.12, -0.06),
          rHip: const Vec3(0.13, 0.12, -0.06),
          lKnee: const Vec3(-0.15, 0.40, -0.36),
          rKnee: const Vec3(0.15, 0.40, -0.36),
          lAnkle: const Vec3(-0.15, 0.05, -0.54),
          rAnkle: const Vec3(0.15, 0.05, -0.54),
        );

      case Motion3DType.deadBug:
        // Мёртвый жук (Dead Bug): голова и поясница ПЛОТНО на коврике,
        // руки вверх к потолку, колени 90°, поочерёдное вытяжение правой руки + левой ноги и наоборот!
        final extR = math.max(0.0, alt); // правая рука назад + левая нога вперёд
        final extL = math.max(0.0, -alt); // левая рука назад + правая нога вперёд
        return Skeleton3D(
          pelvis: const Vec3(0, 0.11, -0.04),
          chest: const Vec3(0, 0.12, 0.36),
          neck: const Vec3(0, 0.13, 0.48),
          head: const Vec3(0, 0.16, 0.60),
          lShoulder: const Vec3(-0.20, 0.13, 0.36),
          rShoulder: const Vec3(0.20, 0.13, 0.36),
          lElbow: Vec3(-0.20, 0.40 - extL * 0.24, 0.36 + extL * 0.28),
          rElbow: Vec3(0.20, 0.40 - extR * 0.24, 0.36 + extR * 0.28),
          lWrist: Vec3(-0.20, 0.68 - extL * 0.52, 0.36 + extL * 0.56),
          rWrist: Vec3(0.20, 0.68 - extR * 0.52, 0.36 + extR * 0.56),
          lHip: const Vec3(-0.12, 0.11, -0.06),
          rHip: const Vec3(0.12, 0.11, -0.06),
          lKnee: Vec3(-0.13, 0.48 - extR * 0.31, -0.06 - extR * 0.38),
          rKnee: Vec3(0.13, 0.48 - extL * 0.31, -0.06 - extL * 0.38),
          lAnkle: Vec3(-0.13, 0.48 - extR * 0.35, -0.40 - extR * 0.44),
          rAnkle: Vec3(0.13, 0.48 - extL * 0.35, -0.40 - extL * 0.44),
        );

      case Motion3DType.lyingLegRaise:
        // Подъём прямых ног / Ножницы лёжа на спине: голова на коврике, руки вдоль тела
        final lift = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.11, -0.04),
          chest: const Vec3(0, 0.12, 0.36),
          neck: const Vec3(0, 0.13, 0.48),
          head: const Vec3(0, 0.16, 0.60),
          lShoulder: const Vec3(-0.20, 0.13, 0.36),
          rShoulder: const Vec3(0.20, 0.13, 0.36),
          lElbow: const Vec3(-0.25, 0.09, 0.16),
          rElbow: const Vec3(0.25, 0.09, 0.16),
          lWrist: const Vec3(-0.22, 0.07, -0.04),
          rWrist: const Vec3(0.22, 0.07, -0.04),
          lHip: const Vec3(-0.12, 0.11, -0.06),
          rHip: const Vec3(0.12, 0.11, -0.06),
          lKnee: Vec3(-0.12, 0.15 + lift * 0.35, -0.44 + lift * 0.36),
          rKnee: Vec3(0.12, 0.15 + lift * 0.35, -0.44 + lift * 0.36),
          lAnkle: Vec3(-0.12, 0.14 + lift * 0.72, -0.82 + lift * 0.74),
          rAnkle: Vec3(0.12, 0.14 + lift * 0.72, -0.82 + lift * 0.74),
        );

      case Motion3DType.hangingLegRaise:
        // Подъём ног в висе на турнике (перекладина на Y = 2.02)
        final lift = s;
        return Skeleton3D(
          pelvis: Vec3(0, 0.96, 0.02 + lift * 0.06),
          chest: const Vec3(0, 1.38, 0.01),
          neck: const Vec3(0, 1.52, 0.01),
          head: const Vec3(0, 1.66, 0.02),
          lShoulder: const Vec3(-0.21, 1.42, 0),
          rShoulder: const Vec3(0.21, 1.42, 0),
          lElbow: const Vec3(-0.28, 1.72, 0),
          rElbow: const Vec3(0.28, 1.72, 0),
          lWrist: const Vec3(-0.32, 2.00, 0),
          rWrist: const Vec3(0.32, 2.00, 0),
          lHip: Vec3(-0.11, 0.94, 0.02 + lift * 0.06),
          rHip: Vec3(0.11, 0.94, 0.02 + lift * 0.06),
          lKnee: Vec3(-0.11, 0.54 + lift * 0.44, 0.02 + lift * 0.38),
          rKnee: Vec3(0.11, 0.54 + lift * 0.44, 0.02 + lift * 0.38),
          lAnkle: Vec3(-0.10, 0.16 + lift * 0.88, 0.02 + lift * 0.74),
          rAnkle: Vec3(0.10, 0.16 + lift * 0.88, 0.02 + lift * 0.74),
        );

      case Motion3DType.russianTwist:
        // Русские скручивания сидя с отклонением корпуса 45°
        final tw = alt;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.12, -0.02),
          chest: const Vec3(0, 0.46, -0.22),
          neck: const Vec3(0, 0.58, -0.28),
          head: const Vec3(0, 0.71, -0.32),
          lShoulder: Vec3(-0.20, 0.47, -0.22 - tw * 0.10),
          rShoulder: Vec3(0.20, 0.47, -0.22 + tw * 0.10),
          lElbow: Vec3(-0.14 + tw * 0.24, 0.34, 0.02),
          rElbow: Vec3(0.14 + tw * 0.24, 0.34, 0.02),
          lWrist: Vec3(tw * 0.36, 0.30, 0.14),
          rWrist: Vec3(tw * 0.36 + 0.06, 0.30, 0.14),
          lHip: const Vec3(-0.12, 0.12, 0.0),
          rHip: const Vec3(0.12, 0.12, 0.0),
          lKnee: const Vec3(-0.14, 0.38, 0.30),
          rKnee: const Vec3(0.14, 0.38, 0.30),
          lAnkle: const Vec3(-0.12, 0.16, 0.56),
          rAnkle: const Vec3(0.12, 0.16, 0.56),
          torsoYaw: tw * 0.55,
        );

      case Motion3DType.quadrupedGluteKick:
        // Махи ногой назад / Пожарный гидрант на четвереньках (ровная спина!)
        final kick = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.46, -0.18),
          chest: const Vec3(0, 0.48, 0.28),
          neck: const Vec3(0, 0.52, 0.42),
          head: const Vec3(0, 0.54, 0.56),
          lShoulder: const Vec3(-0.19, 0.46, 0.30),
          rShoulder: const Vec3(0.19, 0.46, 0.30),
          lElbow: const Vec3(-0.20, 0.25, 0.30),
          rElbow: const Vec3(0.20, 0.25, 0.30),
          lWrist: const Vec3(-0.20, 0.05, 0.30),
          rWrist: const Vec3(0.20, 0.05, 0.30),
          lHip: const Vec3(-0.12, 0.45, -0.18),
          rHip: const Vec3(0.12, 0.45, -0.18),
          lKnee: const Vec3(-0.13, 0.08, -0.18),
          rKnee: Vec3(0.13, 0.08 + kick * 0.44, -0.18 - kick * 0.36),
          lAnkle: const Vec3(-0.13, 0.05, -0.50),
          rAnkle: Vec3(0.13, 0.05 + kick * 0.68, -0.50 - kick * 0.34),
        );

      case Motion3DType.bicycleLegRaise:
        // Велосипед / подъёмы ног на пресс
        final lUp = 0.5 + 0.5 * alt;
        final rUp = 0.5 - 0.5 * alt;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.12, 0),
          chest: Vec3(alt * 0.06, 0.28, 0.36),
          neck: Vec3(alt * 0.08, 0.36, 0.46),
          head: Vec3(alt * 0.10, 0.42, 0.54),
          lShoulder: Vec3(-0.20, 0.28 + rUp * 0.08, 0.38),
          rShoulder: Vec3(0.20, 0.28 + lUp * 0.08, 0.38),
          lElbow: Vec3(-0.22 + rUp * 0.14, 0.40, 0.26 - rUp * 0.10),
          rElbow: Vec3(0.22 - lUp * 0.14, 0.40, 0.26 - lUp * 0.10),
          lWrist: const Vec3(-0.14, 0.44, 0.46),
          rWrist: const Vec3(0.14, 0.44, 0.46),
          lHip: const Vec3(-0.12, 0.13, -0.02),
          rHip: const Vec3(0.12, 0.13, -0.02),
          lKnee: Vec3(-0.13, 0.22 + lUp * 0.34, -0.36 + lUp * 0.32),
          rKnee: Vec3(0.13, 0.22 + rUp * 0.34, -0.36 + rUp * 0.32),
          lAnkle: Vec3(-0.13, 0.16 + lUp * 0.24, -0.74 + lUp * 0.48),
          rAnkle: Vec3(0.13, 0.16 + rUp * 0.24, -0.74 + rUp * 0.48),
        );

      case Motion3DType.supermanBirdDog:
        // Супермен / лодочка на животе (укрепление спины)
        final lift = s * 0.28;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.10, -0.06),
          chest: Vec3(0, 0.14 + lift * 0.65, 0.36),
          neck: Vec3(0, 0.18 + lift * 0.85, 0.48),
          head: Vec3(0, 0.22 + lift, 0.60),
          lShoulder: Vec3(-0.20, 0.15 + lift * 0.65, 0.38),
          rShoulder: Vec3(0.20, 0.15 + lift * 0.65, 0.38),
          lElbow: Vec3(-0.22, 0.16 + lift * 0.95, 0.64),
          rElbow: Vec3(0.22, 0.16 + lift * 0.95, 0.64),
          lWrist: Vec3(-0.20, 0.18 + lift * 1.25, 0.88),
          rWrist: Vec3(0.20, 0.18 + lift * 1.25, 0.88),
          lHip: const Vec3(-0.12, 0.10, -0.10),
          rHip: const Vec3(0.12, 0.10, -0.10),
          lKnee: Vec3(-0.13, 0.10 + lift * 0.45, -0.44),
          rKnee: Vec3(0.13, 0.10 + lift * 0.45, -0.44),
          lAnkle: Vec3(-0.14, 0.10 + lift * 0.95, -0.78),
          rAnkle: Vec3(0.14, 0.10 + lift * 0.95, -0.78),
        );

      case Motion3DType.burpeeFull:
        // Полное 4-фазное бёрпи: присед → планка → присед → прыжок
        final pSquat = evaluatePose(Motion3DType.squatStandard, 0.5);
        final pPlank = evaluatePose(Motion3DType.pushupStandard, 0.3);
        final pJump = evaluatePose(Motion3DType.squatJump, 0.78);
        if (t < 0.25) return Skeleton3D.lerp(pJump, pSquat, t / 0.25);
        if (t < 0.55) return Skeleton3D.lerp(pSquat, pPlank, (t - 0.25) / 0.30);
        if (t < 0.80) return Skeleton3D.lerp(pPlank, pSquat, (t - 0.55) / 0.25);
        return Skeleton3D.lerp(pSquat, pJump, (t - 0.80) / 0.20);

      case Motion3DType.cardioJacksRun:
        // Джампинг-джекс / энергичное кардио
        final spread = s;
        final hop = math.sin(t * math.pi * 2).abs() * 0.10;
        return Skeleton3D(
          pelvis: Vec3(0, 0.92 + hop, 0),
          chest: Vec3(0, 1.35 + hop, 0),
          neck: Vec3(0, 1.49 + hop, 0),
          head: Vec3(0, 1.63 + hop, 0),
          lShoulder: Vec3(-0.20, 1.37 + hop, 0),
          rShoulder: Vec3(0.20, 1.37 + hop, 0),
          lElbow: Vec3(-0.32 - spread * 0.12, 1.12 + spread * 0.48 + hop, 0.04),
          rElbow: Vec3(0.32 + spread * 0.12, 1.12 + spread * 0.48 + hop, 0.04),
          lWrist: Vec3(-0.28 + spread * 0.14, 0.86 + spread * 1.04 + hop, 0.06),
          rWrist: Vec3(0.28 - spread * 0.14, 0.86 + spread * 1.04 + hop, 0.06),
          lHip: Vec3(-0.12, 0.90 + hop, 0),
          rHip: Vec3(0.12, 0.90 + hop, 0),
          lKnee: Vec3(-0.14 - spread * 0.16, 0.48 + hop, 0.02),
          rKnee: Vec3(0.14 + spread * 0.16, 0.48 + hop, 0.02),
          lAnkle: Vec3(-0.14 - spread * 0.26, 0.05 + hop * 0.8, 0),
          rAnkle: Vec3(0.14 + spread * 0.26, 0.05 + hop * 0.8, 0),
        );

      case Motion3DType.yogaCatCow:
        // Кошка-корова на четвереньках
        final arch = wave * 0.14;
        return Skeleton3D(
          pelvis: Vec3(0, 0.56 + arch * 0.3, -0.26),
          chest: Vec3(0, 0.56 + arch, 0.24),
          neck: Vec3(0, 0.58 - arch * 0.4, 0.38),
          head: Vec3(0, 0.60 - arch * 0.8, 0.50),
          lShoulder: Vec3(-0.19, 0.54 + arch * 0.6, 0.26),
          rShoulder: Vec3(0.19, 0.54 + arch * 0.6, 0.26),
          lElbow: const Vec3(-0.19, 0.30, 0.28),
          rElbow: const Vec3(0.19, 0.30, 0.28),
          lWrist: const Vec3(-0.19, 0.05, 0.28),
          rWrist: const Vec3(0.19, 0.05, 0.28),
          lHip: Vec3(-0.13, 0.54 + arch * 0.3, -0.26),
          rHip: Vec3(0.13, 0.54 + arch * 0.3, -0.26),
          lKnee: const Vec3(-0.14, 0.08, -0.26),
          rKnee: const Vec3(0.14, 0.08, -0.26),
          lAnkle: const Vec3(-0.14, 0.05, -0.62),
          rAnkle: const Vec3(0.14, 0.05, -0.62),
        );

      case Motion3DType.yogaDownDog:
        // Собака мордой вниз с мягким шагом пяток
        final pedal = wave * 0.05;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.94, -0.10),
          chest: const Vec3(0, 0.56, 0.24),
          neck: const Vec3(0, 0.48, 0.34),
          head: const Vec3(0, 0.40, 0.42),
          lShoulder: const Vec3(-0.20, 0.54, 0.26),
          rShoulder: const Vec3(0.20, 0.54, 0.26),
          lElbow: const Vec3(-0.21, 0.30, 0.46),
          rElbow: const Vec3(0.21, 0.30, 0.46),
          lWrist: const Vec3(-0.22, 0.05, 0.64),
          rWrist: const Vec3(0.22, 0.05, 0.64),
          lHip: const Vec3(-0.13, 0.92, -0.12),
          rHip: const Vec3(0.13, 0.92, -0.12),
          lKnee: Vec3(-0.14, 0.48, -0.38 + math.max(0, pedal)),
          rKnee: Vec3(0.14, 0.48, -0.38 + math.max(0, -pedal)),
          lAnkle: Vec3(-0.15, 0.05 + math.max(0, pedal), -0.64),
          rAnkle: Vec3(0.15, 0.05 + math.max(0, -pedal), -0.64),
        );

      case Motion3DType.yogaChildCobra:
        // Плавный переход Поза Ребёнка ↔ Поза Кобры
        final childPose = const Skeleton3D(
          pelvis: Vec3(0, 0.22, -0.34),
          chest: Vec3(0, 0.22, 0.06),
          neck: Vec3(0, 0.20, 0.18),
          head: Vec3(0, 0.16, 0.28),
          lShoulder: Vec3(-0.18, 0.20, 0.08),
          rShoulder: Vec3(0.18, 0.20, 0.08),
          lElbow: Vec3(-0.18, 0.10, 0.36),
          rElbow: Vec3(0.18, 0.10, 0.36),
          lWrist: Vec3(-0.16, 0.05, 0.64),
          rWrist: Vec3(0.16, 0.05, 0.64),
          lHip: Vec3(-0.13, 0.20, -0.36),
          rHip: Vec3(0.13, 0.20, -0.36),
          lKnee: Vec3(-0.16, 0.08, -0.06),
          rKnee: Vec3(0.16, 0.08, -0.06),
          lAnkle: Vec3(-0.12, 0.05, -0.44),
          rAnkle: Vec3(0.12, 0.05, -0.44),
        );
        final cobraPose = const Skeleton3D(
          pelvis: Vec3(0, 0.14, -0.08),
          chest: Vec3(0, 0.48, 0.30),
          neck: Vec3(0, 0.62, 0.34),
          head: Vec3(0, 0.76, 0.36),
          lShoulder: Vec3(-0.20, 0.48, 0.32),
          rShoulder: Vec3(0.20, 0.48, 0.32),
          lElbow: Vec3(-0.22, 0.26, 0.38),
          rElbow: Vec3(0.22, 0.26, 0.38),
          lWrist: Vec3(-0.22, 0.05, 0.44),
          rWrist: Vec3(0.22, 0.05, 0.44),
          lHip: Vec3(-0.13, 0.13, -0.10),
          rHip: Vec3(0.13, 0.13, -0.10),
          lKnee: Vec3(-0.14, 0.08, -0.44),
          rKnee: Vec3(0.14, 0.08, -0.44),
          lAnkle: Vec3(-0.14, 0.05, -0.76),
          rAnkle: Vec3(0.14, 0.05, -0.76),
        );
        return Skeleton3D.lerp(childPose, cobraPose, s);

      case Motion3DType.yogaWarriorTree:
        // Поза Воина II с плавным потоком рук
        final flow = wave * 0.08;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.78, 0),
          chest: Vec3(flow * 0.5, 1.22, 0),
          neck: Vec3(flow * 0.6, 1.36, 0),
          head: Vec3(flow * 0.7, 1.50, 0),
          lShoulder: Vec3(-0.20 + flow * 0.5, 1.24, 0),
          rShoulder: Vec3(0.20 + flow * 0.5, 1.24, 0),
          lElbow: Vec3(-0.48, 1.24 + flow, 0),
          rElbow: Vec3(0.48, 1.24 - flow, 0),
          lWrist: Vec3(-0.76, 1.26 + flow * 1.4, 0),
          rWrist: Vec3(0.76, 1.26 - flow * 1.4, 0),
          lHip: const Vec3(-0.14, 0.76, 0),
          rHip: const Vec3(0.14, 0.76, 0),
          lKnee: const Vec3(-0.34, 0.44, 0.04),
          rKnee: const Vec3(0.42, 0.46, 0.02),
          lAnkle: const Vec3(-0.56, 0.05, 0),
          rAnkle: const Vec3(0.48, 0.05, 0),
        );

      case Motion3DType.seatedStretchSplit:
        // Складка сидя (наклон к прямым ногам)
        final reach = s;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.12, -0.18),
          chest: Vec3(0, 0.52 - reach * 0.24, -0.14 + reach * 0.34),
          neck: Vec3(0, 0.64 - reach * 0.28, -0.12 + reach * 0.42),
          head: Vec3(0, 0.76 - reach * 0.34, -0.10 + reach * 0.48),
          lShoulder: Vec3(-0.19, 0.52 - reach * 0.24, -0.12 + reach * 0.34),
          rShoulder: Vec3(0.19, 0.52 - reach * 0.24, -0.12 + reach * 0.34),
          lElbow: Vec3(-0.18, 0.42 - reach * 0.22, 0.12 + reach * 0.32),
          rElbow: Vec3(0.18, 0.42 - reach * 0.22, 0.12 + reach * 0.32),
          lWrist: Vec3(-0.14, 0.32 - reach * 0.18, 0.32 + reach * 0.34),
          rWrist: Vec3(0.14, 0.32 - reach * 0.18, 0.32 + reach * 0.34),
          lHip: const Vec3(-0.12, 0.12, -0.16),
          rHip: const Vec3(0.12, 0.12, -0.16),
          lKnee: const Vec3(-0.14, 0.11, 0.22),
          rKnee: const Vec3(0.14, 0.11, 0.22),
          lAnkle: const Vec3(-0.14, 0.08, 0.60),
          rAnkle: const Vec3(0.14, 0.08, 0.60),
        );

      case Motion3DType.standingStretch:
        // Плавная боковая растяжка / раскрытие плеч стоя
        final lean = wave * 0.22;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.92, 0),
          chest: Vec3(lean * 0.7, 1.34, 0),
          neck: Vec3(lean * 0.9, 1.48, 0),
          head: Vec3(lean * 1.05, 1.62, 0),
          lShoulder: Vec3(-0.20 + lean * 0.7, 1.36, 0),
          rShoulder: Vec3(0.20 + lean * 0.7, 1.36, 0),
          lElbow: Vec3(-0.28 + lean * 1.0, 1.64, 0.04),
          rElbow: Vec3(0.28 + lean * 1.0, 1.64, 0.04),
          lWrist: Vec3(-0.12 + lean * 1.35, 1.88, 0.04),
          rWrist: Vec3(0.12 + lean * 1.35, 1.88, 0.04),
          lHip: const Vec3(-0.13, 0.90, 0),
          rHip: const Vec3(0.13, 0.90, 0),
          lKnee: const Vec3(-0.15, 0.48, 0.02),
          rKnee: const Vec3(0.15, 0.48, 0.02),
          lAnkle: const Vec3(-0.16, 0.05, 0),
          rAnkle: const Vec3(0.16, 0.05, 0),
        );

      case Motion3DType.breathingLotus:
        // Поза лотоса с мягким дыханием грудной клетки
        final br = s * 0.045;
        return Skeleton3D(
          pelvis: const Vec3(0, 0.14, 0),
          chest: Vec3(0, 0.56 + br, 0),
          neck: Vec3(0, 0.70 + br, 0),
          head: Vec3(0, 0.84 + br, 0),
          lShoulder: Vec3(-0.20 - br * 0.4, 0.58 + br, 0),
          rShoulder: Vec3(0.20 + br * 0.4, 0.58 + br, 0),
          lElbow: Vec3(-0.26, 0.36 + br * 0.5, 0.08),
          rElbow: Vec3(0.26, 0.36 + br * 0.5, 0.08),
          lWrist: const Vec3(-0.28, 0.22, 0.24),
          rWrist: const Vec3(0.28, 0.22, 0.24),
          lHip: const Vec3(-0.13, 0.14, 0),
          rHip: const Vec3(0.13, 0.14, 0),
          lKnee: const Vec3(-0.34, 0.12, 0.22),
          rKnee: const Vec3(0.34, 0.12, 0.22),
          lAnkle: const Vec3(-0.10, 0.08, 0.32),
          rAnkle: const Vec3(0.10, 0.08, 0.28),
        );

      default:
        // Все дополнительные хореографии обрабатываются в Extra3DChoreographies и StretchAndMore3DChoreographies
        return Extra3DChoreographies.evaluateScene(motion, t)?.athlete ??
            StretchAndMore3DChoreographies.evaluateScene(motion, t)?.athlete ??
            const Skeleton3D(
              pelvis: Vec3(0, 0.90, 0),
              chest: Vec3(0, 1.32, 0),
              neck: Vec3(0, 1.46, 0),
              head: Vec3(0, 1.60, 0),
              lShoulder: Vec3(-0.20, 1.34, 0),
              rShoulder: Vec3(0.20, 1.34, 0),
              lElbow: Vec3(-0.22, 1.06, 0),
              rElbow: Vec3(0.22, 1.06, 0),
              lWrist: Vec3(-0.22, 0.80, 0),
              rWrist: Vec3(0.22, 0.80, 0),
              lHip: Vec3(-0.13, 0.88, 0),
              rHip: Vec3(0.13, 0.88, 0),
              lKnee: Vec3(-0.14, 0.46, 0),
              rKnee: Vec3(0.14, 0.46, 0),
              lAnkle: Vec3(-0.14, 0.05, 0),
              rAnkle: Vec3(0.14, 0.05, 0),
            );
    }
  }

  static Skeleton3D _rotateSkeletonY(Skeleton3D sk, double angle) {
    return Skeleton3D(
      pelvis: sk.pelvis.rotateY(angle),
      chest: sk.chest.rotateY(angle),
      neck: sk.neck.rotateY(angle),
      head: sk.head.rotateY(angle),
      lShoulder: sk.lShoulder.rotateY(angle),
      rShoulder: sk.rShoulder.rotateY(angle),
      lElbow: sk.lElbow.rotateY(angle),
      rElbow: sk.rElbow.rotateY(angle),
      lWrist: sk.lWrist.rotateY(angle),
      rWrist: sk.rWrist.rotateY(angle),
      lHip: sk.lHip.rotateY(angle),
      rHip: sk.rHip.rotateY(angle),
      lKnee: sk.lKnee.rotateY(angle),
      rKnee: sk.rKnee.rotateY(angle),
      lAnkle: sk.lAnkle.rotateY(angle),
      rAnkle: sk.rAnkle.rotateY(angle),
      torsoYaw: sk.torsoYaw + angle,
    );
  }
}
