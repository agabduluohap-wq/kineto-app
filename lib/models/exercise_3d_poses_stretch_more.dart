import 'dart:math' as math;
import 'exercise_3d_choreography.dart';

double _sm(double x) {
  final c = x.clamp(0.0, 1.0);
  return c * c * (3.0 - 2.0 * c);
}

/// Дополнительные 28 точных 3D-анимаций для:
/// - Всей растяжки (шея, плечи, грудь, трицепс, кисти, книжка, щенок, колени к груди, четвёрка,
///   задняя поверхность бедра лёжа, широкая складка, лягушка, икры, Маласана, 90/90, скорпион, МФР)
/// - Недостающих асан йоги (Гора, Уттанасана, Ворона, Верблюд, Лук, Танцор, Счастливый ребёнок)
/// - Кардио, зала и MMA (Concept2 гребля, Assault AirBike, Конькобежец, Подъём на носки,
///   Тяга верхнего блока, Медбол от груди, Граунд-энд-паунд с 3D-партнёром)
class StretchAndMore3DChoreographies {
  static Scene3DPose? evaluateScene(Motion3DType motion, double t) {
    final s = 0.5 - 0.5 * math.cos(t * math.pi * 2); // 0 → 1 → 0
    final wave = math.sin(t * math.pi * 2); // -1 .. +1

    switch (motion) {
      // =======================================================================
      // РАСТЯЖКА — ПОЛНОЕ ПОКРЫТИЕ ВСЕХ 37 УПРАЖНЕНИЙ
      // =======================================================================

      case Motion3DType.stretchNeckTilt:
        // Мягкие наклоны и вытяжение шеи (правая рука мягко на виске, левое плечо вниз)
        final tilt = wave * 0.085;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: const Vec3(0, 1.34, 0),
            neck: Vec3(tilt * 0.45, 1.48, 0),
            head: Vec3(tilt, 1.61 - tilt.abs() * 0.25, 0.02),
            lShoulder: Vec3(-0.20, 1.35 - (tilt > 0 ? 0.04 : 0), 0),
            rShoulder: Vec3(0.20, 1.35 - (tilt < 0 ? 0.04 : 0), 0),
            lElbow: Vec3(
              tilt < 0 ? -0.34 : -0.22,
              tilt < 0 ? 1.54 : 1.06,
              0.04,
            ),
            rElbow: Vec3(
              tilt >= 0 ? 0.34 : 0.22,
              tilt >= 0 ? 1.54 : 1.06,
              0.04,
            ),
            lWrist: Vec3(
              tilt < 0 ? tilt - 0.08 : -0.20,
              tilt < 0 ? 1.64 : 0.80,
              0.06,
            ),
            rWrist: Vec3(
              tilt >= 0 ? tilt + 0.08 : 0.20,
              tilt >= 0 ? 1.64 : 0.80,
              0.06,
            ),
            lHip: const Vec3(-0.12, 0.90, 0),
            rHip: const Vec3(0.12, 0.90, 0),
            lKnee: const Vec3(-0.13, 0.48, 0),
            rKnee: const Vec3(0.13, 0.48, 0),
            lAnkle: const Vec3(-0.14, 0.05, 0),
            rAnkle: const Vec3(0.14, 0.05, 0),
          ),
          liveStepHint: wave >= 0
              ? '1/2 Мягкий наклон головы вправо • Левое плечо опущено'
              : '2/2 Плавный наклон влево • Без давления на шею',
        );

      case Motion3DType.stretchShoulderCircles:
        // Круговые вращения плеч назад и суставная разминка рук
        final a = t * math.pi * 2;
        final shY = math.sin(a) * 0.07;
        final shZ = math.cos(a) * 0.07;
        final armY = math.sin(a) * 0.26;
        final armZ = math.cos(a) * 0.26;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: const Vec3(0, 1.34, 0),
            neck: const Vec3(0, 1.48, 0),
            head: const Vec3(0, 1.62, 0),
            lShoulder: Vec3(-0.20, 1.36 + shY, shZ),
            rShoulder: Vec3(0.20, 1.36 + shY, shZ),
            lElbow: Vec3(-0.42, 1.34 + armY, armZ),
            rElbow: Vec3(0.42, 1.34 + armY, armZ),
            lWrist: Vec3(-0.56, 1.34 + armY * 1.35, armZ * 1.35),
            rWrist: Vec3(0.56, 1.34 + armY * 1.35, armZ * 1.35),
            lHip: const Vec3(-0.12, 0.90, 0),
            rHip: const Vec3(0.12, 0.90, 0),
            lKnee: const Vec3(-0.14, 0.48, 0),
            rKnee: const Vec3(0.14, 0.48, 0),
            lAnkle: const Vec3(-0.15, 0.05, 0),
            rAnkle: const Vec3(0.15, 0.05, 0),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Большой плавный круг плечами вверх и назад'
              : '2/2 Сведение лопаток и мягкое опускание плеч вниз',
        );

      case Motion3DType.stretchChestDoorway:
        // Раскрытие грудных мышц и плеч (руки широко назад / в замке за спиной, грудь вперёд)
        final open = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: Vec3(0, 1.34, open * 0.10),
            neck: Vec3(0, 1.48, open * 0.10),
            head: Vec3(0, 1.62, open * 0.08),
            lShoulder: Vec3(-0.20, 1.36, open * 0.06 - open * 0.06),
            rShoulder: Vec3(0.20, 1.36, open * 0.06 - open * 0.06),
            lElbow: Vec3(-0.44 - open * 0.06, 1.30, -0.06 - open * 0.24),
            rElbow: Vec3(0.44 + open * 0.06, 1.30, -0.06 - open * 0.24),
            lWrist: Vec3(-0.52 - open * 0.06, 1.56, -0.06 - open * 0.30),
            rWrist: Vec3(0.52 + open * 0.06, 1.56, -0.06 - open * 0.30),
            lHip: const Vec3(-0.12, 0.90, 0.06),
            rHip: const Vec3(0.12, 0.90, -0.04),
            lKnee: const Vec3(-0.14, 0.48, 0.18),
            rKnee: const Vec3(0.14, 0.48, -0.14),
            lAnkle: const Vec3(-0.14, 0.05, 0.20),
            rAnkle: const Vec3(0.14, 0.05, -0.20),
          ),
          arrowFrom: const Vec3(0, 1.34, 0.0),
          arrowTo: const Vec3(0, 1.38, 0.26),
          liveStepHint: s < 0.5
              ? '1/2 Локти на уровне плеч • Раскрывай грудь вперёд'
              : '2/2 Своди лопатки назад • Глубокий вдох в грудную клетку',
        );

      case Motion3DType.stretchTricepOverhead:
        // Растяжка трицепса за головой / Гомукхасана (одна рука согнута за шеей, вторая тянет локоть)
        final pull = s * 0.05;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: const Vec3(0, 1.34, 0),
            neck: const Vec3(0, 1.48, 0),
            head: const Vec3(0, 1.62, 0.02),
            lShoulder: const Vec3(-0.20, 1.36, 0),
            rShoulder: const Vec3(0.20, 1.36, 0),
            lElbow: Vec3(-0.18, 1.64, 0.02),
            rElbow: Vec3(0.12 - pull, 1.72, -0.04), // правый локоть высоко за головой!
            lWrist: Vec3(0.08 - pull, 1.74, -0.02), // левая ладонь мягко тянет правый локоть!
            rWrist: Vec3(0.02, 1.42 - pull, -0.14), // правая ладонь между лопаток!
            lHip: const Vec3(-0.12, 0.90, 0),
            rHip: const Vec3(0.12, 0.90, 0),
            lKnee: const Vec3(-0.14, 0.48, 0),
            rKnee: const Vec3(0.14, 0.48, 0),
            lAnkle: const Vec3(-0.15, 0.05, 0),
            rAnkle: const Vec3(0.15, 0.05, 0),
          ),
          gripPoint: Vec3(0.10 - pull, 1.73, -0.03),
          liveStepHint: s < 0.5
              ? '1/2 Ладонь между лопаток • Локоть направлен вверх'
              : '2/2 Мягкое вытяжение трицепса на выдохе • Шея ровная',
        );

      case Motion3DType.stretchWristsForearms:
        // Растяжка предплечий и кистей стоя (рука вытянута вперёд, вторая мягко тянет пальцы на себя)
        final flex = s * 0.06;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: const Vec3(0, 1.34, 0),
            neck: const Vec3(0, 1.48, 0),
            head: const Vec3(0, 1.62, 0),
            lShoulder: const Vec3(-0.19, 1.36, 0),
            rShoulder: const Vec3(0.19, 1.36, 0),
            lElbow: const Vec3(-0.16, 1.24, 0.28),
            rElbow: const Vec3(0.16, 1.28, 0.28),
            lWrist: Vec3(0.06, 1.24 - flex, 0.52), // левая кисть мягко отгибает правую кисть!
            rWrist: Vec3(0.10, 1.26, 0.54),
            lHip: const Vec3(-0.12, 0.90, 0),
            rHip: const Vec3(0.12, 0.90, 0),
            lKnee: const Vec3(-0.14, 0.48, 0),
            rKnee: const Vec3(0.14, 0.48, 0),
            lAnkle: const Vec3(-0.15, 0.05, 0),
            rAnkle: const Vec3(0.15, 0.05, 0),
          ),
          gripPoint: Vec3(0.09, 1.25 - flex * 0.5, 0.54),
          liveStepHint: s < 0.5
              ? '1/2 Вытяни прямую руку перед собой ладонью наружу'
              : '2/2 Мягко потяни пальцы на себя — вытяжение предплечья',
        );

      case Motion3DType.stretchSideBookOpen:
        // Раскрытие грудного отдела «Книжка» лёжа на боку на коврике
        final open = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.16, 0.0),
            chest: Vec3(0, 0.18, 0.40),
            neck: const Vec3(0, 0.18, 0.52),
            head: const Vec3(0, 0.16, 0.64),
            lShoulder: const Vec3(-0.08, 0.10, 0.40), // нижнее плечо на коврике
            rShoulder: Vec3(-0.02 + open * 0.22, 0.30 - open * 0.16, 0.40), // верхнее раскрывается назад!
            lElbow: const Vec3(-0.36, 0.08, 0.42),
            rElbow: Vec3(-0.36 + open * 0.84, 0.28 + math.sin(open * math.pi) * 0.32 - open * 0.18, 0.42),
            lWrist: const Vec3(-0.62, 0.06, 0.42),
            rWrist: Vec3(-0.62 + open * 1.24, 0.24 + math.sin(open * math.pi) * 0.56 - open * 0.16, 0.42),
            lHip: const Vec3(-0.05, 0.10, 0.0),
            rHip: const Vec3(0.05, 0.24, 0.0),
            lKnee: const Vec3(-0.36, 0.10, 0.12), // колени прижаты вместе на полу!
            rKnee: const Vec3(-0.36, 0.22, 0.12),
            lAnkle: const Vec3(-0.32, 0.08, -0.26),
            rAnkle: const Vec3(-0.32, 0.18, -0.26),
          ),
          arrowFrom: const Vec3(-0.56, 0.26, 0.42),
          arrowTo: const Vec3(0.58, 0.14, 0.42),
          liveStepHint: s < 0.5
              ? '1/2 Колени плотно на полу • Вдох — подними верхнюю руку'
              : '2/2 Раскрой руку «книжкой» на выдохе • Взгляд за ладонью',
        );

      case Motion3DType.stretchPuppyPose:
        // Поза Щенка (Уттана Шишосана): таз ВЫСОКО над коленями, грудь тает к коврику, руки далеко вперёд!
        final melt = s * 0.08;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.62, -0.34), // таз остаётся высоко точно над коленями!
            chest: Vec3(0, 0.22 - melt, 0.14),
            neck: Vec3(0, 0.16 - melt * 0.5, 0.26),
            head: Vec3(0, 0.13, 0.36),
            lShoulder: Vec3(-0.18, 0.22 - melt, 0.16),
            rShoulder: Vec3(0.18, 0.22 - melt, 0.16),
            lElbow: const Vec3(-0.18, 0.11, 0.46),
            rElbow: const Vec3(0.18, 0.11, 0.46),
            lWrist: const Vec3(-0.16, 0.05, 0.76),
            rWrist: const Vec3(0.16, 0.05, 0.76),
            lHip: const Vec3(-0.13, 0.60, -0.34),
            rHip: const Vec3(0.13, 0.60, -0.34),
            lKnee: const Vec3(-0.14, 0.08, -0.34),
            rKnee: const Vec3(0.14, 0.08, -0.34),
            lAnkle: const Vec3(-0.14, 0.05, -0.72),
            rAnkle: const Vec3(0.14, 0.05, -0.72),
          ),
          arrowFrom: const Vec3(0, 0.34, 0.14),
          arrowTo: const Vec3(0, 0.08, 0.14),
          liveStepHint: s < 0.5
              ? '1/2 Таз строго над коленями • Руки вытянуты далеко вперёд'
              : '2/2 Мягко тянись грудью и подмышками к коврику на выдохе',
        );

      case Motion3DType.stretchKneesToChest:
        // Колени к груди лёжа на спине (разгрузка поясницы)
        final hug = s * 0.12;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, 0.16),
            chest: const Vec3(0, 0.14, -0.24),
            neck: const Vec3(0, 0.13, -0.38),
            head: const Vec3(0, 0.12, -0.50),
            lShoulder: const Vec3(-0.19, 0.14, -0.24),
            rShoulder: const Vec3(0.19, 0.14, -0.24),
            lElbow: Vec3(-0.22, 0.32, -0.06),
            rElbow: Vec3(0.22, 0.32, -0.06),
            lWrist: Vec3(-0.14, 0.44 - hug * 0.4, 0.08 - hug),
            rWrist: Vec3(0.14, 0.44 - hug * 0.4, 0.08 - hug),
            lHip: const Vec3(-0.12, 0.14, 0.16),
            rHip: const Vec3(0.12, 0.14, 0.16),
            lKnee: Vec3(-0.14, 0.44 - hug * 0.5, 0.08 - hug), // колени мягко обняты у груди!
            rKnee: Vec3(0.14, 0.44 - hug * 0.5, 0.08 - hug),
            lAnkle: Vec3(-0.12, 0.24, 0.36 - hug * 0.7),
            rAnkle: Vec3(0.12, 0.24, 0.36 - hug * 0.7),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Обними оба колена руками • Затылок расслаблен на полу'
              : '2/2 На выдохе мягко подтяни бёдра к животу — разгрузка поясницы',
        );

      case Motion3DType.stretchSupineFigureFour:
        // Растяжка ягодиц лёжа «Четвёрка» (игольное ушко)
        final pull = s * 0.12;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, 0.14),
            chest: const Vec3(0, 0.14, -0.26),
            neck: const Vec3(0, 0.13, -0.38),
            head: const Vec3(0, 0.12, -0.50),
            lShoulder: const Vec3(-0.19, 0.14, -0.26),
            rShoulder: const Vec3(0.19, 0.14, -0.26),
            lElbow: const Vec3(-0.22, 0.30, -0.04),
            rElbow: const Vec3(0.22, 0.30, -0.04),
            lWrist: Vec3(-0.14, 0.36, 0.18 - pull), // руки под левым бедром тянут на себя!
            rWrist: Vec3(-0.08, 0.36, 0.18 - pull),
            lHip: const Vec3(-0.12, 0.14, 0.14),
            rHip: const Vec3(0.12, 0.14, 0.14),
            lKnee: Vec3(-0.14, 0.50, 0.24 - pull), // опорное колено подтянуто к груди
            rKnee: Vec3(0.32, 0.46, 0.16 - pull), // правое колено раскрыто вбок («четвёрка»)!
            lAnkle: Vec3(-0.14, 0.46, 0.56 - pull),
            rAnkle: Vec3(-0.12, 0.48, 0.22 - pull), // правая щиколотка на левом колене!
          ),
          gripPoint: Vec3(-0.12, 0.48, 0.22 - pull),
          liveStepHint: s < 0.5
              ? '1/2 Положи щиколотку на противоположное колено («четвёрка»)'
              : '2/2 Мягко подтяни опорное бедро к груди — растяжка ягодицы',
        );

      case Motion3DType.stretchSeatedSingleLeg:
        // Джану Ширшасана — наклон к ОДНОЙ прямой ноге сидя
        final reach = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.12, -0.18),
            chest: Vec3(-0.06 * reach, 0.52 - reach * 0.24, -0.14 + reach * 0.34),
            neck: Vec3(-0.08 * reach, 0.64 - reach * 0.28, -0.12 + reach * 0.42),
            head: Vec3(-0.10 * reach, 0.76 - reach * 0.34, -0.10 + reach * 0.48),
            lShoulder: Vec3(-0.22, 0.52 - reach * 0.24, -0.12 + reach * 0.34),
            rShoulder: Vec3(0.16 - 0.08 * reach, 0.52 - reach * 0.24, -0.12 + reach * 0.34),
            lElbow: Vec3(-0.20, 0.40 - reach * 0.22, 0.12 + reach * 0.32),
            rElbow: Vec3(0.06 - 0.10 * reach, 0.40 - reach * 0.22, 0.12 + reach * 0.32),
            lWrist: Vec3(-0.16, 0.28 - reach * 0.16, 0.32 + reach * 0.32),
            rWrist: Vec3(-0.08, 0.28 - reach * 0.16, 0.32 + reach * 0.32),
            lHip: const Vec3(-0.12, 0.12, -0.16),
            rHip: const Vec3(0.12, 0.12, -0.16),
            lKnee: const Vec3(-0.14, 0.11, 0.24), // левая нога прямая вперёд!
            rKnee: const Vec3(0.38, 0.12, 0.04), // правая согнута в сторону!
            lAnkle: const Vec3(-0.14, 0.08, 0.62),
            rAnkle: const Vec3(0.02, 0.08, 0.10), // правая стопа у левого бедра!
          ),
          liveStepHint: s < 0.5
              ? '1/2 Одна нога прямая, вторая согнута стопой к бедру'
              : '2/2 Плавный наклон животом к прямому бедру на выдохе',
        );

      case Motion3DType.stretchSupineHamstring:
        // Растяжка задней поверхности бедра лёжа на спине (одна прямая нога вверх к потолку!)
        final pull = s * 0.16;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, 0.08),
            chest: const Vec3(0, 0.14, -0.30),
            neck: const Vec3(0, 0.13, -0.42),
            head: const Vec3(0, 0.12, -0.54),
            lShoulder: const Vec3(-0.19, 0.14, -0.30),
            rShoulder: const Vec3(0.19, 0.14, -0.30),
            lElbow: const Vec3(-0.20, 0.38, -0.12),
            rElbow: const Vec3(0.20, 0.38, -0.12),
            lWrist: Vec3(0.06, 0.62, 0.02 - pull * 0.6), // руки держат поднятую ногу/полотенце!
            rWrist: Vec3(0.16, 0.62, 0.02 - pull * 0.6),
            lHip: const Vec3(-0.12, 0.13, 0.08),
            rHip: const Vec3(0.12, 0.14, 0.08),
            lKnee: const Vec3(-0.13, 0.10, 0.48), // левая нога спокойно лежит на полу!
            rKnee: Vec3(0.12, 0.54, 0.06 - pull * 0.5), // правая прямая вверх!
            lAnkle: const Vec3(-0.13, 0.07, 0.86),
            rAnkle: Vec3(0.12, 0.94, 0.04 - pull),
          ),
          gripPoint: Vec3(0.12, 0.64, 0.02 - pull * 0.6),
          liveStepHint: s < 0.5
              ? '1/2 Поясница прижата к полу • Подними прямую ногу вверх'
              : '2/2 Мягко тяни ногу к себе на выдохе (полотенцем или руками)',
        );

      case Motion3DType.stretchStraddlePancake:
        // Широкая складка сидя / Поперечный шпагат (ноги широко в «V», наклон корпуса вперёд)
        final fold = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.12, -0.06),
            chest: Vec3(0, 0.52 - fold * 0.30, -0.04 + fold * 0.34),
            neck: Vec3(0, 0.64 - fold * 0.36, -0.02 + fold * 0.44),
            head: Vec3(0, 0.76 - fold * 0.44, 0.00 + fold * 0.52),
            lShoulder: Vec3(-0.19, 0.52 - fold * 0.30, -0.02 + fold * 0.34),
            rShoulder: Vec3(0.19, 0.52 - fold * 0.30, -0.02 + fold * 0.34),
            lElbow: Vec3(-0.20, 0.32 - fold * 0.22, 0.22 + fold * 0.34),
            rElbow: Vec3(0.20, 0.32 - fold * 0.22, 0.22 + fold * 0.34),
            lWrist: Vec3(-0.18, 0.08, 0.42 + fold * 0.36),
            rWrist: Vec3(0.18, 0.08, 0.42 + fold * 0.36),
            lHip: const Vec3(-0.12, 0.12, -0.06),
            rHip: const Vec3(0.12, 0.12, -0.06),
            lKnee: const Vec3(-0.46, 0.11, 0.14), // широко разведённые прямые ноги!
            rKnee: const Vec3(0.46, 0.11, 0.14),
            lAnkle: const Vec3(-0.80, 0.08, 0.34),
            rAnkle: const Vec3(0.80, 0.08, 0.34),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Ноги максимально широко • Носки смотрят вверх'
              : '2/2 Плавный наклон ровной спиной вперёд на выдохе',
        );

      case Motion3DType.stretchFrogPose:
        // Поза Лягушки (Мандукасана — колени широко 90° на коврике, предплечья на полу, таз назад!)
        final rock = s * 0.14;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.24 - rock * 0.2, -0.18 - rock),
            chest: Vec3(0, 0.22, 0.24 - rock * 0.5),
            neck: Vec3(0, 0.24, 0.36 - rock * 0.5),
            head: Vec3(0, 0.26, 0.48 - rock * 0.5),
            lShoulder: Vec3(-0.19, 0.22, 0.26 - rock * 0.5),
            rShoulder: Vec3(0.19, 0.22, 0.26 - rock * 0.5),
            lElbow: const Vec3(-0.22, 0.08, 0.32),
            rElbow: const Vec3(0.22, 0.08, 0.32),
            lWrist: const Vec3(-0.14, 0.06, 0.58),
            rWrist: const Vec3(0.14, 0.06, 0.58),
            lHip: Vec3(-0.16, 0.22, -0.18 - rock),
            rHip: Vec3(0.16, 0.22, -0.18 - rock),
            lKnee: const Vec3(-0.52, 0.09, -0.22), // колени широко разведены в стороны!
            rKnee: const Vec3(0.52, 0.09, -0.22),
            lAnkle: const Vec3(-0.54, 0.06, -0.58), // голени строго 90° к бёдрам!
            rAnkle: const Vec3(0.54, 0.06, -0.58),
          ),
          arrowFrom: const Vec3(0, 0.26, -0.14),
          arrowTo: const Vec3(0, 0.22, -0.44),
          liveStepHint: s < 0.5
              ? '1/2 Колени широко 90° • Опора на предплечья'
              : '2/2 Мягко подавай таз назад на выдохе — раскрытие паха',
        );

      case Motion3DType.stretchCalfWall:
        // Растяжка икр и голеностопа у стены / в выпаде (задняя нога прямая, пятка прижата к полу!)
        final lean = s * 0.14;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.84, 0.04 + lean),
            chest: Vec3(0, 1.20, 0.22 + lean * 1.2),
            neck: Vec3(0, 1.32, 0.28 + lean * 1.2),
            head: Vec3(0, 1.44, 0.32 + lean * 1.2),
            lShoulder: Vec3(-0.19, 1.22, 0.22 + lean * 1.2),
            rShoulder: Vec3(0.19, 1.22, 0.22 + lean * 1.2),
            lElbow: Vec3(-0.20, 1.20, 0.46 + lean * 0.6),
            rElbow: Vec3(0.20, 1.20, 0.46 + lean * 0.6),
            lWrist: const Vec3(-0.20, 1.24, 0.68), // ладони упираются в стену!
            rWrist: const Vec3(0.20, 1.24, 0.68),
            lHip: Vec3(-0.12, 0.82, 0.06 + lean),
            rHip: Vec3(0.12, 0.82, 0.02 + lean),
            lKnee: Vec3(-0.14, 0.48, 0.34 + lean * 1.1), // переднее колено уходит вперёд!
            rKnee: Vec3(0.14, 0.42, -0.26 + lean * 0.4), // задняя нога идеально прямая!
            lAnkle: const Vec3(-0.14, 0.05, 0.28),
            rAnkle: const Vec3(0.14, 0.05, -0.56), // задняя пятка прижата к полу!
          ),
          gripPoint: const Vec3(0.14, 0.07, -0.56),
          liveStepHint: s < 0.5
              ? '1/2 Упор ладонями в стену • Задняя нога прямая'
              : '2/2 Прижми заднюю пятку к полу и мягко подай таз вперёд',
        );

      case Motion3DType.stretchMalasana:
        // Глубокий присед «Маласана» (пятки на полу, локти разводят колени в стороны, Намасте у груди!)
        final breathe = s * 0.04;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.24 + breathe * 0.4, -0.08),
            chest: Vec3(0, 0.66 + breathe, 0.02),
            neck: Vec3(0, 0.80 + breathe, 0.04),
            head: Vec3(0, 0.94 + breathe, 0.04),
            lShoulder: Vec3(-0.19, 0.68 + breathe, 0.02),
            rShoulder: Vec3(0.19, 0.68 + breathe, 0.02),
            lElbow: Vec3(-0.28 - breathe, 0.50, 0.20), // локти мягко толкают колени наружу!
            rElbow: Vec3(0.28 + breathe, 0.50, 0.20),
            lWrist: const Vec3(-0.04, 0.60, 0.24), // Намасте у груди!
            rWrist: const Vec3(0.04, 0.60, 0.24),
            lHip: const Vec3(-0.14, 0.24, -0.06),
            rHip: const Vec3(0.14, 0.24, -0.06),
            lKnee: Vec3(-0.34 - breathe, 0.44, 0.22),
            rKnee: Vec3(0.34 + breathe, 0.44, 0.22),
            lAnkle: const Vec3(-0.24, 0.05, 0.12),
            rAnkle: const Vec3(0.24, 0.05, 0.12),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Глубокий присед • Пятки на полу, спина ровная'
              : '2/2 Локтями мягко раскрой колени • Ладони в Намасте',
        );

      case Motion3DType.stretch9090Hips:
        // Перекаты 90/90 для тазобедренных суставов (сидя, оба колена 90° перекатываются влево ↔ вправо!)
        final side = wave; // -1 .. +1
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.14, -0.06),
            chest: Vec3(side * 0.05, 0.56, -0.04),
            neck: Vec3(side * 0.06, 0.70, -0.04),
            head: Vec3(side * 0.07, 0.84, -0.04),
            lShoulder: Vec3(-0.19 + side * 0.05, 0.58, -0.04),
            rShoulder: Vec3(0.19 + side * 0.05, 0.58, -0.04),
            lElbow: const Vec3(-0.24, 0.34, -0.18),
            rElbow: const Vec3(0.24, 0.34, -0.18),
            lWrist: const Vec3(-0.24, 0.06, -0.26), // мягкая страховка руками сзади
            rWrist: const Vec3(0.24, 0.06, -0.26),
            lHip: const Vec3(-0.13, 0.14, -0.06),
            rHip: const Vec3(0.13, 0.14, -0.06),
            lKnee: Vec3(-0.24 + side * 0.22, 0.12 + (1 - side.abs()) * 0.28, 0.28),
            rKnee: Vec3(0.24 + side * 0.22, 0.12 + (1 - side.abs()) * 0.28, 0.28),
            lAnkle: Vec3(-0.22 - side * 0.12, 0.07, 0.44),
            rAnkle: Vec3(0.22 - side * 0.12, 0.07, 0.44),
          ),
          liveStepHint: side >= 0
              ? '1/2 Колени 90°/90° • Плавный перекат вправо'
              : '2/2 Перекат коленей влево • Пятки остаются на месте',
        );

      case Motion3DType.stretchScorpionProne:
        // Поза Скорпиона лёжа на животе (руки в стороны «Т», нога закидывается по дуге за спину!)
        final twist = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.14 + twist * 0.06, 0.0),
            chest: const Vec3(0, 0.13, 0.38),
            neck: const Vec3(0, 0.13, 0.50),
            head: const Vec3(0, 0.13, 0.62),
            lShoulder: const Vec3(-0.20, 0.13, 0.38),
            rShoulder: const Vec3(0.20, 0.13, 0.38),
            lElbow: const Vec3(-0.48, 0.09, 0.38),
            rElbow: const Vec3(0.48, 0.09, 0.38),
            lWrist: const Vec3(-0.74, 0.06, 0.38), // руки широко в «Т»
            rWrist: const Vec3(0.74, 0.06, 0.38),
            lHip: const Vec3(-0.12, 0.12, 0.0),
            rHip: Vec3(0.10, 0.14 + twist * 0.14, 0.0),
            lKnee: const Vec3(-0.14, 0.09, -0.40),
            rKnee: Vec3(0.14 - twist * 0.22, 0.12 + twist * 0.36, -0.34 + twist * 0.14),
            lAnkle: const Vec3(-0.14, 0.06, -0.78),
            rAnkle: Vec3(0.14 - twist * 0.66, 0.08 + math.sin(twist * math.pi) * 0.36, -0.70 + twist * 0.54),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Ляг на живот • Руки широко в стороны («Т»)'
              : '2/2 Мягко закинь стопу за спину к противоположной руке',
        );

      case Motion3DType.stretchFoamRoller:
        // Миофасциальный релиз на массажном ролле (МФР — прокатка спины по коврику!)
        final roll = wave * 0.18;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.22, -0.14 + roll),
            chest: Vec3(0, 0.28, -0.52 + roll), // грудной отдел катается по роллу!
            neck: Vec3(0, 0.30, -0.64 + roll),
            head: Vec3(0, 0.32, -0.74 + roll),
            lShoulder: Vec3(-0.19, 0.28, -0.52 + roll),
            rShoulder: Vec3(0.19, 0.28, -0.52 + roll),
            lElbow: Vec3(-0.18, 0.44, -0.60 + roll),
            rElbow: Vec3(0.18, 0.44, -0.60 + roll),
            lWrist: Vec3(-0.08, 0.34, -0.72 + roll), // руки поддерживают голову
            rWrist: Vec3(0.08, 0.34, -0.72 + roll),
            lHip: Vec3(-0.12, 0.22, -0.14 + roll),
            rHip: Vec3(0.12, 0.22, -0.14 + roll),
            lKnee: Vec3(-0.14, 0.42, 0.22 + roll * 0.5),
            rKnee: Vec3(0.14, 0.42, 0.22 + roll * 0.5),
            lAnkle: const Vec3(-0.15, 0.05, 0.34),
            rAnkle: const Vec3(0.15, 0.05, 0.34),
          ),
          gripPoint: const Vec3(0, 0.14, -0.52), // зона ролла под грудным отделом
          liveStepHint: wave >= 0
              ? '1/2 Медленная прокатка вверх по лопаткам (без поясницы!)'
              : '2/2 Плавный откат обратно • Расслабленное дыхание',
        );

      // =======================================================================
      // ЙОГА — ДОБАВЛЯЕМ ВСЕ НЕДОСТАЮЩИЕ УНИКАЛЬНЫЕ АСАНЫ!
      // =======================================================================

      case Motion3DType.yogaMountainPose:
        // Поза Горы (Тадасана) — идеальное выравнивание осанки с плавным вдохом
        final br = s * 0.04;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: Vec3(0, 1.34 + br, 0),
            neck: Vec3(0, 1.48 + br, 0),
            head: Vec3(0, 1.62 + br, 0),
            lShoulder: Vec3(-0.20, 1.36 + br, -0.02 * s),
            rShoulder: Vec3(0.20, 1.36 + br, -0.02 * s),
            lElbow: Vec3(-0.24 - s * 0.06, 1.08, 0.02),
            rElbow: Vec3(0.24 + s * 0.06, 1.08, 0.02),
            lWrist: Vec3(-0.28 - s * 0.08, 0.82, 0.04),
            rWrist: Vec3(0.28 + s * 0.08, 0.82, 0.04),
            lHip: const Vec3(-0.11, 0.90, 0),
            rHip: const Vec3(0.11, 0.90, 0),
            lKnee: const Vec3(-0.11, 0.48, 0),
            rKnee: const Vec3(0.11, 0.48, 0),
            lAnkle: const Vec3(-0.11, 0.05, 0),
            rAnkle: const Vec3(0.11, 0.05, 0),
          ),
          arrowFrom: const Vec3(0, 0.12, 0),
          arrowTo: const Vec3(0, 1.78, 0),
          liveStepHint: s < 0.5
              ? '1/2 Стопы плотно в полу • Макушка тянется строго вверх'
              : '2/2 Плечи опущены и раскрыты • Глубокое ровное дыхание',
        );

      case Motion3DType.yogaForwardFold:
        // Наклон вперёд стоя (Уттанасана)
        final fold = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.92 - fold * 0.04, -fold * 0.06),
            chest: Vec3(0, 1.34 - fold * 0.72, fold * 0.24),
            neck: Vec3(0, 1.48 - fold * 0.96, fold * 0.26),
            head: Vec3(0, 1.62 - fold * 1.18, fold * 0.24), // голова свободно висит вниз!
            lShoulder: Vec3(-0.19, 1.36 - fold * 0.76, fold * 0.24),
            rShoulder: Vec3(0.19, 1.36 - fold * 0.76, fold * 0.24),
            lElbow: Vec3(-0.19, 1.08 - fold * 0.72, fold * 0.24),
            rElbow: Vec3(0.19, 1.08 - fold * 0.72, fold * 0.24),
            lWrist: Vec3(-0.16, 0.80 - fold * 0.72, fold * 0.20), // ладони к стопам/коврику!
            rWrist: Vec3(0.16, 0.80 - fold * 0.72, fold * 0.20),
            lHip: Vec3(-0.12, 0.90 - fold * 0.04, -fold * 0.06),
            rHip: Vec3(0.12, 0.90 - fold * 0.04, -fold * 0.06),
            lKnee: const Vec3(-0.13, 0.48, 0.02),
            rKnee: const Vec3(0.13, 0.48, 0.02),
            lAnkle: const Vec3(-0.13, 0.05, 0),
            rAnkle: const Vec3(0.13, 0.05, 0),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Сгибание от тазобедренных • Живот тянется к бёдрам'
              : '2/2 Расслабь шею и спину • Руки мягко опускаются к стопам',
        );

      case Motion3DType.yogaCrowPose:
        // Поза Вороны (Бакасана — настоящий баланс на руках!)
        final lift = _sm(s);
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.48 + lift * 0.24, -0.22 + lift * 0.14),
            chest: Vec3(0, 0.48 + lift * 0.10, 0.18 + lift * 0.12),
            neck: Vec3(0, 0.50 + lift * 0.06, 0.30 + lift * 0.12),
            head: Vec3(0, 0.52 + lift * 0.04, 0.42 + lift * 0.12),
            lShoulder: Vec3(-0.20, 0.48 + lift * 0.10, 0.20 + lift * 0.10),
            rShoulder: Vec3(0.20, 0.48 + lift * 0.10, 0.20 + lift * 0.10),
            lElbow: const Vec3(-0.22, 0.32, 0.16),
            rElbow: const Vec3(0.22, 0.32, 0.16),
            lWrist: const Vec3(-0.20, 0.05, 0.24), // ладони плотно на коврике!
            rWrist: const Vec3(0.20, 0.05, 0.24),
            lHip: Vec3(-0.13, 0.46 + lift * 0.24, -0.22 + lift * 0.14),
            rHip: Vec3(0.13, 0.46 + lift * 0.24, -0.22 + lift * 0.14),
            lKnee: Vec3(-0.22, 0.36 + lift * 0.06, 0.12 + lift * 0.04), // колени на трицепсах!
            rKnee: Vec3(0.22, 0.36 + lift * 0.06, 0.12 + lift * 0.04),
            lAnkle: Vec3(-0.10, 0.06 + lift * 0.30, -0.22 + lift * 0.02), // стопы отрываются от пола!
            rAnkle: Vec3(0.10, 0.06 + lift * 0.30, -0.22 + lift * 0.02),
          ),
          liveStepHint: lift < 0.5
              ? '1/2 Упри колени в трицепсы • Подай вес вперёд на ладони'
              : '2/2 Взгляд вперёд (не вниз!) • Оторви стопы от коврика!',
        );

      case Motion3DType.yogaCamelPose:
        // Поза Верблюда (Уштрасана — стоя на коленях, грудь вверх, ладони на пятках!)
        final arch = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.54, 0.06 + arch * 0.12), // бёдра строго вертикальны!
            chest: Vec3(0, 0.94 - arch * 0.12, 0.04 - arch * 0.18),
            neck: Vec3(0, 1.06 - arch * 0.18, 0.02 - arch * 0.28),
            head: Vec3(0, 1.18 - arch * 0.28, 0.00 - arch * 0.36),
            lShoulder: Vec3(-0.19, 0.94 - arch * 0.12, 0.04 - arch * 0.18),
            rShoulder: Vec3(0.19, 0.94 - arch * 0.12, 0.04 - arch * 0.18),
            lElbow: Vec3(-0.20, 0.64 - arch * 0.16, -0.08 - arch * 0.20),
            rElbow: Vec3(0.20, 0.64 - arch * 0.16, -0.08 - arch * 0.20),
            lWrist: Vec3(-0.16, 0.52 - arch * 0.42, -0.14 - arch * 0.24), // ладони доходят до пяток!
            rWrist: Vec3(0.16, 0.52 - arch * 0.42, -0.14 - arch * 0.24),
            lHip: Vec3(-0.13, 0.52, 0.06 + arch * 0.10),
            rHip: Vec3(0.13, 0.52, 0.06 + arch * 0.10),
            lKnee: const Vec3(-0.14, 0.08, 0.06),
            rKnee: const Vec3(0.14, 0.08, 0.06),
            lAnkle: const Vec3(-0.14, 0.06, -0.36),
            rAnkle: const Vec3(0.14, 0.06, -0.36),
          ),
          gripPoint: arch > 0.6 ? const Vec3(0.14, 0.10, -0.36) : null,
          liveStepHint: s < 0.5
              ? '1/2 Стоя на коленях • Подай таз вперёд и раскрой грудь'
              : '2/2 Опусти ладони на пятки (или поясницу) • Дыши в грудь',
        );

      case Motion3DType.yogaBowPose:
        // Поза Лука (Дханурасана — лёжа на животе, руки держат щиколотки, тело натянуто дугой!)
        final bow = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, 0.0),
            chest: Vec3(0, 0.20 + bow * 0.34, 0.36 - bow * 0.08),
            neck: Vec3(0, 0.24 + bow * 0.42, 0.46 - bow * 0.12),
            head: Vec3(0, 0.28 + bow * 0.48, 0.56 - bow * 0.16),
            lShoulder: Vec3(-0.19, 0.20 + bow * 0.34, 0.34 - bow * 0.10),
            rShoulder: Vec3(0.19, 0.20 + bow * 0.34, 0.34 - bow * 0.10),
            lElbow: Vec3(-0.20, 0.24 + bow * 0.28, 0.04),
            rElbow: Vec3(0.20, 0.24 + bow * 0.28, 0.04),
            lWrist: Vec3(-0.16, 0.38 + bow * 0.28, -0.26), // держит щиколотки!
            rWrist: Vec3(0.16, 0.38 + bow * 0.28, -0.26),
            lHip: const Vec3(-0.12, 0.13, -0.02),
            rHip: const Vec3(0.12, 0.13, -0.02),
            lKnee: Vec3(-0.14, 0.12 + bow * 0.22, -0.40 + bow * 0.06), // бёдра оторваны от пола!
            rKnee: Vec3(0.14, 0.12 + bow * 0.22, -0.40 + bow * 0.06),
            lAnkle: Vec3(-0.16, 0.38 + bow * 0.28, -0.28),
            rAnkle: Vec3(0.16, 0.38 + bow * 0.28, -0.28),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Лёжа на животе обхвати обе щиколотки руками'
              : '2/2 Толкни стопы назад-вверх — раскрой грудь дугой!',
        );

      case Motion3DType.yogaDancerPose:
        // Поза Танцора (Натараджасана — грациозный баланс на одной ноге!)
        final pose = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.92, 0),
            chest: Vec3(0, 1.32 - pose * 0.12, pose * 0.20),
            neck: Vec3(0, 1.46 - pose * 0.14, pose * 0.24),
            head: Vec3(0, 1.60 - pose * 0.16, pose * 0.28),
            lShoulder: Vec3(-0.19, 1.34 - pose * 0.12, pose * 0.20),
            rShoulder: Vec3(0.19, 1.34 - pose * 0.12, pose * 0.16),
            lElbow: Vec3(-0.16, 1.44 + pose * 0.08, 0.24 + pose * 0.28), // передняя рука грациозно вперёд-вверх!
            rElbow: Vec3(0.20, 1.18 + pose * 0.08, -0.14 - pose * 0.16),
            lWrist: Vec3(-0.12, 1.54 + pose * 0.16, 0.46 + pose * 0.38),
            rWrist: Vec3(0.16, 0.90 + pose * 0.54, -0.26 - pose * 0.34), // держит поднятую заднюю стопу!
            lHip: const Vec3(-0.11, 0.90, 0),
            rHip: const Vec3(0.11, 0.90, -0.02),
            lKnee: const Vec3(-0.12, 0.48, 0),
            rKnee: Vec3(0.14, 0.54 + pose * 0.42, -0.16 - pose * 0.32),
            lAnkle: const Vec3(-0.12, 0.05, 0),
            rAnkle: Vec3(0.16, 0.88 + pose * 0.56, -0.28 - pose * 0.34),
          ),
          gripPoint: Vec3(0.16, 0.89 + pose * 0.55, -0.27 - pose * 0.34),
          liveStepHint: s < 0.5
              ? '1/2 Захвати заднюю стопу рукой • Вытяни свободную руку вперёд'
              : '2/2 Толкай стопу вверх-назад, раскрывая грудь в балансе',
        );

      case Motion3DType.stretchHappyBaby:
        // Поза Счастливого ребёнка (Ананда Баласана — лёжа на спине, колени широко, ладони на стопах!)
        final sway = wave * 0.05;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(sway, 0.13, 0.14),
            chest: Vec3(sway * 0.5, 0.14, -0.26),
            neck: const Vec3(0, 0.13, -0.38),
            head: const Vec3(0, 0.12, -0.50),
            lShoulder: const Vec3(-0.19, 0.14, -0.26),
            rShoulder: const Vec3(0.19, 0.14, -0.26),
            lElbow: Vec3(-0.28 + sway, 0.36, -0.02),
            rElbow: Vec3(0.28 + sway, 0.36, -0.02),
            lWrist: Vec3(-0.34 + sway, 0.56, 0.18), // ладони держат внешние края стоп!
            rWrist: Vec3(0.34 + sway, 0.56, 0.18),
            lHip: Vec3(-0.13 + sway, 0.14, 0.14),
            rHip: Vec3(0.13 + sway, 0.14, 0.14),
            lKnee: Vec3(-0.36 + sway, 0.24, 0.16), // колени тянутся к подмышкам!
            rKnee: Vec3(0.36 + sway, 0.24, 0.16),
            lAnkle: Vec3(-0.34 + sway, 0.56, 0.18), // голени вертикальны, подошвы в небо!
            rAnkle: Vec3(0.34 + sway, 0.56, 0.18),
          ),
          liveStepHint: sway >= 0
              ? '1/2 Колени широко к подмышкам • Ладони на краях стоп'
              : '2/2 Мягкое покачивание — массаж поясницы и раскрытие таза',
        );

      // =======================================================================
      // КАРДИО / ЗАЛ / MMA — НЕДОСТАЮЩИЕ СПЕЦИАЛИЗИРОВАННЫЕ ДВИЖЕНИЯ
      // =======================================================================

      case Motion3DType.cardioRowingMachine:
        // Гребной тренажёр Concept2: толчок ногами → тяга к нижним рёбрам → возврат!
        final drive = s; // 0 = захват (колени согнуты, руки вперёд), 1 = финиш (ноги прямые, тяга к груди)
        final seatZ = 0.18 - drive * 0.42;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.32, seatZ),
            chest: Vec3(0, 0.68, seatZ + 0.16 - drive * 0.34),
            neck: Vec3(0, 0.80, seatZ + 0.20 - drive * 0.40),
            head: Vec3(0, 0.92, seatZ + 0.22 - drive * 0.46),
            lShoulder: Vec3(-0.19, 0.70, seatZ + 0.16 - drive * 0.34),
            rShoulder: Vec3(0.19, 0.70, seatZ + 0.16 - drive * 0.34),
            lElbow: Vec3(-0.22, 0.62, seatZ + 0.42 - drive * 0.66),
            rElbow: Vec3(0.22, 0.62, seatZ + 0.42 - drive * 0.66),
            lWrist: Vec3(-0.12, 0.60, seatZ + 0.66 - drive * 0.62), // рукоять гребли!
            rWrist: Vec3(0.12, 0.60, seatZ + 0.66 - drive * 0.62),
            lHip: Vec3(-0.12, 0.32, seatZ + 0.02),
            rHip: Vec3(0.12, 0.32, seatZ + 0.02),
            lKnee: Vec3(-0.13, 0.56 - drive * 0.26, seatZ + 0.28 + drive * 0.12),
            rKnee: Vec3(0.13, 0.56 - drive * 0.26, seatZ + 0.28 + drive * 0.12),
            lAnkle: const Vec3(-0.12, 0.20, 0.62), // стопы в ремнях!
            rAnkle: const Vec3(0.12, 0.20, 0.62),
          ),
          arrowFrom: const Vec3(0, 0.60, 0.60),
          arrowTo: const Vec3(0, 0.60, -0.20),
          liveStepHint: drive < 0.5
              ? '1/2 Мощный толчок ногами от упоров • Спина прямая'
              : '2/2 Доводка рукояти к нижним рёбрам и плавный откат',
        );

      case Motion3DType.cardioAirBike:
        // Велотренажёр Assault AirBike (педалирование + поочерёдный жим/тяга рукояток!)
        final a = t * math.pi * 2;
        final push = math.sin(a) * 0.24;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.74, -0.14),
            chest: const Vec3(0, 1.14, 0.04),
            neck: const Vec3(0, 1.26, 0.10),
            head: const Vec3(0, 1.38, 0.14),
            lShoulder: const Vec3(-0.19, 1.16, 0.04),
            rShoulder: const Vec3(0.19, 1.16, 0.04),
            lElbow: Vec3(-0.24, 1.02, 0.24 + push * 0.6),
            rElbow: Vec3(0.24, 1.02, 0.24 - push * 0.6),
            lWrist: Vec3(-0.26, 1.12, 0.44 + push),
            rWrist: Vec3(0.26, 1.12, 0.44 - push),
            lHip: const Vec3(-0.13, 0.72, -0.14),
            rHip: const Vec3(0.13, 0.72, -0.14),
            lKnee: Vec3(-0.15, 0.50 + math.sin(a) * 0.18, 0.14 + math.cos(a) * 0.10),
            rKnee: Vec3(0.15, 0.50 - math.sin(a) * 0.18, 0.14 - math.cos(a) * 0.10),
            lAnkle: Vec3(-0.15, 0.26 + math.sin(a) * 0.16, 0.14 + math.cos(a) * 0.16),
            rAnkle: Vec3(0.15, 0.26 - math.sin(a) * 0.16, 0.14 - math.cos(a) * 0.16),
          ),
          liveStepHint: push >= 0
              ? '1/2 Взрывная работа руками и ногами одновременно!'
              : '2/2 Держи ровный каденс и мощное дыхание',
        );

      case Motion3DType.cardioSkaterHops:
        // Конькобежец (Skaters) — латеральный прыжок влево-вправо с заведением задней ноги!
        final side = wave; // -1 (влево) .. +1 (вправо)
        final hop = (1.0 - side.abs()) * 0.12;
        final sx = side * 0.36;
        final rightSupport = side >= 0;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(sx, 0.76 + hop, 0),
            chest: Vec3(sx + side * 0.06, 1.14 + hop, 0.14),
            neck: Vec3(sx + side * 0.08, 1.26 + hop, 0.18),
            head: Vec3(sx + side * 0.08, 1.38 + hop, 0.20),
            lShoulder: Vec3(sx - 0.19, 1.16 + hop, 0.14),
            rShoulder: Vec3(sx + 0.19, 1.16 + hop, 0.14),
            lElbow: Vec3(sx - 0.10 + side * 0.22, 0.96 + hop, 0.26),
            rElbow: Vec3(sx + 0.10 + side * 0.22, 0.96 + hop, 0.02),
            lWrist: Vec3(sx + side * 0.34, 0.88 + hop, 0.34),
            rWrist: Vec3(sx - side * 0.26, 0.92 + hop, -0.14),
            lHip: Vec3(sx - 0.12, 0.74 + hop, 0),
            rHip: Vec3(sx + 0.12, 0.74 + hop, 0),
            lKnee: rightSupport
                ? Vec3(sx + 0.16, 0.44 + hop, -0.26) // задняя нога уходит крестом назад!
                : Vec3(sx - 0.14, 0.42 + hop, 0.12),
            rKnee: rightSupport
                ? Vec3(sx + 0.14, 0.42 + hop, 0.12)
                : Vec3(sx - 0.16, 0.44 + hop, -0.26),
            lAnkle: rightSupport
                ? Vec3(sx + 0.34, 0.16 + hop, -0.44)
                : Vec3(sx - 0.14, 0.05 + hop * 0.6, 0.06),
            rAnkle: rightSupport
                ? Vec3(sx + 0.14, 0.05 + hop * 0.6, 0.06)
                : Vec3(sx - 0.34, 0.16 + hop, -0.44),
          ),
          liveStepHint: rightSupport
              ? '1/2 Мягкий прыжок вправо • Задняя нога заводится назад'
              : '2/2 Взрывной толчок влево • Руки помогают балансу',
        );

      case Motion3DType.strengthCalfRaise:
        // Подъёмы на носки стоя с паузой (икры!)
        final rise = s * 0.11;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.92 + rise, 0),
            chest: Vec3(0, 1.34 + rise, 0),
            neck: Vec3(0, 1.48 + rise, 0),
            head: Vec3(0, 1.62 + rise, 0),
            lShoulder: Vec3(-0.20, 1.36 + rise, 0),
            rShoulder: Vec3(0.20, 1.36 + rise, 0),
            lElbow: Vec3(-0.24, 1.12 + rise, 0.04),
            rElbow: Vec3(0.24, 1.12 + rise, 0.04),
            lWrist: Vec3(-0.16, 0.92 + rise, 0.06),
            rWrist: Vec3(0.16, 0.92 + rise, 0.06),
            lHip: Vec3(-0.12, 0.90 + rise, 0),
            rHip: Vec3(0.12, 0.90 + rise, 0),
            lKnee: Vec3(-0.13, 0.48 + rise, 0),
            rKnee: Vec3(0.13, 0.48 + rise, 0),
            lAnkle: Vec3(-0.14, 0.05 + rise, 0), // высокий выход на носки!
            rAnkle: Vec3(0.14, 0.05 + rise, 0),
          ),
          arrowFrom: const Vec3(0.26, 0.06, 0),
          arrowTo: const Vec3(0.26, 0.24, 0),
          liveStepHint: s < 0.5
              ? '1/2 Высокий выход на носки • Пауза в пике на икры'
              : '2/2 Медленное опускание пяток до полного контроля',
        );

      case Motion3DType.strengthLatPulldown:
        // Тяга верхнего блока к груди сидя (широкий хват)
        final pull = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.48, 0),
            chest: Vec3(0, 0.90, -0.04 - pull * 0.06),
            neck: Vec3(0, 1.04, -0.05 - pull * 0.06),
            head: Vec3(0, 1.18, -0.05 - pull * 0.06),
            lShoulder: Vec3(-0.20, 0.92, -0.04 - pull * 0.06),
            rShoulder: Vec3(0.20, 0.92, -0.04 - pull * 0.06),
            lElbow: Vec3(-0.34 - (1 - pull) * 0.06, 1.24 - pull * 0.48, 0.02),
            rElbow: Vec3(0.34 + (1 - pull) * 0.06, 1.24 - pull * 0.48, 0.02),
            lWrist: Vec3(-0.42, 1.56 - pull * 0.58, 0.06),
            rWrist: Vec3(0.42, 1.56 - pull * 0.58, 0.06),
            lHip: const Vec3(-0.13, 0.46, 0.04),
            rHip: const Vec3(0.13, 0.46, 0.04),
            lKnee: const Vec3(-0.15, 0.44, 0.42),
            rKnee: const Vec3(0.15, 0.44, 0.42),
            lAnkle: const Vec3(-0.15, 0.05, 0.40),
            rAnkle: const Vec3(0.15, 0.05, 0.40),
          ),
          arrowFrom: const Vec3(0, 1.56, 0.06),
          arrowTo: const Vec3(0, 0.96, 0.06),
          liveStepHint: s < 0.5
              ? '1/2 Тяни рукоять к верху груди • Локти строго вниз'
              : '2/2 Своди лопатки внизу и плавно отпускай вверх',
        );

      case Motion3DType.medBallChestPass:
        // Выбрасывание медицинбола от груди вперёд в стену
        final push = s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.84, -0.06 + push * 0.10),
            chest: Vec3(0, 1.24, 0.04 + push * 0.14),
            neck: Vec3(0, 1.38, 0.06 + push * 0.16),
            head: Vec3(0, 1.52, 0.08 + push * 0.16),
            lShoulder: Vec3(-0.20, 1.26, 0.04 + push * 0.14),
            rShoulder: Vec3(0.20, 1.26, 0.04 + push * 0.14),
            lElbow: Vec3(-0.26 + push * 0.10, 1.18, 0.16 + push * 0.30),
            rElbow: Vec3(0.26 - push * 0.10, 1.18, 0.16 + push * 0.30),
            lWrist: Vec3(-0.12, 1.22, 0.28 + push * 0.48),
            rWrist: Vec3(0.12, 1.22, 0.28 + push * 0.48),
            lHip: Vec3(-0.13, 0.82, -0.04 + push * 0.08),
            rHip: Vec3(0.13, 0.82, -0.08 + push * 0.06),
            lKnee: Vec3(-0.15, 0.44, 0.20 + push * 0.08),
            rKnee: Vec3(0.16, 0.44, -0.18),
            lAnkle: const Vec3(-0.15, 0.05, 0.22),
            rAnkle: const Vec3(0.18, 0.05, -0.26),
            impactFlash: push > 0.88,
            impactPos: push > 0.88 ? const Vec3(0, 1.22, 0.82) : null,
          ),
          liveStepHint: s < 0.5
              ? '1/2 Заряди ноги и корпус • Мяч плотно у груди'
              : '2/2 Взрывной толчок вперёд всей массой тела!',
        );

      case Motion3DType.mmaGroundAndPound:
        // MMA Граунд-энд-паунд: атлет СВЕРХУ в маунте над 3D-партнёром наносит поочерёдные удары!
        final punch = wave; // -1 = левый удар, +1 = правый удар
        final lDrop = punch < 0 ? (-punch) : 0.0;
        final rDrop = punch >= 0 ? punch : 0.0;
        final hitL = lDrop > 0.82;
        final hitR = rDrop > 0.82;
        final ath = Skeleton3D(
          pelvis: const Vec3(0, 0.34, 0.08),
          chest: Vec3(punch * 0.06, 0.72 - (lDrop + rDrop) * 0.10, 0.24),
          neck: Vec3(punch * 0.07, 0.84 - (lDrop + rDrop) * 0.10, 0.30),
          head: Vec3(punch * 0.08, 0.94 - (lDrop + rDrop) * 0.10, 0.36),
          lShoulder: Vec3(-0.19, 0.74 - lDrop * 0.12, 0.24 + lDrop * 0.08),
          rShoulder: Vec3(0.19, 0.74 - rDrop * 0.12, 0.24 + rDrop * 0.08),
          lElbow: Vec3(-0.24, 0.68 - lDrop * 0.24, 0.30 + lDrop * 0.10),
          rElbow: Vec3(0.24, 0.68 - rDrop * 0.24, 0.30 + rDrop * 0.10),
          lWrist: Vec3(-0.10 + lDrop * 0.06, 0.74 - lDrop * 0.46, 0.34 + lDrop * 0.14),
          rWrist: Vec3(0.10 - rDrop * 0.06, 0.74 - rDrop * 0.46, 0.34 + rDrop * 0.14),
          lHip: const Vec3(-0.16, 0.32, 0.08),
          rHip: const Vec3(0.16, 0.32, 0.08),
          lKnee: const Vec3(-0.28, 0.10, 0.16), // колени сжимают корпус партнёра в маунте!
          rKnee: const Vec3(0.28, 0.10, 0.16),
          lAnkle: const Vec3(-0.22, 0.06, -0.22),
          rAnkle: const Vec3(0.22, 0.06, -0.22),
          impactFlash: hitL || hitR,
          impactPos: hitL
              ? const Vec3(-0.04, 0.26, 0.48)
              : (hitR ? const Vec3(0.04, 0.26, 0.48) : null),
        );
        const partner = Skeleton3D(
          pelvis: Vec3(0, 0.12, 0.04),
          chest: Vec3(0, 0.14, 0.38),
          neck: Vec3(0, 0.14, 0.50),
          head: Vec3(0, 0.16, 0.62),
          lShoulder: Vec3(0.18, 0.14, 0.38),
          rShoulder: Vec3(-0.18, 0.14, 0.38),
          lElbow: Vec3(0.22, 0.26, 0.46),
          rElbow: Vec3(-0.22, 0.26, 0.46),
          lWrist: Vec3(0.10, 0.32, 0.56), // защита головы руками
          rWrist: Vec3(-0.10, 0.32, 0.56),
          lHip: Vec3(0.12, 0.12, 0.04),
          rHip: Vec3(-0.12, 0.12, 0.04),
          lKnee: Vec3(0.14, 0.10, -0.34),
          rKnee: Vec3(-0.14, 0.10, -0.34),
          lAnkle: Vec3(0.14, 0.06, -0.72),
          rAnkle: Vec3(-0.14, 0.06, -0.72),
          torsoYaw: math.pi,
        );
        return Scene3DPose(
          athlete: ath,
          partner: partner,
          liveStepHint: punch >= 0
              ? '1/2 Плотный контроль тазом в маунте • Правый удар сверху!'
              : '2/2 Левый удар с вкручиванием плеча • Держи баланс!',
        );

      default:
        return null;
    }
  }
}
