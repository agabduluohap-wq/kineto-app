import 'dart:math' as math;
import 'exercise_3d_choreography.dart';

/// Плавная кривая (smoothstep) для естественных переходов между фазами 3D-приёма
double _smooth(double x) {
  final c = x.clamp(0.0, 1.0);
  return c * c * (3.0 - 2.0 * c);
}

/// Удобный хелпер для 3-фазной анимации:
/// 0.00..0.34 -> A → B (вход/заход)
/// 0.34..0.72 -> B → C (пик/захват/фиксация)
/// 0.72..1.00 -> C → A (возврат в исходную)
(Skeleton3D, Skeleton3D?) _threePhasePair(
  double t,
  Skeleton3D a1,
  Skeleton3D a2,
  Skeleton3D a3,
  Skeleton3D p1,
  Skeleton3D p2,
  Skeleton3D p3, {
  bool impactAtPeak = false,
  Vec3? peakImpact,
}) {
  if (t < 0.34) {
    final k = _smooth(t / 0.34);
    return (Skeleton3D.lerp(a1, a2, k), Skeleton3D.lerp(p1, p2, k));
  } else if (t < 0.74) {
    final k = _smooth((t - 0.34) / 0.40);
    final ath = Skeleton3D.lerp(a2, a3, k);
    final part = Skeleton3D.lerp(p2, p3, k);
    if (impactAtPeak && k > 0.55 && k < 0.92 && peakImpact != null) {
      return (ath.withImpact(peakImpact), part);
    }
    return (ath, part);
  } else {
    final k = _smooth((t - 0.74) / 0.26);
    return (Skeleton3D.lerp(a3, a1, k), Skeleton3D.lerp(p3, p1, k));
  }
}

/// Плавная йога-кривая: вход (0..0.28) → глубокая фиксация с микродвижением дыхания (0.28..0.78) → выход (0.78..1.0)
Skeleton3D _yogaHoldFlow(
  double t,
  Skeleton3D entry,
  Skeleton3D peak,
  Skeleton3D peakBreath,
) {
  if (t < 0.26) {
    return Skeleton3D.lerp(entry, peak, _smooth(t / 0.26));
  } else if (t < 0.78) {
    final br = 0.5 - 0.5 * math.cos(((t - 0.26) / 0.52) * math.pi * 2);
    return Skeleton3D.lerp(peak, peakBreath, br);
  } else {
    return Skeleton3D.lerp(peak, entry, _smooth((t - 0.78) / 0.22));
  }
}

/// Поворот всего скелета вокруг Y + смещение на вектор offset
Skeleton3D _placeSkeleton(Skeleton3D sk, {double yaw = 0, Vec3 offset = const Vec3(0, 0, 0)}) {
  Vec3 xf(Vec3 v) => (yaw == 0 ? v : v.rotateY(yaw)) + offset;
  return Skeleton3D(
    pelvis: xf(sk.pelvis),
    chest: xf(sk.chest),
    neck: xf(sk.neck),
    head: xf(sk.head),
    lShoulder: xf(sk.lShoulder),
    rShoulder: xf(sk.rShoulder),
    lElbow: xf(sk.lElbow),
    rElbow: xf(sk.rElbow),
    lWrist: xf(sk.lWrist),
    rWrist: xf(sk.rWrist),
    lHip: xf(sk.lHip),
    rHip: xf(sk.rHip),
    lKnee: xf(sk.lKnee),
    rKnee: xf(sk.rKnee),
    lAnkle: xf(sk.lAnkle),
    rAnkle: xf(sk.rAnkle),
    torsoYaw: sk.torsoYaw + yaw,
    impactFlash: sk.impactFlash,
    impactPos: sk.impactPos != null ? xf(sk.impactPos!) : null,
  );
}

/// Нейтральная стойка спарринг-партнёра лицом к зрителю (+Z), которую мы разворачиваем на 180° (лицом к атлету)
const Skeleton3D _baseOpponentStance = Skeleton3D(
  pelvis: Vec3(0, 0.88, 0),
  chest: Vec3(0, 1.30, 0.04),
  neck: Vec3(0, 1.44, 0.06),
  head: Vec3(0, 1.58, 0.08),
  lShoulder: Vec3(-0.20, 1.34, 0.06),
  rShoulder: Vec3(0.20, 1.34, 0.00),
  lElbow: Vec3(-0.22, 1.12, 0.22),
  rElbow: Vec3(0.22, 1.12, 0.16),
  lWrist: Vec3(-0.14, 1.24, 0.36),
  rWrist: Vec3(0.14, 1.24, 0.30),
  lHip: Vec3(-0.13, 0.86, 0.04),
  rHip: Vec3(0.13, 0.86, -0.04),
  lKnee: Vec3(-0.16, 0.45, 0.16),
  rKnee: Vec3(0.16, 0.45, -0.10),
  lAnkle: Vec3(-0.18, 0.05, 0.18),
  rAnkle: Vec3(0.18, 0.05, -0.18),
);

/// Расширенная библиотека 3D-хореографий:
/// - Единоборства с реальным 3D спарринг-партнёром (проход в ноги, в одну ногу, в пятку, спрол, броски, клинч, защита)
/// - Детализированные 3D-асаны йоги и растяжки (Воин I/II/III, Дерево, Треугольник, Голубь, Бабочка, Лодка, Шпагат и др.)
class Extra3DChoreographies {
  static Scene3DPose? evaluateScene(Motion3DType motion, double t) {
    final s = 0.5 - 0.5 * math.cos(t * math.pi * 2);

    switch (motion) {
      // =======================================================================
      // 1. ПРОХОД В ПЯТКУ (ANKLE PICK) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.wrestlingAnklePick:
        // Фаза 1: Стойка, левая рука атлета на шее партнёра (Collar Tie), партнёр напротив
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.82, -0.44),
          chest: Vec3(0, 1.20, -0.32),
          neck: Vec3(0, 1.33, -0.26),
          head: Vec3(0, 1.46, -0.22),
          lShoulder: Vec3(-0.19, 1.23, -0.30),
          rShoulder: Vec3(0.19, 1.23, -0.34),
          lElbow: Vec3(-0.16, 1.26, -0.06),
          rElbow: Vec3(0.22, 1.02, -0.18),
          lWrist: Vec3(-0.04, 1.42, 0.24), // захват за шею партнёра!
          rWrist: Vec3(0.18, 0.96, -0.02),
          lHip: Vec3(-0.13, 0.80, -0.40),
          rHip: Vec3(0.13, 0.80, -0.48),
          lKnee: Vec3(-0.16, 0.43, -0.24),
          rKnee: Vec3(0.18, 0.43, -0.56),
          lAnkle: Vec3(-0.18, 0.05, -0.20),
          rAnkle: Vec3(0.20, 0.05, -0.68),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.42));

        // Фаза 2: Резкая смена уровня! Левая рука тянет голову партнёра вниз-назад,
        // правая рука ныряет прямо к ПЯТКЕ передней ноги партнёра (z ≈ 0.24, y ≈ 0.08)!
        const a2 = Skeleton3D(
          pelvis: Vec3(0.02, 0.46, -0.26),
          chest: Vec3(0.02, 0.72, -0.02),
          neck: Vec3(0.02, 0.80, 0.08),
          head: Vec3(0.02, 0.90, 0.16),
          lShoulder: Vec3(-0.17, 0.74, 0.00),
          rShoulder: Vec3(0.19, 0.68, -0.02),
          lElbow: Vec3(-0.14, 0.96, 0.16),
          rElbow: Vec3(0.22, 0.38, 0.12),
          lWrist: Vec3(-0.02, 1.18, 0.28), // давит голову партнёра
          rWrist: Vec3(0.16, 0.09, 0.25), // ЗАХВАТ ЗА ПЯТКУ партнёра!
          lHip: Vec3(-0.12, 0.44, -0.24),
          rHip: Vec3(0.14, 0.44, -0.28),
          lKnee: Vec3(-0.18, 0.12, -0.04), // переднее колено низко у ковра
          rKnee: Vec3(0.20, 0.34, -0.46),
          lAnkle: Vec3(-0.20, 0.05, -0.18),
          rAnkle: Vec3(0.22, 0.05, -0.66),
        );
        final p2 = const Skeleton3D(
          pelvis: Vec3(0, 0.84, 0.46),
          chest: Vec3(0, 1.18, 0.36),
          neck: Vec3(0, 1.28, 0.30),
          head: Vec3(0, 1.36, 0.24), // голова загружена вниз на переднюю ногу
          lShoulder: Vec3(0.19, 1.20, 0.34),
          rShoulder: Vec3(-0.19, 1.20, 0.38),
          lElbow: Vec3(0.22, 0.98, 0.22),
          rElbow: Vec3(-0.22, 1.02, 0.26),
          lWrist: Vec3(0.14, 1.06, 0.08),
          rWrist: Vec3(-0.14, 1.10, 0.12),
          lHip: Vec3(0.13, 0.82, 0.42),
          rHip: Vec3(-0.13, 0.82, 0.50),
          lKnee: Vec3(0.16, 0.44, 0.26), // загруженная передняя нога
          rKnee: Vec3(-0.16, 0.44, 0.58),
          lAnkle: Vec3(0.17, 0.05, 0.24), // ПЯТКА в захвате!
          rAnkle: Vec3(-0.18, 0.05, 0.66),
          torsoYaw: math.pi,
        );

        // Фаза 3: Рычаг! Пятка подсекается вверх-на себя, а левая рука толкает плечо/голову назад — партнёр заваливается на спину!
        const a3 = Skeleton3D(
          pelvis: Vec3(0.04, 0.62, 0.04),
          chest: Vec3(0.04, 0.92, 0.26),
          neck: Vec3(0.04, 1.02, 0.34),
          head: Vec3(0.04, 1.12, 0.40),
          lShoulder: Vec3(-0.16, 0.94, 0.28),
          rShoulder: Vec3(0.20, 0.88, 0.24),
          lElbow: Vec3(-0.12, 0.98, 0.46),
          rElbow: Vec3(0.22, 0.58, 0.32),
          lWrist: Vec3(-0.02, 1.02, 0.62), // толкает корпус партнёра назад!
          rWrist: Vec3(0.16, 0.34, 0.32), // поднимает пятку вверх!
          lHip: Vec3(-0.10, 0.60, 0.06),
          rHip: Vec3(0.14, 0.60, 0.00),
          lKnee: Vec3(-0.14, 0.32, 0.26),
          rKnee: Vec3(0.18, 0.36, -0.22),
          lAnkle: Vec3(-0.16, 0.05, 0.16),
          rAnkle: Vec3(0.20, 0.05, -0.44),
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(0, 0.44, 0.64),
          chest: Vec3(0, 0.72, 0.88),
          neck: Vec3(0, 0.80, 0.96),
          head: Vec3(0, 0.86, 1.04), // заваливается назад!
          lShoulder: Vec3(0.19, 0.74, 0.86),
          rShoulder: Vec3(-0.19, 0.74, 0.90),
          lElbow: Vec3(0.26, 0.62, 0.70),
          rElbow: Vec3(-0.26, 0.56, 0.78),
          lWrist: Vec3(0.28, 0.44, 0.58),
          rWrist: Vec3(-0.28, 0.32, 0.74),
          lHip: Vec3(0.13, 0.42, 0.60),
          rHip: Vec3(-0.13, 0.42, 0.66),
          lKnee: Vec3(0.15, 0.44, 0.42),
          rKnee: Vec3(-0.16, 0.28, 0.80),
          lAnkle: Vec3(0.16, 0.34, 0.30), // пятка поднята в руках атлета!
          rAnkle: Vec3(-0.18, 0.08, 0.88),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a3,
          p1,
          p2,
          p3,
          impactAtPeak: true,
          peakImpact: const Vec3(0.16, 0.18, 0.28),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.24 && t < 0.82 ? part!.lAnkle : null,
          arrowFrom: const Vec3(0.16, 0.14, 0.24),
          arrowTo: const Vec3(-0.04, 0.85, 0.88),
          liveStepHint: t < 0.34
              ? '1/3 Захват шеи • Загрузи переднюю ногу партнёра'
              : (t < 0.74
                  ? '2/3 Подхват за ПЯТКУ + толчок в плечо!'
                  : '3/3 Выведение из равновесия и перевод на ковёр'),
        );

      // =======================================================================
      // 2. ПРОХОД В ДВЕ НОГИ (DOUBLE LEG TAKEDOWN) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.wrestlingDoubleLeg:
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.80, -0.52),
          chest: Vec3(0, 1.18, -0.38),
          neck: Vec3(0, 1.30, -0.32),
          head: Vec3(0, 1.44, -0.28),
          lShoulder: Vec3(-0.20, 1.20, -0.36),
          rShoulder: Vec3(0.20, 1.20, -0.40),
          lElbow: Vec3(-0.22, 0.98, -0.20),
          rElbow: Vec3(0.22, 0.98, -0.24),
          lWrist: Vec3(-0.16, 1.02, -0.02),
          rWrist: Vec3(0.16, 1.02, -0.06),
          lHip: Vec3(-0.13, 0.78, -0.48),
          rHip: Vec3(0.13, 0.78, -0.56),
          lKnee: Vec3(-0.16, 0.42, -0.30),
          rKnee: Vec3(0.18, 0.42, -0.64),
          lAnkle: Vec3(-0.16, 0.05, -0.26),
          rAnkle: Vec3(0.20, 0.05, -0.76),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.46));

        // Фаза 2: Выстрел (Penetration step) — колено между ног партнёра, голова СНАРУЖИ бедра, обе руки за коленями!
        const a2 = Skeleton3D(
          pelvis: Vec3(0.0, 0.48, -0.14),
          chest: Vec3(0.04, 0.76, 0.14),
          neck: Vec3(0.10, 0.86, 0.24),
          head: Vec3(0.18, 0.94, 0.30), // голова прижата снаружи бедра!
          lShoulder: Vec3(-0.15, 0.78, 0.16),
          rShoulder: Vec3(0.22, 0.78, 0.14),
          lElbow: Vec3(-0.22, 0.62, 0.36),
          rElbow: Vec3(0.26, 0.62, 0.34),
          lWrist: Vec3(-0.12, 0.56, 0.54), // обхват под обоими коленями!
          rWrist: Vec3(0.12, 0.56, 0.52),
          lHip: Vec3(-0.13, 0.46, -0.12),
          rHip: Vec3(0.13, 0.46, -0.16),
          lKnee: Vec3(-0.08, 0.09, 0.18), // проходное колено на ковре!
          rKnee: Vec3(0.22, 0.36, -0.32),
          lAnkle: Vec3(-0.10, 0.05, -0.16),
          rAnkle: Vec3(0.24, 0.05, -0.44),
        );
        final p2 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0.04, 0.44));

        // Фаза 3: Подъём и сбивание диагонально вбок-назад (Finish the Double!)
        const a3 = Skeleton3D(
          pelvis: Vec3(-0.08, 0.78, 0.18),
          chest: Vec3(-0.14, 1.12, 0.38),
          neck: Vec3(-0.12, 1.24, 0.44),
          head: Vec3(-0.04, 1.34, 0.48),
          lShoulder: Vec3(-0.30, 1.14, 0.38),
          rShoulder: Vec3(0.06, 1.14, 0.38),
          lElbow: Vec3(-0.32, 0.96, 0.58),
          rElbow: Vec3(0.10, 0.94, 0.58),
          lWrist: Vec3(-0.16, 0.88, 0.68),
          rWrist: Vec3(0.04, 0.88, 0.68),
          lHip: Vec3(-0.20, 0.76, 0.20),
          rHip: Vec3(0.04, 0.76, 0.16),
          lKnee: Vec3(-0.26, 0.42, 0.36),
          rKnee: Vec3(0.10, 0.44, 0.02),
          lAnkle: Vec3(-0.28, 0.05, 0.34),
          rAnkle: Vec3(0.14, 0.05, -0.14),
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(-0.16, 0.86, 0.66),
          chest: Vec3(-0.42, 0.64, 0.86),
          neck: Vec3(-0.52, 0.58, 0.92),
          head: Vec3(-0.62, 0.54, 0.98),
          lShoulder: Vec3(-0.34, 0.74, 0.84),
          rShoulder: Vec3(-0.48, 0.50, 0.88),
          lElbow: Vec3(-0.26, 0.64, 0.68),
          rElbow: Vec3(-0.54, 0.36, 0.76),
          lWrist: Vec3(-0.20, 0.48, 0.56),
          rWrist: Vec3(-0.56, 0.22, 0.72),
          lHip: Vec3(-0.06, 0.86, 0.64),
          rHip: Vec3(-0.26, 0.82, 0.68),
          lKnee: Vec3(0.04, 0.88, 0.52), // ноги партнёра оторваны от ковра!
          rKnee: Vec3(-0.18, 0.84, 0.54),
          lAnkle: Vec3(0.12, 0.74, 0.34),
          rAnkle: Vec3(-0.12, 0.66, 0.36),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a3,
          p1,
          p2,
          p3,
          impactAtPeak: true,
          peakImpact: const Vec3(0.0, 0.76, 0.46),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.25 && t < 0.82
              ? Vec3.lerp(part!.lKnee, part.rKnee, 0.5)
              : null,
          arrowFrom: const Vec3(0.0, 0.65, -0.15),
          arrowTo: const Vec3(-0.42, 0.70, 0.84),
          liveStepHint: t < 0.34
              ? '1/3 Смена уровня и проходной шаг коленом'
              : (t < 0.74
                  ? '2/3 Плотный обхват двух коленей • Голова снаружи!'
                  : '3/3 Взрывной толчок плечом и перевод в партер'),
        );

      // =======================================================================
      // 3. ПРОХОД В ОДНУ НОГУ (SINGLE LEG) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.wrestlingSingleLeg:
        const a1 = Skeleton3D(
          pelvis: Vec3(-0.06, 0.80, -0.50),
          chest: Vec3(-0.06, 1.18, -0.36),
          neck: Vec3(-0.06, 1.30, -0.30),
          head: Vec3(-0.06, 1.44, -0.26),
          lShoulder: Vec3(-0.24, 1.20, -0.34),
          rShoulder: Vec3(0.14, 1.20, -0.38),
          lElbow: Vec3(-0.24, 0.98, -0.18),
          rElbow: Vec3(0.16, 0.98, -0.22),
          lWrist: Vec3(-0.16, 1.02, 0.00),
          rWrist: Vec3(0.10, 1.02, -0.04),
          lHip: Vec3(-0.18, 0.78, -0.46),
          rHip: Vec3(0.06, 0.78, -0.54),
          lKnee: Vec3(-0.20, 0.42, -0.28),
          rKnee: Vec3(0.12, 0.42, -0.62),
          lAnkle: Vec3(-0.20, 0.05, -0.24),
          rAnkle: Vec3(0.14, 0.05, -0.74),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.44));

        // Фаза 2: Вход в переднюю ногу партнёра — голова ВНУТРИ (к груди партнёра), обе руки обхватывают одну ногу!
        const a2 = Skeleton3D(
          pelvis: Vec3(0.08, 0.50, -0.16),
          chest: Vec3(0.06, 0.80, 0.08),
          neck: Vec3(0.02, 0.92, 0.16),
          head: Vec3(-0.02, 1.04, 0.22), // голова прижата ВНУТРИ к груди!
          lShoulder: Vec3(-0.12, 0.82, 0.10),
          rShoulder: Vec3(0.24, 0.80, 0.08),
          lElbow: Vec3(-0.04, 0.66, 0.28),
          rElbow: Vec3(0.30, 0.62, 0.24),
          lWrist: Vec3(0.14, 0.54, 0.34), // замок вокруг ОДНОЙ ноги партнёра!
          rWrist: Vec3(0.18, 0.52, 0.32),
          lHip: Vec3(-0.04, 0.48, -0.14),
          rHip: Vec3(0.20, 0.48, -0.18),
          lKnee: Vec3(-0.06, 0.10, 0.14),
          rKnee: Vec3(0.26, 0.38, -0.34),
          lAnkle: Vec3(-0.08, 0.05, -0.16),
          rAnkle: Vec3(0.28, 0.05, -0.48),
        );
        final p2 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.42));

        // Фаза 3: Подъём одной ноги вверх к поясу! Партнёр теряет опору на одной ноге!
        const a3 = Skeleton3D(
          pelvis: Vec3(0.10, 0.84, -0.02),
          chest: Vec3(0.06, 1.24, 0.06),
          neck: Vec3(0.02, 1.38, 0.10),
          head: Vec3(-0.02, 1.50, 0.14),
          lShoulder: Vec3(-0.12, 1.26, 0.08),
          rShoulder: Vec3(0.24, 1.24, 0.06),
          lElbow: Vec3(-0.04, 1.04, 0.24),
          rElbow: Vec3(0.30, 1.02, 0.22),
          lWrist: Vec3(0.12, 0.94, 0.30), // держит ногу партнёра высоко!
          rWrist: Vec3(0.18, 0.92, 0.28),
          lHip: Vec3(-0.02, 0.82, 0.00),
          rHip: Vec3(0.22, 0.82, -0.04),
          lKnee: Vec3(-0.04, 0.44, 0.14),
          rKnee: Vec3(0.26, 0.44, -0.14),
          lAnkle: Vec3(-0.06, 0.05, 0.12),
          rAnkle: Vec3(0.28, 0.05, -0.24),
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(-0.06, 0.90, 0.56),
          chest: Vec3(-0.12, 1.24, 0.72),
          neck: Vec3(-0.14, 1.36, 0.78),
          head: Vec3(-0.16, 1.48, 0.84),
          lShoulder: Vec3(0.08, 1.26, 0.68),
          rShoulder: Vec3(-0.30, 1.24, 0.74),
          lElbow: Vec3(0.16, 1.12, 0.50),
          rElbow: Vec3(-0.38, 1.16, 0.62),
          lWrist: Vec3(0.10, 1.18, 0.34),
          rWrist: Vec3(-0.46, 1.28, 0.52),
          lHip: Vec3(0.06, 0.90, 0.52),
          rHip: Vec3(-0.18, 0.86, 0.58),
          lKnee: Vec3(0.14, 0.92, 0.30), // захваченная нога высоко в воздухе!
          rKnee: Vec3(-0.20, 0.46, 0.64),
          lAnkle: Vec3(0.14, 0.96, 0.06),
          rAnkle: Vec3(-0.22, 0.05, 0.68),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(t, a1, a2, a3, p1, p2, p3);
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.25 && t < 0.84 ? part!.lKnee : null,
          arrowFrom: const Vec3(0.16, 0.35, 0.28),
          arrowTo: const Vec3(0.14, 1.00, 0.14),
          liveStepHint: t < 0.34
              ? '1/3 Шаг к передней ноге • Голова ВНУТРИ у груди'
              : (t < 0.74
                  ? '2/3 Замок вокруг одной ноги • Подъём до пояса!'
                  : '3/3 Выведение из равновесия и сваливание'),
        );

      // =======================================================================
      // 4. СПРОЛ ПРОТИВ ПРОХОДА 3D-ПАРТНЁРА (SPRAWL DEFENSE)
      // =======================================================================
      case Motion3DType.mmaSprawl:
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.88, -0.34),
          chest: Vec3(0, 1.30, -0.28),
          neck: Vec3(0, 1.44, -0.26),
          head: Vec3(0, 1.58, -0.24),
          lShoulder: Vec3(-0.20, 1.34, -0.28),
          rShoulder: Vec3(0.20, 1.34, -0.30),
          lElbow: Vec3(-0.22, 1.12, -0.14),
          rElbow: Vec3(0.22, 1.12, -0.14),
          lWrist: Vec3(-0.16, 1.30, -0.02),
          rWrist: Vec3(0.16, 1.30, -0.02),
          lHip: Vec3(-0.13, 0.86, -0.34),
          rHip: Vec3(0.13, 0.86, -0.36),
          lKnee: Vec3(-0.16, 0.46, -0.24),
          rKnee: Vec3(0.16, 0.46, -0.40),
          lAnkle: Vec3(-0.18, 0.05, -0.20),
          rAnkle: Vec3(0.18, 0.05, -0.46),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.48));

        // Фаза 2-3: Партнёр ныряет в ноги, атлет выбрасывает ноги назад и давит тазом сверху на спину партнёра!
        const a2 = Skeleton3D(
          pelvis: Vec3(0, 0.48, -0.22),
          chest: Vec3(0, 0.62, 0.14),
          neck: Vec3(0, 0.70, 0.24),
          head: Vec3(0, 0.80, 0.30),
          lShoulder: Vec3(-0.20, 0.62, 0.16),
          rShoulder: Vec3(0.20, 0.62, 0.16),
          lElbow: Vec3(-0.24, 0.44, 0.28),
          rElbow: Vec3(0.24, 0.44, 0.28),
          lWrist: Vec3(-0.18, 0.34, 0.34), // прижимает плечи/голову атакующего!
          rWrist: Vec3(0.18, 0.34, 0.34),
          lHip: Vec3(-0.14, 0.46, -0.24),
          rHip: Vec3(0.14, 0.46, -0.24),
          lKnee: Vec3(-0.22, 0.22, -0.62),
          rKnee: Vec3(0.22, 0.22, -0.62),
          lAnkle: Vec3(-0.28, 0.05, -0.96),
          rAnkle: Vec3(0.28, 0.05, -0.96),
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(0, 0.32, 0.46),
          chest: Vec3(0, 0.38, 0.14),
          neck: Vec3(0, 0.36, 0.04),
          head: Vec3(0, 0.32, -0.06), // остановлен тазом атлета!
          lShoulder: Vec3(0.19, 0.38, 0.14),
          rShoulder: Vec3(-0.19, 0.38, 0.14),
          lElbow: Vec3(0.24, 0.22, 0.02),
          rElbow: Vec3(-0.24, 0.22, 0.02),
          lWrist: Vec3(0.22, 0.08, -0.08),
          rWrist: Vec3(-0.22, 0.08, -0.08),
          lHip: Vec3(0.13, 0.30, 0.46),
          rHip: Vec3(-0.13, 0.30, 0.46),
          lKnee: Vec3(0.16, 0.10, 0.34),
          rKnee: Vec3(-0.16, 0.10, 0.56),
          lAnkle: Vec3(0.16, 0.05, 0.64),
          rAnkle: Vec3(-0.16, 0.05, 0.80),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a2,
          p1,
          p2,
          p2,
          impactAtPeak: true,
          peakImpact: const Vec3(0, 0.46, 0.14),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.25 && t < 0.78 ? part!.chest : null,
          arrowFrom: const Vec3(0, 0.82, -0.34),
          arrowTo: const Vec3(0, 0.20, -0.90),
          liveStepHint: t < 0.34
              ? '1/3 Партнёр проходит в ноги — реакция!'
              : (t < 0.74
                  ? '2/3 Отброс ног назад • Тяжёлый таз на спину!'
                  : '3/3 Контроль головы и быстрый возврат в стойку'),
        );

      // =======================================================================
      // 5. ДЗЮДО: БРОСОК ЧЕРЕЗ БЕДРО / СПИНУ (О-ГОСИ / СЭОЙ-НАГЭ) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.judoUchikomi:
        // Фаза 1: Захват рукава и отворота (Куми-ката) лицом друг к другу
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.88, -0.36),
          chest: Vec3(0, 1.30, -0.32),
          neck: Vec3(0, 1.44, -0.30),
          head: Vec3(0, 1.58, -0.28),
          lShoulder: Vec3(-0.20, 1.34, -0.32),
          rShoulder: Vec3(0.20, 1.34, -0.32),
          lElbow: Vec3(-0.22, 1.20, -0.10),
          rElbow: Vec3(0.22, 1.24, -0.10),
          lWrist: Vec3(-0.16, 1.26, 0.12),
          rWrist: Vec3(0.10, 1.36, 0.12),
          lHip: Vec3(-0.13, 0.86, -0.36),
          rHip: Vec3(0.13, 0.86, -0.36),
          lKnee: Vec3(-0.15, 0.46, -0.28),
          rKnee: Vec3(0.15, 0.46, -0.40),
          lAnkle: Vec3(-0.16, 0.05, -0.26),
          rAnkle: Vec3(0.16, 0.05, -0.44),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.36));

        // Фаза 2: Подворот на 180° (Цукури)! Атлет спиной к партнёру, присед ниже таза партнёра, тяга вверх!
        const a2 = Skeleton3D(
          pelvis: Vec3(0, 0.72, 0.04),
          chest: Vec3(0, 1.12, -0.06),
          neck: Vec3(0, 1.26, -0.10),
          head: Vec3(0, 1.38, -0.14),
          lShoulder: Vec3(0.20, 1.14, -0.06),
          rShoulder: Vec3(-0.20, 1.14, -0.06),
          lElbow: Vec3(0.24, 1.18, -0.26),
          rElbow: Vec3(-0.16, 1.16, 0.12), // правая рука обхватывает поясницу/руку партнёра!
          lWrist: Vec3(0.16, 1.34, -0.32),
          rWrist: Vec3(-0.04, 1.06, 0.24),
          lHip: Vec3(0.13, 0.70, 0.04),
          rHip: Vec3(-0.13, 0.70, 0.04),
          lKnee: Vec3(0.16, 0.38, -0.12),
          rKnee: Vec3(-0.16, 0.38, -0.12),
          lAnkle: Vec3(0.16, 0.05, 0.02),
          rAnkle: Vec3(-0.16, 0.05, 0.02),
          torsoYaw: math.pi,
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(0, 0.94, 0.28), // партнёр на носках, выведен на бедро атлета!
          chest: Vec3(0, 1.32, 0.14),
          neck: Vec3(0, 1.44, 0.06),
          head: Vec3(0, 1.56, 0.00),
          lShoulder: Vec3(0.19, 1.34, 0.14),
          rShoulder: Vec3(-0.19, 1.34, 0.14),
          lElbow: Vec3(0.22, 1.24, -0.08),
          rElbow: Vec3(-0.22, 1.20, -0.02),
          lWrist: Vec3(0.16, 1.34, -0.26),
          rWrist: Vec3(-0.14, 1.14, -0.12),
          lHip: Vec3(0.13, 0.92, 0.28),
          rHip: Vec3(-0.13, 0.92, 0.28),
          lKnee: Vec3(0.15, 0.50, 0.30),
          rKnee: Vec3(-0.15, 0.50, 0.32),
          lAnkle: Vec3(0.16, 0.10, 0.36), // пятки оторваны (Кудзуси!)
          rAnkle: Vec3(-0.16, 0.10, 0.36),
          torsoYaw: math.pi,
        );

        // Фаза 3: Подбив бедром и бросок через бедро (Какэ)! Партнёр в воздухе перелетает через спину атлета!
        const a3 = Skeleton3D(
          pelvis: Vec3(0, 0.86, 0.02),
          chest: Vec3(0, 1.06, -0.34),
          neck: Vec3(0, 1.10, -0.46),
          head: Vec3(0, 1.12, -0.56),
          lShoulder: Vec3(0.20, 1.08, -0.34),
          rShoulder: Vec3(-0.20, 1.08, -0.34),
          lElbow: Vec3(0.24, 0.92, -0.52),
          rElbow: Vec3(-0.20, 0.96, -0.44),
          lWrist: Vec3(0.16, 0.78, -0.60),
          rWrist: Vec3(-0.08, 0.88, -0.50),
          lHip: Vec3(0.13, 0.84, 0.02),
          rHip: Vec3(-0.13, 0.84, 0.02),
          lKnee: Vec3(0.15, 0.46, -0.04),
          rKnee: Vec3(-0.15, 0.46, -0.04),
          lAnkle: Vec3(0.16, 0.05, 0.02),
          rAnkle: Vec3(-0.16, 0.05, 0.02),
          torsoYaw: math.pi,
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(0, 1.18, -0.02), // перелёт через бедро!
          chest: Vec3(0, 0.94, -0.38),
          neck: Vec3(0, 0.84, -0.48),
          head: Vec3(0, 0.74, -0.58),
          lShoulder: Vec3(0.18, 0.96, -0.38),
          rShoulder: Vec3(-0.18, 0.96, -0.38),
          lElbow: Vec3(0.22, 0.82, -0.54),
          rElbow: Vec3(-0.22, 0.82, -0.54),
          lWrist: Vec3(0.16, 0.74, -0.60),
          rWrist: Vec3(-0.16, 0.74, -0.60),
          lHip: Vec3(0.13, 1.20, 0.00),
          rHip: Vec3(-0.13, 1.20, 0.00),
          lKnee: Vec3(0.15, 1.18, 0.40),
          rKnee: Vec3(-0.15, 1.18, 0.40),
          lAnkle: Vec3(0.16, 1.02, 0.76), // ноги высоко в воздухе!
          rAnkle: Vec3(-0.16, 1.02, 0.76),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a3,
          p1,
          p2,
          p3,
          impactAtPeak: true,
          peakImpact: const Vec3(0, 0.96, 0.0),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.25 && t < 0.80 ? part!.pelvis : null,
          arrowFrom: const Vec3(0, 1.05, 0.26),
          arrowTo: const Vec3(0, 0.72, -0.62),
          liveStepHint: t < 0.34
              ? '1/3 Кудзуси — выведи партнёра на носки!'
              : (t < 0.74
                  ? '2/3 Подворот бёдер 180° • Присед ниже пояса'
                  : '3/3 Выпрямление ног и бросок через бедро!'),
        );

      // =======================================================================
      // 6. ДЗЮДО: ПОДСЕЧКА / ЗАЦЕП (О-СОТО-ГАРИ / КО-УЧИ-ГАРИ / ДЭ-АСИ-БАРАЙ) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.judoFootSweep:
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.88, -0.38),
          chest: Vec3(0, 1.30, -0.34),
          neck: Vec3(0, 1.44, -0.32),
          head: Vec3(0, 1.58, -0.30),
          lShoulder: Vec3(-0.20, 1.34, -0.34),
          rShoulder: Vec3(0.20, 1.34, -0.34),
          lElbow: Vec3(-0.22, 1.20, -0.12),
          rElbow: Vec3(0.22, 1.22, -0.12),
          lWrist: Vec3(-0.16, 1.26, 0.10),
          rWrist: Vec3(0.14, 1.32, 0.12),
          lHip: Vec3(-0.13, 0.86, -0.38),
          rHip: Vec3(0.13, 0.86, -0.38),
          lKnee: Vec3(-0.15, 0.46, -0.30),
          rKnee: Vec3(0.15, 0.46, -0.40),
          lAnkle: Vec3(-0.16, 0.05, -0.28),
          rAnkle: Vec3(0.16, 0.05, -0.44),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.38));

        // Фаза 2: Глубокий шаг рядом с партнёром и замах рабочей ноги
        const a2 = Skeleton3D(
          pelvis: Vec3(-0.10, 0.86, -0.02),
          chest: Vec3(-0.08, 1.28, 0.04),
          neck: Vec3(-0.08, 1.42, 0.08),
          head: Vec3(-0.08, 1.56, 0.10),
          lShoulder: Vec3(-0.26, 1.32, 0.04),
          rShoulder: Vec3(0.12, 1.32, 0.04),
          lElbow: Vec3(-0.26, 1.18, 0.24),
          rElbow: Vec3(0.18, 1.24, 0.24),
          lWrist: Vec3(-0.14, 1.22, 0.34),
          rWrist: Vec3(0.12, 1.34, 0.36),
          lHip: Vec3(-0.20, 0.84, -0.02),
          rHip: Vec3(0.04, 0.84, 0.00),
          lKnee: Vec3(-0.22, 0.44, 0.06),
          rKnee: Vec3(0.16, 0.56, 0.36), // замах правой ногой!
          lAnkle: Vec3(-0.22, 0.05, 0.04),
          rAnkle: Vec3(0.18, 0.22, 0.54),
        );
        final p2 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.38));

        // Фаза 3: Мощный отхват / подсечка ноги партнёра назад + наклон грудью вперёд!
        const a3 = Skeleton3D(
          pelvis: Vec3(-0.10, 0.84, 0.06),
          chest: Vec3(-0.08, 1.16, 0.36),
          neck: Vec3(-0.08, 1.26, 0.46),
          head: Vec3(-0.08, 1.36, 0.54),
          lShoulder: Vec3(-0.26, 1.18, 0.36),
          rShoulder: Vec3(0.12, 1.18, 0.36),
          lElbow: Vec3(-0.24, 1.00, 0.52),
          rElbow: Vec3(0.18, 1.04, 0.54),
          lWrist: Vec3(-0.12, 0.88, 0.62),
          rWrist: Vec3(0.12, 0.94, 0.66),
          lHip: Vec3(-0.20, 0.82, 0.04),
          rHip: Vec3(0.04, 0.84, 0.08),
          lKnee: Vec3(-0.22, 0.44, 0.08),
          rKnee: Vec3(0.12, 0.50, -0.18), // резкий мах назад — подсекает ногу партнёра!
          lAnkle: Vec3(-0.22, 0.05, 0.04),
          rAnkle: Vec3(0.16, 0.14, -0.44),
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(0.02, 0.58, 0.54),
          chest: Vec3(0.02, 0.72, 0.88),
          neck: Vec3(0.02, 0.76, 0.98),
          head: Vec3(0.02, 0.78, 1.08), // падает на спину!
          lShoulder: Vec3(0.20, 0.74, 0.86),
          rShoulder: Vec3(-0.18, 0.74, 0.90),
          lElbow: Vec3(0.24, 0.64, 0.68),
          rElbow: Vec3(-0.24, 0.58, 0.76),
          lWrist: Vec3(0.16, 0.84, 0.60),
          rWrist: Vec3(-0.20, 0.46, 0.64),
          lHip: Vec3(0.14, 0.56, 0.50),
          rHip: Vec3(-0.12, 0.56, 0.56),
          lKnee: Vec3(0.16, 0.42, 0.14), // подсечённая нога летит вверх-вперёд!
          rKnee: Vec3(-0.16, 0.34, 0.72),
          lAnkle: Vec3(0.16, 0.28, -0.18),
          rAnkle: Vec3(-0.18, 0.08, 0.82),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a3,
          p1,
          p2,
          p3,
          impactAtPeak: true,
          peakImpact: const Vec3(0.16, 0.22, 0.22),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.34 && t < 0.82 ? part!.lAnkle : null,
          arrowFrom: const Vec3(0.16, 0.18, 0.48),
          arrowTo: const Vec3(0.16, 0.22, -0.34),
          liveStepHint: t < 0.34
              ? '1/3 Шаг рядом со стопой • Тяга на пятку партнёра'
              : (t < 0.74
                  ? '2/3 Резкий отхват / подсечка под пятку!'
                  : '3/3 Дожатие руками и перевод на татами'),
        );

      // =======================================================================
      // 7. БОРЬБА: ПОДНЫРИВАНИЕ (DUCK UNDER) / ЗАХОД ЗА РУКУ (ARM DRAG) С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.wrestlingArmDragDuck:
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.84, -0.40),
          chest: Vec3(0, 1.24, -0.32),
          neck: Vec3(0, 1.38, -0.28),
          head: Vec3(0, 1.50, -0.24),
          lShoulder: Vec3(-0.20, 1.26, -0.32),
          rShoulder: Vec3(0.20, 1.26, -0.32),
          lElbow: Vec3(-0.20, 1.12, -0.10),
          rElbow: Vec3(0.20, 1.12, -0.10),
          lWrist: Vec3(-0.14, 1.20, 0.14),
          rWrist: Vec3(0.14, 1.24, 0.14),
          lHip: Vec3(-0.13, 0.82, -0.40),
          rHip: Vec3(0.13, 0.82, -0.40),
          lKnee: Vec3(-0.16, 0.44, -0.28),
          rKnee: Vec3(0.16, 0.44, -0.46),
          lAnkle: Vec3(-0.18, 0.05, -0.26),
          rAnkle: Vec3(0.18, 0.05, -0.56),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.40));

        // Фаза 2: Подныривание под локоть партнёра!
        const a2 = Skeleton3D(
          pelvis: Vec3(0.26, 0.64, -0.02),
          chest: Vec3(0.28, 0.96, 0.14),
          neck: Vec3(0.28, 1.06, 0.22),
          head: Vec3(0.26, 1.14, 0.28), // голова проходит прямо под поднятой рукой партнёра!
          lShoulder: Vec3(0.10, 0.98, 0.16),
          rShoulder: Vec3(0.46, 0.96, 0.12),
          lElbow: Vec3(0.06, 1.20, 0.24),
          rElbow: Vec3(0.46, 0.84, 0.30),
          lWrist: Vec3(0.12, 1.38, 0.24), // поднимает локоть партнёра вверх!
          rWrist: Vec3(0.32, 0.92, 0.44),
          lHip: Vec3(0.14, 0.62, -0.02),
          rHip: Vec3(0.38, 0.62, -0.04),
          lKnee: Vec3(0.12, 0.32, 0.16),
          rKnee: Vec3(0.42, 0.36, -0.18),
          lAnkle: Vec3(0.10, 0.05, 0.14),
          rAnkle: Vec3(0.44, 0.05, -0.32),
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(-0.08, 0.88, 0.36),
          chest: Vec3(-0.08, 1.30, 0.32),
          neck: Vec3(-0.08, 1.44, 0.30),
          head: Vec3(-0.08, 1.58, 0.28),
          lShoulder: Vec3(0.12, 1.36, 0.30), // рука партнёра поднята!
          rShoulder: Vec3(-0.28, 1.32, 0.34),
          lElbow: Vec3(0.22, 1.48, 0.18),
          rElbow: Vec3(-0.30, 1.12, 0.22),
          lWrist: Vec3(0.20, 1.42, 0.02),
          rWrist: Vec3(-0.22, 1.18, 0.06),
          lHip: Vec3(0.06, 0.86, 0.34),
          rHip: Vec3(-0.20, 0.86, 0.38),
          lKnee: Vec3(0.08, 0.46, 0.24),
          rKnee: Vec3(-0.22, 0.46, 0.44),
          lAnkle: Vec3(0.10, 0.05, 0.22),
          rAnkle: Vec3(-0.24, 0.05, 0.52),
          torsoYaw: math.pi,
        );

        // Фаза 3: Полный заход за спину и захват пояса!
        const a3 = Skeleton3D(
          pelvis: Vec3(0.12, 0.86, 0.62),
          chest: Vec3(0.06, 1.24, 0.50),
          neck: Vec3(0.04, 1.38, 0.44),
          head: Vec3(0.04, 1.50, 0.40),
          lShoulder: Vec3(0.22, 1.26, 0.54),
          rShoulder: Vec3(-0.12, 1.26, 0.48),
          lElbow: Vec3(0.20, 1.02, 0.34),
          rElbow: Vec3(-0.20, 1.02, 0.32),
          lWrist: Vec3(0.08, 0.92, 0.24), // замок на талии за спиной!
          rWrist: Vec3(-0.10, 0.92, 0.24),
          lHip: Vec3(0.24, 0.84, 0.62),
          rHip: Vec3(0.00, 0.84, 0.62),
          lKnee: Vec3(0.26, 0.46, 0.52),
          rKnee: Vec3(-0.04, 0.46, 0.72),
          lAnkle: Vec3(0.26, 0.05, 0.48),
          rAnkle: Vec3(-0.06, 0.05, 0.82),
          torsoYaw: math.pi,
        );
        final p3 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(-0.08, 0, 0.26));

        final (ath, part) = _threePhasePair(t, a1, a2, a3, p1, p2, p3);
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.20 && t < 0.80 ? part!.lElbow : null,
          arrowFrom: const Vec3(0.0, 1.10, -0.30),
          arrowTo: const Vec3(0.24, 1.00, 0.62),
          liveStepHint: t < 0.34
              ? '1/3 Захват локтя/кисти • Подрыв руки вверх'
              : (t < 0.74
                  ? '2/3 Быстрое подныривание под руку партнёра!'
                  : '3/3 Заход за спину и плотный контроль корпуса'),
        );

      // =======================================================================
      // 8. MMA: ТАЙСКИЙ КЛИНЧ + УДАР КОЛЕНОМ С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.mmaKneeElbow:
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.90, -0.32),
          chest: Vec3(0, 1.32, -0.28),
          neck: Vec3(0, 1.46, -0.26),
          head: Vec3(0, 1.60, -0.24),
          lShoulder: Vec3(-0.19, 1.36, -0.28),
          rShoulder: Vec3(0.19, 1.36, -0.28),
          lElbow: Vec3(-0.16, 1.30, -0.02),
          rElbow: Vec3(0.16, 1.30, -0.02),
          lWrist: Vec3(-0.06, 1.48, 0.16), // захват за шею (тайский клинч)
          rWrist: Vec3(0.06, 1.48, 0.16),
          lHip: Vec3(-0.12, 0.88, -0.32),
          rHip: Vec3(0.12, 0.88, -0.34),
          lKnee: Vec3(-0.14, 0.46, -0.26),
          rKnee: Vec3(0.14, 0.46, -0.38),
          lAnkle: Vec3(-0.14, 0.05, -0.24),
          rAnkle: Vec3(0.14, 0.05, -0.44),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.32));

        // Пик: Атлет сдёргивает голову партнёра вниз-на себя и вбивает колено прямо в корпус!
        const a2 = Skeleton3D(
          pelvis: Vec3(0, 0.92, -0.18),
          chest: Vec3(0, 1.32, -0.32),
          neck: Vec3(0, 1.46, -0.36),
          head: Vec3(0, 1.60, -0.38),
          lShoulder: Vec3(-0.19, 1.36, -0.30),
          rShoulder: Vec3(0.19, 1.36, -0.30),
          lElbow: Vec3(-0.18, 1.18, -0.08),
          rElbow: Vec3(0.18, 1.18, -0.08),
          lWrist: Vec3(-0.06, 1.22, 0.06), // срыв головы вниз навстречу колену!
          rWrist: Vec3(0.06, 1.22, 0.06),
          lHip: Vec3(-0.12, 0.90, -0.22),
          rHip: Vec3(0.12, 0.94, -0.12),
          lKnee: Vec3(-0.14, 0.48, -0.22),
          rKnee: Vec3(0.06, 1.06, 0.16), // взрывное колено в корпус партнёра!
          lAnkle: Vec3(-0.14, 0.09, -0.24), // выход на носок опорной!
          rAnkle: Vec3(0.08, 0.56, -0.08),
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(0, 0.86, 0.36),
          chest: Vec3(0, 1.12, 0.18), // сломанная осанка от клинча
          neck: Vec3(0, 1.18, 0.08),
          head: Vec3(0, 1.22, 0.00),
          lShoulder: Vec3(0.19, 1.14, 0.18),
          rShoulder: Vec3(-0.19, 1.14, 0.18),
          lElbow: Vec3(0.22, 0.96, 0.06),
          rElbow: Vec3(-0.22, 0.96, 0.06),
          lWrist: Vec3(0.16, 1.12, -0.04),
          rWrist: Vec3(-0.16, 1.12, -0.04),
          lHip: Vec3(0.13, 0.84, 0.36),
          rHip: Vec3(-0.13, 0.84, 0.36),
          lKnee: Vec3(0.15, 0.45, 0.28),
          rKnee: Vec3(-0.15, 0.45, 0.44),
          lAnkle: Vec3(0.16, 0.05, 0.26),
          rAnkle: Vec3(-0.16, 0.05, 0.52),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a1,
          p1,
          p2,
          p1,
          impactAtPeak: false,
        );
        final hit = t > 0.24 && t < 0.44;
        return Scene3DPose(
          athlete: hit ? ath.withImpact(ath.rKnee) : ath,
          partner: part,
          gripPoint: part!.neck,
          arrowFrom: const Vec3(0.10, 0.52, -0.26),
          arrowTo: const Vec3(0.06, 1.08, 0.18),
          liveStepHint: t < 0.34
              ? '1/3 Захват шеи в клинче • Срыв осанки вниз'
              : (t < 0.70
                  ? '2/3 Взрывной удар коленом в корпус на носке!'
                  : '3/3 Возврат ноги и контроль дистанции'),
        );

      // =======================================================================
      // 9. БОКС: УКЛОН + НЫРОК ОТ УДАРА 3D-ПАРТНЁРА + КОНТРАТАКА
      // =======================================================================
      case Motion3DType.boxingDefense:
        // Партнёр выбрасывает прямой левый/правый удар на уровне головы, атлет уходит уклоном/нырком и бьёт встречный кросс!
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.88, -0.44),
          chest: Vec3(0, 1.30, -0.40),
          neck: Vec3(0, 1.44, -0.38),
          head: Vec3(0, 1.58, -0.36),
          lShoulder: Vec3(-0.18, 1.34, -0.32),
          rShoulder: Vec3(0.18, 1.34, -0.46),
          lElbow: Vec3(-0.16, 1.12, -0.18),
          rElbow: Vec3(0.20, 1.12, -0.30),
          lWrist: Vec3(-0.08, 1.42, -0.14),
          rWrist: Vec3(0.10, 1.46, -0.24),
          lHip: Vec3(-0.12, 0.86, -0.38),
          rHip: Vec3(0.12, 0.86, -0.48),
          lKnee: Vec3(-0.15, 0.46, -0.26),
          rKnee: Vec3(0.16, 0.46, -0.54),
          lAnkle: Vec3(-0.16, 0.05, -0.24),
          rAnkle: Vec3(0.18, 0.05, -0.62),
        );
        final p1 = _placeSkeleton(_baseOpponentStance,
            yaw: math.pi, offset: const Vec3(0, 0, 0.46));

        // Фаза 2: Партнёр бьёт длинный джеб/хук прямо в голову (z ≈ -0.20), атлет делает глубокий уклон-нырок вправо!
        const a2 = Skeleton3D(
          pelvis: Vec3(0.12, 0.72, -0.42),
          chest: Vec3(0.28, 1.06, -0.36),
          neck: Vec3(0.32, 1.18, -0.34),
          head: Vec3(0.36, 1.30, -0.32), // голова ушла с линии атаки!
          lShoulder: Vec3(0.12, 1.12, -0.28),
          rShoulder: Vec3(0.42, 1.04, -0.42),
          lElbow: Vec3(0.12, 0.94, -0.16),
          rElbow: Vec3(0.42, 0.88, -0.28),
          lWrist: Vec3(0.22, 1.20, -0.14),
          rWrist: Vec3(0.38, 1.24, -0.22),
          lHip: Vec3(-0.02, 0.72, -0.36),
          rHip: Vec3(0.22, 0.70, -0.46),
          lKnee: Vec3(-0.12, 0.40, -0.24),
          rKnee: Vec3(0.24, 0.36, -0.50),
          lAnkle: Vec3(-0.16, 0.05, -0.24),
          rAnkle: Vec3(0.18, 0.05, -0.62),
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(0, 0.88, 0.42),
          chest: Vec3(0, 1.30, 0.36),
          neck: Vec3(0, 1.44, 0.34),
          head: Vec3(0, 1.58, 0.32),
          lShoulder: Vec3(0.18, 1.34, 0.24),
          rShoulder: Vec3(-0.18, 1.34, 0.44),
          lElbow: Vec3(0.10, 1.44, -0.02),
          rElbow: Vec3(-0.20, 1.14, 0.28),
          lWrist: Vec3(0.02, 1.52, -0.26), // удар пролетает МИМО уклонившейся головы!
          rWrist: Vec3(-0.12, 1.44, 0.20),
          lHip: Vec3(0.12, 0.86, 0.36),
          rHip: Vec3(-0.12, 0.86, 0.48),
          lKnee: Vec3(0.15, 0.46, 0.24),
          rKnee: Vec3(-0.16, 0.46, 0.54),
          lAnkle: Vec3(0.16, 0.05, 0.22),
          rAnkle: Vec3(-0.18, 0.05, 0.62),
          torsoYaw: math.pi,
        );

        // Фаза 3: Взрывной встречный Кросс прямо в подбородок партнёра!
        const a3 = Skeleton3D(
          pelvis: Vec3(0.02, 0.90, -0.36),
          chest: Vec3(-0.02, 1.32, -0.28),
          neck: Vec3(-0.02, 1.46, -0.24),
          head: Vec3(-0.04, 1.60, -0.22),
          lShoulder: Vec3(-0.20, 1.34, -0.38),
          rShoulder: Vec3(0.14, 1.36, -0.14),
          lElbow: Vec3(-0.22, 1.18, -0.24),
          rElbow: Vec3(0.08, 1.44, 0.12),
          lWrist: Vec3(-0.14, 1.46, -0.22),
          rWrist: Vec3(0.00, 1.52, 0.32), // встречный Кросс точно в цель!
          lHip: Vec3(-0.12, 0.88, -0.34),
          rHip: Vec3(0.12, 0.88, -0.40),
          lKnee: Vec3(-0.15, 0.48, -0.22),
          rKnee: Vec3(0.14, 0.46, -0.46),
          lAnkle: Vec3(-0.16, 0.05, -0.24),
          rAnkle: Vec3(0.18, 0.09, -0.58),
        );
        const p3 = Skeleton3D(
          pelvis: Vec3(0, 0.88, 0.48),
          chest: Vec3(0, 1.30, 0.54),
          neck: Vec3(0, 1.44, 0.58),
          head: Vec3(0, 1.58, 0.64), // откинут назад от контратаки
          lShoulder: Vec3(0.18, 1.34, 0.48),
          rShoulder: Vec3(-0.18, 1.34, 0.56),
          lElbow: Vec3(0.20, 1.14, 0.34),
          rElbow: Vec3(-0.20, 1.14, 0.40),
          lWrist: Vec3(0.12, 1.42, 0.28),
          rWrist: Vec3(-0.12, 1.42, 0.36),
          lHip: Vec3(0.12, 0.86, 0.44),
          rHip: Vec3(-0.12, 0.86, 0.52),
          lKnee: Vec3(0.15, 0.46, 0.32),
          rKnee: Vec3(-0.16, 0.46, 0.58),
          lAnkle: Vec3(0.16, 0.05, 0.28),
          rAnkle: Vec3(-0.18, 0.05, 0.66),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(
          t,
          a1,
          a2,
          a3,
          p1,
          p2,
          p3,
          impactAtPeak: true,
          peakImpact: const Vec3(0.0, 1.52, 0.34),
        );
        return Scene3DPose(
          athlete: ath,
          partner: part,
          arrowFrom: const Vec3(0.0, 1.54, -0.34),
          arrowTo: const Vec3(0.36, 1.28, -0.32),
          liveStepHint: t < 0.34
              ? '1/3 Партнёр бьёт джеб — уйди с линии огня!'
              : (t < 0.74
                  ? '2/3 Мягкий уклон / нырок • Кулаки у челюсти'
                  : '3/3 Взрывная контратака встречным Кроссом!'),
        );

      // =======================================================================
      // 10. ПАРТЕР / НЭ-ВАДЗА / ГРАУНД-ЭНД-ПАУНД С 3D-ПАРТНЁРОМ
      // =======================================================================
      case Motion3DType.judoGroundShrimp:
        // Атлет снизу в защите (Гард / Креветка), партнёр сверху в коленях — атлет создаёт раму предплечьями и уводит таз креветкой!
        const a1 = Skeleton3D(
          pelvis: Vec3(0, 0.14, 0.0),
          chest: Vec3(0, 0.16, -0.40),
          neck: Vec3(0, 0.20, -0.52),
          head: Vec3(0, 0.24, -0.64),
          lShoulder: Vec3(-0.18, 0.18, -0.40),
          rShoulder: Vec3(0.18, 0.18, -0.40),
          lElbow: Vec3(-0.18, 0.38, -0.26),
          rElbow: Vec3(0.18, 0.38, -0.26),
          lWrist: Vec3(-0.12, 0.56, -0.14), // рама в плечи партнёра!
          rWrist: Vec3(0.12, 0.56, -0.14),
          lHip: Vec3(-0.12, 0.14, 0.02),
          rHip: Vec3(0.12, 0.14, 0.02),
          lKnee: Vec3(-0.22, 0.42, 0.22),
          rKnee: Vec3(0.22, 0.42, 0.22),
          lAnkle: Vec3(-0.14, 0.10, 0.46),
          rAnkle: Vec3(0.14, 0.10, 0.46),
        );
        const p1 = Skeleton3D(
          pelvis: Vec3(0, 0.46, 0.40),
          chest: Vec3(0, 0.72, 0.06),
          neck: Vec3(0, 0.78, -0.04),
          head: Vec3(0, 0.84, -0.14),
          lShoulder: Vec3(0.19, 0.72, 0.06),
          rShoulder: Vec3(-0.19, 0.72, 0.06),
          lElbow: Vec3(0.22, 0.48, 0.04),
          rElbow: Vec3(-0.22, 0.48, 0.04),
          lWrist: Vec3(0.16, 0.28, 0.00),
          rWrist: Vec3(-0.16, 0.28, 0.00),
          lHip: Vec3(0.13, 0.44, 0.40),
          rHip: Vec3(-0.13, 0.44, 0.40),
          lKnee: Vec3(0.20, 0.10, 0.34),
          rKnee: Vec3(-0.20, 0.10, 0.34),
          lAnkle: Vec3(0.18, 0.06, 0.70),
          rAnkle: Vec3(-0.18, 0.06, 0.70),
          torsoYaw: math.pi,
        );

        // Фаза 2: Атлет делает креветку (уводит таз влево-назад), вставляет колено-щит между собой и партнёром!
        const a2 = Skeleton3D(
          pelvis: Vec3(-0.34, 0.18, -0.12),
          chest: Vec3(-0.04, 0.24, -0.44),
          neck: Vec3(0.00, 0.28, -0.56),
          head: Vec3(0.04, 0.32, -0.66),
          lShoulder: Vec3(-0.14, 0.14, -0.42),
          rShoulder: Vec3(0.08, 0.36, -0.44),
          lElbow: Vec3(-0.10, 0.34, -0.22),
          rElbow: Vec3(0.12, 0.54, -0.24),
          lWrist: Vec3(-0.06, 0.56, -0.04), // отжимает плечо партнёра!
          rWrist: Vec3(0.08, 0.64, -0.04),
          lHip: Vec3(-0.34, 0.12, -0.10),
          rHip: Vec3(-0.28, 0.28, -0.12),
          lKnee: Vec3(-0.14, 0.22, 0.20),
          rKnee: Vec3(-0.02, 0.48, 0.12), // колено-щит (Knee Shield) между телами!
          lAnkle: Vec3(-0.12, 0.08, 0.48),
          rAnkle: Vec3(0.08, 0.22, 0.34),
        );
        const p2 = Skeleton3D(
          pelvis: Vec3(0.08, 0.50, 0.52),
          chest: Vec3(0.08, 0.80, 0.22),
          neck: Vec3(0.08, 0.88, 0.12),
          head: Vec3(0.08, 0.96, 0.04),
          lShoulder: Vec3(0.26, 0.80, 0.22),
          rShoulder: Vec3(-0.12, 0.80, 0.22),
          lElbow: Vec3(0.26, 0.56, 0.14),
          rElbow: Vec3(-0.14, 0.56, 0.14),
          lWrist: Vec3(0.16, 0.42, 0.10),
          rWrist: Vec3(-0.08, 0.42, 0.10),
          lHip: Vec3(0.20, 0.48, 0.52),
          rHip: Vec3(-0.06, 0.48, 0.52),
          lKnee: Vec3(0.24, 0.10, 0.44),
          rKnee: Vec3(-0.10, 0.10, 0.44),
          lAnkle: Vec3(0.22, 0.06, 0.80),
          rAnkle: Vec3(-0.10, 0.06, 0.80),
          torsoYaw: math.pi,
        );

        final (ath, part) = _threePhasePair(t, a1, a2, a2, p1, p2, p2);
        return Scene3DPose(
          athlete: ath,
          partner: part,
          gripPoint: t > 0.28 && t < 0.80 ? ath.rKnee : null,
          arrowFrom: const Vec3(0.0, 0.18, 0.0),
          arrowTo: const Vec3(-0.42, 0.22, -0.18),
          liveStepHint: t < 0.34
              ? '1/3 Жёсткая рама предплечьями в плечи партнёра'
              : (t < 0.74
                  ? '2/3 Уход тазом «креветкой» + вставка колена-щита!'
                  : '3/3 Возврат гарда и выход на атаку/вставание'),
        );

      // =======================================================================
      // 11. ЙОГА: ПОЗА ВОИНА I (ВИРАБХАДРАСАНА I)
      // =======================================================================
      case Motion3DType.yogaWarrior1:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.92, 0),
          chest: Vec3(0, 1.34, 0),
          neck: Vec3(0, 1.48, 0),
          head: Vec3(0, 1.62, 0),
          lShoulder: Vec3(-0.20, 1.36, 0),
          rShoulder: Vec3(0.20, 1.36, 0),
          lElbow: Vec3(-0.22, 1.08, 0.04),
          rElbow: Vec3(0.22, 1.08, 0.04),
          lWrist: Vec3(-0.18, 0.84, 0.06),
          rWrist: Vec3(0.18, 0.84, 0.06),
          lHip: Vec3(-0.12, 0.90, 0),
          rHip: Vec3(0.12, 0.90, 0),
          lKnee: Vec3(-0.13, 0.48, 0.04),
          rKnee: Vec3(0.13, 0.48, -0.04),
          lAnkle: Vec3(-0.14, 0.05, 0.14),
          rAnkle: Vec3(0.14, 0.05, -0.16),
        );
        // Чёткий глубокий выпад вперёд (переднее колено ровно 90° над пяткой!),
        // задняя нога полностью прямая, таз развёрнут вперёд, ОБЕ руки вытянуты высоко вверх!
        const peak = Skeleton3D(
          pelvis: Vec3(0, 0.68, 0.04),
          chest: Vec3(0, 1.12, 0.02),
          neck: Vec3(0, 1.26, 0.00),
          head: Vec3(0, 1.40, 0.00),
          lShoulder: Vec3(-0.19, 1.16, 0.02),
          rShoulder: Vec3(0.19, 1.16, 0.02),
          lElbow: Vec3(-0.17, 1.48, -0.02),
          rElbow: Vec3(0.17, 1.48, -0.02),
          lWrist: Vec3(-0.12, 1.78, -0.04), // руки строго вверх вдоль ушей!
          rWrist: Vec3(0.12, 1.78, -0.04),
          lHip: Vec3(-0.12, 0.66, 0.06),
          rHip: Vec3(0.12, 0.66, 0.02),
          lKnee: Vec3(-0.14, 0.48, 0.48), // переднее колено ровно 90° над щиколоткой!
          rKnee: Vec3(0.14, 0.38, -0.34), // задняя нога идеально прямая!
          lAnkle: Vec3(-0.14, 0.05, 0.48),
          rAnkle: Vec3(0.16, 0.05, -0.68),
        );
        const breath = Skeleton3D(
          pelvis: Vec3(0, 0.65, 0.06),
          chest: Vec3(0, 1.11, 0.00),
          neck: Vec3(0, 1.25, -0.04),
          head: Vec3(0, 1.39, -0.06),
          lShoulder: Vec3(-0.19, 1.15, 0.00),
          rShoulder: Vec3(0.19, 1.15, 0.00),
          lElbow: Vec3(-0.16, 1.48, -0.06),
          rElbow: Vec3(0.16, 1.48, -0.06),
          lWrist: Vec3(-0.10, 1.80, -0.10),
          rWrist: Vec3(0.10, 1.80, -0.10),
          lHip: Vec3(-0.12, 0.63, 0.08),
          rHip: Vec3(0.12, 0.63, 0.04),
          lKnee: Vec3(-0.14, 0.47, 0.50),
          rKnee: Vec3(0.14, 0.37, -0.34),
          lAnkle: Vec3(-0.14, 0.05, 0.50),
          rAnkle: Vec3(0.16, 0.05, -0.70),
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          arrowFrom: const Vec3(0, 1.20, 0.0),
          arrowTo: const Vec3(0, 1.84, -0.08),
          liveStepHint: t < 0.26
              ? '1/3 Шаг в выпад • Переднее колено строго 90°'
              : (t < 0.78
                  ? '2/3 Таз вперёд • Руки тянутся вверх, задняя нога прямая'
                  : '3/3 Спокойный выдох и мягкий возврат'),
        );

      // =======================================================================
      // 12. ЙОГА: ПОЗА ВОИНА II (ВИРАБХАДРАСАНА II)
      // =======================================================================
      case Motion3DType.yogaWarrior2:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.90, 0),
          chest: Vec3(0, 1.32, 0),
          neck: Vec3(0, 1.46, 0),
          head: Vec3(0, 1.60, 0),
          lShoulder: Vec3(-0.20, 1.34, 0),
          rShoulder: Vec3(0.20, 1.34, 0),
          lElbow: Vec3(-0.34, 1.12, 0),
          rElbow: Vec3(0.34, 1.12, 0),
          lWrist: Vec3(-0.42, 0.96, 0),
          rWrist: Vec3(0.42, 0.96, 0),
          lHip: Vec3(-0.13, 0.88, 0),
          rHip: Vec3(0.13, 0.88, 0),
          lKnee: Vec3(-0.26, 0.46, 0),
          rKnee: Vec3(0.26, 0.46, 0),
          lAnkle: Vec3(-0.38, 0.05, 0),
          rAnkle: Vec3(0.38, 0.05, 0),
        );
        // Классическая Т-форма Воина II!
        // Правое колено согнуто на 90° точно над правой пяткой, левая нога абсолютно прямая в сторону,
        // руки строго параллельны полу в одну прямую линию 180°, взгляд поверх правой кисти!
        const peak = Skeleton3D(
          pelvis: Vec3(0.06, 0.66, 0),
          chest: Vec3(0.06, 1.10, 0),
          neck: Vec3(0.06, 1.24, 0),
          head: Vec3(0.08, 1.38, 0),
          lShoulder: Vec3(-0.14, 1.12, 0),
          rShoulder: Vec3(0.26, 1.12, 0),
          lElbow: Vec3(-0.44, 1.12, 0), // строго горизонтальная линия рук!
          rElbow: Vec3(0.56, 1.12, 0),
          lWrist: Vec3(-0.74, 1.12, 0),
          rWrist: Vec3(0.86, 1.12, 0),
          lHip: Vec3(-0.08, 0.64, 0),
          rHip: Vec3(0.20, 0.64, 0),
          lKnee: Vec3(-0.38, 0.36, 0), // задняя нога прямая!
          rKnee: Vec3(0.56, 0.48, 0.04), // переднее колено 90°!
          lAnkle: Vec3(-0.68, 0.05, 0),
          rAnkle: Vec3(0.56, 0.05, 0.02),
          torsoYaw: 0.45, // голова смотрит в сторону передней руки!
        );
        const breath = Skeleton3D(
          pelvis: Vec3(0.08, 0.62, 0),
          chest: Vec3(0.08, 1.08, 0),
          neck: Vec3(0.08, 1.22, 0),
          head: Vec3(0.10, 1.36, 0),
          lShoulder: Vec3(-0.12, 1.10, 0),
          rShoulder: Vec3(0.28, 1.10, 0),
          lElbow: Vec3(-0.44, 1.11, 0),
          rElbow: Vec3(0.58, 1.11, 0),
          lWrist: Vec3(-0.76, 1.12, 0),
          rWrist: Vec3(0.90, 1.12, 0),
          lHip: Vec3(-0.06, 0.60, 0),
          rHip: Vec3(0.22, 0.60, 0),
          lKnee: Vec3(-0.38, 0.35, 0),
          rKnee: Vec3(0.58, 0.46, 0.04),
          lAnkle: Vec3(-0.70, 0.05, 0),
          rAnkle: Vec3(0.58, 0.05, 0.02),
          torsoYaw: 0.45,
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          arrowFrom: const Vec3(-0.72, 1.12, 0),
          arrowTo: const Vec3(0.88, 1.12, 0),
          liveStepHint: t < 0.26
              ? '1/3 Широкая стойка • Таз раскрыт в сторону'
              : (t < 0.78
                  ? '2/3 Колено 90° над пяткой • Руки в ровную линию, взгляд вперёд'
                  : '3/3 Плавный выход и смена стороны'),
        );

      // =======================================================================
      // 13. ЙОГА: ПОЗА ВОИНА III / ЛАСТОЧКА (ВИРАБХАДРАСАНА III — БАЛАНС)
      // =======================================================================
      case Motion3DType.yogaWarrior3:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.92, 0),
          chest: Vec3(0, 1.34, 0),
          neck: Vec3(0, 1.48, 0),
          head: Vec3(0, 1.62, 0),
          lShoulder: Vec3(-0.19, 1.36, 0),
          rShoulder: Vec3(0.19, 1.36, 0),
          lElbow: Vec3(-0.19, 1.64, 0),
          rElbow: Vec3(0.19, 1.64, 0),
          lWrist: Vec3(-0.16, 1.90, 0),
          rWrist: Vec3(0.16, 1.90, 0),
          lHip: Vec3(-0.12, 0.90, 0),
          rHip: Vec3(0.12, 0.90, 0),
          lKnee: Vec3(-0.12, 0.48, 0),
          rKnee: Vec3(0.12, 0.48, -0.06),
          lAnkle: Vec3(-0.12, 0.05, 0),
          rAnkle: Vec3(0.12, 0.05, -0.14),
        );
        // Горизонтальная буква «Т»! Опорная левая нога строго вертикальна,
        // корпус, руки и правая нога вытянуты в ОДНУ горизонтальную прямую на высоте таза!
        const peak = Skeleton3D(
          pelvis: Vec3(0, 0.92, 0.0),
          chest: Vec3(0, 0.94, 0.42),
          neck: Vec3(0, 0.95, 0.56),
          head: Vec3(0, 0.96, 0.68),
          lShoulder: Vec3(-0.18, 0.94, 0.44),
          rShoulder: Vec3(0.18, 0.94, 0.44),
          lElbow: Vec3(-0.16, 0.95, 0.72),
          rElbow: Vec3(0.16, 0.95, 0.72),
          lWrist: Vec3(-0.14, 0.96, 0.98),
          rWrist: Vec3(0.14, 0.96, 0.98),
          lHip: Vec3(-0.10, 0.90, 0.0),
          rHip: Vec3(0.10, 0.92, -0.02),
          lKnee: Vec3(-0.11, 0.48, 0.0),
          rKnee: Vec3(0.10, 0.92, -0.44), // прямая нога горизонтально назад!
          lAnkle: Vec3(-0.11, 0.05, 0.0),
          rAnkle: Vec3(0.10, 0.92, -0.84),
        );
        const breath = Skeleton3D(
          pelvis: Vec3(0, 0.93, 0.0),
          chest: Vec3(0, 0.96, 0.43),
          neck: Vec3(0, 0.97, 0.57),
          head: Vec3(0, 0.98, 0.69),
          lShoulder: Vec3(-0.18, 0.96, 0.45),
          rShoulder: Vec3(0.18, 0.96, 0.45),
          lElbow: Vec3(-0.16, 0.98, 0.74),
          rElbow: Vec3(0.16, 0.98, 0.74),
          lWrist: Vec3(-0.14, 1.00, 1.00),
          rWrist: Vec3(0.14, 1.00, 1.00),
          lHip: Vec3(-0.10, 0.91, 0.0),
          rHip: Vec3(0.10, 0.94, -0.02),
          lKnee: Vec3(-0.11, 0.48, 0.0),
          rKnee: Vec3(0.10, 0.95, -0.45),
          lAnkle: Vec3(-0.11, 0.05, 0.0),
          rAnkle: Vec3(0.10, 0.96, -0.86),
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          arrowFrom: const Vec3(0, 0.95, -0.82),
          arrowTo: const Vec3(0, 0.98, 0.98),
          liveStepHint: t < 0.26
              ? '1/3 Перенеси вес на опорную ногу • Таз закрыт'
              : (t < 0.78
                  ? '2/3 Вытяни тело и ногу в ровную горизонталь «Т»'
                  : '3/3 Подконтрольный возврат в вертикаль'),
        );

      // =======================================================================
      // 14. ЙОГА: ПОЗА ДЕРЕВА (ВРИКШАСАНА)
      // =======================================================================
      case Motion3DType.yogaTree:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.92, 0),
          chest: Vec3(0, 1.34, 0),
          neck: Vec3(0, 1.48, 0),
          head: Vec3(0, 1.62, 0),
          lShoulder: Vec3(-0.19, 1.36, 0),
          rShoulder: Vec3(0.19, 1.36, 0),
          lElbow: Vec3(-0.24, 1.16, 0.14),
          rElbow: Vec3(0.24, 1.16, 0.14),
          lWrist: Vec3(-0.04, 1.24, 0.20), // Намасте у груди
          rWrist: Vec3(0.04, 1.24, 0.20),
          lHip: Vec3(-0.11, 0.90, 0),
          rHip: Vec3(0.11, 0.90, 0),
          lKnee: Vec3(-0.12, 0.48, 0),
          rKnee: Vec3(0.14, 0.48, 0),
          lAnkle: Vec3(-0.12, 0.05, 0),
          rAnkle: Vec3(0.14, 0.05, 0),
        );
        // Стопа правой ноги прижата к внутреннему бедру левой, колено раскрыто в сторону, руки сомкнуты высоко над головой!
        const peak = Skeleton3D(
          pelvis: Vec3(-0.04, 0.92, 0),
          chest: Vec3(-0.04, 1.34, 0),
          neck: Vec3(-0.04, 1.48, 0),
          head: Vec3(-0.04, 1.62, 0),
          lShoulder: Vec3(-0.22, 1.36, 0),
          rShoulder: Vec3(0.14, 1.36, 0),
          lElbow: Vec3(-0.26, 1.66, 0),
          rElbow: Vec3(0.18, 1.66, 0),
          lWrist: Vec3(-0.06, 1.92, 0), // ладони вместе над головой!
          rWrist: Vec3(-0.02, 1.92, 0),
          lHip: Vec3(-0.12, 0.90, 0),
          rHip: Vec3(0.06, 0.90, 0),
          lKnee: Vec3(-0.12, 0.48, 0),
          rKnee: Vec3(0.42, 0.78, 0.04), // колено раскрыто строго вбок!
          lAnkle: Vec3(-0.12, 0.05, 0),
          rAnkle: Vec3(-0.04, 0.64, 0.04), // стопа на внутреннем бедре!
        );
        const breath = Skeleton3D(
          pelvis: Vec3(-0.04, 0.93, 0),
          chest: Vec3(-0.04, 1.36, 0),
          neck: Vec3(-0.04, 1.50, 0),
          head: Vec3(-0.04, 1.64, 0),
          lShoulder: Vec3(-0.22, 1.38, 0),
          rShoulder: Vec3(0.14, 1.38, 0),
          lElbow: Vec3(-0.22, 1.68, 0),
          rElbow: Vec3(0.14, 1.68, 0),
          lWrist: Vec3(-0.05, 1.96, 0),
          rWrist: Vec3(-0.03, 1.96, 0),
          lHip: Vec3(-0.12, 0.91, 0),
          rHip: Vec3(0.06, 0.91, 0),
          lKnee: Vec3(-0.12, 0.48, 0),
          rKnee: Vec3(0.44, 0.80, 0.04),
          lAnkle: Vec3(-0.12, 0.05, 0),
          rAnkle: Vec3(-0.04, 0.66, 0.04),
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          gripPoint: t > 0.25 && t < 0.80 ? const Vec3(-0.04, 0.65, 0.04) : null,
          liveStepHint: t < 0.26
              ? '1/3 Опора на стопу • Поставь ногу выше/ниже колена'
              : (t < 0.78
                  ? '2/3 Колено раскрыто вбок • Руки тянутся вверх, взгляд в точку'
                  : '3/3 Ровное дыхание и плавный выход'),
        );

      // =======================================================================
      // 15. ЙОГА: ПОЗА ТРЕУГОЛЬНИКА (ТРИКОНАСАНА / БОКОВОЙ УГОЛ)
      // =======================================================================
      case Motion3DType.yogaTriangle:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.84, 0),
          chest: Vec3(0, 1.26, 0),
          neck: Vec3(0, 1.40, 0),
          head: Vec3(0, 1.54, 0),
          lShoulder: Vec3(-0.20, 1.28, 0),
          rShoulder: Vec3(0.20, 1.28, 0),
          lElbow: Vec3(-0.48, 1.28, 0),
          rElbow: Vec3(0.48, 1.28, 0),
          lWrist: Vec3(-0.74, 1.28, 0),
          rWrist: Vec3(0.74, 1.28, 0),
          lHip: Vec3(-0.14, 0.82, 0),
          rHip: Vec3(0.14, 0.82, 0),
          lKnee: Vec3(-0.34, 0.44, 0),
          rKnee: Vec3(0.34, 0.44, 0),
          lAnkle: Vec3(-0.54, 0.05, 0),
          rAnkle: Vec3(0.54, 0.05, 0),
        );
        // Чёткий боковой наклон в одной плоскости! Правая ладонь на правой голени, левая рука строго вертикально в небо!
        const peak = Skeleton3D(
          pelvis: Vec3(-0.04, 0.82, 0),
          chest: Vec3(0.34, 0.90, 0),
          neck: Vec3(0.46, 0.92, 0),
          head: Vec3(0.58, 0.96, 0),
          lShoulder: Vec3(0.32, 1.10, 0),
          rShoulder: Vec3(0.36, 0.72, 0),
          lElbow: Vec3(0.32, 1.40, 0), // верхняя рука строго вертикально вверх!
          rElbow: Vec3(0.42, 0.46, 0), // нижняя рука тянется к щиколотке!
          lWrist: Vec3(0.32, 1.70, 0),
          rWrist: Vec3(0.50, 0.22, 0.02),
          lHip: Vec3(-0.16, 0.84, 0),
          rHip: Vec3(0.10, 0.78, 0),
          lKnee: Vec3(-0.34, 0.44, 0),
          rKnee: Vec3(0.34, 0.44, 0),
          lAnkle: Vec3(-0.54, 0.05, 0),
          rAnkle: Vec3(0.54, 0.05, 0),
        );
        const breath = Skeleton3D(
          pelvis: Vec3(-0.06, 0.82, 0),
          chest: Vec3(0.36, 0.88, 0),
          neck: Vec3(0.48, 0.90, 0),
          head: Vec3(0.60, 0.95, 0),
          lShoulder: Vec3(0.34, 1.08, 0),
          rShoulder: Vec3(0.38, 0.70, 0),
          lElbow: Vec3(0.34, 1.38, 0),
          rElbow: Vec3(0.44, 0.44, 0),
          lWrist: Vec3(0.34, 1.72, 0),
          rWrist: Vec3(0.52, 0.18, 0.02),
          lHip: Vec3(-0.18, 0.84, 0),
          rHip: Vec3(0.08, 0.76, 0),
          lKnee: Vec3(-0.34, 0.44, 0),
          rKnee: Vec3(0.34, 0.44, 0),
          lAnkle: Vec3(-0.54, 0.05, 0),
          rAnkle: Vec3(0.54, 0.05, 0),
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          arrowFrom: const Vec3(0.50, 0.20, 0),
          arrowTo: const Vec3(0.32, 1.72, 0),
          liveStepHint: t < 0.26
              ? '1/3 Широкая стойка с прямыми ногами • Руки в стороны'
              : (t < 0.78
                  ? '2/3 Наклон строго вбок • Нижняя рука на голени, верхняя в небо!'
                  : '3/3 Раскрытие грудной клетки и плавный подъём'),
        );

      // =======================================================================
      // 16. ЙОГА: ПОЗА СТУЛА (УТКАТАСАНА)
      // =======================================================================
      case Motion3DType.yogaChair:
        const entry = Skeleton3D(
          pelvis: Vec3(0, 0.92, 0),
          chest: Vec3(0, 1.34, 0),
          neck: Vec3(0, 1.48, 0),
          head: Vec3(0, 1.62, 0),
          lShoulder: Vec3(-0.19, 1.36, 0),
          rShoulder: Vec3(0.19, 1.36, 0),
          lElbow: Vec3(-0.20, 1.08, 0.04),
          rElbow: Vec3(0.20, 1.08, 0.04),
          lWrist: Vec3(-0.18, 0.82, 0.04),
          rWrist: Vec3(0.18, 0.82, 0.04),
          lHip: Vec3(-0.10, 0.90, 0),
          rHip: Vec3(0.10, 0.90, 0),
          lKnee: Vec3(-0.10, 0.48, 0),
          rKnee: Vec3(0.10, 0.48, 0),
          lAnkle: Vec3(-0.10, 0.05, 0),
          rAnkle: Vec3(0.10, 0.05, 0),
        );
        const peak = Skeleton3D(
          pelvis: Vec3(0, 0.62, -0.26),
          chest: Vec3(0, 0.98, 0.02),
          neck: Vec3(0, 1.10, 0.12),
          head: Vec3(0, 1.22, 0.20),
          lShoulder: Vec3(-0.18, 1.02, 0.04),
          rShoulder: Vec3(0.18, 1.02, 0.04),
          lElbow: Vec3(-0.18, 1.28, 0.26),
          rElbow: Vec3(0.18, 1.28, 0.26),
          lWrist: Vec3(-0.16, 1.54, 0.48), // продолжение прямой линии спины!
          rWrist: Vec3(0.16, 1.54, 0.48),
          lHip: Vec3(-0.10, 0.60, -0.26),
          rHip: Vec3(0.10, 0.60, -0.26),
          lKnee: Vec3(-0.10, 0.46, 0.14),
          rKnee: Vec3(0.10, 0.46, 0.14),
          lAnkle: Vec3(-0.10, 0.05, 0.02),
          rAnkle: Vec3(0.10, 0.05, 0.02),
        );
        const breath = Skeleton3D(
          pelvis: Vec3(0, 0.58, -0.28),
          chest: Vec3(0, 0.96, 0.02),
          neck: Vec3(0, 1.08, 0.12),
          head: Vec3(0, 1.20, 0.20),
          lShoulder: Vec3(-0.18, 1.00, 0.04),
          rShoulder: Vec3(0.18, 1.00, 0.04),
          lElbow: Vec3(-0.18, 1.28, 0.28),
          rElbow: Vec3(0.18, 1.28, 0.28),
          lWrist: Vec3(-0.16, 1.56, 0.50),
          rWrist: Vec3(0.16, 1.56, 0.50),
          lHip: Vec3(-0.10, 0.56, -0.28),
          rHip: Vec3(0.10, 0.56, -0.28),
          lKnee: Vec3(-0.10, 0.45, 0.16),
          rKnee: Vec3(0.10, 0.45, 0.16),
          lAnkle: Vec3(-0.10, 0.05, 0.02),
          rAnkle: Vec3(0.10, 0.05, 0.02),
        );
        return Scene3DPose(
          athlete: _yogaHoldFlow(t, entry, peak, breath),
          liveStepHint: t < 0.26
              ? '1/3 Стопы вместе • Таз назад как на стул'
              : (t < 0.78
                  ? '2/3 Вес в пятках • Руки продолжают линию спины!'
                  : '3/3 Выпрямление ног на вдохе'),
        );

      // =======================================================================
      // 17. РАСТЯЖКА: ПОЗА ГОЛУБЯ (ГЛУБОКОЕ РАСКРЫТИЕ ТАЗА И ЯГОДИЦ)
      // =======================================================================
      case Motion3DType.yogaPigeon:
        const high = Skeleton3D(
          pelvis: Vec3(0, 0.24, 0.02),
          chest: Vec3(0, 0.64, 0.12),
          neck: Vec3(0, 0.78, 0.12),
          head: Vec3(0, 0.90, 0.12),
          lShoulder: Vec3(-0.19, 0.66, 0.12),
          rShoulder: Vec3(0.19, 0.66, 0.12),
          lElbow: Vec3(-0.22, 0.38, 0.20),
          rElbow: Vec3(0.22, 0.38, 0.20),
          lWrist: Vec3(-0.22, 0.06, 0.28),
          rWrist: Vec3(0.22, 0.06, 0.28),
          lHip: Vec3(-0.13, 0.22, 0.00),
          rHip: Vec3(0.13, 0.22, 0.04),
          lKnee: Vec3(-0.14, 0.10, -0.38), // задняя нога прямая назад!
          rKnee: Vec3(0.26, 0.10, 0.34), // переднее колено согнуто поперёк коврика!
          lAnkle: Vec3(-0.14, 0.06, -0.76),
          rAnkle: Vec3(-0.12, 0.07, 0.30),
        );
        const folded = Skeleton3D(
          pelvis: Vec3(0, 0.18, 0.02),
          chest: Vec3(0, 0.32, 0.38),
          neck: Vec3(0, 0.30, 0.50),
          head: Vec3(0, 0.24, 0.60),
          lShoulder: Vec3(-0.19, 0.32, 0.38),
          rShoulder: Vec3(0.19, 0.32, 0.38),
          lElbow: Vec3(-0.20, 0.10, 0.56),
          rElbow: Vec3(0.20, 0.10, 0.56),
          lWrist: Vec3(-0.14, 0.06, 0.78),
          rWrist: Vec3(0.14, 0.06, 0.78),
          lHip: Vec3(-0.13, 0.17, 0.00),
          rHip: Vec3(0.13, 0.17, 0.04),
          lKnee: Vec3(-0.14, 0.09, -0.38),
          rKnee: Vec3(0.26, 0.09, 0.34),
          lAnkle: Vec3(-0.14, 0.05, -0.78),
          rAnkle: Vec3(-0.12, 0.06, 0.30),
        );
        return Scene3DPose(
          athlete: Skeleton3D.lerp(high, folded, s),
          liveStepHint: s < 0.5
              ? '1/2 Передняя голень поперёк • Задняя нога прямая'
              : '2/2 Плавный наклон вперёд на предплечья (выдох)',
        );

      // =======================================================================
      // 18. РАСТЯЖКА: ПОЗА БАБОЧКИ / ЛЯГУШКИ
      // =======================================================================
      case Motion3DType.yogaButterfly:
        final flutter = s * 0.10;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, -0.08),
            chest: Vec3(0, 0.54 - flutter * 0.6, -0.04 + flutter * 1.4),
            neck: Vec3(0, 0.68 - flutter * 0.7, -0.02 + flutter * 1.6),
            head: Vec3(0, 0.80 - flutter * 0.8, 0.00 + flutter * 1.8),
            lShoulder: Vec3(-0.19, 0.56 - flutter * 0.6, -0.02 + flutter * 1.4),
            rShoulder: Vec3(0.19, 0.56 - flutter * 0.6, -0.02 + flutter * 1.4),
            lElbow: Vec3(-0.24, 0.34 - flutter * 0.4, 0.12 + flutter * 0.6),
            rElbow: Vec3(0.24, 0.34 - flutter * 0.4, 0.12 + flutter * 0.6),
            lWrist: const Vec3(-0.06, 0.14, 0.30), // руки держат сомкнутые стопы!
            rWrist: const Vec3(0.06, 0.14, 0.30),
            lHip: const Vec3(-0.13, 0.13, -0.08),
            rHip: const Vec3(0.13, 0.13, -0.08),
            lKnee: Vec3(-0.38, 0.24 - flutter * 1.1, 0.14), // колени мягко раскрываются к полу!
            rKnee: Vec3(0.38, 0.24 - flutter * 1.1, 0.14),
            lAnkle: const Vec3(-0.05, 0.08, 0.32), // стопы вместе!
            rAnkle: const Vec3(0.05, 0.08, 0.32),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Стопы вместе • Вытяни макушку вверх'
              : '2/2 Мягко опускай колени к полу на выдохе',
        );

      // =======================================================================
      // 19. ЙОГА: ПОЗА ЛОДКИ (НАВАСАНА)
      // =======================================================================
      case Motion3DType.yogaBoat:
        final hold = 0.7 + 0.3 * s;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.14, 0),
            chest: Vec3(0, 0.44 + hold * 0.06, -0.28),
            neck: Vec3(0, 0.56 + hold * 0.06, -0.36),
            head: Vec3(0, 0.68 + hold * 0.06, -0.44),
            lShoulder: Vec3(-0.18, 0.46 + hold * 0.06, -0.26),
            rShoulder: Vec3(0.18, 0.46 + hold * 0.06, -0.26),
            lElbow: Vec3(-0.18, 0.46 + hold * 0.04, 0.02),
            rElbow: Vec3(0.18, 0.46 + hold * 0.04, 0.02),
            lWrist: Vec3(-0.16, 0.46 + hold * 0.04, 0.30), // руки параллельны коврику!
            rWrist: Vec3(0.16, 0.46 + hold * 0.04, 0.30),
            lHip: const Vec3(-0.11, 0.14, 0.02),
            rHip: const Vec3(0.11, 0.14, 0.02),
            lKnee: Vec3(-0.11, 0.36 + hold * 0.08, 0.30), // V-баланс на седалищных костях!
            rKnee: Vec3(0.11, 0.36 + hold * 0.08, 0.30),
            lAnkle: Vec3(-0.11, 0.56 + hold * 0.14, 0.58),
            rAnkle: Vec3(0.11, 0.56 + hold * 0.14, 0.58),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Баланс V-угол • Грудь открыта, спина прямая'
              : '2/2 Ноги вытянуты под 45° • Руки параллельно полу',
        );

      // =======================================================================
      // 20. ЙОГА: ПОЗА РЕБЁНКА (БАЛАСАНА / ПОЗА ЩЕНКА)
      // =======================================================================
      case Motion3DType.yogaChildPose:
        final br = s * 0.035;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.22, -0.34),
            chest: Vec3(0, 0.22 + br, 0.06),
            neck: Vec3(0, 0.19 + br * 0.5, 0.18),
            head: Vec3(0, 0.14, 0.28),
            lShoulder: Vec3(-0.18, 0.20 + br, 0.08),
            rShoulder: Vec3(0.18, 0.20 + br, 0.08),
            lElbow: const Vec3(-0.18, 0.10, 0.38),
            rElbow: const Vec3(0.18, 0.10, 0.38),
            lWrist: Vec3(-0.16, 0.05, 0.68 + br),
            rWrist: Vec3(0.16, 0.05, 0.68 + br),
            lHip: const Vec3(-0.13, 0.20, -0.36),
            rHip: const Vec3(0.13, 0.20, -0.36),
            lKnee: const Vec3(-0.16, 0.08, -0.06),
            rKnee: const Vec3(0.16, 0.08, -0.06),
            lAnkle: const Vec3(-0.10, 0.05, -0.46),
            rAnkle: const Vec3(0.10, 0.05, -0.46),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Таз на пятках • Вытягивай руки вперёд'
              : '2/2 Дыши глубоко в поясницу • Полное расслабление',
        );

      // =======================================================================
      // 21. ЙОГА: ПОЗА КОБРЫ / СОБАКА МОРДОЙ ВВЕРХ / СФИНКС
      // =======================================================================
      case Motion3DType.yogaCobra:
        final low = const Skeleton3D(
          pelvis: Vec3(0, 0.13, -0.08),
          chest: Vec3(0, 0.24, 0.30),
          neck: Vec3(0, 0.30, 0.40),
          head: Vec3(0, 0.34, 0.48),
          lShoulder: Vec3(-0.20, 0.24, 0.30),
          rShoulder: Vec3(0.20, 0.24, 0.30),
          lElbow: Vec3(-0.24, 0.14, 0.14),
          rElbow: Vec3(0.24, 0.14, 0.14),
          lWrist: Vec3(-0.22, 0.05, 0.36),
          rWrist: Vec3(0.22, 0.05, 0.36),
          lHip: Vec3(-0.13, 0.12, -0.10),
          rHip: Vec3(0.13, 0.12, -0.10),
          lKnee: Vec3(-0.14, 0.08, -0.44),
          rKnee: Vec3(0.14, 0.08, -0.44),
          lAnkle: Vec3(-0.14, 0.05, -0.78),
          rAnkle: Vec3(0.14, 0.05, -0.78),
        );
        final high = const Skeleton3D(
          pelvis: Vec3(0, 0.16, -0.08),
          chest: Vec3(0, 0.54, 0.28),
          neck: Vec3(0, 0.68, 0.30),
          head: Vec3(0, 0.82, 0.32),
          lShoulder: Vec3(-0.20, 0.54, 0.28),
          rShoulder: Vec3(0.20, 0.54, 0.28),
          lElbow: Vec3(-0.21, 0.30, 0.34),
          rElbow: Vec3(0.21, 0.30, 0.34),
          lWrist: Vec3(-0.21, 0.05, 0.38),
          rWrist: Vec3(0.21, 0.05, 0.38),
          lHip: Vec3(-0.13, 0.15, -0.10),
          rHip: Vec3(0.13, 0.15, -0.10),
          lKnee: Vec3(-0.14, 0.09, -0.44),
          rKnee: Vec3(0.14, 0.09, -0.44),
          lAnkle: Vec3(-0.14, 0.05, -0.78),
          rAnkle: Vec3(0.14, 0.05, -0.78),
        );
        return Scene3DPose(
          athlete: Skeleton3D.lerp(low, high, s),
          liveStepHint: s < 0.5
              ? '1/2 Ладони под плечами • Плавный подъём груди'
              : '2/2 Плечи опущены вниз от ушей • Раскрытие грудной клетки',
        );

      // =======================================================================
      // 22. РАСТЯЖКА: НИЗКИЙ ВЫПАД (СГИБАТЕЛИ БЕДРА / ЛУЧШАЯ РАСТЯЖКА В МИРЕ)
      // =======================================================================
      case Motion3DType.stretchHipFlexorLunge:
        const base = Skeleton3D(
          pelvis: Vec3(0, 0.52, -0.06),
          chest: Vec3(0, 0.94, -0.04),
          neck: Vec3(0, 1.08, -0.04),
          head: Vec3(0, 1.22, -0.04),
          lShoulder: Vec3(-0.19, 0.96, -0.04),
          rShoulder: Vec3(0.19, 0.96, -0.04),
          lElbow: Vec3(-0.20, 1.22, -0.02),
          rElbow: Vec3(0.20, 1.22, -0.02),
          lWrist: Vec3(-0.16, 1.48, -0.02),
          rWrist: Vec3(0.16, 1.48, -0.02),
          lHip: Vec3(-0.12, 0.50, -0.04),
          rHip: Vec3(0.12, 0.50, -0.08),
          lKnee: Vec3(-0.14, 0.48, 0.36),
          rKnee: Vec3(0.14, 0.08, -0.32), // заднее колено мягко на коврике!
          lAnkle: Vec3(-0.14, 0.05, 0.38),
          rAnkle: Vec3(0.14, 0.05, -0.68),
        );
        const deep = Skeleton3D(
          pelvis: Vec3(0, 0.42, 0.14), // таз мягко уходит вперёд-вниз!
          chest: Vec3(0, 0.86, 0.10),
          neck: Vec3(0, 1.00, 0.06),
          head: Vec3(0, 1.14, 0.04),
          lShoulder: Vec3(-0.19, 0.88, 0.10),
          rShoulder: Vec3(0.19, 0.88, 0.10),
          lElbow: Vec3(-0.18, 1.18, 0.02),
          rElbow: Vec3(0.18, 1.18, 0.02),
          lWrist: Vec3(-0.14, 1.48, -0.06),
          rWrist: Vec3(0.14, 1.48, -0.06),
          lHip: Vec3(-0.12, 0.40, 0.16),
          rHip: Vec3(0.12, 0.40, 0.10),
          lKnee: Vec3(-0.14, 0.46, 0.46),
          rKnee: Vec3(0.14, 0.08, -0.32),
          lAnkle: Vec3(-0.14, 0.05, 0.42),
          rAnkle: Vec3(0.14, 0.05, -0.68),
        );
        return Scene3DPose(
          athlete: Skeleton3D.lerp(base, deep, s),
          arrowFrom: const Vec3(0, 0.50, -0.04),
          arrowTo: const Vec3(0, 0.38, 0.24),
          liveStepHint: s < 0.5
              ? '1/2 Заднее колено на коврике • Передняя голень вертикально'
              : '2/2 Мягко подай таз вперёд-вниз • Растяжка передней поверхности бедра',
        );

      // =======================================================================
      // 23. РАСТЯЖКА: ПРОДОЛЬНЫЙ ШПАГАТ / ПОЛУШПАГАТ
      // =======================================================================
      case Motion3DType.stretchSplitHamstring:
        const halfSplit = Skeleton3D(
          pelvis: Vec3(0, 0.44, -0.14),
          chest: Vec3(0, 0.72, 0.14),
          neck: Vec3(0, 0.82, 0.22),
          head: Vec3(0, 0.90, 0.30),
          lShoulder: Vec3(-0.19, 0.72, 0.14),
          rShoulder: Vec3(0.19, 0.72, 0.14),
          lElbow: Vec3(-0.22, 0.40, 0.18),
          rElbow: Vec3(0.22, 0.40, 0.18),
          lWrist: Vec3(-0.22, 0.06, 0.22),
          rWrist: Vec3(0.22, 0.06, 0.22),
          lHip: Vec3(-0.11, 0.42, -0.12),
          rHip: Vec3(0.11, 0.42, -0.16),
          lKnee: Vec3(-0.12, 0.24, 0.22), // передняя нога выпрямлена на пятке!
          rKnee: Vec3(0.12, 0.08, -0.24),
          lAnkle: Vec3(-0.12, 0.07, 0.58),
          rAnkle: Vec3(0.12, 0.05, -0.62),
        );
        const fullSplit = Skeleton3D(
          pelvis: Vec3(0, 0.16, 0.0),
          chest: Vec3(0, 0.58, 0.02),
          neck: Vec3(0, 0.72, 0.02),
          head: Vec3(0, 0.86, 0.02),
          lShoulder: Vec3(-0.19, 0.60, 0.02),
          rShoulder: Vec3(0.19, 0.60, 0.02),
          lElbow: Vec3(-0.24, 0.32, 0.02),
          rElbow: Vec3(0.24, 0.32, 0.02),
          lWrist: Vec3(-0.24, 0.05, 0.04),
          rWrist: Vec3(0.24, 0.05, 0.04),
          lHip: Vec3(-0.10, 0.15, 0.04),
          rHip: Vec3(0.10, 0.15, -0.04),
          lKnee: Vec3(-0.10, 0.11, 0.40),
          rKnee: Vec3(0.10, 0.10, -0.40),
          lAnkle: Vec3(-0.10, 0.07, 0.76),
          rAnkle: Vec3(0.10, 0.06, -0.76),
        );
        return Scene3DPose(
          athlete: Skeleton3D.lerp(halfSplit, fullSplit, s),
          liveStepHint: s < 0.5
              ? '1/2 Передняя нога прямая на пятке • Опора ладонями'
              : '2/2 Плавное скольжение в шпагат на выдохе (без боли)',
        );

      // =======================================================================
      // 24. РАСТЯЖКА: КВАДРИЦЕПС СТОЯ (ПЯТКА К ЯГОДИЦЕ)
      // =======================================================================
      case Motion3DType.stretchStandingQuad:
        final pull = s * 0.06;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(-0.04, 0.92, 0),
            chest: const Vec3(-0.04, 1.34, 0),
            neck: const Vec3(-0.04, 1.48, 0),
            head: const Vec3(-0.04, 1.62, 0),
            lShoulder: const Vec3(-0.22, 1.36, 0),
            rShoulder: const Vec3(0.14, 1.36, 0),
            lElbow: const Vec3(-0.36, 1.24, 0.10), // левая рука в сторону для баланса
            rElbow: const Vec3(0.18, 1.06, -0.14),
            lWrist: const Vec3(-0.52, 1.22, 0.16),
            rWrist: Vec3(0.10, 0.84 + pull, -0.26), // держит стопу за спиной!
            lHip: const Vec3(-0.12, 0.90, 0),
            rHip: const Vec3(0.08, 0.90, 0),
            lKnee: const Vec3(-0.12, 0.48, 0),
            rKnee: const Vec3(0.08, 0.48, 0.02), // колени строго рядом!
            lAnkle: const Vec3(-0.12, 0.05, 0),
            rAnkle: Vec3(0.10, 0.82 + pull, -0.26), // пятка прижата к ягодице!
          ),
          gripPoint: Vec3(0.10, 0.82 + pull, -0.26),
          liveStepHint: s < 0.5
              ? '1/2 Колени держи строго вместе • Корпус ровный'
              : '2/2 Мягко подтяни пятку к ягодице, таз слегка вперёд',
        );

      // =======================================================================
      // 25. РАСТЯЖКА: СКРУЧИВАНИЕ СИДЯ (ПОЗВОНОЧНИК)
      // =======================================================================
      case Motion3DType.yogaSeatedTwist:
        final twist = s * 0.72;
        final lSh = const Vec3(-0.19, 0.56, 0).rotateY(twist);
        final rSh = const Vec3(0.19, 0.56, 0).rotateY(twist);
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: const Vec3(0, 0.13, -0.10),
            chest: const Vec3(0, 0.54, -0.10),
            neck: const Vec3(0, 0.68, -0.10),
            head: const Vec3(0, 0.80, -0.10),
            lShoulder: Vec3(lSh.x, 0.56, lSh.z - 0.10),
            rShoulder: Vec3(rSh.x, 0.56, rSh.z - 0.10),
            lElbow: Vec3(lSh.x * 0.6 + 0.12 * s, 0.40, 0.12),
            rElbow: Vec3(rSh.x * 1.1, 0.34, -0.26 - 0.08 * s),
            lWrist: Vec3(0.14 * s, 0.44, 0.22), // локоть за внешним коленом!
            rWrist: Vec3(rSh.x * 0.9, 0.06, -0.34), // опорная рука за спиной!
            lHip: const Vec3(-0.12, 0.13, -0.08),
            rHip: const Vec3(0.12, 0.13, -0.08),
            lKnee: const Vec3(-0.14, 0.11, 0.28),
            rKnee: const Vec3(0.06, 0.44, 0.16), // согнутое колено перешагнуло!
            lAnkle: const Vec3(-0.14, 0.08, 0.64),
            rAnkle: const Vec3(-0.08, 0.06, 0.22),
            torsoYaw: twist,
          ),
          liveStepHint: s < 0.5
              ? '1/2 Вдох — вытяни позвоночник вверх'
              : '2/2 Выдох — мягкое скручивание грудного отдела',
        );

      // =======================================================================
      // 26. ЙОГА: БЕРЁЗКА / НОГИ ВВЕРХ У СТЕНЫ (ВИПАРИТА КАРАНИ)
      // =======================================================================
      case Motion3DType.yogaLegsUp:
        final lift = s * 0.05;
        return Scene3DPose(
          athlete: Skeleton3D(
            pelvis: Vec3(0, 0.14 + lift, 0.12),
            chest: const Vec3(0, 0.14, -0.26),
            neck: const Vec3(0, 0.12, -0.38),
            head: const Vec3(0, 0.12, -0.50),
            lShoulder: const Vec3(-0.19, 0.14, -0.26),
            rShoulder: const Vec3(0.19, 0.14, -0.26),
            lElbow: const Vec3(-0.34, 0.10, -0.18),
            rElbow: const Vec3(0.34, 0.10, -0.18),
            lWrist: const Vec3(-0.48, 0.06, -0.06),
            rWrist: const Vec3(0.48, 0.06, -0.06),
            lHip: Vec3(-0.11, 0.15 + lift, 0.14),
            rHip: Vec3(0.11, 0.15 + lift, 0.14),
            lKnee: Vec3(-0.11, 0.56 + lift, 0.18),
            rKnee: Vec3(0.11, 0.56 + lift, 0.18),
            lAnkle: Vec3(-0.11, 0.96 + lift, 0.20), // прямые ноги вертикально вверх!
            rAnkle: Vec3(0.11, 0.96 + lift, 0.20),
          ),
          liveStepHint: s < 0.5
              ? '1/2 Спина и плечи мягко лежат на коврике'
              : '2/2 Прямые ноги вверх • Снятие усталости и отёков',
        );

      default:
        return null;
    }
  }
}
