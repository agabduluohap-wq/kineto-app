import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';
import 'coach_reels_player_screen.dart';

/// Автономный экран «Лента тренеров» (можно открыть push-переходом с Главной)
class CoachFeedScreen extends StatelessWidget {
  final AppState state;

  const CoachFeedScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CoachFeedView(
          state: state,
          showBackButton: true,
        ),
      ),
    );
  }
}

/// 3-колоночная «Лента тренеров» в точном стиле Instagram Explore:
/// - Поиск сверху + кнопка закладок справа
/// - Горизонтальные фильтры по спорту + «+ Ролик» для тренеров
/// - Плотная 3-колоночная сетка вертикальных роликов с просмотрами («👁 414 тыс.», «👁 1,2 млн»)
/// - По нажатию открывается полноэкранный свайп-плеер Reels с 3D-разбором и записью к тренеру!
class CoachFeedView extends StatefulWidget {
  final AppState state;
  final bool showBackButton;

  const CoachFeedView({
    super.key,
    required this.state,
    this.showBackButton = false,
  });

  @override
  State<CoachFeedView> createState() => _CoachFeedViewState();
}

class _CoachFeedViewState extends State<CoachFeedView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedSport = 'Все';
  bool _savedOnly = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CoachReelPost> _filteredReels() {
    final q = _searchCtrl.text.trim().toLowerCase();
    return widget.state.allCoachReels.where((post) {
      if (_savedOnly && !widget.state.isReelSaved(post.id)) return false;
      if (_selectedSport != 'Все' && post.sport != _selectedSport) return false;
      if (q.isEmpty) return true;
      return post.title.toLowerCase().contains(q) ||
          post.coachName.toLowerCase().contains(q) ||
          post.coachHandle.toLowerCase().contains(q) ||
          post.sport.toLowerCase().contains(q) ||
          post.city.toLowerCase().contains(q) ||
          post.description.toLowerCase().contains(q) ||
          post.skillTags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  void _openReelsPlayer(List<CoachReelPost> reels, int index) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CoachReelsPlayerScreen(
          state: widget.state,
          reels: reels,
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFEFF3F8);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF111827);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final reels = _filteredReels();
        final savedCount = widget.state.savedReelIds.length;
        final sports = ['Все', ...allSportsList];

        return Column(
          children: [
            // 1. Шапка в стиле Instagram Explore: [Назад?] [🔍 Поиск] [🔖 Закладки] [+ Ролик]
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  if (widget.showBackButton) ...[
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: elevated,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: border),
                      ),
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Поиск тренеров, приёмов, города…',
                          hintStyle: TextStyle(
                            color: secondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: secondary,
                            size: 20,
                          ),
                          suffixIcon: _searchCtrl.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Кнопка «Сохранённые» (как иконка закладки справа в скрине Instagram!)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _savedOnly = !_savedOnly);
                    },
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: _savedOnly
                            ? accent.withAlpha(isDark ? 40 : 25)
                            : surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _savedOnly ? accent : border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _savedOnly
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 21,
                            color: _savedOnly ? accent : null,
                          ),
                          if (savedCount > 0) ...[
                            const SizedBox(width: 3),
                            Text(
                              '$savedCount',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: _savedOnly ? accent : secondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Кнопка публикации своего ролика тренера
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showPublishCoachReelSheet(
                      context: context,
                      state: widget.state,
                    ),
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.add_rounded,
                            size: 19,
                            color: isDark ? AppColors.darkBg : Colors.white,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'Ролик',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isDark ? AppColors.darkBg : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. Горизонтальные фильтры по видам спорта
            SizedBox(
              height: 36,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: sports.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (ctx, i) {
                  final sp = sports[i];
                  final active = sp == _selectedSport;
                  return ChoiceChip(
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      sp,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? (isDark ? AppColors.darkBg : Colors.white)
                            : null,
                      ),
                    ),
                    selected: active,
                    selectedColor: accent,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedSport = sp);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // 3. Плотная 3-колоночная сетка Instagram Explore
            Expanded(
              child: reels.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _savedOnly ? '🔖' : '🎬',
                              style: const TextStyle(fontSize: 40),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _savedOnly
                                  ? 'В закладках пока пусто'
                                  : 'Ролики не найдены',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _savedOnly
                                  ? 'Нажми 🔖 на понравившемся ролике тренера, чтобы быстро вернуться к нему позже.'
                                  : 'Попробуй другой вид спорта или сбрось поиск.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: secondary),
                            ),
                            if (_savedOnly || _selectedSport != 'Все') ...[
                              const SizedBox(height: 14),
                              OutlinedButton(
                                onPressed: () => setState(() {
                                  _savedOnly = false;
                                  _selectedSport = 'Все';
                                  _searchCtrl.clear();
                                }),
                                child: const Text('Показать всю ленту'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.only(bottom: 88),
                      cacheExtent: 350,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 2,
                        crossAxisSpacing: 2,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: reels.length,
                      itemBuilder: (context, index) {
                        final post = reels[index];
                        final coach = widget.state.resolveCoachProfile(post);
                        final isBooked = widget.state.isCoachBooked(coach.id);
                        return RepaintBoundary(
                          child: _ExploreReelTile(
                            post: post,
                            coach: coach,
                            isBooked: isBooked,
                            onTap: () => _openReelsPlayer(reels, index),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ExploreReelTile extends StatelessWidget {
  final CoachReelPost post;
  final CoachProfile coach;
  final bool isBooked;
  final VoidCallback onTap;

  const _ExploreReelTile({
    required this.post,
    required this.coach,
    required this.isBooked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Фото навыка тренера (уменьшенное декодирование cacheWidth для мгновенной прокрутки)
          post.thumbnailUrl.isNotEmpty
              ? Image.network(
                  post.thumbnailUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                  filterQuality: FilterQuality.low,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          coach.accentColor.withAlpha(110),
                          const Color(0xFF0E131F),
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      post.coachEmoji,
                      style: const TextStyle(fontSize: 34),
                    ),
                  ),
                )
              : Container(
                  color: AppColors.darkSurfaceElevated,
                  alignment: Alignment.center,
                  child: Text(
                    post.coachEmoji,
                    style: const TextStyle(fontSize: 34),
                  ),
                ),

          // Тёмный нижний и верхний градиент для чёткого текста
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.35, 0.65, 1.0],
                colors: [
                  Colors.black.withAlpha(95),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withAlpha(205),
                ],
              ),
            ),
          ),

          // Верх-лево: короткий тег спорта
          Positioned(
            top: 5,
            left: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
              decoration: BoxDecoration(
                color: isBooked
                    ? AppColors.primaryLime
                    : Colors.black.withAlpha(140),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isBooked ? '✓ Твой' : post.sport,
                style: TextStyle(
                  color: isBooked ? AppColors.darkBg : Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          // Верх-право: значок Reels / Play
          Positioned(
            top: 5,
            right: 5,
            child: Icon(
              Icons.play_arrow_rounded,
              color: Colors.white.withAlpha(220),
              size: 16,
            ),
          ),

          // Низ-лево: Имя тренера + точный счётчик просмотров «👁 414 тыс.» (как в скрине!)
          Positioned(
            left: 6,
            right: 6,
            bottom: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  post.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      color: Colors.white,
                      size: 12.5,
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
                          fontWeight: FontWeight.w900,
                          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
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
