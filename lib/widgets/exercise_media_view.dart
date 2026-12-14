import 'package:flutter/material.dart';
import '../models/exercise_3d_choreography.dart';
import '../models/exercise_guide.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import 'athlete_3d_viewer.dart';
import 'exercise_animator.dart';

class ExerciseMediaView extends StatefulWidget {
  final ExerciseItem exercise;
  final String sport;
  final String gender;
  final bool isRest;
  final bool isPaused;
  final double height;

  const ExerciseMediaView({
    super.key,
    required this.exercise,
    this.sport = 'Силовые',
    this.gender = 'male',
    required this.isRest,
    required this.isPaused,
    this.height = 258,
  });

  @override
  State<ExerciseMediaView> createState() => _ExerciseMediaViewState();
}

class _ExerciseMediaViewState extends State<ExerciseMediaView> {
  // По умолчанию показываем чистый анатомический GIF (если есть точное 1-к-1 совпадение),
  // а для боевых с партнёром / йоги автоматически открывается 3D Студия 360°!
  bool _prefer3DStudio = false;

  @override
  void didUpdateWidget(covariant ExerciseMediaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _prefer3DStudio = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isRest) {
      return Container(
        width: double.infinity,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.xpBlue.withAlpha(120),
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: _buildRestCard(),
      );
    }

    final verifiedGif = ExerciseGuide.verifiedGifFor(widget.exercise);
    final showGifNow = verifiedGif != null && !_prefer3DStudio;
    final choreo = Exercise3DChoreography.resolve(widget.exercise, widget.sport);
    final musclesText = widget.exercise.targetMuscles.take(2).join(' • ');

    return Stack(
      children: [
        if (showGifNow)
          Container(
            width: double.infinity,
            height: widget.height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFFCBD5E1),
                width: 1.4,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Крупная чистая студийная анатомическая анимация (без перекрытия краями!)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 28, 8, 34),
                  child: Image.asset(
                    verifiedGif,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => Athlete3DViewer(
                      exercise: widget.exercise,
                      sport: widget.sport,
                      gender: widget.gender,
                      isPaused: widget.isPaused,
                      height: widget.height,
                    ),
                  ),
                ),
                // Верхний-левый бейдж «✓ Анатомия» + активные мышцы (как в «Пресс за 30 дней»)
                Positioned(
                  left: 10,
                  top: 10,
                  right: 120,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withAlpha(215),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primaryLime.withAlpha(150),
                          ),
                        ),
                        child: const Text(
                          '✓ Анатомия',
                          style: TextStyle(
                            color: AppColors.primaryLime,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (musclesText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFEF4444).withAlpha(150),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                musclesText,
                                style: const TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                // Нижняя понятная 2-фазная подсказка ритма (ВДОХ → ВЫДОХ)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9).withAlpha(242),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            '1',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            choreo.phaseA,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 12,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            '2',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            choreo.phaseB,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Компактный НЕ перекрывающий анимацию бейдж паузы
                if (widget.isPaused)
                  Positioned(
                    right: 10,
                    bottom: 42,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withAlpha(220),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: AppColors.primaryLime.withAlpha(180),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.pause_rounded,
                              size: 14, color: AppColors.primaryLime),
                          SizedBox(width: 4),
                          Text(
                            'ПАУЗА',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          )
        else
          Athlete3DViewer(
            exercise: widget.exercise,
            sport: widget.sport,
            gender: widget.gender,
            isPaused: widget.isPaused,
            height: widget.height,
          ),

        // Кнопка переключения Анатомия GIF ↔ 3D Студия 360° (когда есть точный GIF!)
        if (verifiedGif != null)
          Positioned(
            right: 10,
            top: 10,
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => setState(() => _prefer3DStudio = !_prefer3DStudio),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withAlpha(210),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: AppColors.xpBlue.withAlpha(175),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      showGifNow
                          ? Icons.view_in_ar_rounded
                          : Icons.gif_box_outlined,
                      size: 14,
                      color: AppColors.xpBlue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      showGifNow ? '3D Студия' : 'Анатомия GIF',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(165),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: AppColors.primaryLime.withAlpha(120),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.view_in_ar_rounded,
                      size: 13, color: AppColors.primaryLime),
                  SizedBox(width: 4),
                  Text(
                    '3D • Крути',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRestCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.xpBlue.withAlpha(55),
            AppColors.darkSurface,
          ],
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExerciseAnimator(
            type: ExerciseAnimType.breath,
            size: 92,
          ),
          SizedBox(height: 10),
          Text(
            'Восстанови дыхание',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 4),
          Text(
            'Сделай пару глотков воды и приготовься к следующему подходу',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondaryDark),
          ),
        ],
      ),
    );
  }
}

/// Подробная, понятная новичку карточка-инструкция с интерактивным 3D и разбором техники
void showDetailedExerciseGuideSheet(
  BuildContext context, {
  required ExerciseItem exercise,
  required String sport,
  required String gender,
}) {
  final guide = ExerciseGuide.forExercise(exercise, sport: sport);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            exercise.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Chip(
                label: Text('$sport • ${exercise.durationSec} сек'),
                visualDensity: VisualDensity.compact,
              ),
              ...exercise.targetMuscles.map(
                (m) => Chip(label: Text(m), visualDensity: VisualDensity.compact),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExerciseMediaView(
            exercise: exercise,
            sport: sport,
            gender: gender,
            isRest: false,
            isPaused: false,
            height: 268,
          ),
          const SizedBox(height: 16),
          _GuideInfoBox(
            icon: Icons.accessibility_new_rounded,
            color: AppColors.xpBlue,
            title: 'Исходное положение (Старт)',
            text: guide.startPosition,
          ),
          const SizedBox(height: 12),
          const Text(
            'Как делать — шаг за шагом',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          ...guide.steps.asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: AppColors.primaryLime,
                        child: Text(
                          '${e.key + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.darkBg,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          e.value,
                          style: const TextStyle(fontSize: 14, height: 1.38),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 8),
          _GuideInfoBox(
            icon: Icons.air_rounded,
            color: AppColors.primaryLime,
            title: 'Дыхание',
            text: guide.breathing,
          ),
          const SizedBox(height: 10),
          _GuideInfoBox(
            icon: Icons.warning_amber_rounded,
            color: AppColors.streakCoral,
            title: 'Частая ошибка (чего избегать)',
            text: guide.commonMistake,
          ),
          const SizedBox(height: 10),
          _GuideInfoBox(
            icon: Icons.spa_rounded,
            color: AppColors.morningAmber,
            title: 'Если тяжело — как упростить',
            text: guide.easierTip,
          ),
        ],
      ),
    ),
  );
}

class _GuideInfoBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  const _GuideInfoBox({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: const TextStyle(fontSize: 13.5, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
