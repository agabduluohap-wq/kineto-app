import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

enum _DetailedMotion {
  boxing,
  kick,
  wrestling,
  squat,
  lunge,
  pushup,
  plankCore,
  pullRow,
  burpeeJump,
  cardio,
  stretch,
  yoga,
  breath,
}

class ExerciseAnimator extends StatefulWidget {
  final ExerciseAnimType type;
  final String exerciseName;
  final String sport;
  final bool paused;
  final double size;

  const ExerciseAnimator({
    super.key,
    required this.type,
    this.exerciseName = '',
    this.sport = '',
    this.paused = false,
    this.size = 160,
  });

  @override
  State<ExerciseAnimator> createState() => _ExerciseAnimatorState();
}

class _ExerciseAnimatorState extends State<ExerciseAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  _DetailedMotion _resolveMotion() {
    final lower = widget.exerciseName.toLowerCase();
    final sp = widget.sport.toLowerCase();

    if (widget.type == ExerciseAnimType.breath ||
        lower.contains('дыхан') ||
        lower.contains('релакс') ||
        lower.contains('медитац')) {
      return _DetailedMotion.breath;
    }
    if (lower.contains('кик') ||
        lower.contains('удар ног') ||
        lower.contains('колен') && (sp.contains('mma') || lower.contains('удар')) ||
        lower.contains('фронт') ||
        lower.contains('лоу')) {
      return _DetailedMotion.kick;
    }
    if (lower.contains('проход') ||
        lower.contains('бросок') ||
        lower.contains('борьб') ||
        lower.contains('клинч') ||
        lower.contains('спрол') ||
        lower.contains('учи-коми') ||
        sp.contains('борьб') ||
        sp.contains('дзюдо')) {
      return _DetailedMotion.wrestling;
    }
    if (lower.contains('бёрпи') ||
        lower.contains('берпи') ||
        lower.contains('прыж') ||
        lower.contains('выпрыг') ||
        lower.contains('скакалк')) {
      return _DetailedMotion.burpeeJump;
    }
    if (lower.contains('выпад') || lower.contains('сплит')) {
      return _DetailedMotion.lunge;
    }
    if (lower.contains('планк') ||
        lower.contains('скручиван') ||
        lower.contains('пресс') ||
        lower.contains('велосипед') ||
        lower.contains('альпинист') ||
        lower.contains('лодочк')) {
      return _DetailedMotion.plankCore;
    }
    if (lower.contains('тяг') ||
        lower.contains('подтягив') ||
        lower.contains('станов') ||
        lower.contains('гребл') ||
        lower.contains('гир') ||
        lower.contains('мах')) {
      return _DetailedMotion.pullRow;
    }
    if (lower.contains('воин') ||
        lower.contains('кобр') ||
        lower.contains('собака') ||
        lower.contains('йог') ||
        sp.contains('йога')) {
      return _DetailedMotion.yoga;
    }

    switch (widget.type) {
      case ExerciseAnimType.boxing:
        return _DetailedMotion.boxing;
      case ExerciseAnimType.squat:
        return _DetailedMotion.squat;
      case ExerciseAnimType.pushup:
        return _DetailedMotion.pushup;
      case ExerciseAnimType.cardio:
        return _DetailedMotion.cardio;
      case ExerciseAnimType.stretch:
        return _DetailedMotion.stretch;
      case ExerciseAnimType.breath:
        return _DetailedMotion.breath;
    }
  }

  int _durationMs(_DetailedMotion m) {
    switch (m) {
      case _DetailedMotion.breath:
        return 3400;
      case _DetailedMotion.yoga:
      case _DetailedMotion.stretch:
        return 2100;
      case _DetailedMotion.boxing:
      case _DetailedMotion.kick:
      case _DetailedMotion.cardio:
        return 920;
      case _DetailedMotion.burpeeJump:
        return 1150;
      default:
        return 1300;
    }
  }

  @override
  void initState() {
    super.initState();
    final m = _resolveMotion();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _durationMs(m)),
    );
    if (!widget.paused) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ExerciseAnimator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseName != widget.exerciseName ||
        oldWidget.type != widget.type ||
        oldWidget.sport != widget.sport) {
      final m = _resolveMotion();
      _ctrl.duration = Duration(milliseconds: _durationMs(m));
      if (!widget.paused) {
        _ctrl.repeat(reverse: true);
      }
    }
    if (widget.paused) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = _resolveMotion();
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(
          painter: _AthletePainter(motion: motion, animation: _ctrl),
        ),
      ),
    );
  }
}

class _AthletePainter extends CustomPainter {
  final _DetailedMotion motion;
  final Animation<double> animation;

  _AthletePainter({required this.motion, required this.animation})
      : super(repaint: animation);

  double get t => Curves.easeInOutCubic.transform(animation.value);

  void _drawJoint(Canvas canvas, Offset p, Color color, {double r = 4.2}) {
    canvas.drawCircle(p, r, Paint()..color = color);
  }

  void _drawFloorAndGlow(Canvas canvas, double w, double h, Color glowColor) {
    final floorY = h * 0.87;
    // Мягкая тень / свечение под атлетом
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, floorY),
        width: w * 0.54,
        height: h * 0.08,
      ),
      Paint()..color = glowColor.withAlpha(35),
    );
    canvas.drawLine(
      Offset(w * 0.14, floorY),
      Offset(w * 0.86, floorY),
      Paint()
        ..color = AppColors.darkBorder
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    if (motion == _DetailedMotion.breath) {
      for (int i = 0; i < 3; i++) {
        final r = w * (0.16 + i * 0.10) + t * w * 0.12;
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = AppColors.xpBlue.withAlpha(110 - i * 30)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
      }
      canvas.drawCircle(
        Offset(cx, cy),
        w * (0.11 + t * 0.09),
        Paint()..color = AppColors.xpBlue.withAlpha(150),
      );
      return;
    }

    final limbPaint = Paint()
      ..color = AppColors.primaryLime
      ..strokeWidth = math.max(4.5, w * 0.042)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final accentPaint = Paint()
      ..color = AppColors.xpBlue
      ..strokeWidth = math.max(4.5, w * 0.042)
      ..strokeCap = StrokeCap.round;

    final coralPaint = Paint()
      ..color = AppColors.streakCoral
      ..strokeWidth = math.max(4.5, w * 0.042)
      ..strokeCap = StrokeCap.round;

    final headPaint = Paint()..color = Colors.white;
    final headR = w * 0.078;

    _drawFloorAndGlow(canvas, w, h, AppColors.primaryLime);

    switch (motion) {
      case _DetailedMotion.pushup:
        final drop = t * h * 0.16;
        final shoulder = Offset(w * 0.34, h * 0.50 + drop);
        final hip = Offset(w * 0.60, h * 0.62 + drop * 0.55);
        final foot = Offset(w * 0.82, h * 0.85);
        final hand = Offset(w * 0.30, h * 0.85);
        final elbow = Offset(w * 0.25 + (1 - t) * 8, h * 0.67 + drop * 0.6);
        final head = Offset(w * 0.21, h * 0.43 + drop);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, foot, limbPaint);
        canvas.drawLine(shoulder, elbow, accentPaint);
        canvas.drawLine(elbow, hand, accentPaint);
        _drawJoint(canvas, shoulder, Colors.white);
        _drawJoint(canvas, hip, AppColors.xpBlue);
        return;

      case _DetailedMotion.plankCore:
        // Альпинист / динамическая планка
        final kneeDrive = t * w * 0.18;
        final shoulder = Offset(w * 0.30, h * 0.56);
        final hip = Offset(w * 0.56, h * 0.58 - t * 4);
        final backFoot = Offset(w * 0.82, h * 0.84);
        final activeKnee = Offset(w * 0.60 - kneeDrive, h * 0.72);
        final activeFoot = Offset(w * 0.74 - kneeDrive, h * 0.83);
        final hand = Offset(w * 0.28, h * 0.85);
        final head = Offset(w * 0.19, h * 0.49);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(shoulder, hand, accentPaint);
        canvas.drawLine(hip, backFoot, limbPaint);
        canvas.drawLine(hip, activeKnee, coralPaint);
        canvas.drawLine(activeKnee, activeFoot, coralPaint);
        _drawJoint(canvas, hip, AppColors.streakCoral);
        return;

      case _DetailedMotion.squat:
        final drop = t * h * 0.21;
        final head = Offset(cx, h * 0.19 + drop);
        final shoulder = Offset(cx, h * 0.31 + drop);
        final hip = Offset(cx - t * 18, h * 0.54 + drop);
        final knee = Offset(cx + t * 18, h * 0.70 + drop * 0.25);
        final foot = Offset(cx, h * 0.85);
        final hand = Offset(cx + w * 0.24 * (0.45 + t * 0.55), h * 0.34 + drop);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, knee, limbPaint);
        canvas.drawLine(knee, foot, limbPaint);
        canvas.drawLine(shoulder, hand, accentPaint);
        _drawJoint(canvas, knee, AppColors.xpBlue);
        return;

      case _DetailedMotion.lunge:
        final drop = t * h * 0.16;
        final head = Offset(cx, h * 0.20 + drop);
        final shoulder = Offset(cx, h * 0.32 + drop);
        final hip = Offset(cx, h * 0.54 + drop);
        final fKnee = Offset(cx + 22, h * 0.68 + drop * 0.4);
        final fFoot = Offset(cx + 24, h * 0.85);
        final bKnee = Offset(cx - 18, h * 0.72 + drop * 0.7);
        final bFoot = Offset(cx - 34, h * 0.85);
        final hand = Offset(cx + 12, h * 0.48 + drop);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, fKnee, accentPaint);
        canvas.drawLine(fKnee, fFoot, accentPaint);
        canvas.drawLine(hip, bKnee, limbPaint);
        canvas.drawLine(bKnee, bFoot, limbPaint);
        canvas.drawLine(shoulder, hand, limbPaint);
        return;

      case _DetailedMotion.boxing:
        final punch = t * w * 0.28;
        final bob = math.sin(t * math.pi) * 6;
        final head = Offset(cx - 6, h * 0.21 + bob);
        final shoulder = Offset(cx - 6, h * 0.33 + bob);
        final hip = Offset(cx - 8, h * 0.58 + bob);
        final leftFoot = Offset(cx - 22, h * 0.85);
        final rightFoot = Offset(cx + 16, h * 0.85);
        final punchHand = Offset(cx + 14 + punch, h * 0.31 + bob);
        final guardHand = Offset(cx + 8, h * 0.25 + bob);

        // Дуга ударной волны
        if (t > 0.55) {
          canvas.drawArc(
            Rect.fromCircle(center: punchHand, radius: 14),
            -math.pi / 3,
            math.pi * 0.66,
            false,
            Paint()
              ..color = AppColors.streakCoral.withAlpha(180)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, leftFoot, limbPaint);
        canvas.drawLine(hip, rightFoot, limbPaint);
        canvas.drawLine(shoulder, guardHand, limbPaint);
        canvas.drawLine(shoulder, punchHand, accentPaint);
        canvas.drawCircle(punchHand, 7.5, Paint()..color = AppColors.streakCoral);
        return;

      case _DetailedMotion.kick:
        // MMA хай-кик / мидл-кик
        final lean = t * 14;
        final head = Offset(cx - 10 - lean, h * 0.22);
        final shoulder = Offset(cx - 8 - lean * 0.7, h * 0.34);
        final hip = Offset(cx - 6, h * 0.56);
        final standFoot = Offset(cx - 12, h * 0.85);
        final kickFoot = Offset(cx + 10 + t * w * 0.30, h * 0.76 - t * h * 0.36);
        final guard = Offset(cx + 8 - lean * 0.5, h * 0.28);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, standFoot, limbPaint);
        canvas.drawLine(hip, kickFoot, coralPaint);
        canvas.drawLine(shoulder, guard, accentPaint);
        canvas.drawCircle(kickFoot, 6.5, Paint()..color = AppColors.streakCoral);
        return;

      case _DetailedMotion.wrestling:
        // Проход в ноги / борцовская стойка с нырком
        final diveX = t * 16;
        final diveY = t * 16;
        final head = Offset(cx + 12 + diveX, h * 0.34 + diveY);
        final shoulder = Offset(cx + 4 + diveX, h * 0.42 + diveY);
        final hip = Offset(cx - 16 + diveX * 0.5, h * 0.58 + diveY * 0.5);
        final leadKnee = Offset(cx + 10 + diveX, h * 0.76);
        final leadFoot = Offset(cx + 2 + diveX, h * 0.85);
        final backFoot = Offset(cx - 32, h * 0.85);
        final reachHand = Offset(cx + 28 + diveX, h * 0.52 + diveY);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, leadKnee, limbPaint);
        canvas.drawLine(leadKnee, leadFoot, limbPaint);
        canvas.drawLine(hip, backFoot, limbPaint);
        canvas.drawLine(shoulder, reachHand, accentPaint);
        return;

      case _DetailedMotion.pullRow:
        // Тяга в наклоне / становая тяга
        final hinge = t;
        final hip = Offset(cx - 8, h * 0.56);
        final shoulder = Offset(cx + 8 + hinge * 14, h * 0.34 + hinge * 12);
        final head = Offset(cx + 14 + hinge * 16, h * 0.24 + hinge * 12);
        final foot = Offset(cx - 2, h * 0.85);
        final hand = Offset(cx + 16 + hinge * 6, h * 0.64 - (1 - hinge) * 18);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, foot, limbPaint);
        canvas.drawLine(shoulder, hand, accentPaint);
        // Гантель / штанга
        canvas.drawLine(
          Offset(hand.dx - 12, hand.dy),
          Offset(hand.dx + 12, hand.dy),
          coralPaint,
        );
        return;

      case _DetailedMotion.burpeeJump:
        // Выпрыгивание вверх с хлопком
        final jump = t * h * 0.22;
        final head = Offset(cx, h * 0.26 - jump);
        final shoulder = Offset(cx, h * 0.38 - jump);
        final hip = Offset(cx, h * 0.60 - jump);
        final lFoot = Offset(cx - 12, h * 0.85 - jump * 0.85);
        final rFoot = Offset(cx + 12, h * 0.85 - jump * 0.85);
        final lHand = Offset(cx - 14, h * 0.16 - jump - t * 14);
        final rHand = Offset(cx + 14, h * 0.16 - jump - t * 14);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, lFoot, limbPaint);
        canvas.drawLine(hip, rFoot, limbPaint);
        canvas.drawLine(shoulder, lHand, coralPaint);
        canvas.drawLine(shoulder, rHand, coralPaint);
        return;

      case _DetailedMotion.cardio:
        final spread = t;
        final jump = t * 10;
        final head = Offset(cx, h * 0.20 - jump);
        final shoulder = Offset(cx, h * 0.32 - jump);
        final hip = Offset(cx, h * 0.56 - jump);
        final lFoot = Offset(cx - 10 - spread * 24, h * 0.85 - jump * 0.5);
        final rFoot = Offset(cx + 10 + spread * 24, h * 0.85 - jump * 0.5);
        final lHand = Offset(cx - 26 - spread * 14, h * 0.46 - spread * 46 - jump);
        final rHand = Offset(cx + 26 + spread * 14, h * 0.46 - spread * 46 - jump);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, lFoot, limbPaint);
        canvas.drawLine(hip, rFoot, limbPaint);
        canvas.drawLine(shoulder, lHand, accentPaint);
        canvas.drawLine(shoulder, rHand, accentPaint);
        return;

      case _DetailedMotion.yoga:
        // Поза Воина / плавный поток йоги
        final flow = (t - 0.5) * 14;
        final head = Offset(cx + flow * 0.4, h * 0.22);
        final shoulder = Offset(cx + flow * 0.3, h * 0.34);
        final hip = Offset(cx, h * 0.56);
        final lFoot = Offset(cx - 32, h * 0.85);
        final rKnee = Offset(cx + 22, h * 0.69);
        final rFoot = Offset(cx + 26, h * 0.85);
        final lHand = Offset(cx - 36, h * 0.34 - flow * 0.6);
        final rHand = Offset(cx + 36, h * 0.34 + flow * 0.6);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, lFoot, limbPaint);
        canvas.drawLine(hip, rKnee, limbPaint);
        canvas.drawLine(rKnee, rFoot, limbPaint);
        canvas.drawLine(shoulder, lHand, accentPaint);
        canvas.drawLine(shoulder, rHand, accentPaint);
        return;

      case _DetailedMotion.stretch:
      case _DetailedMotion.breath:
        final lean = (t - 0.5) * 28;
        final head = Offset(cx + lean, h * 0.22);
        final shoulder = Offset(cx + lean * 0.7, h * 0.34);
        final hip = Offset(cx, h * 0.58);
        final lFoot = Offset(cx - 18, h * 0.85);
        final rFoot = Offset(cx + 18, h * 0.85);
        final lHand = Offset(cx - 24 + lean * 1.2, h * 0.16);
        final rHand = Offset(cx + 24 + lean * 1.2, h * 0.16);

        canvas.drawCircle(head, headR, headPaint);
        canvas.drawLine(shoulder, hip, limbPaint);
        canvas.drawLine(hip, lFoot, limbPaint);
        canvas.drawLine(hip, rFoot, limbPaint);
        canvas.drawLine(shoulder, lHand, accentPaint);
        canvas.drawLine(shoulder, rHand, accentPaint);
        return;
    }
  }

  @override
  bool shouldRepaint(covariant _AthletePainter oldDelegate) =>
      oldDelegate.motion != motion;
}
