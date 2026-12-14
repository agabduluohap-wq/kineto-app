import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

// =============================================================================
// ВКЛАДКА «РЕЦЕПТЫ» (по мотивам YAZIO: Обзор/Избранное, категории, ккал-сетка,
// «Рецепт дня», карусели, Список покупок и 1-тап запись в дневник питания)
// =============================================================================

class RecipesTabView extends StatefulWidget {
  final AppState state;

  const RecipesTabView({super.key, required this.state});

  @override
  State<RecipesTabView> createState() => _RecipesTabViewState();
}

class _RecipesTabViewState extends State<RecipesTabView> {
  bool _favoritesOnly = false;
  bool _showSearch = false;
  String? _selectedCategory; // null = главный Обзор; иначе экран «Приемы пищи»
  KcalRangeBucket? _selectedBucket;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openRecipeDetail(RecipeItem recipe) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RecipeDetailSheet(state: widget.state, recipe: recipe),
    );
  }

  void _openShoppingList() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShoppingListSheet(state: widget.state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final tealAccent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    // Если открыта конкретная категория или калорийный фильтр — режим «Приемы пищи» (как на скринах 6-7)
    final isCategoryDrilldown =
        _selectedCategory != null || _selectedBucket != null;

    final filtered = RecipesDatabase.filter(
      query: _searchCtrl.text,
      categoryTag: _selectedCategory,
      kcalBucket: _selectedBucket,
      onlyIds: _favoritesOnly ? s.favoriteRecipeIds : null,
    );

    final RecipeItem? recipeOfDay = filtered.isEmpty
        ? null
        : filtered.firstWhere(
            (r) => r.isRecipeOfDay,
            orElse: () => filtered.first,
          );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Верхняя панель: Корзина покупок | Заголовок | Поиск и Сброс
        Row(
          children: [
            if (isCategoryDrilldown)
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedCategory = null;
                    _selectedBucket = null;
                  });
                },
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                tooltip: 'Назад к обзору',
              )
            else
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    onPressed: _openShoppingList,
                    icon: const Icon(Icons.shopping_basket_outlined),
                    tooltip: 'Список покупок',
                  ),
                  if (s.shoppingListItems.isNotEmpty)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: tealAccent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${s.shoppingListItems.length}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: isDark ? AppColors.darkBg : Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            Expanded(
              child: Text(
                isCategoryDrilldown
                    ? (_selectedBucket?.label ?? 'Приёмы пищи')
                    : 'Рецепты',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _showSearch = !_showSearch;
                  if (!_showSearch) _searchCtrl.clear();
                });
              },
              icon: Icon(
                _showSearch ? Icons.close_rounded : Icons.search_rounded,
              ),
              tooltip: 'Поиск рецептов',
            ),
          ],
        ),

        if (_showSearch) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Найти: гуляш, курица, салат, сырники, сорпа…',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: border),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Переключатель «Обзор | Избранное» (когда не в режиме категории)
        if (!isCategoryDrilldown) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _OutlineSegmentButton(
                  label: 'Обзор',
                  selected: !_favoritesOnly,
                  accent: tealAccent,
                  surface: surface,
                  border: border,
                  onTap: () => setState(() => _favoritesOnly = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OutlineSegmentButton(
                  label: 'Избранное (${s.favoriteRecipeIds.length})',
                  selected: _favoritesOnly,
                  accent: tealAccent,
                  surface: surface,
                  border: border,
                  onTap: () => setState(() => _favoritesOnly = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],

        // Режим «Избранное»
        if (_favoritesOnly && !isCategoryDrilldown) ...[
          if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  const Text('⭐', style: TextStyle(fontSize: 34)),
                  const SizedBox(height: 8),
                  const Text(
                    'Избранных рецептов пока нет',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Нажми на звёздочку на любом блюде, чтобы быстро возвращаться к любимым рецептам.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: secondary),
                  ),
                ],
              ),
            )
          else
            for (final r in filtered) ...[
              _RecipeHeroCard(
                recipe: r,
                isFavorite: s.isRecipeFavorite(r.id),
                surface: surface,
                border: border,
                secondary: secondary,
                onTap: () => _openRecipeDetail(r),
                onToggleFav: () => s.toggleFavoriteRecipe(r.id),
              ),
              const SizedBox(height: 14),
            ],
        ] else ...[
          // Популярные категории (горизонтальные квадратные карточки как в YAZIO!)
          if (!isCategoryDrilldown) ...[
            const Text(
              'Популярные категории',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: RecipesDatabase.popularCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, idx) {
                final cat = RecipesDatabase.popularCategories[idx];
                final active = _selectedCategory == cat.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedBucket = null;
                      _selectedCategory = active ? null : cat.id;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minWidth: 84),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? (isDark
                              ? AppColors.primaryLime
                              : const Color(0xFF476975))
                          : surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: active ? Colors.transparent : border,
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(cat.emoji, style: const TextStyle(fontSize: 26)),
                        const SizedBox(height: 6),
                        Text(
                          cat.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: active
                                ? (isDark ? AppColors.darkBg : Colors.white)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Если мы на главном экране «Обзор» — показываем сетку «Рецепты по калорийности» 3×2
          if (!isCategoryDrilldown && _searchCtrl.text.trim().isEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              'Рецепты по калорийности',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: RecipesDatabase.kcalBuckets.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.94,
              ),
              itemBuilder: (ctx, idx) {
                final bucket = RecipesDatabase.kcalBuckets[idx];
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedCategory = null;
                      _selectedBucket = bucket;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(bucket.emoji, style: const TextStyle(fontSize: 30)),
                        const SizedBox(height: 8),
                        Text(
                          bucket.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
          ] else ...[
            const SizedBox(height: 18),
          ],

          // ⭐ Рецепт дня (крупная фото-карточка как на скринах 6 и 7!)
          if (recipeOfDay != null) ...[
            Row(
              children: [
                const Text('⭐', style: TextStyle(fontSize: 19)),
                const SizedBox(width: 6),
                const Text(
                  'Рецепт дня',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const Spacer(),
                if (_selectedBucket != null)
                  Text(
                    'Найдено: ${filtered.length}',
                    style: TextStyle(
                      fontSize: 12,
                      color: secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            _RecipeHeroCard(
              recipe: recipeOfDay,
              isFavorite: s.isRecipeFavorite(recipeOfDay.id),
              surface: surface,
              border: border,
              secondary: secondary,
              onTap: () => _openRecipeDetail(recipeOfDay),
              onToggleFav: () => s.toggleFavoriteRecipe(recipeOfDay.id),
            ),
            const SizedBox(height: 20),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  const Text('🍽️', style: TextStyle(fontSize: 30)),
                  const SizedBox(height: 6),
                  const Text(
                    'По этому фильтру рецепты не найдены',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() {
                      _selectedCategory = null;
                      _selectedBucket = null;
                      _searchCtrl.clear();
                    }),
                    child: const Text('Сбросить фильтры'),
                  ),
                ],
              ),
            ),
          ],

          // Горизонтальные карусели «🥗 Салат», «☕ Завтрак» и остальные блюда
          if (isCategoryDrilldown || _searchCtrl.text.trim().isNotEmpty) ...[
            if (filtered.length > 1) ...[
              Text(
                _selectedBucket != null
                    ? 'Все блюда (${_selectedBucket!.label})'
                    : 'Ещё рецепты в категории',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              for (final r in filtered.where((e) => e.id != recipeOfDay?.id)) ...[
                _RecipeCompactRowCard(
                  recipe: r,
                  isFavorite: s.isRecipeFavorite(r.id),
                  surface: surface,
                  elevated: elevated,
                  border: border,
                  secondary: secondary,
                  onTap: () => _openRecipeDetail(r),
                  onToggleFav: () => s.toggleFavoriteRecipe(r.id),
                ),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 14),
          ],

          // Карусель «🥬 Салат» (как на скрине 6)
          _RecipeHorizontalSection(
            emoji: '🥬',
            title: 'Салат',
            recipes: RecipesDatabase.filter(categoryTag: 'Салат'),
            state: s,
            surface: surface,
            border: border,
            secondary: secondary,
            onMore: () => setState(() {
              _selectedBucket = null;
              _selectedCategory = 'Салат';
            }),
            onOpen: _openRecipeDetail,
          ),
          const SizedBox(height: 18),

          // Карусель «☕ Завтрак» (как на скрине 7)
          _RecipeHorizontalSection(
            emoji: '☕',
            title: 'Завтрак',
            recipes: RecipesDatabase.filter(categoryTag: 'Завтрак'),
            state: s,
            surface: surface,
            border: border,
            secondary: secondary,
            onMore: () => setState(() {
              _selectedBucket = null;
              _selectedCategory = 'Завтрак';
            }),
            onOpen: _openRecipeDetail,
          ),
          const SizedBox(height: 18),

          // Карусель «🍳 Высокобелковый»
          _RecipeHorizontalSection(
            emoji: '🍳',
            title: 'Высокобелковый',
            recipes: RecipesDatabase.filter(categoryTag: 'Высокобелковый'),
            state: s,
            surface: surface,
            border: border,
            secondary: secondary,
            onMore: () => setState(() {
              _selectedBucket = null;
              _selectedCategory = 'Высокобелковый';
            }),
            onOpen: _openRecipeDetail,
          ),
        ],
      ],
    );
  }
}

class _OutlineSegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Color surface;
  final Color border;
  final VoidCallback onTap;

  const _OutlineSegmentButton({
    required this.label,
    required this.selected,
    required this.accent,
    required this.surface,
    required this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent.withAlpha(24) : surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? accent : border,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: selected ? accent : null,
          ),
        ),
      ),
    );
  }
}

class _RecipeHeroCard extends StatelessWidget {
  final RecipeItem recipe;
  final bool isFavorite;
  final Color surface;
  final Color border;
  final Color secondary;
  final VoidCallback onTap;
  final VoidCallback onToggleFav;

  const _RecipeHeroCard({
    required this.recipe,
    required this.isFavorite,
    required this.surface,
    required this.border,
    required this.secondary,
    required this.onTap,
    required this.onToggleFav,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.network(
                    recipe.imageUrl,
                    fit: BoxFit.cover,
                    cacheWidth: 720,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.darkSurfaceElevated,
                      alignment: Alignment.center,
                      child: Text(
                        recipe.emoji,
                        style: const TextStyle(fontSize: 52),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: onToggleFav,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(125),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFavorite
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: isFavorite ? AppColors.morningAmber : Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(155),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Б ${recipe.protein.round()}г • Ж ${recipe.fat.round()}г • У ${recipe.carbs.round()}г',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${recipe.kcal} ккал   ${recipe.cookMinutes} мин.',
                    style: TextStyle(
                      fontSize: 13,
                      color: secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeHorizontalSection extends StatelessWidget {
  final String emoji;
  final String title;
  final List<RecipeItem> recipes;
  final AppState state;
  final Color surface;
  final Color border;
  final Color secondary;
  final VoidCallback onMore;
  final ValueChanged<RecipeItem> onOpen;

  const _RecipeHorizontalSection({
    required this.emoji,
    required this.title,
    required this.recipes,
    required this.state,
    required this.surface,
    required this.border,
    required this.secondary,
    required this.onMore,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    if (recipes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            TextButton(
              onPressed: onMore,
              child: const Text(
                'Больше',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 208,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recipes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (ctx, idx) {
              final r = recipes[idx];
              final fav = state.isRecipeFavorite(r.id);
              return SizedBox(
                width: 210,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onOpen(r),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          children: [
                            SizedBox(
                              height: 126,
                              width: double.infinity,
                              child: Image.network(
                                r.imageUrl,
                                fit: BoxFit.cover,
                                cacheWidth: 420,
                                errorBuilder: (_, _, _) => Container(
                                  color: AppColors.darkSurfaceElevated,
                                  alignment: Alignment.center,
                                  child: Text(
                                    r.emoji,
                                    style: const TextStyle(fontSize: 36),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(99),
                                onTap: () => state.toggleFavoriteRecipe(r.id),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withAlpha(125),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    fav
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: fav
                                        ? AppColors.morningAmber
                                        : Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${r.kcal} ккал • ${r.cookMinutes} мин.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecipeCompactRowCard extends StatelessWidget {
  final RecipeItem recipe;
  final bool isFavorite;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color secondary;
  final VoidCallback onTap;
  final VoidCallback onToggleFav;

  const _RecipeCompactRowCard({
    required this.recipe,
    required this.isFavorite,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.secondary,
    required this.onTap,
    required this.onToggleFav,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 72,
                height: 72,
                child: Image.network(
                  recipe.imageUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                  errorBuilder: (_, _, _) => Container(
                    color: elevated,
                    alignment: Alignment.center,
                    child: Text(recipe.emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${recipe.kcal} ккал • ${recipe.cookMinutes} мин • Б ${recipe.protein.round()}г',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onToggleFav,
              icon: Icon(
                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isFavorite ? AppColors.morningAmber : secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeDetailSheet extends StatefulWidget {
  final AppState state;
  final RecipeItem recipe;

  const _RecipeDetailSheet({
    required this.state,
    required this.recipe,
  });

  @override
  State<_RecipeDetailSheet> createState() => _RecipeDetailSheetState();
}

class _RecipeDetailSheetState extends State<_RecipeDetailSheet> {
  double _portions = 1.0;
  late MealType _meal = widget.recipe.defaultMeal;

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    final kcal = (r.kcal * _portions).round();
    final p = r.protein * _portions;
    final f = r.fat * _portions;
    final c = r.carbs * _portions;
    final isFav = widget.state.isRecipeFavorite(r.id);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      builder: (ctx, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: border)),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: secondary.withAlpha(110),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.network(
                      r.imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      errorBuilder: (_, _, _) => Container(
                        color: elevated,
                        alignment: Alignment.center,
                        child: Text(r.emoji, style: const TextStyle(fontSize: 54)),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withAlpha(140),
                      ),
                      onPressed: () {
                        widget.state.toggleFavoriteRecipe(r.id);
                        setState(() {});
                      },
                      icon: Icon(
                        isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: isFav ? AppColors.morningAmber : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              r.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              '⏱️ ${r.cookMinutes} мин • ${r.tags.join(' • ')}',
              style: TextStyle(
                fontSize: 12.5,
                color: secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              r.description,
              style: TextStyle(fontSize: 13.5, color: secondary, height: 1.4),
            ),
            const SizedBox(height: 14),

            // КБЖУ карточка
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MacroStat(label: 'Ккал', val: '$kcal', color: accent),
                  _MacroStat(
                    label: 'Белки',
                    val: '${p.toStringAsFixed(1)} г',
                    color: AppColors.xpBlue,
                  ),
                  _MacroStat(
                    label: 'Жиры',
                    val: '${f.toStringAsFixed(1)} г',
                    color: AppColors.morningAmber,
                  ),
                  _MacroStat(
                    label: 'Углеводы',
                    val: '${c.toStringAsFixed(1)} г',
                    color: AppColors.impulsePurple,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Порции
            Row(
              children: [
                const Text(
                  'Порция:',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 10),
                for (final mult in [0.5, 1.0, 1.5, 2.0]) ...[
                  ChoiceChip(
                    label: Text(
                      '${mult == mult.roundToDouble() ? mult.round() : mult}×',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _portions == mult
                            ? (isDark ? AppColors.darkBg : Colors.white)
                            : null,
                      ),
                    ),
                    selected: _portions == mult,
                    selectedColor: accent,
                    onSelected: (_) => setState(() => _portions = mult),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 10),

            // Куда записать
            Wrap(
              spacing: 8,
              children: MealType.values.map((m) {
                final active = m == _meal;
                return ChoiceChip(
                  label: Text(
                    '${m.emoji} ${m.title}',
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
                  onSelected: (_) => setState(() => _meal = m),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Ингредиенты + Список покупок
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ингредиенты',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    widget.state.addRecipeIngredientsToShoppingList(r);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('🛒 Ингредиенты добавлены в список покупок!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_basket_outlined, size: 17),
                  label: const Text(
                    'В список покупок',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final ing in r.ingredients)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 16, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ing,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),

            // Пошаговый рецепт
            const Text(
              'Приготовление',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < r.steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withAlpha(34),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.steps[i],
                        style: const TextStyle(fontSize: 13.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Кнопка 1-тап записи в дневник
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final food = r.toFoodItem(portionMultiplier: _portions);
                  widget.state.addFoodLog(food, food.defaultGrams, _meal);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${r.emoji} ${r.title} ($kcal ккал) добавлено в ${_meal.title}!',
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: isDark ? AppColors.darkBg : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.add_task_rounded),
                label: Text(
                  'Добавить в дневник ($kcal ккал)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroStat extends StatelessWidget {
  final String label;
  final String val;
  final Color color;

  const _MacroStat({
    required this.label,
    required this.val,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _ShoppingListSheet extends StatefulWidget {
  final AppState state;

  const _ShoppingListSheet({required this.state});

  @override
  State<_ShoppingListSheet> createState() => _ShoppingListSheetState();
}

class _ShoppingListSheetState extends State<_ShoppingListSheet> {
  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: secondary.withAlpha(110),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  '🛒 Список покупок',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
              ),
              if (s.checkedShoppingItems.isNotEmpty)
                TextButton(
                  onPressed: () {
                    s.clearCheckedShoppingItems();
                    setState(() {});
                  },
                  child: const Text('Очистить купленное'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (s.shoppingListItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'Пока пусто. Открой любой рецепт и нажми «В список покупок»!',
                textAlign: TextAlign.center,
                style: TextStyle(color: secondary, fontWeight: FontWeight.w600),
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: s.shoppingListItems.length,
                itemBuilder: (ctx, idx) {
                  final item = s.shoppingListItems[idx];
                  final checked = s.checkedShoppingItems.contains(item);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: (_) {
                      s.toggleShoppingItem(item);
                      setState(() {});
                    },
                    title: Text(
                      item,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration:
                            checked ? TextDecoration.lineThrough : null,
                        color: checked ? secondary : null,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// ВКЛАДКА «ГОЛОДАНИЕ» (Интервальное голодание 16:8 / 14:10 / 18:6 / 20:4 / 12:12)
// =============================================================================

class FastingTabView extends StatefulWidget {
  final AppState state;

  const FastingTabView({super.key, required this.state});

  @override
  State<FastingTabView> createState() => _FastingTabViewState();
}

class _FastingTabViewState extends State<FastingTabView> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  void _syncTicker() {
    _tick?.cancel();
    if (widget.state.isFastingActive) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(covariant FastingTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.isFastingActive && _tick == null) {
      _syncTicker();
    } else if (!widget.state.isFastingActive && _tick != null) {
      _tick?.cancel();
      _tick = null;
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final sec = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1F5F9);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accent = isDark ? AppColors.primaryLime : const Color(0xFF0D9488);

    final plan = s.currentFastingPlan;
    final active = s.isFastingActive;
    final elapsed = s.fastingElapsed;
    final target = s.fastingTargetDuration;
    final remaining = target - elapsed;
    final stage = s.currentFastingStage;
    final progress = s.fastingProgress;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        // Шапка
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Интервальное голодание',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Таймер жиросжигания и аутофагии',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondaryDark),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: border),
              ),
              child: Text(
                '🏆 ${s.completedFastsCount} заверш.',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Главная карточка с живым кольцевым таймером
        RepaintBoundary(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: active ? accent.withAlpha(140) : border,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (active ? accent : AppColors.xpBlue).withAlpha(28),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    active
                        ? '${stage.emoji} Фаза: ${stage.title}'
                        : '${plan.emoji} План ${plan.name} (${plan.fastHours}ч / ${plan.eatHours}ч)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active ? accent : AppColors.xpBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: 196,
                  height: 196,
                  child: CustomPaint(
                    painter: _FastingArcPainter(
                      progress: progress,
                      trackColor: elevated,
                      fillColor: active ? accent : AppColors.xpBlue,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            active ? 'Прошло' : 'Готов к старту',
                            style: TextStyle(
                              fontSize: 12,
                              color: secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            active
                                ? _formatDuration(elapsed)
                                : '${plan.fastHours}:00:00',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            active
                                ? (remaining.isNegative
                                    ? '🎉 Цель ${plan.fastHours} ч выполнена!'
                                    : 'Осталось ${_formatDuration(remaining)}')
                                : 'Окно питания: ${plan.eatHours} ч',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      if (active) {
                        final reached = s.stopFasting();
                        _syncTicker();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              reached
                                  ? '🔥 Отлично! Интервал ${plan.name} выполнен (+25 XP)!'
                                  : '⏱️ Голодание завершено и записано.',
                            ),
                          ),
                        );
                      } else {
                        s.startFasting();
                        _syncTicker();
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          active ? AppColors.streakCoral : accent,
                      foregroundColor:
                          active ? Colors.white : (isDark ? AppColors.darkBg : Colors.white),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: Icon(
                      active ? Icons.stop_circle_outlined : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      active ? 'Завершить голодание' : 'Начать голодание (${plan.fastHours} ч)',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                if (!active) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final h in [2, 6, 12])
                        ActionChip(
                          label: Text(
                            'Уже не ем $h ч',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () {
                            s.startFasting(startedHoursAgo: h);
                            _syncTicker();
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Выбор плана
        const Text(
          'Выберите план голодания',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: FastingCatalog.plans.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (ctx, idx) {
              final p = FastingCatalog.plans[idx];
              final selected = p.id == plan.id;
              return SizedBox(
                width: 175,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    s.setFastingPlan(p.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected ? accent.withAlpha(24) : surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected ? accent : border,
                        width: selected ? 1.8 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(p.emoji, style: const TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.subtitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: secondary,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // 4 стадии метаболизма тела
        const Text(
          'Что происходит в организме',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        for (final st in FastingCatalog.stages) ...[
          Builder(builder: (context) {
            final isCurrent = active && stage.title == st.title;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: isCurrent ? accent.withAlpha(20) : surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isCurrent ? accent : border,
                  width: isCurrent ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(st.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                st.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: elevated,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                st.hourRange,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isCurrent ? accent : secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          st.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: secondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _FastingArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color fillColor;

  _FastingArcPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 10;
    const stroke = 12.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    // Открытая снизу дуга (как в YAZIO!)
    const startAngle = math.pi * 0.72;
    const totalSweep = math.pi * 1.56;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    final fillSweep = totalSweep * progress.clamp(0.0, 1.0);
    if (fillSweep > 0.01) {
      canvas.drawArc(rect, startAngle, fillSweep, false, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FastingArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor;
}
