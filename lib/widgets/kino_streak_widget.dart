import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

enum BarsStreakMood { lonely, fire, frozen, legend }

class KinoStreakWidget extends StatefulWidget {
  final AppState state;
  final VoidCallback onTapProtect;

  const KinoStreakWidget({
    super.key,
    required this.state,
    required this.onTapProtect,
  });

  @override
  State<KinoStreakWidget> createState() => _KinoStreakWidgetState();
}

class _KinoStreakWidgetState extends State<KinoStreakWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  BarsStreakMood? _previewMood; // null = реальный статус пользователя
  bool _petBounce = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  BarsStreakMood get _effectiveMood {
    if (_previewMood != null) return _previewMood!;
    final s = widget.state;
    if (s.isRecoveryDayToday) return BarsStreakMood.frozen;
    if (s.trainedToday) {
      return s.streak >= 7 ? BarsStreakMood.legend : BarsStreakMood.fire;
    }
    return BarsStreakMood.lonely;
  }

  void _petKino() {
    HapticFeedback.lightImpact();
    SoundService.instance.playRestStart();
    setState(() => _petBounce = true);
    Future.delayed(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => _petBounce = false);
    });
    final mood = _effectiveMood;
    final msg = switch (mood) {
      BarsStreakMood.lonely =>
        '🐆 Кино: «Давай сделаем хотя бы 10 минут — я не хочу сидеть один в горах!»',
      BarsStreakMood.fire =>
        '🔥 Кино: «Мощно! Сегодняшняя вершина покорена — так держать, батыр!»',
      BarsStreakMood.frozen =>
        '❄️ Кино: «Отдыхай спокойно — ледник Алатау бережёт твою серию!»',
      BarsStreakMood.legend =>
        '👑 Кино: «Настоящий Вожак Алатау! Твоя дисциплина вдохновляет!»',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  String _pluralDays(int n) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return '$n день';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return '$n дня';
    }
    return '$n дней';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final mood = _effectiveMood;
    final days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final todayIdx = (DateTime.now().weekday - 1).clamp(0, 6);

    final (List<Color> skyColors, Color accent, String headline, String subtitle) =
        switch (mood) {
      BarsStreakMood.lonely => (
          const [Color(0xFF0A1438), Color(0xFF142766), Color(0xFF1E3A8A)],
          AppColors.xpBlue,
          s.streak > 0 ? _pluralDays(s.streak) : '0 дней',
          s.streak > 0
              ? 'Барс скучает в горах без тебя...'
              : 'Барс ждёт твой первый шаг в горах',
        ),
      BarsStreakMood.fire => (
          const [Color(0xFF1E132B), Color(0xFF5A2118), Color(0xFF9A3412)],
          AppColors.primaryLime,
          _pluralDays(s.streak > 0 ? s.streak : 1),
          'На вершине Алатау! Серия в огне 🔥',
        ),
      BarsStreakMood.frozen => (
          const [Color(0xFF0A1F33), Color(0xFF0E4166), Color(0xFF0284C7)],
          const Color(0xFF7DD3FC),
          _pluralDays(s.streak),
          'Серия под защитой ледника ❄️',
        ),
      BarsStreakMood.legend => (
          const [Color(0xFF091B29), Color(0xFF0D4A4E), Color(0xFF1B3A6B)],
          const Color(0xFFFEC50C),
          _pluralDays(s.streak >= 7 ? s.streak : 7),
          'Вожак Алатау • Легендарная серия 👑',
        ),
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: skyColors,
        ),
        border: Border.all(color: accent.withAlpha(130), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: skyColors.last.withAlpha(90),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Звёздное небо и силуэты гор Заилийского Алатау
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, child) => CustomPaint(
                  painter: _AlatauBackdropPainter(
                    mood: mood,
                    t: _ctrl.value,
                    accent: accent,
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Левая колонка: Стрик + Эмоциональный статус Барса
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(105),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                      color: accent.withAlpha(140)),
                                ),
                                child: Text(
                                  '🇰🇿 СЕРИЯ БАРСА',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                    color: accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              InkWell(
                                borderRadius: BorderRadius.circular(99),
                                onTap: widget.onTapProtect,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(24),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '❄️ ${s.streakFreezes}',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            headline,
                            style: const TextStyle(
                              fontSize: 32,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withAlpha(215),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Правая колонка: Живой эмоциональный Снежный Барс Кино (тап — погладить!)
                    GestureDetector(
                      onTap: _petKino,
                      child: AnimatedScale(
                        scale: _petBounce ? 1.12 : 1.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.elasticOut,
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _ctrl,
                            builder: (context, child) => SizedBox(
                              width: 118,
                              height: 102,
                              child: CustomPaint(
                                painter: _EmotionalBarsPainter(
                                  mood: mood,
                                  t: _ctrl.value,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Уникальная изюминка Kineto: Тропа 7 вершин недели + переключатель превью эмоций
                Row(
                  children: [
                    ...List.generate(7, (i) {
                      final done = s.weeklyMinutes[i] > 0;
                      final isToday = i == todayIdx;
                      return Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done
                                    ? AppColors.primaryLime
                                    : (isToday && s.isRecoveryDayToday)
                                        ? AppColors.xpBlue
                                        : Colors.white.withAlpha(24),
                                border: isToday
                                    ? Border.all(
                                        color: Colors.white, width: 1.5)
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                done
                                    ? Icons.terrain_rounded
                                    : (isToday && s.isRecoveryDayToday)
                                        ? Icons.ac_unit_rounded
                                        : Icons.circle,
                                size: done || (isToday && s.isRecoveryDayToday)
                                    ? 14
                                    : 5,
                                color: done
                                    ? AppColors.darkBg
                                    : Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              days[i],
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: isToday
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                                color: isToday
                                    ? Colors.white
                                    : Colors.white60,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Spacer(),
                    // Переключатель настроения виджета (чтобы пользователь видел все эмоции Барса)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final order = [
                          null,
                          BarsStreakMood.lonely,
                          BarsStreakMood.fire,
                          BarsStreakMood.frozen,
                          BarsStreakMood.legend,
                        ];
                        final nextIdx =
                            (order.indexOf(_previewMood) + 1) % order.length;
                        setState(() => _previewMood = order[nextIdx]);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(110),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome,
                                size: 13, color: Colors.white70),
                            const SizedBox(width: 4),
                            Text(
                              _previewMood == null ? 'Вид' : 'Сброс',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlatauBackdropPainter extends CustomPainter {
  final BarsStreakMood mood;
  final double t;
  final Color accent;

  _AlatauBackdropPainter({
    required this.mood,
    required this.t,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Мерцающие звёзды / искры на небе
    for (int i = 0; i < 18; i++) {
      final x = ((i * 53.7) % w);
      final y = ((i * 29.3) % (h * 0.58));
      final twinkle = (0.4 + 0.6 * math.sin(t * math.pi * 2 + i).abs());
      canvas.drawCircle(
        Offset(x, y),
        i % 3 == 0 ? 2.0 : 1.2,
        Paint()
          ..color = (mood == BarsStreakMood.fire ? AppColors.primaryLime : Colors.white)
              .withAlpha((twinkle * 165).round()),
      );
    }

    // Силуэты гор Заилийского Алатау
    final mountain = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.72)
      ..lineTo(w * 0.18, h * 0.48)
      ..lineTo(w * 0.34, h * 0.68)
      ..lineTo(w * 0.56, h * 0.36)
      ..lineTo(w * 0.76, h * 0.64)
      ..lineTo(w * 0.90, h * 0.46)
      ..lineTo(w, h * 0.62)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(
      mountain,
      Paint()..color = Colors.black.withAlpha(65),
    );

    // Снежная шапка центральной вершины
    final snowCap = Path()
      ..moveTo(w * 0.56, h * 0.36)
      ..lineTo(w * 0.51, h * 0.45)
      ..lineTo(w * 0.56, h * 0.43)
      ..lineTo(w * 0.61, h * 0.46)
      ..close();
    canvas.drawPath(snowCap, Paint()..color = Colors.white.withAlpha(55));
  }

  @override
  bool shouldRepaint(covariant _AlatauBackdropPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.mood != mood;
}

class _EmotionalBarsPainter extends CustomPainter {
  final BarsStreakMood mood;
  final double t;

  _EmotionalBarsPainter({required this.mood, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.52;
    final breathe = math.sin(t * math.pi * 2) * 2.2;

    final furMain = Paint()..color = const Color(0xFFE8EEF5);
    final furShade = Paint()..color = const Color(0xFFCBD5E1);
    final spotPaint = Paint()..color = const Color(0xFF475569);
    final darkInk = Paint()..color = const Color(0xFF0F172A);

    // Тень под барсом
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(cx, h * 0.87), width: w * 0.76, height: h * 0.14),
      Paint()..color = Colors.black.withAlpha(95),
    );

    if (mood == BarsStreakMood.lonely) {
      // ДРАМАТИЧНО СВЕРНУВШИЙСЯ БАРС (вдохновлён скриншотом, но наш снежный барс!)
      // Лужица слёзок
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - 8, h * 0.89),
            width: 30 + math.sin(t * math.pi * 2) * 3,
            height: 8),
        Paint()..color = const Color(0xFF38BDF8).withAlpha(190),
      );

      // Пушистый грустный хвост
      final tailPath = Path()
        ..moveTo(cx + 22, h * 0.72)
        ..quadraticBezierTo(cx + 48, h * 0.60, cx + 44, h * 0.80);
      canvas.drawPath(
        tailPath,
        Paint()
          ..color = const Color(0xFFCBD5E1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );

      // Тело свернувшегося барса
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx + 4, h * 0.67 + breathe * 0.6),
            width: 66,
            height: 36),
        furMain,
      );
      // Пятна снежного барса на спинке
      canvas.drawCircle(Offset(cx + 12, h * 0.60 + breathe * 0.5), 4, spotPaint);
      canvas.drawCircle(Offset(cx + 24, h * 0.66 + breathe * 0.5), 3.5, spotPaint);

      // Опущенные ушки
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - 28, h * 0.56), width: 14, height: 9),
        furShade,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - 4, h * 0.51), width: 14, height: 9),
        furShade,
      );

      // Голова, лежащая на лапках
      final headCenter = Offset(cx - 16, h * 0.68 + breathe * 0.5);
      canvas.drawOval(
        Rect.fromCenter(center: headCenter, width: 42, height: 34),
        furMain,
      );

      // Грустные зажмуренные глазки + блестящая анимированная слезинка
      final sadEye = Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(headCenter.dx - 7, headCenter.dy),
            width: 11,
            height: 7),
        math.pi,
        math.pi,
        false,
        sadEye,
      );
      canvas.drawArc(
        Rect.fromCenter(
            center: Offset(headCenter.dx + 8, headCenter.dy),
            width: 11,
            height: 7),
        math.pi,
        math.pi,
        false,
        sadEye,
      );

      // Падающая слеза
      final tearY = headCenter.dy + 4 + (t * 16);
      canvas.drawCircle(
        Offset(headCenter.dx - 8, tearY),
        3.2,
        Paint()..color = const Color(0xFF38BDF8),
      );
      // Носик
      canvas.drawCircle(
          Offset(headCenter.dx, headCenter.dy + 7), 3, darkInk);
      return;
    }

    // БОДРЫЙ / ОГНЕННЫЙ / ЛЕДЯНОЙ / ЛЕГЕНДАРНЫЙ БАРС
    final hop = mood == BarsStreakMood.fire || mood == BarsStreakMood.legend
        ? -math.sin(t * math.pi * 2).abs() * 7
        : breathe;

    // Защитный ледяной щит для режима frozen
    if (mood == BarsStreakMood.frozen) {
      canvas.drawCircle(
        Offset(cx, h * 0.54),
        46,
        Paint()
          ..color = const Color(0xFF38BDF8).withAlpha(42)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(cx, h * 0.54),
        46,
        Paint()
          ..color = const Color(0xFF7DD3FC).withAlpha(190)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // Огненная аура / корона для fire и legend
    if (mood == BarsStreakMood.fire || mood == BarsStreakMood.legend) {
      canvas.drawCircle(
        Offset(cx, h * 0.52 + hop),
        42 + math.sin(t * math.pi * 2) * 3,
        Paint()
          ..color = (mood == BarsStreakMood.legend
                  ? const Color(0xFFFEC50C)
                  : AppColors.primaryLime)
              .withAlpha(46),
      );
    }

    // Хвост вверх
    final tail = Path()
      ..moveTo(cx + 16, h * 0.72 + hop)
      ..quadraticBezierTo(cx + 46, h * 0.52 + hop, cx + 38, h * 0.34 + hop);
    canvas.drawPath(
      tail,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );

    // Тело
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.70 + hop), width: 44, height: 34),
      furMain,
    );
    // Фирменная повязка/шарф Kineto на шее
    canvas.drawLine(
      Offset(cx - 16, h * 0.58 + hop),
      Offset(cx + 16, h * 0.58 + hop),
      Paint()
        ..color = mood == BarsStreakMood.legend
            ? const Color(0xFFFEC50C)
            : AppColors.primaryLime
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    // Ушки вверх
    final headC = Offset(cx, h * 0.42 + hop);
    canvas.drawCircle(Offset(headC.dx - 17, headC.dy - 16), 9, furMain);
    canvas.drawCircle(Offset(headC.dx + 17, headC.dy - 16), 9, furMain);
    canvas.drawCircle(Offset(headC.dx - 17, headC.dy - 16), 4.5, furShade);
    canvas.drawCircle(Offset(headC.dx + 17, headC.dy - 16), 4.5, furShade);

    // Голова
    canvas.drawOval(
      Rect.fromCenter(center: headC, width: 48, height: 42),
      furMain,
    );
    // Пятна барса на лбу
    canvas.drawCircle(Offset(headC.dx - 9, headC.dy - 11), 2.5, spotPaint);
    canvas.drawCircle(Offset(headC.dx, headC.dy - 14), 3.0, spotPaint);
    canvas.drawCircle(Offset(headC.dx + 9, headC.dy - 11), 2.5, spotPaint);

    // Корона Вожака Алатау
    if (mood == BarsStreakMood.legend) {
      final crown = Path()
        ..moveTo(headC.dx - 14, headC.dy - 20)
        ..lineTo(headC.dx - 10, headC.dy - 33)
        ..lineTo(headC.dx, headC.dy - 24)
        ..lineTo(headC.dx + 10, headC.dy - 33)
        ..lineTo(headC.dx + 14, headC.dy - 20)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFEC50C));
    }

    // Глаза
    if (mood == BarsStreakMood.frozen) {
      final calm = Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(headC.dx - 9, headC.dy), width: 10, height: 6),
          0,
          math.pi,
          false,
          calm);
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(headC.dx + 9, headC.dy), width: 10, height: 6),
          0,
          math.pi,
          false,
          calm);
    } else {
      final eyeBlue = Paint()..color = AppColors.xpBlue;
      canvas.drawCircle(Offset(headC.dx - 9, headC.dy - 1), 5.2, eyeBlue);
      canvas.drawCircle(Offset(headC.dx + 9, headC.dy - 1), 5.2, eyeBlue);
      canvas.drawCircle(Offset(headC.dx - 9, headC.dy - 1), 2.5, darkInk);
      canvas.drawCircle(Offset(headC.dx + 9, headC.dy - 1), 2.5, darkInk);
    }

    // Носик и довольная улыбка
    canvas.drawCircle(Offset(headC.dx, headC.dy + 6), 3.2, darkInk);
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(headC.dx, headC.dy + 10), width: 14, height: 8),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _EmotionalBarsPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.mood != mood;
}
