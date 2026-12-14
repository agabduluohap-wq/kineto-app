import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import '../widgets/athlete_3d_viewer.dart';
import 'call_screen.dart';
import 'chat_room_screen.dart';

/// Полноэкранный вертикальный Reels-плеер (свайп вверх/вниз как в Instagram Reels)
/// с живым 3D-разбором техники тренера, лайками, комментариями и записью в «Импульс»
class CoachReelsPlayerScreen extends StatefulWidget {
  final AppState state;
  final List<CoachReelPost> reels;
  final int initialIndex;

  const CoachReelsPlayerScreen({
    super.key,
    required this.state,
    required this.reels,
    this.initialIndex = 0,
  });

  @override
  State<CoachReelsPlayerScreen> createState() => _CoachReelsPlayerScreenState();
}

class _CoachReelsPlayerScreenState extends State<CoachReelsPlayerScreen> {
  late final PageController _pageCtrl;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(
      initialPage: widget.initialIndex.clamp(0, widget.reels.length - 1),
    );
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          return PageView.builder(
            controller: _pageCtrl,
            scrollDirection: Axis.vertical,
            itemCount: widget.reels.length,
            itemBuilder: (context, index) {
              return _SingleReelPage(
                state: widget.state,
                post: widget.reels[index],
                allReels: widget.reels,
              );
            },
          );
        },
      ),
    );
  }
}

class _SingleReelPage extends StatefulWidget {
  final AppState state;
  final CoachReelPost post;
  final List<CoachReelPost> allReels;

  const _SingleReelPage({
    required this.state,
    required this.post,
    required this.allReels,
  });

  @override
  State<_SingleReelPage> createState() => _SingleReelPageState();
}

class _SingleReelPageState extends State<_SingleReelPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playCtrl;
  bool _show3DDemo = false;
  bool _isPaused = false;
  bool _expandedDesc = false;

  @override
  void initState() {
    super.initState();
    _playCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _playCtrl.dispose();
    super.dispose();
  }

  void _togglePause() {
    HapticFeedback.selectionClick();
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _playCtrl.stop();
      } else {
        _playCtrl.repeat();
      }
    });
  }

  void _openCoachProfile(CoachProfile coach) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CoachProfileScreen(
          state: widget.state,
          coach: coach,
        ),
      ),
    );
  }

  void _openBookingSheet(CoachProfile coach) {
    showCoachBookingSheet(
      context: context,
      state: widget.state,
      coach: coach,
    );
  }

  void _openCommentsSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: ListenableBuilder(
          listenable: widget.state,
          builder: (ctx, _) {
            final comments = widget.state.commentsForReel(widget.post.id);
            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.62,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Комментарии (${comments.length})',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.darkBorder),
                  Expanded(
                    child: comments.isEmpty
                        ? const Center(
                            child: Text(
                              'Пока нет комментариев — задай вопрос тренеру первым!',
                              style: TextStyle(color: AppColors.textSecondaryDark),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: comments.length,
                            itemBuilder: (_, i) {
                              final c = comments[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 17,
                                      backgroundColor: AppColors.darkSurfaceElevated,
                                      child: Text(
                                        c.authorName.isNotEmpty
                                            ? c.authorName[0].toUpperCase()
                                            : 'А',
                                        style: const TextStyle(
                                          color: AppColors.primaryLime,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                c.authorName,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                c.timeLabel,
                                                style: const TextStyle(
                                                  color: AppColors.textSecondaryDark,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            c.text,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13.5,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const Divider(height: 1, color: AppColors.darkBorder),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ctrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Напиши вопрос тренеру…',
                              hintStyle: const TextStyle(
                                color: AppColors.textSecondaryDark,
                              ),
                              filled: true,
                              fillColor: AppColors.darkSurfaceElevated,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primaryLime,
                            foregroundColor: AppColors.darkBg,
                          ),
                          onPressed: () {
                            if (ctrl.text.trim().isEmpty) return;
                            widget.state.addReelComment(
                              widget.post.id,
                              ctrl.text,
                            );
                            ctrl.clear();
                          },
                          icon: const Icon(Icons.send_rounded, size: 19),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final coach = widget.state.resolveCoachProfile(post);
    final isLiked = widget.state.isReelLiked(post.id);
    final isSaved = widget.state.isReelSaved(post.id);
    final isFollowing = widget.state.isFollowingCoach(coach.id);
    final isBooked = widget.state.isCoachBooked(coach.id);
    final likesCount = widget.state.likesForReel(post);
    final commentsCount = widget.state.commentsForReel(post.id).length;
    final demoExercise = widget.state.resolveReelDemoExercise(post);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Визуал ролика: живой Ken-Burns кадр ИЛИ интерактивный 60fps 3D-разбор техники!
        if (_show3DDemo)
          Container(
            color: const Color(0xFF060911),
            padding: const EdgeInsets.fromLTRB(12, 92, 74, 215),
            child: Athlete3DViewer(
              exercise: demoExercise,
              sport: post.sport,
              gender: widget.state.gender,
              isPaused: _isPaused,
              height: double.infinity,
              interactiveControls: true,
            ),
          )
        else
          GestureDetector(
            onTap: _togglePause,
            onDoubleTap: () {
              HapticFeedback.mediumImpact();
              if (!isLiked) widget.state.toggleLikeReel(post.id);
            },
            child: AnimatedBuilder(
              animation: _playCtrl,
              builder: (context, child) {
                final scale = 1.0 + (0.09 * _playCtrl.value);
                return Transform.scale(scale: scale, child: child);
              },
              child: post.thumbnailUrl.isNotEmpty
                  ? Image.network(
                      post.thumbnailUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      filterQuality: FilterQuality.low,
                      gaplessPlayback: true,
                      errorBuilder: (_, _, _) => _ReelFallbackVisual(
                        coach: coach,
                        sport: post.sport,
                      ),
                    )
                  : _ReelFallbackVisual(coach: coach, sport: post.sport),
            ),
          ),

        // 2. Мягкий нижний и верхний градиент читаемости (не мешает вращать 3D!)
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.22, 0.58, 1.0],
                colors: [
                  Colors.black.withAlpha(165),
                  Colors.transparent,
                  Colors.black.withAlpha(40),
                  Colors.black.withAlpha(235),
                ],
              ),
            ),
          ),
        ),

        // Иконка паузы по центру
        if (_isPaused && !_show3DDemo)
          IgnorePointer(
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(140),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 46,
                ),
              ),
            ),
          ),

        // 3. Верхняя панель: Назад | Переключатель «🎬 Ролик / 🧊 3D-разбор»
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withAlpha(130),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Reels тренеров',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  // Переключатель на живой 3D-разбор навыка тренера!
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _show3DDemo = !_show3DDemo;
                        if (_show3DDemo) {
                          _playCtrl.stop();
                        } else if (!_isPaused) {
                          _playCtrl.repeat();
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _show3DDemo
                            ? AppColors.primaryLime
                            : Colors.black.withAlpha(155),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: _show3DDemo
                              ? AppColors.primaryLime
                              : Colors.white30,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _show3DDemo
                                ? Icons.videocam_rounded
                                : Icons.view_in_ar_rounded,
                            size: 16,
                            color: _show3DDemo ? AppColors.darkBg : Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _show3DDemo ? 'Кадр' : '3D приём',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color:
                                  _show3DDemo ? AppColors.darkBg : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4. Правая вертикальная панель действий (как в Instagram Reels)
        Positioned(
          right: 12,
          bottom: 108,
          child: Column(
            children: [
              // Аватар тренера -> профиль
              GestureDetector(
                onTap: () => _openCoachProfile(coach),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: coach.accentColor,
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.darkSurfaceElevated,
                        child: Text(
                          coach.avatarEmoji,
                          style: const TextStyle(fontSize: 21),
                        ),
                      ),
                    ),
                    if (!isFollowing)
                      Positioned(
                        bottom: -6,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: AppColors.streakCoral,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Лайк
              _ReelRailButton(
                icon: isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: isLiked ? const Color(0xFFFF3040) : Colors.white,
                label: CoachReelPost.formatCount(likesCount),
                onTap: () {
                  HapticFeedback.lightImpact();
                  widget.state.toggleLikeReel(post.id);
                },
              ),
              const SizedBox(height: 16),

              // Комментарии
              _ReelRailButton(
                icon: Icons.chat_bubble_outline_rounded,
                color: Colors.white,
                label: '$commentsCount',
                onTap: _openCommentsSheet,
              ),
              const SizedBox(height: 16),

              // Закладка (Сохранить)
              _ReelRailButton(
                icon: isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isSaved ? AppColors.primaryLime : Colors.white,
                label: isSaved ? 'Сохр.' : 'В закл.',
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.state.toggleSaveReel(post.id);
                },
              ),
              const SizedBox(height: 16),

              // Просмотры
              Column(
                children: [
                  const Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white70,
                    size: 22,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    CoachReelPost.formatCount(post.viewsCount),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 5. Нижняя информационная панель + CTA «Пойти к тренеру»
        Positioned(
          left: 14,
          right: 78,
          bottom: 22,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Строка тренера + кнопка Подписаться
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _openCoachProfile(coach),
                      child: Row(
                        children: [
                          Text(
                            coach.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (coach.isVerified) ...[
                            const SizedBox(width: 5),
                            const Icon(
                              Icons.verified_rounded,
                              color: AppColors.xpBlue,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.state.toggleFollowCoach(coach.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isFollowing
                              ? Colors.white.withAlpha(30)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isFollowing
                                ? Colors.white38
                                : Colors.white70,
                          ),
                        ),
                        child: Text(
                          isFollowing ? 'Вы подписаны' : 'Подписаться',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${coach.sport} • ${coach.city} • ★ ${coach.rating.toStringAsFixed(1)} • ${coach.priceLabel}',
                  style: const TextStyle(
                    color: AppColors.primaryLime,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),

                // Заголовок навыка + раскрываемое описание
                Text(
                  post.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => setState(() => _expandedDesc = !_expandedDesc),
                  child: Text(
                    '${post.description}  ${post.skillTags.join(' ')}',
                    maxLines: _expandedDesc ? 6 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Главные кнопки действия: «Пойти к тренеру» + «Профиль»
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openBookingSheet(coach),
                        style: FilledButton.styleFrom(
                          backgroundColor: isBooked
                              ? AppColors.xpBlue
                              : AppColors.primaryLime,
                          foregroundColor: AppColors.darkBg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          isBooked ? Icons.check_circle_rounded : Icons.bolt_rounded,
                          size: 18,
                        ),
                        label: Text(
                          isBooked
                              ? 'Заявка отправлена • Чат'
                              : 'Пойти к тренеру',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _openCoachProfile(coach),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Профиль',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 6. Полоска прогресса ролика в самом низу (как в Instagram Reels)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedBuilder(
            animation: _playCtrl,
            builder: (context, _) => LinearProgressIndicator(
              value: _playCtrl.value,
              minHeight: 2.5,
              backgroundColor: Colors.white24,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primaryLime),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReelRailButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _ReelRailButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(90),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelFallbackVisual extends StatelessWidget {
  final CoachProfile coach;
  final String sport;

  const _ReelFallbackVisual({
    required this.coach,
    required this.sport,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            coach.accentColor.withAlpha(110),
            const Color(0xFF0A0E17),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(coach.avatarEmoji, style: const TextStyle(fontSize: 58)),
            const SizedBox(height: 8),
            Text(
              sport,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// ПРОФИЛЬ ТРЕНЕРА В СТИЛЕ INSTAGRAM (С ЕГО СЕТКОЙ РОЛИКОВ И ЗАПИСЬЮ)
// =============================================================================

class CoachProfileScreen extends StatelessWidget {
  final AppState state;
  final CoachProfile coach;

  const CoachProfileScreen({
    super.key,
    required this.state,
    required this.coach,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF111827);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                coach.handle,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (coach.isVerified) ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.verified_rounded,
                color: AppColors.xpBlue,
                size: 18,
              ),
            ],
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final coachReels = state.allCoachReels
              .where((r) => r.coachId == coach.id)
              .toList();
          final isFollowing = state.isFollowingCoach(coach.id);
          final isBooked = state.isCoachBooked(coach.id);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Верх: Аватар + 3 счётчика как в Instagram
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: coach.accentColor,
                                width: 2.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 38,
                              backgroundColor: AppColors.darkSurfaceElevated,
                              child: Text(
                                coach.avatarEmoji,
                                style: const TextStyle(fontSize: 34),
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _ProfileStat(
                                  value: '${coachReels.length}',
                                  label: 'Ролики',
                                  secondary: secondary,
                                ),
                                _ProfileStat(
                                  value: '${coach.studentsCount}',
                                  label: 'Ученики',
                                  secondary: secondary,
                                ),
                                _ProfileStat(
                                  value: '★ ${coach.rating.toStringAsFixed(1)}',
                                  label: 'Рейтинг',
                                  secondary: secondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        coach.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${coach.specialty} • ${coach.city} • Опыт ${coach.experienceYears} лет',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.primaryLime
                              : const Color(0xFF15803D),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        coach.bio,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: secondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Достижения и форматы
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          _TagPill(
                            text: '💰 ${coach.priceLabel}',
                            color: AppColors.morningAmber,
                          ),
                          for (final f in coach.formatTags)
                            _TagPill(text: f, color: AppColors.xpBlue),
                          for (final a in coach.achievements)
                            _TagPill(text: '🏅 $a', color: AppColors.impulsePurple),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Главные кнопки: Записаться | Написать | Видеозвонок
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () => showCoachBookingSheet(
                                context: context,
                                state: state,
                                coach: coach,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    isBooked ? AppColors.xpBlue : accent,
                                foregroundColor:
                                    isDark ? AppColors.darkBg : Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: Icon(
                                isBooked
                                    ? Icons.check_circle_rounded
                                    : Icons.bolt_rounded,
                                size: 18,
                              ),
                              label: Text(
                                isBooked ? 'Вы записаны' : 'Записаться',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                final conv =
                                    state.openOrCreateCoachConversation(coach);
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatRoomScreen(
                                      conversation: conv,
                                      state: state,
                                    ),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Чат',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            tooltip: 'Видеозвонок в Импульсе',
                            onPressed: () {
                              final conv =
                                  state.openOrCreateCoachConversation(coach);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CallScreen(
                                    conversation: conv,
                                    state: state,
                                    initialVideo: true,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.videocam_rounded),
                          ),
                          const SizedBox(width: 4),
                          IconButton.outlined(
                            tooltip: isFollowing ? 'Отписаться' : 'Подписаться',
                            onPressed: () => state.toggleFollowCoach(coach.id),
                            icon: Icon(
                              isFollowing
                                  ? Icons.person_remove_outlined
                                  : Icons.person_add_alt_1_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Row(
                        children: [
                          Icon(Icons.grid_on_rounded, size: 18),
                          SizedBox(width: 6),
                          Text(
                            'Демонстрация навыков и ролики тренера',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 3-колоночная сетка роликов этого тренера (как на странице в Instagram)
              SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                  childAspectRatio: 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final post = coachReels[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CoachReelsPlayerScreen(
                              state: state,
                              reels: coachReels,
                              initialIndex: index,
                            ),
                          ),
                        );
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            post.thumbnailUrl,
                            fit: BoxFit.cover,
                            cacheWidth: 300,
                            filterQuality: FilterQuality.low,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => _ReelFallbackVisual(
                              coach: coach,
                              sport: post.sport,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withAlpha(175),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 6,
                            right: 6,
                            bottom: 6,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.remove_red_eye_outlined,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    CoachReelPost.formatCount(post.viewsCount),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  childCount: coachReels.length,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 36)),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value;
  final String label;
  final Color secondary;

  const _ProfileStat({
    required this.value,
    required this.label,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TagPill extends StatelessWidget {
  final String text;
  final Color color;

  const _TagPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(90)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

// =============================================================================
// МОДАЛЬНОЕ ОКНО: ЗАПИСЬ К ТРЕНЕРУ -> АВТО-ЧАТ В «ИМПУЛЬСЕ»
// =============================================================================

void showCoachBookingSheet({
  required BuildContext context,
  required AppState state,
  required CoachProfile coach,
}) {
  String selectedFormat = coach.formatTags.isNotEmpty
      ? coach.formatTags.first
      : 'Онлайн 1-на-1';
  final goalCtrl = TextEditingController(text: state.userGoal);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: coach.accentColor.withAlpha(45),
                    child: Text(
                      coach.avatarEmoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Записаться к ${coach.name}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${coach.specialty} • ${coach.priceLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Выбери формат тренировок:',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: coach.formatTags.map((f) {
                  final active = f == selectedFormat;
                  return ChoiceChip(
                    label: Text(
                      f,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: active ? AppColors.darkBg : null,
                      ),
                    ),
                    selected: active,
                    selectedColor: AppColors.primaryLime,
                    onSelected: (_) => setModalState(() => selectedFormat = f),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: goalCtrl,
                decoration: InputDecoration(
                  labelText: 'Твоя цель или пожелание',
                  hintText: 'Например: поставить удар / сбросить 6 кг / сесть на шпагат',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final conv = state.bookTrainingWithCoach(
                      coach,
                      format: selectedFormat,
                      goalNote: goalCtrl.text,
                    );
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChatRoomScreen(
                          conversation: conv,
                          state: state,
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.send_rounded),
                  label: const Text(
                    'Отправить заявку и открыть чат',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ).whenComplete(goalCtrl.dispose);
}

// =============================================================================
// МОДАЛЬНОЕ ОКНО: ОПУБЛИКОВАТЬ СВОЙ РОЛИК НАВЫКОВ В ЛЕНТУ ТРЕНЕРОВ
// =============================================================================

void showPublishCoachReelSheet({
  required BuildContext context,
  required AppState state,
}) {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final cityCtrl = TextEditingController(text: 'Алматы');
  final demoCtrl = TextEditingController(text: 'Боевая стойка');
  String selectedSport = state.favoriteSports.isNotEmpty
      ? state.favoriteSports.first
      : allSportsList.first;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.video_call_rounded, color: AppColors.primaryLime),
                  SizedBox(width: 8),
                  Text(
                    'Опубликовать ролик в Ленту',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Покажи свой навык в 3-колоночной ленте — ученики увидят технику и смогут сразу записаться к тебе!',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Заголовок ролика',
                  hintText: 'Например: Проход в две ноги с разворотом',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedSport,
                decoration: InputDecoration(
                  labelText: 'Вид спорта',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                items: allSportsList
                    .map((sp) => DropdownMenuItem(value: sp, child: Text(sp)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setModalState(() {
                      selectedSport = v;
                      demoCtrl.text = v;
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: cityCtrl,
                      decoration: InputDecoration(
                        labelText: 'Город',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: demoCtrl,
                      decoration: InputDecoration(
                        labelText: '3D-приём (ключ)',
                        hintText: 'Напр. Хук / Шпагат',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Описание: чему научишь учеников',
                  hintText: 'Разбираю ошибки, веду онлайн и в зале…',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty) return;
                    state.publishCoachReel(
                      title: titleCtrl.text.trim(),
                      description: descCtrl.text.trim().isEmpty
                          ? 'Показываю рабочую технику и беру учеников на персональное ведение в «Импульсе»!'
                          : descCtrl.text.trim(),
                      sport: selectedSport,
                      city: cityCtrl.text.trim(),
                      demoExerciseQuery: demoCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          '🎬 Твой ролик опубликован в Ленте тренеров! (+20 XP)',
                        ),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.publish_rounded),
                  label: const Text(
                    'Опубликовать в Ленту (+20 XP)',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ).whenComplete(() {
    titleCtrl.dispose();
    descCtrl.dispose();
    cityCtrl.dispose();
    demoCtrl.dispose();
  });
}
