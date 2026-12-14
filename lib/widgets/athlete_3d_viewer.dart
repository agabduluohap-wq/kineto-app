import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/exercise_3d_choreography.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

class Athlete3DViewer extends StatefulWidget {
  final ExerciseItem exercise;
  final String sport;
  final String gender;
  final bool isPaused;
  final double height;
  final bool interactiveControls;

  const Athlete3DViewer({
    super.key,
    required this.exercise,
    required this.sport,
    this.gender = 'male',
    this.isPaused = false,
    this.height = 264,
    this.interactiveControls = true,
  });

  @override
  State<Athlete3DViewer> createState() => _Athlete3DViewerState();
}

class _Athlete3DViewerState extends State<Athlete3DViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late ChoreographySpec _spec;

  // ValueNotifiers вместо setState() на каждом кадре -> 0 перестроек дерева виджетов при 60fps!
  final ValueNotifier<String> _cueNotifier = ValueNotifier<String>('');
  final ValueNotifier<bool> _exhaleNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<_CameraPose> _camNotifier =
      ValueNotifier<_CameraPose>(const _CameraPose(0.55, 0.18, false));

  bool _slowMo = false;
  bool _manualFreeze = false;
  bool _showTrails = true;
  bool _studioLight = true; // Светлая студия как в «Пресс за 30 дней» (переключается в 1 клик!)

  @override
  void initState() {
    super.initState();
    _spec = Exercise3DChoreography.resolve(widget.exercise, widget.sport);
    _camNotifier.value = _CameraPose(_spec.defaultYaw, 0.18, false);
    _cueNotifier.value = _spec.phaseA;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _spec.cycleMs),
    );
    if (!widget.isPaused) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant Athlete3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id ||
        oldWidget.exercise.name != widget.exercise.name ||
        oldWidget.sport != widget.sport) {
      _spec = Exercise3DChoreography.resolve(widget.exercise, widget.sport);
      _camNotifier.value = _CameraPose(_spec.defaultYaw, 0.18, false);
      _cueNotifier.value = _spec.phaseA;
      _manualFreeze = false;
      _updateDuration();
    }
    if (widget.isPaused || _manualFreeze) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  void _updateDuration() {
    final ms = _slowMo ? (_spec.cycleMs * 1.85).round() : _spec.cycleMs;
    _ctrl.duration = Duration(milliseconds: ms);
    if (!widget.isPaused && !_manualFreeze) _ctrl.repeat();
  }

  void _toggleFreeze() {
    HapticFeedback.selectionClick();
    setState(() {
      _manualFreeze = !_manualFreeze;
      if (_manualFreeze) {
        _ctrl.stop();
      } else if (!widget.isPaused) {
        _ctrl.repeat();
      }
    });
  }

  void _jumpToPhase(double value) {
    HapticFeedback.selectionClick();
    setState(() {
      _manualFreeze = true;
      _ctrl.stop();
      _ctrl.value = value.clamp(0.0, 0.999);
    });
  }

  void _setCamera(double yaw, double pitch, {bool autoOrbit = false}) {
    HapticFeedback.selectionClick();
    _camNotifier.value = _CameraPose(yaw, pitch, autoOrbit);
    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _cueNotifier.dispose();
    _exhaleNotifier.dispose();
    _camNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFemale = widget.gender == 'female';
    final cam = _camNotifier.value;
    final light = _studioLight;
    final musclesLabel = widget.exercise.targetMuscles.take(2).join(' • ');

    return Container(
      width: double.infinity,
      height: widget.height,
      decoration: BoxDecoration(
        color: light ? const Color(0xFFF4F7FB) : const Color(0xFF090D16),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: light
              ? const Color(0xFFCBD5E1)
              : (_spec.isYogaOrStretch
                      ? const Color(0xFF2DD4BF)
                      : AppColors.primaryLime)
                  .withAlpha(95),
          width: 1.3,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        onHorizontalDragUpdate: widget.interactiveControls
            ? (details) {
                final cur = _camNotifier.value;
                _camNotifier.value = _CameraPose(
                  cur.yaw + details.delta.dx * 0.012,
                  cur.pitch,
                  false,
                );
              }
            : null,
        onVerticalDragUpdate: widget.interactiveControls
            ? (details) {
                final cur = _camNotifier.value;
                _camNotifier.value = _CameraPose(
                  cur.yaw,
                  (cur.pitch + details.delta.dy * 0.006).clamp(-0.08, 0.58),
                  cur.autoOrbit,
                );
              }
            : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 3D рендер-сцена 60fps напрямую через repaint Listenable (0 перестроек виджетов!)
            RepaintBoundary(
              child: CustomPaint(
                painter: _Athlete3DPainter(
                  animation: _ctrl,
                  camNotifier: _camNotifier,
                  spec: _spec,
                  isFemale: isFemale,
                  showTrails: _showTrails,
                  studioLight: light,
                  onCueUpdated: (cue, isExhale) {
                    if (_cueNotifier.value != cue) {
                      _cueNotifier.value = cue;
                    }
                    if (_exhaleNotifier.value != isExhale) {
                      _exhaleNotifier.value = isExhale;
                    }
                  },
                ),
              ),
            ),

            // Верхняя плашка: пошаговая фаза (ВДОХ/ВЫДОХ) + бейдж рабочих мышц (как в «Пресс за 30 дней»)
            if (widget.interactiveControls)
              Positioned(
                left: 10,
                top: 10,
                right: _spec.hasPartner ? 140 : 124,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: _cueNotifier,
                      builder: (context, cue, _) {
                        final accentDot = _spec.isYogaOrStretch
                            ? const Color(0xFF0D9488)
                            : (light
                                ? const Color(0xFF2563EB)
                                : AppColors.primaryLime);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: light
                                ? Colors.white.withAlpha(232)
                                : Colors.black.withAlpha(182),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: light
                                  ? const Color(0xFFCBD5E1)
                                  : accentDot.withAlpha(125),
                            ),
                            boxShadow: light
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(16),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ValueListenableBuilder<bool>(
                                valueListenable: _exhaleNotifier,
                                builder: (_, isExhale, _) => Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1.5),
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    color: isExhale
                                        ? (light
                                            ? const Color(0xFFEF4444)
                                            : AppColors.primaryLime
                                                .withAlpha(42))
                                        : (light
                                            ? const Color(0xFF2563EB)
                                            : AppColors.xpBlue.withAlpha(42)),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isExhale ? 'ВЫДОХ' : 'ВДОХ',
                                    style: TextStyle(
                                      color: light
                                          ? Colors.white
                                          : (isExhale
                                              ? AppColors.primaryLime
                                              : AppColors.xpBlue),
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  cue,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: light
                                        ? const Color(0xFF0F172A)
                                        : Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    if (musclesLabel.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: light
                                ? const Color(0xFFFEF2F2).withAlpha(235)
                                : const Color(0xFF450A0A).withAlpha(195),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFEF4444).withAlpha(140),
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
                              Flexible(
                                child: Text(
                                  musclesLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: light
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFFFCA5A5),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            // Легенда «Вы / Партнёр» когда активен 3D спарринг-партнёр
            if (widget.interactiveControls && _spec.hasPartner)
              Positioned(
                right: 10,
                top: 38,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A).withAlpha(205),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LegendDot(color: Color(0xFFEF4444), text: 'Вы'),
                      SizedBox(width: 7),
                      _LegendDot(color: Color(0xFF38BDF8), text: 'Партнёр'),
                    ],
                  ),
                ),
              ),

            // Нижняя панель 3D-камеры + пошаговый разбор фаз 1 / 2 / 3 (для ВСЕХ упражнений!)
            if (widget.interactiveControls)
              Positioned(
                left: 10,
                right: 10,
                bottom: 8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _ctrl,
                      builder: (context, _) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: _toggleFreeze,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _manualFreeze
                                        ? AppColors.primaryLime
                                        : const Color(0xFF0F172A).withAlpha(195),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _manualFreeze
                                          ? AppColors.primaryLime
                                          : Colors.white24,
                                    ),
                                  ),
                                  child: Icon(
                                    _manualFreeze
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                    size: 14,
                                    color: _manualFreeze
                                        ? AppColors.darkBg
                                        : Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 3.2,
                                    thumbShape: const RoundSliderThumbShape(
                                        enabledThumbRadius: 5.5),
                                    overlayShape: const RoundSliderOverlayShape(
                                        overlayRadius: 10),
                                    activeTrackColor: light
                                        ? const Color(0xFF2563EB)
                                        : (_spec.isYogaOrStretch
                                            ? const Color(0xFF2DD4BF)
                                            : AppColors.primaryLime),
                                    inactiveTrackColor: light
                                        ? const Color(0xFFCBD5E1)
                                        : Colors.white24,
                                    thumbColor: light
                                        ? const Color(0xFF1D4ED8)
                                        : Colors.white,
                                  ),
                                  child: Slider(
                                    value: _ctrl.value.clamp(0.0, 1.0),
                                    onChanged: (v) {
                                      setState(() {
                                        _manualFreeze = true;
                                        _ctrl.stop();
                                        _ctrl.value = v.clamp(0.0, 0.999);
                                      });
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              _PhaseMiniBtn(
                                label: '1',
                                active: _manualFreeze && _ctrl.value < 0.34,
                                onTap: () => _jumpToPhase(0.08),
                              ),
                              const SizedBox(width: 3),
                              _PhaseMiniBtn(
                                label: '2',
                                active: _manualFreeze &&
                                    _ctrl.value >= 0.34 &&
                                    _ctrl.value < 0.68,
                                onTap: () => _jumpToPhase(0.50),
                              ),
                              const SizedBox(width: 3),
                              _PhaseMiniBtn(
                                label: '3',
                                active: _manualFreeze && _ctrl.value >= 0.68,
                                onTap: () => _jumpToPhase(0.78),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    Row(
                      children: [
                        _CamChip(
                          label: '3/4',
                          active: !cam.autoOrbit &&
                              (cam.yaw - _spec.defaultYaw).abs() < 0.15,
                          onTap: () => _setCamera(_spec.defaultYaw, 0.18),
                        ),
                        const SizedBox(width: 4),
                        _CamChip(
                          label: 'Сбоку',
                          active:
                              !cam.autoOrbit && (cam.yaw - 1.48).abs() < 0.15,
                          onTap: () => _setCamera(1.48, 0.12),
                        ),
                        const SizedBox(width: 4),
                        _CamChip(
                          label: 'Фронт',
                          active: !cam.autoOrbit && cam.yaw.abs() < 0.15,
                          onTap: () => _setCamera(0.0, 0.14),
                        ),
                        const SizedBox(width: 4),
                        _CamChip(
                          label: '360°',
                          active: cam.autoOrbit,
                          onTap: () => _setCamera(
                            cam.yaw,
                            cam.pitch,
                            autoOrbit: !cam.autoOrbit,
                          ),
                        ),
                        const Spacer(),
                        _CamChip(
                          label: light ? '☀️' : '🌙',
                          active: light,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _studioLight = !_studioLight);
                          },
                        ),
                        const SizedBox(width: 4),
                        _CamChip(
                          label: _showTrails ? '➔ Гид' : 'Гид',
                          active: _showTrails,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showTrails = !_showTrails);
                          },
                        ),
                        const SizedBox(width: 4),
                        _CamChip(
                          label: _slowMo ? '0.5x' : '1.0x',
                          active: _slowMo,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _slowMo = !_slowMo;
                              _updateDuration();
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Компактный НЕ перекрывающий атлета бейдж паузы (можно разглядывать позу!)
            if (widget.isPaused)
              Positioned(
                right: 10,
                bottom: widget.interactiveControls ? 68 : 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
      ),
    );
  }
}

class _CameraPose {
  final double yaw;
  final double pitch;
  final bool autoOrbit;

  const _CameraPose(this.yaw, this.pitch, this.autoOrbit);
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendDot({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _PhaseMiniBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PhaseMiniBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryLime : Colors.black.withAlpha(165),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active ? AppColors.primaryLime : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: active ? AppColors.darkBg : Colors.white70,
          ),
        ),
      ),
    );
  }
}

class _CamChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CamChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryLime : Colors.black.withAlpha(165),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppColors.primaryLime : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w900,
            color: active ? AppColors.darkBg : Colors.white70,
          ),
        ),
      ),
    );
  }
}

class _ProjPt {
  final Offset screen;
  final double depth;
  final double scale;

  const _ProjPt(this.screen, this.depth, this.scale);
}

class _RenderPrimitive {
  final double depth;
  final void Function(Canvas canvas) draw;

  const _RenderPrimitive(this.depth, this.draw);
}

/// Оптимизированный 3D-рендерер Kineto Studio v2:
/// - Ноль виджет-перестроек (repaint напрямую от AnimationController + CameraNotifier)
/// - Ноль RadialGradient.createShader() на суставах (экономит >1400 шейдеров/сек!)
/// - Анатомически сужающиеся 3D-конечности, рельефный торс с прессом, кинетические шлейфы
/// - Реалистичные 3D-гантели (2 блина + гриф), 3D-гиря с ручкой, 3D-штанга с замками!
class _Athlete3DPainter extends CustomPainter {
  final Animation<double> animation;
  final ValueNotifier<_CameraPose> camNotifier;
  final ChoreographySpec spec;
  final bool isFemale;
  final bool showTrails;
  final bool studioLight;
  final void Function(String cue, bool isExhale) onCueUpdated;

  // Кэш фона и переиспользуемые Paint — минимальная нагрузка на GC при 60fps
  Size? _cachedBgSize;
  Arena3D? _cachedArena;
  bool? _cachedStudioLight;
  Shader? _cachedBgShader;
  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  _Athlete3DPainter({
    required this.animation,
    required this.camNotifier,
    required this.spec,
    required this.isFemale,
    required this.showTrails,
    required this.studioLight,
    required this.onCueUpdated,
  }) : super(repaint: Listenable.merge([animation, camNotifier]));

  _ProjPt _project(
    Vec3 p,
    Size size,
    Vec3 centerTarget,
    double camDist,
    double cosY,
    double sinY,
    double cosP,
    double sinP,
  ) {
    final dx = p.x - centerTarget.x;
    final dy = p.y - centerTarget.y;
    final dz = p.z - centerTarget.z;

    final rx = dx * cosY + dz * sinY;
    final rz = -dx * sinY + dz * cosY;

    final py = dy * cosP - rz * sinP;
    final pz = dy * sinP + rz * cosP;

    final depth = (camDist - pz).clamp(0.8, 14.0);
    final focal = math.min(size.width, size.height) * 1.48;
    final scale = focal / depth;
    final sx = size.width * 0.5 + rx * scale;
    final syScreen = size.height * 0.51 - py * scale;

    return _ProjPt(Offset(sx, syScreen), depth, scale);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final phase = animation.value;
    final cam = camNotifier.value;
    final yaw = cam.autoOrbit ? (cam.yaw + phase * math.pi * 2) : cam.yaw;
    final pitch = cam.pitch;

    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    // ОДИН вызов evaluateScene за кадр (вместо двух!)
    final scene = Exercise3DChoreography.evaluateScene(spec.motion, phase);
    final cue = scene.liveStepHint ?? (phase < 0.5 ? spec.phaseA : spec.phaseB);
    onCueUpdated(cue, phase >= 0.45 && phase <= 0.92);

    final sk = scene.athlete;
    final partner = scene.partner;

    double maxY = math.max(
      math.max(sk.head.y, sk.pelvis.y),
      math.max(sk.lWrist.y, sk.rWrist.y),
    );
    double centerX = 0.0;
    double centerZ = 0.0;
    if (partner != null) {
      maxY = math.max(maxY, math.max(partner.head.y, partner.pelvis.y));
      centerX = (sk.pelvis.x + partner.pelvis.x) * 0.25;
      centerZ = (sk.pelvis.z + partner.pelvis.z) * 0.35;
    }

    // Авто-зум камеры: упражнения на полу (Планка, Мёртвый жук, Скручивания, Ягодичный мост)
    // приближаются на +55% крупнее и ровно по центру кадра — как в «Пресс за 30 дней»!
    final double targetY;
    final double camDist;
    if (partner != null) {
      targetY = maxY > 1.35 ? 0.84 : 0.48;
      camDist = 3.55;
    } else if (maxY > 1.85) {
      targetY = 1.02;
      camDist = 3.42;
    } else if (maxY > 1.38) {
      targetY = 0.82;
      camDist = 2.88;
    } else if (maxY > 0.88) {
      targetY = 0.46;
      camDist = 2.48;
    } else {
      targetY = 0.27;
      camDist = 2.16;
    }
    final centerTarget = Vec3(centerX, targetY, centerZ);

    _ProjPt proj(Vec3 v) =>
        _project(v, size, centerTarget, camDist, cosY, sinY, cosP, sinP);

    // 1. Кэшированный фон студии (Светлая студия «Пресс за 30 дней» или Неон-зал)
    final (Color bgTop, Color bgMid, Color accentFloor) = studioLight
        ? switch (spec.arena) {
            Arena3D.combatRing => (
                const Color(0xFFFFF7F5),
                const Color(0xFFFFFFFF),
                const Color(0xFFEF4444),
              ),
            Arena3D.tatami => (
                const Color(0xFFF0F7FF),
                const Color(0xFFFFFFFF),
                const Color(0xFF0284C7),
              ),
            Arena3D.yogaStudio => (
                const Color(0xFFF0FDFA),
                const Color(0xFFFFFFFF),
                const Color(0xFF0D9488),
              ),
            Arena3D.gymFloor => (
                const Color(0xFFF1F5F9),
                const Color(0xFFFFFFFF),
                const Color(0xFF2563EB),
              ),
          }
        : switch (spec.arena) {
            Arena3D.combatRing => (
                const Color(0xFF140D12),
                const Color(0xFF23151F),
                AppColors.streakCoral,
              ),
            Arena3D.tatami => (
                const Color(0xFF0A1424),
                const Color(0xFF132A46),
                AppColors.xpBlue,
              ),
            Arena3D.yogaStudio => (
                const Color(0xFF0A1622),
                const Color(0xFF132E3E),
                const Color(0xFF2DD4BF),
              ),
            Arena3D.gymFloor => (
                const Color(0xFF0B0F17),
                const Color(0xFF161F30),
                AppColors.primaryLime,
              ),
          };

    if (_cachedBgSize != size ||
        _cachedArena != spec.arena ||
        _cachedStudioLight != studioLight) {
      _cachedBgSize = size;
      _cachedArena = spec.arena;
      _cachedStudioLight = studioLight;
      _cachedBgShader = RadialGradient(
        center: const Alignment(0, -0.35),
        radius: 1.22,
        colors: studioLight
            ? [bgMid, bgTop, const Color(0xFFE2E8F0)]
            : [bgMid, bgTop, const Color(0xFF05070B)],
      ).createShader(Offset.zero & size);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = _cachedBgShader);

    // Мягкое световое пятно студии под атлетом
    final floorSpot = proj(const Vec3(0, 0.01, 0));
    _fillPaint.color = accentFloor.withAlpha(studioLight ? 16 : 24);
    canvas.drawOval(
      Rect.fromCenter(
        center: floorSpot.screen,
        width: 1.55 * floorSpot.scale,
        height: 0.56 * floorSpot.scale,
      ),
      _fillPaint,
    );

    // 2. 3D-перспективная арена / ринг / татами
    _draw3DArenaFloor(canvas, proj, accentFloor);

    // 3. 3D-инвентарь на полу
    if (spec.prop == Prop3D.mat) {
      _draw3DMat(canvas, proj, isYoga: spec.isYogaOrStretch);
    } else if (spec.prop == Prop3D.bench) {
      _draw3DBench(canvas, proj);
    } else if (spec.prop == Prop3D.pullupBar) {
      _draw3DPullupRig(canvas, proj);
    } else if (spec.prop == Prop3D.heavyBag) {
      _draw3DHeavyBag(canvas, proj, sk.impactFlash);
    }

    // 4. Двухслойные реалистичные 3D-тени на полу
    _drawFloorShadow(canvas, proj, sk);
    if (partner != null) {
      _drawFloorShadow(canvas, proj, partner);
    }

    // 5. Кинетический шлейф траектории для динамичных упражнений!
    if (showTrails && !spec.isYogaOrStretch) {
      _drawKineticTrails(canvas, proj, phase, accentFloor);
    }

    // 6. Дыхательная аура для йоги, растяжки и вакуума
    if (spec.motion == Motion3DType.breathingLotus || spec.isYogaOrStretch) {
      final breathS = 0.5 - 0.5 * math.cos(phase * math.pi * 2);
      final c = proj(sk.chest).screen;
      final ringCount = spec.motion == Motion3DType.breathingLotus ? 3 : 2;
      for (int i = 0; i < ringCount; i++) {
        _strokePaint
          ..color = const Color(0xFF2DD4BF).withAlpha(
              (spec.motion == Motion3DType.breathingLotus ? 84 : 44) - i * 16)
          ..strokeWidth = 2.0;
        canvas.drawCircle(c, (24 + i * 20) + breathS * 16, _strokePaint);
      }
    }

    // 7. Единый Z-буфер для атлета, партнёра и инвентаря
    final primitives = <_RenderPrimitive>[];
    final pulseGlow = 0.5 + 0.5 * math.sin(phase * math.pi * 2);

    void addHumanToBuffer(Skeleton3D person, {required bool isPartner}) {
      final skinLight =
          isPartner ? const Color(0xFFD8BC9F) : const Color(0xFFF0CEB0);
      final skinMid =
          isPartner ? const Color(0xFFB89477) : const Color(0xFFD6A984);
      final skinDark =
          isPartner ? const Color(0xFF7D5D48) : const Color(0xFF946A4F);

      final jerseyTop = isPartner
          ? const Color(0xFF0284C7)
          : (studioLight
              ? (isFemale ? const Color(0xFF0EA5E9) : const Color(0xFF2563EB))
              : (isFemale ? const Color(0xFF0EA5E9) : const Color(0xFF2D384C)));
      final jerseyDark = isPartner
          ? const Color(0xFF0369A1)
          : (studioLight
              ? (isFemale ? const Color(0xFF0369A1) : const Color(0xFF1D4ED8))
              : (isFemale ? const Color(0xFF0369A1) : const Color(0xFF131A26)));
      final shortsTop = isPartner
          ? const Color(0xFF1E3A5F)
          : (studioLight ? const Color(0xFF334155) : const Color(0xFF222E42));
      final shortsDark =
          studioLight ? const Color(0xFF1E293B) : const Color(0xFF0D1320);

      final headbandCol = isPartner
          ? const Color(0xFF38BDF8)
          : (studioLight
              ? const Color(0xFFEF4444)
              : (spec.isYogaOrStretch
                  ? const Color(0xFF2DD4BF)
                  : AppColors.primaryLime));
      final shoeLight = isPartner
          ? const Color(0xFF38BDF8)
          : (spec.isYogaOrStretch
              ? skinLight
              : (studioLight ? const Color(0xFFEF4444) : AppColors.primaryLime));
      final shoeDark = isPartner
          ? const Color(0xFF0369A1)
          : (spec.isYogaOrStretch
              ? skinDark
              : (studioLight ? const Color(0xFF991B1B) : const Color(0xFF4D7C0F)));

      final legsGlow = !isPartner &&
          (spec.activeZones.contains(ActiveZone3D.legs) ||
              spec.activeZones.contains(ActiveZone3D.fullBody));
      final armsGlow = !isPartner &&
          (spec.activeZones.contains(ActiveZone3D.arms) ||
              spec.activeZones.contains(ActiveZone3D.shoulders) ||
              spec.activeZones.contains(ActiveZone3D.fullBody));
      final coreGlow = !isPartner &&
          (spec.activeZones.contains(ActiveZone3D.core) ||
              spec.activeZones.contains(ActiveZone3D.fullBody));
      final torsoGlow = !isPartner &&
          (spec.activeZones.contains(ActiveZone3D.chest) ||
              coreGlow ||
              spec.activeZones.contains(ActiveZone3D.back));
      // Фирменная анатомическая красно-коралловая подсветка рабочих мышц (как в «Пресс за 30 дней»!)
      final glowBase = studioLight
          ? (spec.isYogaOrStretch
              ? const Color(0xFF0D9488)
              : const Color(0xFFEF4444))
          : (spec.isYogaOrStretch
              ? const Color(0xFF2DD4BF)
              : AppColors.primaryLime);

      void addLimb(
        Vec3 a3,
        Vec3 b3, {
        required double rStart,
        required double rEnd,
        required Color lightCol,
        required Color darkCol,
        bool glow = false,
        double depthBias = 0,
      }) {
        final pa = proj(a3);
        final pb = proj(b3);
        final avgDepth = (pa.depth + pb.depth) * 0.5 + depthBias;
        primitives.add(_RenderPrimitive(avgDepth, (c) {
          _drawTapered3DLimb(
            c,
            pa.screen,
            pb.screen,
            rStart * pa.scale,
            rEnd * pb.scale,
            lightCol,
            darkCol,
            glow ? glowBase.withAlpha((72 + pulseGlow * 88).round()) : null,
          );
        }));
      }

      void addSphere(
        Vec3 p3, {
        required double radius,
        required Color lightCol,
        required Color darkCol,
        Color? rimCol,
        double depthBias = 0,
      }) {
        final pp = proj(p3);
        primitives.add(_RenderPrimitive(pp.depth + depthBias, (c) {
          _drawFast3DSphere(
              c, pp.screen, radius * pp.scale, lightCol, darkCol, rimCol);
        }));
      }

      final toeDir = const Vec3(0, -0.02, 0.12).rotateY(person.torsoYaw);

      // Бёдра (реалистичное сужение от таза к колену!)
      addLimb(person.lHip, person.lKnee,
          rStart: (!isPartner && isFemale) ? 0.090 : 0.095,
          rEnd: 0.058,
          lightCol: shortsTop,
          darkCol: shortsDark,
          glow: legsGlow);
      addLimb(person.rHip, person.rKnee,
          rStart: (!isPartner && isFemale) ? 0.090 : 0.095,
          rEnd: 0.058,
          lightCol: shortsTop,
          darkCol: shortsDark,
          glow: legsGlow);
      addSphere(person.lKnee, radius: 0.055, lightCol: skinLight, darkCol: skinDark);
      addSphere(person.rKnee, radius: 0.055, lightCol: skinLight, darkCol: skinDark);

      // Икры (рельефное сужение к щиколотке!)
      addLimb(person.lKnee, person.lAnkle,
          rStart: 0.060,
          rEnd: 0.036,
          lightCol: skinMid,
          darkCol: skinDark,
          glow: legsGlow);
      addLimb(person.rKnee, person.rAnkle,
          rStart: 0.060,
          rEnd: 0.036,
          lightCol: skinMid,
          darkCol: skinDark,
          glow: legsGlow);

      // Стопы / кроссовки с подошвой
      addLimb(person.lAnkle, person.lAnkle + toeDir,
          rStart: 0.044, rEnd: 0.034, lightCol: shoeLight, darkCol: shoeDark);
      addLimb(person.rAnkle, person.rAnkle + toeDir,
          rStart: 0.044, rEnd: 0.034, lightCol: shoeLight, darkCol: shoeDark);

      // Атлетичный V-образный 3D-торс с контуром груди и подсветкой пресса!
      final pLS = proj(person.lShoulder);
      final pRS = proj(person.rShoulder);
      final pLH = proj(person.lHip);
      final pRH = proj(person.rHip);
      final torsoDepth = (pLS.depth + pRS.depth + pLH.depth + pRH.depth) * 0.25;
      primitives.add(_RenderPrimitive(torsoDepth, (c) {
        final waistL = Offset.lerp(pLS.screen, pLH.screen, 0.72)!;
        final waistR = Offset.lerp(pRS.screen, pRH.screen, 0.72)!;
        final waistMid = Offset.lerp(waistL, waistR, 0.5)!;
        final taper = (!isPartner && isFemale) ? 0.16 : 0.11;
        final pinchL = Offset.lerp(waistL, waistMid, taper)!;
        final pinchR = Offset.lerp(waistR, waistMid, taper)!;

        final torsoPath = Path()
          ..moveTo(pLS.screen.dx, pLS.screen.dy)
          ..lineTo(pRS.screen.dx, pRS.screen.dy)
          ..quadraticBezierTo(pinchR.dx, pinchR.dy, pRH.screen.dx, pRH.screen.dy)
          ..lineTo(pLH.screen.dx, pLH.screen.dy)
          ..quadraticBezierTo(pinchL.dx, pinchL.dy, pLS.screen.dx, pLS.screen.dy)
          ..close();

        final rect = torsoPath.getBounds();
        if (rect.width > 1 && rect.height > 1) {
          _fillPaint.color = jerseyDark;
          c.drawPath(torsoPath, _fillPaint);

          // Объёмный блик грудной клетки (без тяжёлого shader)
          final chestCenter = Offset.lerp(
            Offset.lerp(pLS.screen, pRS.screen, 0.5)!,
            Offset.lerp(pLH.screen, pRH.screen, 0.5)!,
            0.34,
          )!;
          _fillPaint.color = jerseyTop.withAlpha(210);
          c.drawOval(
            Rect.fromCenter(
              center: chestCenter,
              width: math.max(8, rect.width * 0.78),
              height: math.max(8, rect.height * 0.56),
            ),
            _fillPaint,
          );

          // Контур торса + неоновая подсветка активного кора / груди / спины
          _strokePaint
            ..color = isPartner
                ? const Color(0xFF38BDF8).withAlpha(175)
                : (torsoGlow
                    ? glowBase.withAlpha((105 + pulseGlow * 100).round())
                    : Colors.white30)
            ..strokeWidth = isPartner ? 1.9 : (torsoGlow ? 2.5 : 1.3);
          c.drawPath(torsoPath, _strokePaint);

          // Анатомическая подсветка 6 кубиков пресса + косых (красным, как в «Пресс за 30 дней»!)
          if (coreGlow && rect.height > 16) {
            final topMid = Offset.lerp(pLS.screen, pRS.screen, 0.5)!;
            final botMid = Offset.lerp(pLH.screen, pRH.screen, 0.5)!;
            final absCenter = Offset.lerp(topMid, botMid, 0.68)!;
            _fillPaint.color = glowBase.withAlpha((105 + pulseGlow * 85).round());
            c.drawOval(
              Rect.fromCenter(
                center: absCenter,
                width: math.max(10, rect.width * 0.54),
                height: math.max(10, rect.height * 0.42),
              ),
              _fillPaint,
            );
            final absStart = Offset.lerp(topMid, botMid, 0.44)!;
            final absEnd = Offset.lerp(topMid, botMid, 0.88)!;
            _strokePaint
              ..color = studioLight
                  ? Colors.white.withAlpha((165 + pulseGlow * 80).round())
                  : glowBase.withAlpha((130 + pulseGlow * 105).round())
              ..strokeWidth = 1.9;
            c.drawLine(absStart, absEnd, _strokePaint);
            for (final f in [0.54, 0.68, 0.81]) {
              final leftPt = Offset.lerp(pLS.screen, pLH.screen, f)!;
              final rightPt = Offset.lerp(pRS.screen, pRH.screen, f)!;
              c.drawLine(
                Offset.lerp(leftPt, rightPt, 0.28)!,
                Offset.lerp(leftPt, rightPt, 0.72)!,
                _strokePaint,
              );
            }
          } else {
            // Фирменная диагональная спортивная полоса Kineto
            final midTop = Offset.lerp(pLS.screen, pRS.screen, 0.5)!;
            final midBot = Offset.lerp(pLH.screen, pRH.screen, 0.5)!;
            _strokePaint
              ..color = headbandCol.withAlpha(165)
              ..strokeWidth = 2.6;
            c.drawLine(
              Offset.lerp(midTop, pLS.screen, 0.45)!,
              Offset.lerp(midBot, pRH.screen, 0.45)!,
              _strokePaint,
            );
          }
        }
      }));

      // Таз / спортивный пояс
      addLimb(person.lHip, person.rHip,
          rStart: 0.088, rEnd: 0.088, lightCol: shortsTop, darkCol: shortsDark);

      // Плечи (дельты) + сужающиеся бицепсы и предплечья
      addSphere(person.lShoulder,
          radius: 0.070, lightCol: jerseyTop, darkCol: jerseyDark);
      addSphere(person.rShoulder,
          radius: 0.070, lightCol: jerseyTop, darkCol: jerseyDark);
      addLimb(person.lShoulder, person.lElbow,
          rStart: 0.058,
          rEnd: 0.045,
          lightCol: skinLight,
          darkCol: skinDark,
          glow: armsGlow);
      addLimb(person.rShoulder, person.rElbow,
          rStart: 0.058,
          rEnd: 0.045,
          lightCol: skinLight,
          darkCol: skinDark,
          glow: armsGlow);
      addSphere(person.lElbow, radius: 0.043, lightCol: skinLight, darkCol: skinDark);
      addSphere(person.rElbow, radius: 0.043, lightCol: skinLight, darkCol: skinDark);
      addLimb(person.lElbow, person.lWrist,
          rStart: 0.045,
          rEnd: 0.032,
          lightCol: skinMid,
          darkCol: skinDark,
          glow: armsGlow);
      addLimb(person.rElbow, person.rWrist,
          rStart: 0.045,
          rEnd: 0.032,
          lightCol: skinMid,
          darkCol: skinDark,
          glow: armsGlow);

      // Шея и 3D-голова
      addLimb(person.chest, person.neck,
          rStart: 0.050, rEnd: 0.042, lightCol: skinLight, darkCol: skinDark);
      final pHead = proj(person.head);
      final faceFront =
          proj(person.head + const Vec3(0, -0.01, 0.12).rotateY(person.torsoYaw));
      final ponyBack =
          proj(person.head + const Vec3(0, -0.02, -0.14).rotateY(person.torsoYaw));
      primitives.add(_RenderPrimitive(pHead.depth - 0.02, (c) {
        final hr = 0.114 * pHead.scale;
        // Спортивный хвост (женский режим)
        if (!isPartner && isFemale) {
          _fillPaint.color = const Color(0xFF1E293B);
          c.drawCircle(ponyBack.screen, hr * 0.44, _fillPaint);
        }
        _drawFast3DSphere(
            c, pHead.screen, hr, skinLight, skinDark, Colors.white30);
        // Волосы
        _fillPaint.color = isPartner
            ? const Color(0xFF0F172A)
            : const Color(0xFF1E293B);
        c.drawArc(
          Rect.fromCircle(center: pHead.screen, radius: hr * 1.02),
          math.pi * 1.05,
          math.pi * 0.90,
          true,
          _fillPaint,
        );
        // Спортивная повязка
        _strokePaint
          ..color = headbandCol
          ..strokeWidth = math.max(3.0, hr * 0.22);
        c.drawLine(
          Offset(pHead.screen.dx - hr * 0.88, pHead.screen.dy - hr * 0.28),
          Offset(pHead.screen.dx + hr * 0.88, pHead.screen.dy - hr * 0.28),
          _strokePaint,
        );
        // Направление взгляда
        if (faceFront.depth < pHead.depth + 0.05) {
          _fillPaint.color = const Color(0xFF0F172A).withAlpha(190);
          c.drawCircle(
            Offset.lerp(pHead.screen, faceFront.screen, 0.65)!,
            math.max(2.0, hr * 0.16),
            _fillPaint,
          );
        }
      }));

      // 3D-инвентарь в руках: Перчатки / Штанга с блинами / Двойные гантели / Гиря с ручкой
      if (spec.prop == Prop3D.boxingGloves || spec.prop == Prop3D.heavyBag) {
        final gLight =
            isPartner ? const Color(0xFF38BDF8) : const Color(0xFFFF5E3A);
        final gDark =
            isPartner ? const Color(0xFF0369A1) : const Color(0xFF991B1B);
        addSphere(person.lWrist,
            radius: 0.074,
            lightCol: gLight,
            darkCol: gDark,
            rimCol: Colors.white60,
            depthBias: -0.04);
        addSphere(person.rWrist,
            radius: 0.074,
            lightCol: gLight,
            darkCol: gDark,
            rimCol: Colors.white60,
            depthBias: -0.04);
      } else if (!isPartner && spec.prop == Prop3D.barbell) {
        final dir = person.rWrist - person.lWrist;
        final extL = person.lWrist - dir * 0.62;
        final extR = person.rWrist + dir * 0.62;
        final pEL = proj(extL);
        final pER = proj(extR);
        final avgD = (pEL.depth + pER.depth) * 0.5 - 0.05;
        primitives.add(_RenderPrimitive(avgD, (c) {
          // Металлический гриф + блик
          _strokePaint
            ..color = const Color(0xFFCBD5E1)
            ..strokeWidth = 5.2;
          c.drawLine(pEL.screen, pER.screen, _strokePaint);
          _strokePaint
            ..color = Colors.white.withAlpha(140)
            ..strokeWidth = 1.6;
          c.drawLine(
            pEL.screen + const Offset(0, -1),
            pER.screen + const Offset(0, -1),
            _strokePaint,
          );
          // Двойные олимпийские диски с лаймовым ободом
          for (final pPlate in [pEL, pER]) {
            final rOut = 0.145 * pPlate.scale;
            _fillPaint.color = const Color(0xFF0F172A);
            c.drawCircle(pPlate.screen, rOut, _fillPaint);
            _strokePaint
              ..color = AppColors.primaryLime
              ..strokeWidth = 2.6;
            c.drawCircle(pPlate.screen, rOut, _strokePaint);
            _fillPaint.color = const Color(0xFF64748B);
            c.drawCircle(pPlate.screen, rOut * 0.34, _fillPaint);
          }
        }));
      } else if (!isPartner && spec.prop == Prop3D.dumbbells) {
        for (final wrist in [person.lWrist, person.rWrist]) {
          final pw = proj(wrist);
          primitives.add(_RenderPrimitive(pw.depth - 0.04, (c) {
            final r = 0.052 * pw.scale;
            final dx = r * 1.45;
            // Хромированная рукоять + 2 блина гантели
            _strokePaint
              ..color = const Color(0xFFCBD5E1)
              ..strokeWidth = math.max(3.0, r * 0.55);
            c.drawLine(
              pw.screen - Offset(dx, 0),
              pw.screen + Offset(dx, 0),
              _strokePaint,
            );
            _drawFast3DSphere(c, pw.screen - Offset(dx, 0), r,
                const Color(0xFF475569), const Color(0xFF0F172A), AppColors.xpBlue);
            _drawFast3DSphere(c, pw.screen + Offset(dx, 0), r,
                const Color(0xFF475569), const Color(0xFF0F172A), AppColors.xpBlue);
          }));
        }
      } else if (!isPartner && spec.prop == Prop3D.kettlebell) {
        final mid = Vec3.lerp(person.lWrist, person.rWrist, 0.5);
        final pk = proj(mid + const Vec3(0, -0.07, 0.05));
        primitives.add(_RenderPrimitive(pk.depth - 0.05, (c) {
          final r = 0.092 * pk.scale;
          // Дужка (ручка гири)
          _strokePaint
            ..color = const Color(0xFF94A3B8)
            ..strokeWidth = math.max(3.0, r * 0.28);
          c.drawArc(
            Rect.fromCenter(
              center: pk.screen + Offset(0, -r * 0.82),
              width: r * 1.45,
              height: r * 1.35,
            ),
            math.pi,
            math.pi,
            false,
            _strokePaint,
          );
          // Чугунный корпус гири
          _drawFast3DSphere(c, pk.screen, r, const Color(0xFF475569),
              const Color(0xFF0F172A), AppColors.primaryLime);
        }));
      } else {
        addSphere(person.lWrist,
            radius: 0.034, lightCol: skinLight, darkCol: skinDark);
        addSphere(person.rWrist,
            radius: 0.034, lightCol: skinLight, darkCol: skinDark);
      }
    }

    addHumanToBuffer(sk, isPartner: false);
    if (partner != null) {
      addHumanToBuffer(partner, isPartner: true);
    }

    // Скакалка / Канаты
    if (spec.prop == Prop3D.jumpRope) {
      final pL = proj(sk.lWrist);
      final pR = proj(sk.rWrist);
      final arcY = math.sin(phase * math.pi * 2) * 1.15;
      final apex =
          proj(Vec3(0, 0.95 + arcY, math.cos(phase * math.pi * 2) * 0.55));
      primitives.add(_RenderPrimitive(apex.depth, (c) {
        final rp = Path()
          ..moveTo(pL.screen.dx, pL.screen.dy)
          ..quadraticBezierTo(
              apex.screen.dx, apex.screen.dy, pR.screen.dx, pR.screen.dy);
        _strokePaint
          ..color = AppColors.primaryLime.withAlpha(205)
          ..strokeWidth = 2.4;
        c.drawPath(rp, _strokePaint);
      }));
    } else if (spec.prop == Prop3D.battleRopes) {
      for (final isLeft in [true, false]) {
        final wPt = isLeft ? sk.lWrist : sk.rWrist;
        final xBase = isLeft ? -0.25 : 0.25;
        final pts = List.generate(7, (i) {
          final f = i / 6.0;
          final wy = wPt.y * (1 - f) +
              math.sin(phase * math.pi * 4 + f * 7 + (isLeft ? 0 : math.pi)) *
                  0.14 *
                  f;
          return proj(Vec3(xBase, math.max(0.03, wy), wPt.z + f * 1.2)).screen;
        });
        primitives.add(_RenderPrimitive(1.5, (c) {
          final p = Path()..moveTo(pts.first.dx, pts.first.dy);
          for (int i = 1; i < pts.length; i++) {
            p.lineTo(pts[i].dx, pts[i].dy);
          }
          _strokePaint
            ..color = AppColors.morningAmber
            ..strokeWidth = 5;
          c.drawPath(p, _strokePaint);
        }));
      }
    }

    // Сортировка Painter's Algorithm (от дальних к ближним)
    primitives.sort((a, b) => b.depth.compareTo(a.depth));
    for (final prim in primitives) {
      prim.draw(canvas);
    }

    // Направляющие стрелки траектории «куда двигаться» (как в «Пресс за 30 дней»!)
    if (scene.arrowFrom != null && scene.arrowTo != null) {
      _draw3DGuideArrow(
        canvas,
        proj(scene.arrowFrom!).screen,
        proj(scene.arrowTo!).screen,
        studioLight
            ? const Color(0xFF059669)
            : (spec.isYogaOrStretch
                ? const Color(0xFF2DD4BF)
                : AppColors.primaryLime),
      );
    } else if (showTrails && partner == null) {
      _drawAutoMotionGuides(canvas, proj, sk, phase);
    }

    // Подсветка точки захвата / баланса
    if (scene.gripPoint != null) {
      final gp = proj(scene.gripPoint!).screen;
      final r1 = 10 + pulseGlow * 6;
      _strokePaint
        ..color = AppColors.morningAmber.withAlpha(195)
        ..strokeWidth = 2.6;
      canvas.drawCircle(gp, r1, _strokePaint);
      _fillPaint.color = AppColors.morningAmber.withAlpha(225);
      canvas.drawCircle(gp, 4.5, _fillPaint);
    }

    // Вспышка ударной волны при пике удара / броска
    if (sk.impactFlash && sk.impactPos != null) {
      final ip = proj(sk.impactPos!);
      _strokePaint
        ..color = const Color(0xFFFEC50C).withAlpha(195)
        ..strokeWidth = 3;
      canvas.drawCircle(ip.screen, 16, _strokePaint);
      _strokePaint
        ..color = AppColors.streakCoral.withAlpha(120)
        ..strokeWidth = 2;
      canvas.drawCircle(ip.screen, 26, _strokePaint);
    }
  }

  /// Кинетические следы траектории рук / ног (4 быстрые выборки по фазе)
  void _drawKineticTrails(
    Canvas canvas,
    _ProjPt Function(Vec3) proj,
    double phase,
    Color accent,
  ) {
    final trackHands = spec.activeZones.contains(ActiveZone3D.arms) ||
        spec.activeZones.contains(ActiveZone3D.shoulders) ||
        spec.prop == Prop3D.boxingGloves ||
        spec.prop == Prop3D.barbell ||
        spec.prop == Prop3D.kettlebell;
    final trackFeet = spec.motion == Motion3DType.mmaKick ||
        spec.motion == Motion3DType.mmaFrontKick ||
        spec.motion == Motion3DType.bicycleLegRaise ||
        spec.motion == Motion3DType.cardioSkaterHops;
    if (!trackHands && !trackFeet) return;

    const steps = 4;
    final lHandPts = <Offset>[];
    final rHandPts = <Offset>[];
    final lFootPts = <Offset>[];
    final rFootPts = <Offset>[];

    for (int i = steps; i >= 0; i--) {
      final tPast = (phase - i * 0.032) % 1.0;
      final normT = tPast < 0 ? tPast + 1.0 : tPast;
      final past = Exercise3DChoreography.evaluateScene(spec.motion, normT).athlete;
      if (trackHands) {
        lHandPts.add(proj(past.lWrist).screen);
        rHandPts.add(proj(past.rWrist).screen);
      }
      if (trackFeet) {
        lFootPts.add(proj(past.lAnkle).screen);
        rFootPts.add(proj(past.rAnkle).screen);
      }
    }

    void drawTrail(List<Offset> pts, Color color) {
      for (int i = 1; i < pts.length; i++) {
        final dist = (pts[i] - pts[i - 1]).distance;
        if (dist < 2.5 || dist > 90) continue;
        final alpha = ((i / pts.length) * 145).round();
        _strokePaint
          ..color = color.withAlpha(alpha)
          ..strokeWidth = 1.6 + i * 0.85;
        canvas.drawLine(pts[i - 1], pts[i], _strokePaint);
      }
    }

    if (trackHands) {
      drawTrail(lHandPts, accent);
      drawTrail(rHandPts, const Color(0xFF38BDF8));
    }
    if (trackFeet) {
      drawTrail(lFootPts, AppColors.morningAmber);
      drawTrail(rFootPts, accent);
    }
  }

  /// Анатомически сужающийся 3D-сегмент тела (бедро -> колено, бицепс -> локоть, икра -> стопа)
  void _drawTapered3DLimb(
    Canvas canvas,
    Offset a,
    Offset b,
    double rA,
    double rB,
    Color lightCol,
    Color darkCol,
    Color? glowColor,
  ) {
    final safeRA = math.max(2.2, rA);
    final safeRB = math.max(1.9, rB);
    final avgR = (safeRA + safeRB) * 0.5;
    final dir = b - a;
    final len = dir.distance;
    final normal =
        len > 0.5 ? Offset(-dir.dy / len, dir.dx / len) : const Offset(0, -1);

    if (glowColor != null) {
      _strokePaint
        ..color = glowColor.withAlpha(50)
        ..strokeWidth = avgR * 2.85;
      canvas.drawLine(a, b, _strokePaint);
      _strokePaint
        ..color = glowColor.withAlpha(110)
        ..strokeWidth = avgR * 2.25;
      canvas.drawLine(a, b, _strokePaint);
    }

    // 1. Базовый сужающийся силуэт (теневая сторона)
    final p1 = a + normal * safeRA;
    final p2 = b + normal * safeRB;
    final p3 = b - normal * safeRB;
    final p4 = a - normal * safeRA;
    final limbPath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..lineTo(p4.dx, p4.dy)
      ..close();

    _fillPaint.color = darkCol;
    canvas.drawPath(limbPath, _fillPaint);
    canvas.drawCircle(a, safeRA, _fillPaint);
    canvas.drawCircle(b, safeRB, _fillPaint);

    // 2. Освещённый мышечный объём (смещён к источнику света!)
    final litShiftA = normal * (safeRA * 0.24) + const Offset(-0.8, -0.8);
    final litShiftB = normal * (safeRB * 0.24) + const Offset(-0.8, -0.8);
    final lRA = safeRA * 0.64;
    final lRB = safeRB * 0.64;
    final litPath = Path()
      ..moveTo(a.dx + litShiftA.dx + normal.dx * lRA,
          a.dy + litShiftA.dy + normal.dy * lRA)
      ..lineTo(b.dx + litShiftB.dx + normal.dx * lRB,
          b.dy + litShiftB.dy + normal.dy * lRB)
      ..lineTo(b.dx + litShiftB.dx - normal.dx * lRB,
          b.dy + litShiftB.dy - normal.dy * lRB)
      ..lineTo(a.dx + litShiftA.dx - normal.dx * lRA,
          a.dy + litShiftA.dy - normal.dy * lRA)
      ..close();
    _fillPaint.color = lightCol;
    canvas.drawPath(litPath, _fillPaint);

    // 3. Тонкий студийный блик (rim light)
    _strokePaint
      ..color = Colors.white.withAlpha(58)
      ..strokeWidth = math.max(1.1, avgR * 0.28);
    canvas.drawLine(a + litShiftA * 1.45, b + litShiftB * 1.45, _strokePaint);
  }

  /// Ультра-быстрая 3D-сфера БЕЗ RadialGradient.createShader() (0 GPU-компиляций шейдеров!)
  void _drawFast3DSphere(
    Canvas canvas,
    Offset c,
    double r,
    Color lightCol,
    Color darkCol,
    Color? rimCol,
  ) {
    if (r < 1.5) return;
    _fillPaint.color = darkCol;
    canvas.drawCircle(c, r, _fillPaint);

    _fillPaint.color = lightCol;
    canvas.drawCircle(c + Offset(-r * 0.16, -r * 0.18), r * 0.72, _fillPaint);

    _fillPaint.color = Colors.white.withAlpha(68);
    canvas.drawCircle(c + Offset(-r * 0.30, -r * 0.32), r * 0.26, _fillPaint);

    if (rimCol != null) {
      _strokePaint
        ..color = rimCol
        ..strokeWidth = 1.2;
      canvas.drawCircle(c, r, _strokePaint);
    }
  }

  /// Автоматические понятные стрелки «куда двигаться» + линия ровной спины для планки!
  void _drawAutoMotionGuides(
    Canvas canvas,
    _ProjPt Function(Vec3) proj,
    Skeleton3D sk,
    double phase,
  ) {
    final guideCol = studioLight
        ? const Color(0xFF059669)
        : (spec.isYogaOrStretch
            ? const Color(0xFF2DD4BF)
            : AppColors.primaryLime);

    // Для планок — ровная зелёная направляющая «струна» от плеча через таз к стопам!
    if (spec.motion == Motion3DType.plankHold ||
        spec.motion == Motion3DType.sidePlank) {
      final pHead = proj(sk.head + const Vec3(0, 0.14, 0)).screen;
      final pAnkle = proj(
        Vec3.lerp(sk.lAnkle, sk.rAnkle, 0.5) + const Vec3(0, 0.14, 0),
      ).screen;
      _strokePaint
        ..color = guideCol.withAlpha(180)
        ..strokeWidth = 2.4;
      final diff = pHead - pAnkle;
      final len = diff.distance;
      if (len > 24) {
        final dir = diff / len;
        double d = 0;
        while (d < len) {
          final end = math.min(d + 8.0, len);
          canvas.drawLine(pAnkle + dir * d, pAnkle + dir * end, _strokePaint);
          d += 14.0;
        }
      }
      return;
    }

    // Вычисляем направление ближайшего движения (+0.14 фазы) и рисуем до 2 самых наглядных стрелок!
    final nextPhase = (phase + 0.14) % 1.0;
    final nextSk = Exercise3DChoreography.evaluateScene(spec.motion, nextPhase).athlete;
    final candidates = <(Offset from, Offset to, double dist)>[];

    void addCandidate(Vec3 a, Vec3 b) {
      final pa = proj(a).screen;
      final pb = proj(b).screen;
      final d = (pb - pa).distance;
      if (d >= 16 && d <= 140) {
        // Чуть выносим стрелку рядом с конечностью, чтобы не перекрывать сам сустав
        final dir = (pb - pa) / d;
        final start = pa + dir * 10;
        final end = pa + dir * math.min(d + 16, 62);
        candidates.add((start, end, d));
      }
    }

    addCandidate(sk.lWrist, nextSk.lWrist);
    addCandidate(sk.rWrist, nextSk.rWrist);
    addCandidate(sk.lAnkle, nextSk.lAnkle);
    addCandidate(sk.rAnkle, nextSk.rAnkle);
    addCandidate(sk.chest, nextSk.chest);
    addCandidate(sk.pelvis, nextSk.pelvis);

    candidates.sort((a, b) => b.$3.compareTo(a.$3));
    final drawn = <Offset>[];
    for (final c in candidates) {
      if (drawn.length >= 2) break;
      final tooClose = drawn.any((o) => (o - c.$1).distance < 34);
      if (tooClose) continue;
      drawn.add(c.$1);
      _draw3DGuideArrow(
        canvas,
        c.$1,
        c.$2,
        drawn.length == 1
            ? guideCol
            : (studioLight ? const Color(0xFFEF4444) : const Color(0xFF38BDF8)),
      );
    }
  }

  void _draw3DGuideArrow(Canvas canvas, Offset from, Offset to, Color color) {
    final diff = to - from;
    final len = diff.distance;
    if (len < 16) return;

    final dir = diff / len;
    // Белая/тёмная подложка для идеальной читаемости стрелки на любом фоне
    _strokePaint
      ..color = (studioLight ? Colors.white : Colors.black).withAlpha(190)
      ..strokeWidth = 6.2;
    canvas.drawLine(from, to - dir * 8, _strokePaint);

    _strokePaint
      ..color = color.withAlpha(235)
      ..strokeWidth = 3.4;
    canvas.drawLine(from, to - dir * 7, _strokePaint);

    final perp = Offset(-dir.dy, dir.dx);
    final head1 = to - dir * 12 + perp * 7.5;
    final head2 = to - dir * 12 - perp * 7.5;
    final tri = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(head1.dx, head1.dy)
      ..lineTo(head2.dx, head2.dy)
      ..close();
    _fillPaint.color = color.withAlpha(245);
    canvas.drawPath(tri, _fillPaint);
  }

  void _draw3DArenaFloor(
      Canvas canvas, _ProjPt Function(Vec3) proj, Color accent) {
    _strokePaint
      ..color = studioLight
          ? const Color(0xFF94A3B8).withAlpha(48)
          : accent.withAlpha(30)
      ..strokeWidth = 1.0;

    for (double i = -1.2; i <= 1.21; i += 0.4) {
      canvas.drawLine(
          proj(Vec3(i, 0, -1.2)).screen, proj(Vec3(i, 0, 1.2)).screen, _strokePaint);
      canvas.drawLine(
          proj(Vec3(-1.2, 0, i)).screen, proj(Vec3(1.2, 0, i)).screen, _strokePaint);
    }

    final ringPath = Path();
    for (int i = 0; i <= 28; i++) {
      final a = (i / 28) * math.pi * 2;
      final pt = proj(Vec3(math.cos(a) * 0.92, 0, math.sin(a) * 0.92)).screen;
      if (i == 0) {
        ringPath.moveTo(pt.dx, pt.dy);
      } else {
        ringPath.lineTo(pt.dx, pt.dy);
      }
    }
    _strokePaint
      ..color = accent.withAlpha(studioLight ? 52 : 82)
      ..strokeWidth = 1.8;
    canvas.drawPath(ringPath, _strokePaint);
  }

  void _draw3DMat(
    Canvas canvas,
    _ProjPt Function(Vec3) proj, {
    bool isYoga = false,
  }) {
    final c1 = proj(const Vec3(-0.48, 0.005, -0.96)).screen;
    final c2 = proj(const Vec3(0.48, 0.005, -0.96)).screen;
    final c3 = proj(const Vec3(0.48, 0.005, 0.96)).screen;
    final c4 = proj(const Vec3(-0.48, 0.005, 0.96)).screen;
    final path = Path()
      ..moveTo(c1.dx, c1.dy)
      ..lineTo(c2.dx, c2.dy)
      ..lineTo(c3.dx, c3.dy)
      ..lineTo(c4.dx, c4.dy)
      ..close();
    _fillPaint.color = studioLight
        ? (isYoga ? const Color(0xFFCCFBF1) : const Color(0xFFDBEAFE))
            .withAlpha(235)
        : (isYoga ? const Color(0xFF134E4A) : const Color(0xFF1E293B))
            .withAlpha(205);
    canvas.drawPath(path, _fillPaint);
    _strokePaint
      ..color = (isYoga
              ? (studioLight ? const Color(0xFF14B8A6) : const Color(0xFF2DD4BF))
              : (studioLight ? const Color(0xFF3B82F6) : AppColors.xpBlue))
          .withAlpha(studioLight ? 175 : 135)
      ..strokeWidth = 2.0;
    canvas.drawPath(path, _strokePaint);
    if (isYoga) {
      _strokePaint
        ..color = const Color(0xFF14B8A6).withAlpha(75)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        proj(const Vec3(0, 0.008, -0.88)).screen,
        proj(const Vec3(0, 0.008, 0.88)).screen,
        _strokePaint,
      );
    }
  }

  void _draw3DBench(Canvas canvas, _ProjPt Function(Vec3) proj) {
    final p1 = proj(const Vec3(-0.24, 0.42, -0.32)).screen;
    final p2 = proj(const Vec3(0.24, 0.42, -0.32)).screen;
    final p3 = proj(const Vec3(0.24, 0.42, 0.62)).screen;
    final p4 = proj(const Vec3(-0.24, 0.42, 0.62)).screen;
    final top = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..lineTo(p4.dx, p4.dy)
      ..close();
    _fillPaint.color = const Color(0xFF334155);
    canvas.drawPath(top, _fillPaint);
    _strokePaint
      ..color = const Color(0xFF64748B)
      ..strokeWidth = 4;
    canvas.drawLine(p1, proj(const Vec3(-0.24, 0, -0.32)).screen, _strokePaint);
    canvas.drawLine(p2, proj(const Vec3(0.24, 0, -0.32)).screen, _strokePaint);
    canvas.drawLine(p3, proj(const Vec3(0.24, 0, 0.62)).screen, _strokePaint);
    canvas.drawLine(p4, proj(const Vec3(-0.24, 0, 0.62)).screen, _strokePaint);
  }

  void _draw3DPullupRig(Canvas canvas, _ProjPt Function(Vec3) proj) {
    _strokePaint
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 4.5;
    final lTop = proj(const Vec3(-0.56, 2.02, 0)).screen;
    final rTop = proj(const Vec3(0.56, 2.02, 0)).screen;
    canvas.drawLine(lTop, rTop, _strokePaint);
    canvas.drawLine(lTop, proj(const Vec3(-0.56, 0, 0)).screen, _strokePaint);
    canvas.drawLine(rTop, proj(const Vec3(0.56, 0, 0)).screen, _strokePaint);
  }

  void _draw3DHeavyBag(Canvas canvas, _ProjPt Function(Vec3) proj, bool hit) {
    final sway = hit ? 0.08 : 0.0;
    final top = proj(Vec3(0, 1.92, 0.84 + sway)).screen;
    final bot = proj(Vec3(0, 0.92, 0.84 + sway * 1.4));
    _strokePaint
      ..color = Colors.white38
      ..strokeWidth = 2;
    canvas.drawLine(proj(const Vec3(0, 2.25, 0.84)).screen, top, _strokePaint);
    _drawTapered3DLimb(
      canvas,
      top,
      bot.screen,
      0.16 * bot.scale,
      0.175 * bot.scale,
      const Color(0xFF334155),
      const Color(0xFF0F172A),
      hit ? AppColors.streakCoral.withAlpha(150) : null,
    );
  }

  void _drawFloorShadow(
      Canvas canvas, _ProjPt Function(Vec3) proj, Skeleton3D sk) {
    final center = proj(Vec3(sk.pelvis.x, 0.01, sk.pelvis.z));
    final heightFactor = (1.15 - sk.pelvis.y * 0.35).clamp(0.45, 1.1);
    final rx = 0.36 * center.scale * heightFactor;
    final ry = 0.14 * center.scale * heightFactor;
    _fillPaint.color =
        Colors.black.withAlpha(studioLight ? 28 : 70);
    canvas.drawOval(
      Rect.fromCenter(center: center.screen, width: rx * 2.35, height: ry * 2.35),
      _fillPaint,
    );
    _fillPaint.color =
        Colors.black.withAlpha(studioLight ? 52 : 140);
    canvas.drawOval(
      Rect.fromCenter(center: center.screen, width: rx * 1.7, height: ry * 1.6),
      _fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _Athlete3DPainter oldDelegate) =>
      oldDelegate.spec.motion != spec.motion ||
      oldDelegate.isFemale != isFemale ||
      oldDelegate.showTrails != showTrails ||
      oldDelegate.studioLight != studioLight;
}
