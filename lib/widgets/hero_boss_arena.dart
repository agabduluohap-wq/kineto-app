import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../screens/kineto_pro_screen.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

class HeroBossArena extends StatefulWidget {
  final AppState state;
  const HeroBossArena({super.key, required this.state});

  @override
  State<HeroBossArena> createState() => _HeroBossArenaState();
}

class _HeroBossArenaState extends State<HeroBossArena>
    with TickerProviderStateMixin {
  late final AnimationController _idleCtrl;
  late final AnimationController _attackCtrl;
  late final AnimationController _timingCtrl;

  bool _bossDefeatedFlash = false;
  bool _showDamageFloat = false;
  bool _isSpecialAttack = false;
  bool _isUltimateAttack = false;
  bool _bossChargingAttack = false;
  int _rage = 25; // 0..100 — при 100% открывается УЛЬТА БАТЫРА!
  String _floatingBadge = '';
  Color _floatingColor = AppColors.primaryLime;
  Timer? _bossCycleTimer;
  Timer? _bossWindowTimer;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _attackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _timingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat(reverse: true);

    // Каждые 7 секунд босс замахивается — только когда вкладка видима (TickerMode == true)!
    _bossCycleTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || _bossDefeatedFlash || !TickerMode.of(context)) return;
      setState(() => _bossChargingAttack = true);
      _bossWindowTimer?.cancel();
      _bossWindowTimer = Timer(const Duration(milliseconds: 2400), () {
        if (mounted && _bossChargingAttack) {
          setState(() => _bossChargingAttack = false);
        }
      });
    });
  }

  @override
  void dispose() {
    _bossCycleTimer?.cancel();
    _bossWindowTimer?.cancel();
    _idleCtrl.dispose();
    _attackCtrl.dispose();
    _timingCtrl.dispose();
    super.dispose();
  }

  void _triggerTimedStrike() {
    if (widget.state.heroEnergy <= 0) return;
    HapticFeedback.heavyImpact();

    // Вычисляем точность попадания курсора в золотой центр (0.50)
    final pos = _timingCtrl.value;
    final dist = (pos - 0.5).abs();
    double mult;
    String label;
    Color badgeColor;
    int rageGain;

    if (dist <= 0.08) {
      mult = 2.4;
      label = '⚡ ИДЕАЛЬНЫЙ КРИТ ×2.4';
      badgeColor = const Color(0xFFFEC50C);
      rageGain = 35;
    } else if (dist <= 0.22) {
      mult = 1.5;
      label = '🔥 ТОЧНЫЙ УДАР ×1.5';
      badgeColor = AppColors.primaryLime;
      rageGain = 22;
    } else {
      mult = 1.0;
      label = '👊 УДАР';
      badgeColor = AppColors.xpBlue;
      rageGain = 12;
    }

    final dmgInput = (widget.state.heroPower * mult).round();
    setState(() {
      _isSpecialAttack = dist <= 0.08;
      _isUltimateAttack = false;
      _rage = (_rage + rageGain).clamp(0, 100);
      _showDamageFloat = true;
      _floatingColor = badgeColor;
    });
    _attackCtrl.forward(from: 0);

    final defeated = widget.state.dealBossDamage(
      dmgInput,
      isSpecial: dist <= 0.08,
      consumeEnergy: true,
    );
    setState(() {
      _floatingBadge = '$label  -${widget.state.lastDamageDealt}';
    });

    if (defeated) {
      SoundService.instance.playBossDefeated();
      _showVictoryFlash();
    } else {
      SoundService.instance.playBossHit();
    }
    _hideFloatLater();
  }

  void _triggerParryCounter() {
    if (!_bossChargingAttack) return;
    _bossWindowTimer?.cancel();
    HapticFeedback.heavyImpact();
    SoundService.instance.playExerciseStart('Бокс');

    // Успешное парирование восстанавливает +1 ⚡, наполняет Ярость +40% и наносит контрудар!
    widget.state.heroEnergy = (widget.state.heroEnergy + 1).clamp(0, 10);
    setState(() {
      _bossChargingAttack = false;
      _isSpecialAttack = true;
      _isUltimateAttack = false;
      _rage = (_rage + 40).clamp(0, 100);
      _showDamageFloat = true;
      _floatingColor = AppColors.xpBlue;
    });
    _attackCtrl.forward(from: 0);

    final defeated = widget.state.dealBossDamage(
      (widget.state.heroPower * 1.4).round(),
      isSpecial: false,
      consumeEnergy: false,
    );
    setState(() {
      _floatingBadge = '🛡️ ПАРИРОВАНИЕ! +1⚡  -${widget.state.lastDamageDealt}';
    });
    if (defeated) {
      SoundService.instance.playBossDefeated();
      _showVictoryFlash();
    }
    _hideFloatLater();
  }

  void _triggerUltimate() {
    if (_rage < 100) return;
    HapticFeedback.heavyImpact();
    SoundService.instance.playBossDefeated();
    setState(() {
      _rage = 0;
      _bossChargingAttack = false;
      _isSpecialAttack = true;
      _isUltimateAttack = true;
      _showDamageFloat = true;
      _floatingColor = const Color(0xFFFEC50C);
    });
    _attackCtrl.forward(from: 0);

    final defeated = widget.state.dealBossDamage(
      (widget.state.heroPower * 2.2).round(),
      isSpecial: true,
      consumeEnergy: false,
    );
    setState(() {
      _floatingBadge = '🐆 УЛЬТА БАТЫРА! -${widget.state.lastDamageDealt} HP';
    });
    if (defeated) {
      _showVictoryFlash();
    }
    _hideFloatLater();
  }

  void _hideFloatLater() {
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() {
          _showDamageFloat = false;
          _isUltimateAttack = false;
        });
      }
    });
  }

  void _showVictoryFlash() {
    setState(() => _bossDefeatedFlash = true);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _bossDefeatedFlash = false);
    });
  }

  void _showHeroSkinsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD700)),
                  SizedBox(width: 8),
                  Text(
                    'Скины Арены Батыра',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'В Kineto PRO: +2 ⚡ энергии каждый день, 2x XP и эксклюзивные скины героя!',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textSecondaryDark),
              ),
              const SizedBox(height: 12),
              ...HeroSkinSpec.all.map((skin) {
                final selected = widget.state.selectedHeroSkin == skin.id;
                final locked = skin.isProOnly && !widget.state.isPro;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: selected
                          ? skin.primaryColor
                          : Theme.of(context).colorScheme.outline,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: skin.primaryColor.withAlpha(42),
                      child: Text(skin.emoji, style: const TextStyle(fontSize: 22)),
                    ),
                    title: Row(
                      children: [
                        Text(skin.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.w900)),
                        if (skin.isProOnly) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD700),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: AppColors.darkBg,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(skin.subtitle,
                        style: const TextStyle(fontSize: 12)),
                    trailing: selected
                        ? Icon(Icons.check_circle_rounded,
                            color: skin.primaryColor)
                        : Icon(
                            locked
                                ? Icons.lock_outline_rounded
                                : Icons.chevron_right,
                            color: locked ? const Color(0xFFFFD700) : null,
                          ),
                    onTap: () {
                      Navigator.pop(ctx);
                      if (locked) {
                        openKinetoProScreen(
                          context,
                          widget.state,
                          reason:
                              'Скин «${skin.title}», +2 ⚡ энергии каждый день и 2x XP открываются в Kineto PRO!',
                        );
                        return;
                      }
                      widget.state.setHeroSkin(skin.id);
                      setState(() {});
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final boss = s.currentBoss;
    final hpRatio = (s.bossHp / s.bossMaxHp).clamp(0.0, 1.0);
    final hasEnergy = s.heroEnergy > 0;
    final ultReady = _rage >= 100;
    final lang = s.language;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              boss.color.withAlpha(46),
              Theme.of(context).colorScheme.surface,
              AppColors.primaryLime.withAlpha(24),
            ],
          ),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Шапка арены
            Row(
              children: [
                const Icon(Icons.sports_kabaddi_rounded,
                    color: AppColors.primaryLime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.t(lang, 'arena_title'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime.withAlpha(35),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: AppColors.primaryLime.withAlpha(130),
                    ),
                  ),
                  child: Text(
                    '⚡ ${s.heroEnergy}/10',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryLime,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEC50C).withAlpha(40),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: const Color(0xFFFEC50C).withAlpha(130),
                    ),
                  ),
                  child: Text(
                    '🏆 ${s.bossesDefeated}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFEC50C),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Ранг ${s.heroTier + 1}/5: ${s.heroRankTitle}',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondaryDark),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: _showHeroSkinsSheet,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: HeroSkinSpec.byId(s.selectedHeroSkin)
                          .primaryColor
                          .withAlpha(32),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: HeroSkinSpec.byId(s.selectedHeroSkin)
                            .primaryColor
                            .withAlpha(140),
                      ),
                    ),
                    child: Text(
                      '${HeroSkinSpec.byId(s.selectedHeroSkin).emoji} ${HeroSkinSpec.byId(s.selectedHeroSkin).title}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color:
                            HeroSkinSpec.byId(s.selectedHeroSkin).primaryColor,
                      ),
                    ),
                  ),
                ),
                if (s.isPro)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withAlpha(32),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'PRO: +2⚡/день • 2x XP',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Арена битвы (можно тапать прямо по боссу!)
            GestureDetector(
              onTap: _bossChargingAttack
                  ? _triggerParryCounter
                  : (hasEnergy ? _triggerTimedStrike : null),
              child: Container(
                height: 205,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF070910),
                      (_bossChargingAttack ? const Color(0xFFEF4444) : boss.color)
                          .withAlpha(_bossChargingAttack ? 62 : 34),
                      const Color(0xFF121622),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _bossDefeatedFlash
                        ? AppColors.primaryLime
                        : _bossChargingAttack
                            ? const Color(0xFFEF4444)
                            : boss.color.withAlpha(120),
                    width: (_bossDefeatedFlash || _bossChargingAttack) ? 2.4 : 1.2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    // Звёзды и энергетическая сетка пола
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.primaryLime.withAlpha(16),
                              Colors.black.withAlpha(140),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Луч Ульты Батыра через всю арену
                    if (_isUltimateAttack && _attackCtrl.isAnimating)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryLime.withAlpha(140),
                                const Color(0xFFFEC50C).withAlpha(180),
                                AppColors.xpBlue.withAlpha(110),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Анимированные боец и босс
                    RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_idleCtrl, _attackCtrl]),
                        builder: (context, child) {
                          final idle = _idleCtrl.value;
                          final atkVal = _attackCtrl.value;
                          final lunge = _attackCtrl.isAnimating
                              ? math.sin(atkVal * math.pi) *
                                  (_isUltimateAttack
                                      ? 74
                                      : (_isSpecialAttack ? 60 : 46))
                              : 0.0;
                          final shake = _attackCtrl.isAnimating && atkVal > 0.18
                              ? math.sin(atkVal * math.pi * 10) *
                                  (_isUltimateAttack ? 13 : 8)
                              : 0.0;

                          return Row(
                            children: [
                              Expanded(
                                child: Transform.translate(
                                  offset: Offset(
                                      lunge, math.sin(idle * math.pi) * -3.5),
                                  child: CustomPaint(
                                    size: const Size(150, 185),
                                    painter: _HeroPainterV2(
                                      tier: s.heroTier,
                                      isFemale: s.gender == 'female',
                                      attacking: _attackCtrl.isAnimating,
                                      special: _isSpecialAttack,
                                      pulse: idle,
                                      skinId: s.selectedHeroSkin,
                                    ),
                                  ),
                                ),
                              ),
                              if (_attackCtrl.isAnimating &&
                                  atkVal > 0.18 &&
                                  atkVal < 0.88)
                                Transform.scale(
                                  scale: 0.85 + math.sin(atkVal * math.pi) * 0.9,
                                  child: Icon(
                                    _isUltimateAttack
                                        ? Icons.auto_awesome_rounded
                                        : _isSpecialAttack
                                            ? Icons.local_fire_department_rounded
                                            : Icons.bolt_rounded,
                                    size: _isUltimateAttack ? 58 : 44,
                                    color: _isSpecialAttack
                                        ? const Color(0xFFFEC50C)
                                        : AppColors.primaryLime,
                                  ),
                                ),
                              Expanded(
                                child: Transform.translate(
                                  offset: Offset(
                                      shake, math.cos(idle * math.pi) * -3.5),
                                  child: CustomPaint(
                                    size: const Size(150, 185),
                                    painter: _BossPainterV2(
                                      boss: boss,
                                      hit: _attackCtrl.isAnimating &&
                                          atkVal > 0.22,
                                      pulse: idle,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    // Предупреждение атаки босса — окно для парирования!
                    if (_bossChargingAttack)
                      Positioned(
                        top: 10,
                        left: 12,
                        right: 12,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFEF4444).withAlpha(160),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: const Text(
                              '⚠️ БОСС АТАКУЕТ! ЖМИ «ПАРИРОВАТЬ» (+1 ⚡)',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Всплывающий урон и точность удара
                    if (_showDamageFloat)
                      Positioned(
                        right: 16,
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 5),
                          decoration: BoxDecoration(
                            color: _floatingColor.withAlpha(240),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: _floatingColor.withAlpha(140),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Text(
                            _floatingBadge,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),

                    // Оверлей победы над боссом
                    if (_bossDefeatedFlash)
                      Positioned.fill(
                        child: Container(
                          color: AppColors.primaryLime.withAlpha(55),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.darkBg.withAlpha(240),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                  color: AppColors.primaryLime, width: 1.8),
                            ),
                            child: const Text(
                              '🏆 БОСС ПОВЕРЖЕН! +75 XP',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primaryLime,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Интерактивная Шкала Идеального Удара (Timing Sweet-Spot Bar)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      'Шкала тайминга удара',
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondaryDark),
                    ),
                    Spacer(),
                    Text(
                      'Золотой центр = КРИТ ×2.4',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFEC50C),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _timingCtrl,
                    builder: (context, child) {
                      return LayoutBuilder(
                        builder: (ctx, box) {
                          final w = box.maxWidth;
                          final cursorX = (_timingCtrl.value * (w - 10));
                          return Container(
                            height: 20,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              color: AppColors.darkBg,
                              border: Border.all(color: AppColors.darkBorder),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              children: [
                                // Зелёная зона ×1.5
                                Positioned(
                                  left: w * 0.28,
                                  width: w * 0.44,
                                  top: 0,
                                  bottom: 0,
                                  child: Container(
                                    color: AppColors.primaryLime.withAlpha(65),
                                  ),
                                ),
                                // Золотая зона идеального крита ×2.4
                                Positioned(
                                  left: w * 0.42,
                                  width: w * 0.16,
                                  top: 0,
                                  bottom: 0,
                                  child: Container(
                                    color:
                                        const Color(0xFFFEC50C).withAlpha(200),
                                  ),
                                ),
                                // Бегущий курсор
                                Positioned(
                                  left: cursorX,
                                  top: 2,
                                  bottom: 2,
                                  width: 10,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(99),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: AppColors.primaryLime,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // HP Босса и Шкала Ярости Ульты
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Босс #${s.bossIndex + 1}: ${boss.name}',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: boss.color,
                        ),
                      ),
                      Text(
                        boss.title,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondaryDark),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${s.bossHp} / ${s.bossMaxHp} HP',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: hpRatio, end: hpRatio),
                duration: const Duration(milliseconds: 260),
                builder: (_, val, _) => LinearProgressIndicator(
                  value: val,
                  minHeight: 10,
                  backgroundColor: AppColors.darkBorder,
                  color: boss.color,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  '🐆 Ярость Батыра',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _rage / 100.0,
                      minHeight: 7,
                      backgroundColor: AppColors.darkBorder,
                      color: ultReady
                          ? const Color(0xFFFEC50C)
                          : AppColors.xpBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$_rage%',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: ultReady ? const Color(0xFFFEC50C) : AppColors.xpBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Статы героя
            Row(
              children: [
                _StatPill(
                    label: 'Сила',
                    value: '${s.heroPower}',
                    color: AppColors.primaryLime),
                const SizedBox(width: 8),
                _StatPill(
                    label: 'Стамина',
                    value: '${s.heroStamina}',
                    color: AppColors.xpBlue),
                const SizedBox(width: 8),
                _StatPill(
                    label: 'Крит',
                    value: '${s.heroCritPercent}%',
                    color: const Color(0xFFFEC50C)),
              ],
            ),
            const SizedBox(height: 12),

            // Кнопки интерактивного боя: Удар в тайминг + Парирование/Ульта
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryLime,
                        foregroundColor: AppColors.darkBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: hasEnergy ? _triggerTimedStrike : null,
                      icon: const Icon(Icons.flash_on_rounded, size: 18),
                      label: const Text(
                        'УДАР (-1⚡)',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: _bossChargingAttack
                        ? FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.xpBlue,
                              foregroundColor: AppColors.darkBg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _triggerParryCounter,
                            icon: const Icon(Icons.shield_rounded, size: 18),
                            label: const Text(
                              'ПАРИРОВАТЬ +1⚡',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w900),
                            ),
                          )
                        : FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: ultReady
                                  ? const Color(0xFFFEC50C)
                                  : AppColors.darkBorder,
                              foregroundColor: ultReady
                                  ? AppColors.darkBg
                                  : AppColors.textSecondaryDark,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: ultReady ? _triggerUltimate : null,
                            icon: const Icon(
                                Icons.local_fire_department_rounded,
                                size: 18),
                            label: Text(
                              ultReady ? 'УЛЬТА БАТЫРА!' : 'УЛЬТА $_rage%',
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w900),
                            ),
                          ),
                  ),
                ),
              ],
            ),
            if (!hasEnergy) ...[
              const SizedBox(height: 10),
              Text(
                '${AppStrings.t(lang, 'arena_no_energy')} Или поймай ПАРИРОВАНИЕ босса ради +1 ⚡!',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.morningAmber,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatPill(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(55),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 10, color: AppColors.textSecondaryDark)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w900, color: color)),
          ],
        ),
      ),
    );
  }
}

class _HeroPainterV2 extends CustomPainter {
  final int tier; // 0..4
  final bool isFemale;
  final bool attacking;
  final bool special;
  final double pulse;
  final String skinId;

  _HeroPainterV2({
    required this.tier,
    required this.isFemale,
    required this.attacking,
    required this.special,
    required this.pulse,
    this.skinId = 'default',
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 12;

    final isAltyn = skinId == 'altyn_adam';
    final isBars = skinId == 'snow_leopard';
    final isCyber = skinId == 'cyber_batyr';

    // 1. Аура чемпиона (у скинов PRO — собственная эпическая аура)
    if (tier >= 1 || special || skinId != 'default') {
      final auraColor = isAltyn
          ? const Color(0xFFFFD700)
          : isBars
              ? const Color(0xFF38BDF8)
              : isCyber
                  ? const Color(0xFFA855F7)
                  : (tier >= 4 || special)
                      ? const Color(0xFFFEC50C)
                      : tier >= 3
                          ? const Color(0xFF00AFCA)
                          : AppColors.primaryLime;
      canvas.drawCircle(
        Offset(cx, cy - 8),
        40 + tier * 5 + pulse * 6,
        Paint()..color = auraColor.withAlpha(isAltyn ? 72 : (35 + tier * 9)),
      );
      if (isAltyn) {
        canvas.drawCircle(
          Offset(cx, cy - 8),
          48 + pulse * 5,
          Paint()
            ..color = const Color(0xFFFFD700).withAlpha(115)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }

    // 2. Плащ легенды (появляется с 3-го ранга ИЛИ сразу в скинах PRO!)
    if (tier >= 3 || isAltyn || isBars || isCyber) {
      final cape = Path()
        ..moveTo(cx - 18, cy - 18)
        ..quadraticBezierTo(cx - 44 - pulse * 6, cy + 12, cx - 36, cy + 46)
        ..lineTo(cx - 8, cy + 28)
        ..close();
      canvas.drawPath(
        cape,
        Paint()
          ..color = isAltyn
              ? const Color(0xFFB91C1C) // сакский пурпурный плащ с золотом
              : isBars
                  ? const Color(0xFFE2E8F0)
                  : isCyber
                      ? const Color(0xFF7E22CE)
                      : (tier >= 4
                          ? const Color(0xFFFEC50C)
                          : const Color(0xFF00AFCA)),
      );
      if (isAltyn) {
        canvas.drawPath(
          cape,
          Paint()
            ..color = const Color(0xFFFFD700)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    // Тень под ногами
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 54), width: 52, height: 10),
      Paint()..color = Colors.black.withAlpha(110),
    );

    final shoulderW = (isFemale ? 18.0 : 22.0) + tier * 3.8;
    final waistW = (isFemale ? 10.0 : 12.0) + tier * 0.8;
    final armThick = 6.5 + tier * 1.4;

    final skinPaint = Paint()..color = const Color(0xFFF3D5B5);
    final armorPaint = Paint()
      ..color = isAltyn
          ? const Color(0xFFFFD700)
          : isBars
              ? const Color(0xFFE2E8F0)
              : isCyber
                  ? const Color(0xFF3B0764)
                  : (tier >= 4
                      ? const Color(0xFFFEC50C)
                      : tier >= 2
                          ? AppColors.primaryLime
                          : const Color(0xFF38BDF8));
    final pantsPaint = Paint()
      ..color = isAltyn
          ? const Color(0xFF92400E)
          : isBars
              ? const Color(0xFF334155)
              : const Color(0xFF1F2937)
      ..strokeWidth = 9 + tier * 0.8
      ..strokeCap = StrokeCap.round;

    // 3. Ноги в боевой стойке
    canvas.drawLine(
        Offset(cx - 8, cy + 18), Offset(cx - 17, cy + 50), pantsPaint);
    canvas.drawLine(
        Offset(cx + 8, cy + 18), Offset(cx + 18, cy + 50), pantsPaint);
    // Сапоги / кроссовки
    final shoePaint = Paint()
      ..color = isAltyn
          ? const Color(0xFFFFD700)
          : isBars
              ? const Color(0xFF38BDF8)
              : isCyber
                  ? AppColors.primaryLime
                  : AppColors.primaryLime;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 24, cy + 46, 15, 7), const Radius.circular(4)),
      shoePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 12, cy + 46, 16, 7), const Radius.circular(4)),
      shoePaint,
    );

    // 4. Атлетичный V-торс / Сакские доспехи Алтын Адама
    final torso = Path()
      ..moveTo(cx - shoulderW, cy - 18)
      ..lineTo(cx + shoulderW, cy - 18)
      ..lineTo(cx + waistW, cy + 20)
      ..lineTo(cx - waistW, cy + 20)
      ..close();
    canvas.drawPath(torso, armorPaint);

    if (isAltyn) {
      // Золотой сакский орнамент на доспехе «Алтын Адам»
      final ornament = Paint()
        ..color = const Color(0xFF92400E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawPath(torso, ornament);
      canvas.drawLine(
          Offset(cx, cy - 16), Offset(cx, cy + 14), ornament);
      canvas.drawLine(
          Offset(cx - 12, cy - 6), Offset(cx + 12, cy - 6), ornament);
      canvas.drawLine(
          Offset(cx - 10, cy + 4), Offset(cx + 10, cy + 4), ornament);
    } else if (isCyber) {
      canvas.drawPath(
        torso,
        Paint()
          ..color = AppColors.primaryLime
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Пояс чемпиона на талии
    if (tier >= 2 || isAltyn || isBars || isCyber) {
      canvas.drawRect(
        Rect.fromCenter(
            center: Offset(cx, cy + 16), width: waistW * 2 + 4, height: 6),
        Paint()
          ..color = isAltyn
              ? const Color(0xFFF59E0B)
              : isCyber
                  ? AppColors.primaryLime
                  : const Color(0xFFFEC50C),
      );
      canvas.drawCircle(
        Offset(cx, cy + 16),
        4,
        Paint()
          ..color = isAltyn
              ? const Color(0xFFDC2626)
              : const Color(0xFF00AFCA),
      );
    }

    // 5. Руки и боевые перчатки
    final armPaint = Paint()
      ..color = isAltyn
          ? const Color(0xFFF59E0B)
          : (isCyber ? const Color(0xFF4C1D95) : skinPaint.color)
      ..strokeWidth = armThick
      ..strokeCap = StrokeCap.round;
    final punchShift = attacking ? (special ? 36.0 : 26.0) : 0.0;

    canvas.drawLine(
        Offset(cx - shoulderW, cy - 13), Offset(cx - shoulderW - 6, cy + 4), armPaint);
    canvas.drawLine(
        Offset(cx - shoulderW - 6, cy + 4), Offset(cx - 6, cy - 2), armPaint);

    canvas.drawLine(
      Offset(cx + shoulderW, cy - 13),
      Offset(cx + shoulderW + 14 + punchShift, cy - 11),
      armPaint,
    );

    final gloveColor = isAltyn
        ? const Color(0xFFFFD700)
        : isBars
            ? const Color(0xFF38BDF8)
            : isCyber
                ? AppColors.primaryLime
                : ((tier >= 3 || special)
                    ? AppColors.streakCoral
                    : AppColors.xpBlue);
    canvas.drawCircle(
        Offset(cx - 4, cy - 2), 6.5 + tier * 0.5, Paint()..color = gloveColor);
    canvas.drawCircle(
      Offset(cx + shoulderW + 18 + punchShift, cy - 11),
      7.5 + tier * 0.7,
      Paint()..color = gloveColor,
    );

    // 6. Голова, шлем/корона «Алтын Адам» или повязка чемпиона
    canvas.drawCircle(Offset(cx, cy - 35), 14, skinPaint);
    final hairPath = Path()
      ..addArc(
          Rect.fromCenter(center: Offset(cx, cy - 37), width: 29, height: 26),
          math.pi,
          math.pi);
    canvas.drawPath(hairPath, Paint()..color = const Color(0xFF1F2937));
    if (isFemale && !isAltyn) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx - 15, cy - 34), width: 10, height: 18),
        Paint()..color = const Color(0xFF1F2937),
      );
    }

    if (isAltyn) {
      // Легендарная остроконечная крылатая корона «Алтын Адам» (Сакский кулах!)
      final crown = Path()
        ..moveTo(cx - 14, cy - 42)
        ..lineTo(cx, cy - 72)
        ..lineTo(cx + 14, cy - 42)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD700));
      canvas.drawPath(
        crown,
        Paint()
          ..color = const Color(0xFFB45309)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      // Золотые крылья/стрелы по бокам короны
      final wingPaint = Paint()
        ..color = const Color(0xFFFFE55C)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - 7, cy - 52), Offset(cx - 21, cy - 66), wingPaint);
      canvas.drawLine(Offset(cx + 7, cy - 52), Offset(cx + 21, cy - 66), wingPaint);
      canvas.drawCircle(
          Offset(cx, cy - 54), 3.2, Paint()..color = const Color(0xFFDC2626));
    } else if (isCyber) {
      // Неоновый кибер-визор
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - 2, cy - 39, 15, 6), const Radius.circular(3)),
        Paint()..color = AppColors.primaryLime,
      );
    } else if (tier >= 1 || isBars) {
      canvas.drawLine(
        Offset(cx - 13, cy - 39),
        Offset(cx + 13, cy - 39),
        Paint()
          ..color = isBars ? const Color(0xFF38BDF8) : AppColors.streakCoral
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Решительный взгляд
    if (!isCyber) {
      canvas.drawCircle(
          Offset(cx + 6, cy - 34), 2.3, Paint()..color = AppColors.darkBg);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroPainterV2 oldDelegate) =>
      oldDelegate.pulse != pulse ||
      oldDelegate.tier != tier ||
      oldDelegate.isFemale != isFemale ||
      oldDelegate.attacking != attacking ||
      oldDelegate.special != special ||
      oldDelegate.skinId != skinId;
}

class _BossPainterV2 extends CustomPainter {
  final BossInfo boss;
  final bool hit;
  final double pulse;

  _BossPainterV2({
    required this.boss,
    required this.hit,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 8;
    final baseColor = hit ? Colors.white : boss.color;
    final dark = const Color(0xFF0E1014);

    // Аура босса
    canvas.drawCircle(
      Offset(cx, cy),
      46 + pulse * 5,
      Paint()..color = baseColor.withAlpha(42),
    );

    // Тень
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 54), width: 66, height: 12),
      Paint()..color = Colors.black.withAlpha(120),
    );

    switch (boss.style) {
      case BossStyle.wraith:
        // Тень Прокрастинации — парящий призрак в капюшоне
        final cloak = Path()
          ..moveTo(cx, cy - 46)
          ..quadraticBezierTo(cx + 38, cy - 22, cx + 30, cy + 40)
          ..lineTo(cx + 12, cy + 30)
          ..lineTo(cx, cy + 44)
          ..lineTo(cx - 14, cy + 30)
          ..lineTo(cx - 32, cy + 40)
          ..quadraticBezierTo(cx - 38, cy - 22, cx, cy - 46)
          ..close();
        canvas.drawPath(cloak, Paint()..color = baseColor);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy - 14), width: 32, height: 28),
          Paint()..color = dark,
        );
        break;

      case BossStyle.mech:
        // Железный Страж — бронированный кибер-рыцарь с визором
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx, cy + 6), width: 64, height: 68),
              const Radius.circular(10)),
          Paint()..color = baseColor,
        );
        // Наплечники
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx - 36, cy - 10), width: 16, height: 26),
              const Radius.circular(6)),
          Paint()..color = const Color(0xFF374151),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx + 36, cy - 10), width: 16, height: 26),
              const Radius.circular(6)),
          Paint()..color = const Color(0xFF374151),
        );
        // Светящийся визор
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy - 12), width: 42, height: 10),
          Paint()..color = dark,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy - 12), width: 34, height: 4),
          Paint()..color = AppColors.primaryLime,
        );
        return;

      case BossStyle.overlord:
        // Повелитель Гравитации — парящие орбитальные кольца + золотая корона
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: 98, height: 28),
          Paint()
            ..color = const Color(0xFFFEC50C).withAlpha(140)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        canvas.drawCircle(Offset(cx, cy - 2), 34, Paint()..color = baseColor);
        // Корона
        final crown = Path()
          ..moveTo(cx - 22, cy - 32)
          ..lineTo(cx - 24, cy - 52)
          ..lineTo(cx - 8, cy - 40)
          ..lineTo(cx, cy - 56)
          ..lineTo(cx + 8, cy - 40)
          ..lineTo(cx + 24, cy - 52)
          ..lineTo(cx + 22, cy - 32)
          ..close();
        canvas.drawPath(crown, Paint()..color = const Color(0xFFFEC50C));
        break;

      default:
        // Голем Лени, Алый Титан, Грозовой Берсерк — массивный боевой босс с рогами/плечами
        final body = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + 8), width: 64, height: 68),
          const Radius.circular(20),
        );
        canvas.drawRRect(body, Paint()..color = baseColor);

        // Рога / шипы
        final hornColor = boss.style == BossStyle.berserk
            ? AppColors.primaryLime
            : const Color(0xFFFEC50C);
        final hornL = Path()
          ..moveTo(cx - 22, cy - 22)
          ..lineTo(cx - 36, cy - 48)
          ..lineTo(cx - 10, cy - 26)
          ..close();
        final hornR = Path()
          ..moveTo(cx + 22, cy - 22)
          ..lineTo(cx + 36, cy - 48)
          ..lineTo(cx + 10, cy - 26)
          ..close();
        canvas.drawPath(hornL, Paint()..color = hornColor);
        canvas.drawPath(hornR, Paint()..color = hornColor);

        // Трещины / броневые линии на груди
        canvas.drawLine(
          Offset(cx - 18, cy + 20),
          Offset(cx + 18, cy + 20),
          Paint()
            ..color = dark.withAlpha(110)
            ..strokeWidth = 3,
        );
        break;
    }

    // Светящиеся злые глаза
    canvas.drawCircle(Offset(cx - 10, cy - 12), 5.5, Paint()..color = dark);
    canvas.drawCircle(Offset(cx + 10, cy - 12), 5.5, Paint()..color = dark);
    canvas.drawCircle(
        Offset(cx - 10, cy - 12), 2.5, Paint()..color = AppColors.primaryLime);
    canvas.drawCircle(
        Offset(cx + 10, cy - 12), 2.5, Paint()..color = AppColors.primaryLime);

    // Ухмылка
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 6), width: 24, height: 12),
      0,
      math.pi,
      false,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _BossPainterV2 oldDelegate) =>
      oldDelegate.pulse != pulse ||
      oldDelegate.hit != hit ||
      oldDelegate.boss.style != boss.style;
}
