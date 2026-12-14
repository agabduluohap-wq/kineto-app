import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

class KinoMascot extends StatefulWidget {
  final TimeOfDaySlot slot;
  final double size;
  final bool celebrating;

  const KinoMascot({
    super.key,
    required this.slot,
    this.size = 76,
    this.celebrating = false,
  });

  @override
  State<KinoMascot> createState() => _KinoMascotState();
}

class _KinoMascotState extends State<KinoMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.celebrating ? 650 : 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final dy = math.sin(_controller.value * math.pi) *
              (widget.celebrating ? -10 : -4);
          final blink = !widget.celebrating && _controller.value > 0.93;
          return Transform.translate(
            offset: Offset(0, dy),
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: _KinoPainter(
                  slot: widget.slot,
                  celebrating: widget.celebrating,
                  blink: blink,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _KinoPainter extends CustomPainter {
  final TimeOfDaySlot slot;
  final bool celebrating;
  final bool blink;

  _KinoPainter({
    required this.slot,
    required this.celebrating,
    required this.blink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final glowColor = celebrating
        ? AppColors.primaryLime
        : slot == TimeOfDaySlot.morning
            ? AppColors.morningAmber
            : slot == TimeOfDaySlot.day
                ? AppColors.primaryLime
                : AppColors.eveningIndigo;

    canvas.drawCircle(
      Offset(cx, cy),
      w * 0.48,
      Paint()..color = glowColor.withAlpha(48),
    );

    final earPaint = Paint()..color = const Color(0xFFE5E7EB);
    final innerEarPaint = Paint()..color = const Color(0xFF9CA3AF);

    canvas.drawCircle(Offset(cx - w * 0.25, cy - h * 0.24), w * 0.13, earPaint);
    canvas.drawCircle(Offset(cx + w * 0.25, cy - h * 0.24), w * 0.13, earPaint);
    canvas.drawCircle(
        Offset(cx - w * 0.25, cy - h * 0.24), w * 0.07, innerEarPaint);
    canvas.drawCircle(
        Offset(cx + w * 0.25, cy - h * 0.24), w * 0.07, innerEarPaint);

    final headPaint = Paint()..color = const Color(0xFFF3F4F6);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, cy + h * 0.02), width: w * 0.70, height: h * 0.62),
      headPaint,
    );

    final spotPaint = Paint()..color = const Color(0xFF4B5563);
    canvas.drawCircle(
        Offset(cx - w * 0.14, cy - h * 0.16), w * 0.035, spotPaint);
    canvas.drawCircle(Offset(cx, cy - h * 0.20), w * 0.04, spotPaint);
    canvas.drawCircle(
        Offset(cx + w * 0.14, cy - h * 0.16), w * 0.035, spotPaint);

    if (slot == TimeOfDaySlot.day || celebrating) {
      final bandPaint = Paint()
        ..color = celebrating ? AppColors.streakCoral : AppColors.primaryLime
        ..strokeWidth = h * 0.09
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(cx - w * 0.30, cy - h * 0.11),
        Offset(cx + w * 0.30, cy - h * 0.11),
        bandPaint,
      );
    }

    final eyePaint = Paint()..color = AppColors.xpBlue;
    final pupilPaint = Paint()..color = const Color(0xFF0E1014);

    if ((slot == TimeOfDaySlot.evening && !celebrating) || blink) {
      final calmPaint = Paint()
        ..color = const Color(0xFF1F2937)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(cx - w * 0.13, cy + h * 0.02),
            width: w * 0.14,
            height: h * 0.08),
        0,
        math.pi,
        false,
        calmPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(cx + w * 0.13, cy + h * 0.02),
            width: w * 0.14,
            height: h * 0.08),
        0,
        math.pi,
        false,
        calmPaint,
      );
    } else {
      canvas.drawCircle(Offset(cx - w * 0.13, cy), w * 0.075, eyePaint);
      canvas.drawCircle(Offset(cx + w * 0.13, cy), w * 0.075, eyePaint);
      canvas.drawCircle(Offset(cx - w * 0.13, cy), w * 0.035, pupilPaint);
      canvas.drawCircle(Offset(cx + w * 0.13, cy), w * 0.035, pupilPaint);
    }

    final nosePaint = Paint()..color = const Color(0xFF1F2937);
    final nosePath = Path()
      ..moveTo(cx - w * 0.06, cy + h * 0.09)
      ..lineTo(cx + w * 0.06, cy + h * 0.09)
      ..lineTo(cx, cy + h * 0.15)
      ..close();
    canvas.drawPath(nosePath, nosePaint);

    final smilePaint = Paint()
      ..color = const Color(0xFF1F2937)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(cx, cy + h * 0.16), width: w * 0.18, height: h * 0.10),
      0.15,
      math.pi - 0.3,
      false,
      smilePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _KinoPainter oldDelegate) =>
      oldDelegate.slot != slot ||
      oldDelegate.celebrating != celebrating ||
      oldDelegate.blink != blink;
}
