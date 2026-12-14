// Модели для YAZIO-функций Kineto: Рецепты, Интервальное голодание,
// Штрих-коды Казахстана/СНГ, ИИ-сканер блюд и Дневник самочувствия.

import 'nutrition_models.dart';

class RecipeItem {
  final String id;
  final String title;
  final String category; // Завтрак, Обед, Ужин, Салат, Перекус
  final List<String> tags; // Веганский, Высокобелковый, Низкоуглеводный, Мало жира, Салат, Завтрак, Обед, Ужин
  final MealType defaultMeal;
  final int kcal;
  final double protein;
  final double fat;
  final double carbs;
  final int cookMinutes;
  final int servings;
  final String imageUrl;
  final String emoji;
  final bool isRecipeOfDay;
  final String description;
  final List<String> ingredients;
  final List<String> steps;

  const RecipeItem({
    required this.id,
    required this.title,
    required this.category,
    required this.tags,
    required this.defaultMeal,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.cookMinutes,
    this.servings = 1,
    required this.imageUrl,
    required this.emoji,
    this.isRecipeOfDay = false,
    required this.description,
    required this.ingredients,
    required this.steps,
  });

  /// Преобразует рецепт в FoodItem для 1-тап добавления в дневник питания
  FoodItem toFoodItem({double portionMultiplier = 1.0}) {
    final grams = (250 * portionMultiplier).roundToDouble();
    final factor = 100.0 / grams;
    return FoodItem(
      id: 'rec_$id',
      name: title,
      category: 'Рецепты ($category)',
      emoji: emoji,
      kcalPer100: kcal * portionMultiplier * factor,
      proteinPer100: protein * portionMultiplier * factor,
      fatPer100: fat * portionMultiplier * factor,
      carbsPer100: carbs * portionMultiplier * factor,
      defaultGrams: grams,
      servingLabel: '1 порция (${grams.round()} г)',
      keywords: tags.join(' ').toLowerCase(),
    );
  }
}

class KcalRangeBucket {
  final String id;
  final String label;
  final int minKcal;
  final int maxKcal;
  final String emoji;

  const KcalRangeBucket({
    required this.id,
    required this.label,
    required this.minKcal,
    required this.maxKcal,
    required this.emoji,
  });

  bool matches(int kcal) => kcal >= minKcal && kcal <= maxKcal;
}

class RecipeCategoryChip {
  final String id;
  final String label;
  final String emoji;

  const RecipeCategoryChip({
    required this.id,
    required this.label,
    required this.emoji,
  });
}

class BarcodeProduct {
  final String code;
  final String brand;
  final FoodItem food;

  const BarcodeProduct({
    required this.code,
    required this.brand,
    required this.food,
  });
}

class AiCameraMealPreset {
  final String id;
  final String detectedLabel;
  final String emoji;
  final int confidencePct;
  final double estimatedGrams;
  final String imageUrl;
  final List<String> detectedComponents;
  final FoodItem food;

  const AiCameraMealPreset({
    required this.id,
    required this.detectedLabel,
    required this.emoji,
    required this.confidencePct,
    required this.estimatedGrams,
    required this.imageUrl,
    required this.detectedComponents,
    required this.food,
  });
}

class FastingPlan {
  final String id;
  final String name;
  final int fastHours;
  final int eatHours;
  final String difficulty;
  final String subtitle;
  final String emoji;

  const FastingPlan({
    required this.id,
    required this.name,
    required this.fastHours,
    required this.eatHours,
    required this.difficulty,
    required this.subtitle,
    required this.emoji,
  });
}

class FastingStage {
  final String title;
  final String hourRange;
  final String description;
  final String emoji;
  final double minHours;

  const FastingStage({
    required this.title,
    required this.hourRange,
    required this.description,
    required this.emoji,
    required this.minHours,
  });
}

class DailyMoodNote {
  final String id;
  final String dateKey;
  final String moodEmoji;
  final String moodLabel;
  final String text;
  final List<String> tags;
  final String timeLabel;

  const DailyMoodNote({
    required this.id,
    required this.dateKey,
    required this.moodEmoji,
    required this.moodLabel,
    required this.text,
    this.tags = const [],
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'moodEmoji': moodEmoji,
        'moodLabel': moodLabel,
        'text': text,
        'tags': tags,
        'timeLabel': timeLabel,
      };

  factory DailyMoodNote.fromJson(Map<String, dynamic> j) => DailyMoodNote(
        id: j['id']?.toString() ?? 'note_0',
        dateKey: j['dateKey']?.toString() ?? '',
        moodEmoji: j['moodEmoji']?.toString() ?? '☀️',
        moodLabel: j['moodLabel']?.toString() ?? 'Хорошо',
        text: j['text']?.toString() ?? '',
        tags: (j['tags'] as List? ?? []).map((e) => e.toString()).toList(),
        timeLabel: j['timeLabel']?.toString() ?? '',
      );
}

class RecipesDatabase {
  static const List<RecipeCategoryChip> popularCategories = [
    RecipeCategoryChip(id: 'Завтрак', label: 'Завтрак', emoji: '☕'),
    RecipeCategoryChip(id: 'Обед', label: 'Обед', emoji: '🍲'),
    RecipeCategoryChip(id: 'Ужин', label: 'Ужин', emoji: '🥗'),
    RecipeCategoryChip(id: 'Веганский', label: 'Веганский', emoji: '🌱'),
    RecipeCategoryChip(id: 'Высокобелковый', label: 'Высокобелковый', emoji: '🍳'),
    RecipeCategoryChip(id: 'Низкоуглеводный', label: 'Низкоуглеводный', emoji: '🥜'),
    RecipeCategoryChip(id: 'Мало жира', label: 'Мало жира', emoji: '🥒'),
    RecipeCategoryChip(id: 'Салат', label: 'Салат', emoji: '🥬'),
  ];

  static const List<KcalRangeBucket> kcalBuckets = [
    KcalRangeBucket(
      id: '50_100',
      label: '50-100 ккал',
      minKcal: 50,
      maxKcal: 100,
      emoji: '🍉',
    ),
    KcalRangeBucket(
      id: '200_300',
      label: '200-300 ккал',
      minKcal: 200,
      maxKcal: 300,
      emoji: '🥯',
    ),
    KcalRangeBucket(
      id: '400_500',
      label: '400-500 ккал',
      minKcal: 400,
      maxKcal: 500,
      emoji: '🍛',
    ),
    KcalRangeBucket(
      id: '100_200',
      label: '100-200 ккал',
      minKcal: 100,
      maxKcal: 200,
      emoji: '🥪',
    ),
    KcalRangeBucket(
      id: '300_400',
      label: '300-400 ккал',
      minKcal: 300,
      maxKcal: 400,
      emoji: '🥞',
    ),
    KcalRangeBucket(
      id: '500_600',
      label: '500-600 ккал',
      minKcal: 500,
      maxKcal: 600,
      emoji: '🍱',
    ),
  ];

  static const List<RecipeItem> recipes = [
    // --- РЕЦЕПТЫ ДНЯ (как на скринах YAZIO) ---
    RecipeItem(
      id: 'rec_goulash',
      title: 'Простой гуляш из говядины с картофелем',
      category: 'Обед',
      tags: ['Обед', 'Ужин', 'Высокобелковый'],
      defaultMeal: MealType.lunch,
      kcal: 527,
      protein: 42,
      fat: 18,
      carbs: 48,
      cookMinutes: 110,
      emoji: '🍲',
      isRecipeOfDay: true,
      imageUrl:
          'https://images.unsplash.com/photo-1534939561126-855b8675edd7?auto=format&fit=crop&w=900&q=80',
      description:
          'Насыщенный домашний гуляш из постной говядины с паприкой, томатной основой и мягким картофелем. Отлично восстанавливает силы после тяжёлой тренировки.',
      ingredients: [
        'Говядина нежирная — 220 г',
        'Картофель — 180 г',
        'Лук репчатый — 80 г',
        'Томатная паста — 25 г',
        'Паприка сладкая, чеснок, бульон 300 мл',
      ],
      steps: [
        'Нарежь говядину кубиками 2×2 см и слегка обжарь с луком до золотистости.',
        'Добавь паприку, томатную пасту и залей горячим бульоном.',
        'Туши на слабом огне 75 минут под крышкой.',
        'Добавь кубики картофеля и томи ещё 30 минут до густого соуса.',
      ],
    ),
    RecipeItem(
      id: 'rec_honey_mustard_chicken',
      title: 'Курица в медово-горчичном маринаде с брокколи',
      category: 'Обед',
      tags: ['Обед', 'Ужин', 'Высокобелковый', 'Низкоуглеводный', 'Мало жира'],
      defaultMeal: MealType.lunch,
      kcal: 460,
      protein: 49,
      fat: 14,
      carbs: 32,
      cookMinutes: 23,
      emoji: '🍗',
      isRecipeOfDay: true,
      imageUrl:
          'https://images.unsplash.com/photo-1532550907401-a500c9a57435?auto=format&fit=crop&w=900&q=80',
      description:
          'Сочное куриное филе в сливочно-горчичном соусе с зернистой горчицей и хрустящей брокколи на пару. Топ-рецепт для сушки и набора сухой массы.',
      ingredients: [
        'Куриное филе — 220 г',
        'Брокколи свежая — 180 г',
        'Греческий йогурт 2% — 50 г',
        'Зернистая горчица — 15 г',
        'Мёд натуральный — 10 г, розовый перец',
      ],
      steps: [
        'Смешай йогурт, зернистую горчицу, мёд, соль и перец.',
        'Замаринуй филе на 10 минут и запеки при 195°C ровно 18 минут.',
        'Бланшируй брокколи 4 минуты в подсоленной воде.',
        'Подавай тёплым, полив остатком сливочного маринада.',
      ],
    ),
    // --- САЛАТЫ ---
    RecipeItem(
      id: 'rec_greek_salad',
      title: 'Классический греческий салат с фетой и оливками',
      category: 'Салат',
      tags: ['Салат', 'Ужин', 'Низкоуглеводный'],
      defaultMeal: MealType.dinner,
      kcal: 265,
      protein: 11,
      fat: 19,
      carbs: 13,
      cookMinutes: 10,
      emoji: '🥗',
      imageUrl:
          'https://images.unsplash.com/photo-1540189549336-e6e99c3679fe?auto=format&fit=crop&w=900&q=80',
      description:
          'Свежие хрустящие огурцы, сладкие томаты черри, греческий сыр фета, оливки и ароматный орегано с каплей оливкового масла.',
      ingredients: [
        'Огурцы свежие — 120 г',
        'Помидоры черри — 120 г',
        'Сыр фета — 60 г',
        'Оливки зелёные — 30 г',
        'Оливковое масло Extra Virgin — 10 г, орегано',
      ],
      steps: [
        'Нарежь огурцы крупными дольками, черри — пополам.',
        'Добавь кубики феты и оливки без косточек.',
        'Заправь оливковым маслом, лимонным соком и орегано.',
      ],
    ),
    RecipeItem(
      id: 'rec_tuna_salad',
      title: 'Белковый салат с тунцом, черри и оливками',
      category: 'Салат',
      tags: ['Салат', 'Ужин', 'Высокобелковый', 'Низкоуглеводный', 'Мало жира'],
      defaultMeal: MealType.dinner,
      kcal: 245,
      protein: 32,
      fat: 9,
      carbs: 8,
      cookMinutes: 8,
      emoji: '🐟',
      imageUrl:
          'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=80',
      description:
          'Лёгкий и ультрабелковый ужин за 8 минут: тунец в собственном соку, спелые черри, оливки и свежий тимьян.',
      ingredients: [
        'Тунец в собственном соку — 130 г',
        'Помидоры черри — 100 г',
        'Оливки — 25 г',
        'Микс салатных листьев — 60 г',
        'Оливковое масло — 6 г, лимонный сок',
      ],
      steps: [
        'Слей жидкость с тунца и раздели рыбу вилкой на крупные кусочки.',
        'Выложи зелень, половинки черри и оливки.',
        'Сбрызни лимонным соком, маслом и посыпь свежемолотым перцем.',
      ],
    ),
    // --- ЗАВТРАКИ ---
    RecipeItem(
      id: 'rec_pita_omelet',
      title: 'Цельнозерновая пита с омлетом и индейкой',
      category: 'Завтрак',
      tags: ['Завтрак', 'Высокобелковый', 'Мало жира'],
      defaultMeal: MealType.breakfast,
      kcal: 385,
      protein: 29,
      fat: 12,
      carbs: 39,
      cookMinutes: 12,
      emoji: '🫓',
      isRecipeOfDay: true,
      imageUrl:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=900&q=80',
      description:
          'Тёплый хрустящий кармашек из цельнозерновой питы с воздушным скрэмблом и ломтиками нежной филейной индейки.',
      ingredients: [
        'Пита цельнозерновая — 1 шт (65 г)',
        'Яйца куриные — 2 шт',
        'Филе индейки запечённое — 60 г',
        'Свежая зелень, щепотка куркумы и соли',
      ],
      steps: [
        'Взбей яйца с щепоткой соли и приготовь мягкий скрэмбл на антипригарной сковороде.',
        'Слегка прогрей питу и разрежь пополам, раскрыв кармашки.',
        'Наполни питу ломтиками индейки и горячим скрэмблом.',
      ],
    ),
    RecipeItem(
      id: 'rec_shakshuka_spinach',
      title: 'Скрэмбл со шпинатом, томатами и фетой',
      category: 'Завтрак',
      tags: ['Завтрак', 'Высокобелковый', 'Низкоуглеводный'],
      defaultMeal: MealType.breakfast,
      kcal: 280,
      protein: 22,
      fat: 17,
      carbs: 9,
      cookMinutes: 10,
      emoji: '🍳',
      imageUrl:
          'https://images.unsplash.com/photo-1510693206972-df098062cb71?auto=format&fit=crop&w=900&q=80',
      description:
          'Быстрый белковый завтрак в одной сковороде с молодым шпинатом и сладкими томатами — минимум углеводов и максимум энергии.',
      ingredients: [
        'Яйца куриные — 3 шт',
        'Шпинат свежий — 50 г',
        'Помидор — 80 г',
        'Сыр фета — 20 г, оливковое масло 5 г',
      ],
      steps: [
        'Припусти шпинат и нарезанный томат 2 минуты на разогретой сковороде.',
        'Влей взбитые яйца, помешивай лопаткой до кремовой текстуры.',
        'Посыпь крошкой феты и сразу подавай.',
      ],
    ),
    RecipeItem(
      id: 'rec_oatmeal_peanut_banana',
      title: 'Протеиновая овсянка с бананом и арахисовой пастой',
      category: 'Завтрак',
      tags: ['Завтрак', 'Веганский', 'Высокобелковый'],
      defaultMeal: MealType.breakfast,
      kcal: 425,
      protein: 24,
      fat: 13,
      carbs: 54,
      cookMinutes: 8,
      emoji: '🥣',
      imageUrl:
          'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?auto=format&fit=crop&w=900&q=80',
      description:
          'Идеальное топливо перед утренней тренировкой: медленные углеводы, нежный банан и ложечка натуральной арахисовой пасты.',
      ingredients: [
        'Овсяные хлопья долгой варки — 60 г',
        'Молоко или овсяное молоко — 200 мл',
        'Банан — 90 г',
        'Арахисовая паста — 15 г, ванильный протеин 15 г',
      ],
      steps: [
        'Свари хлопья на молоке 6–7 минут до мягкости.',
        'Сними с огня, вмешай протеин и выложи кружочки банана.',
        'Полей арахисовой пастой и посыпь корицей.',
      ],
    ),
    RecipeItem(
      id: 'rec_cottage_pancakes',
      title: 'ПП-сырники в духовке с ягодным соусом',
      category: 'Завтрак',
      tags: ['Завтрак', 'Высокобелковый', 'Мало жира'],
      defaultMeal: MealType.breakfast,
      kcal: 315,
      protein: 31,
      fat: 7,
      carbs: 32,
      cookMinutes: 20,
      emoji: '🥞',
      imageUrl:
          'https://images.unsplash.com/photo-1528207776546-365bb710ee93?auto=format&fit=crop&w=900&q=80',
      description:
          'Нежные творожные сырники без капли масла при жарке — много казеинового белка и насыщение на 4 часа.',
      ingredients: [
        'Творог 5% — 180 г',
        'Яйцо — 1 шт',
        'Рисовая мука — 25 г',
        'Ягоды свежие — 60 г, ванилин',
      ],
      steps: [
        'Разомни творог с яйцом и рисовой мукой до однородной массы.',
        'Сформируй 4 ровные шайбы и выложи на пергамент.',
        'Запекай 16 минут при 180°C до румяной корочки.',
      ],
    ),
    // --- НИЗКОКАЛОРИЙНЫЕ 50–100 и 100–200 ккал ---
    RecipeItem(
      id: 'rec_watermelon_mint',
      title: 'Освежающий арбузно-огуречный микс с мятой',
      category: 'Перекус',
      tags: ['Веганский', 'Мало жира', 'Салат'],
      defaultMeal: MealType.snack,
      kcal: 82,
      protein: 2,
      fat: 0.5,
      carbs: 18,
      cookMinutes: 5,
      emoji: '🍉',
      imageUrl:
          'https://images.unsplash.com/photo-1563114773-84221bd62daa?auto=format&fit=crop&w=900&q=80',
      description:
          'Супергидратация в жаркий день и после кардио: всего 82 ккал и +210 мл воды из пищи.',
      ingredients: [
        'Арбуз без косточек — 200 г',
        'Свежий огурец — 70 г',
        'Свежая мята, сок четверти лайма',
      ],
      steps: [
        'Нарежь арбуз и огурец одинаковыми кубиками.',
        'Добавь листья мяты и полей свежим соком лайма.',
      ],
    ),
    RecipeItem(
      id: 'rec_cucumber_celery_dip',
      title: 'Хрустящие овощные палочки с йогуртовым дипом',
      category: 'Перекус',
      tags: ['Мало жира', 'Низкоуглеводный', 'Салат'],
      defaultMeal: MealType.snack,
      kcal: 94,
      protein: 9,
      fat: 2,
      carbs: 10,
      cookMinutes: 5,
      emoji: '🥒',
      imageUrl:
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=900&q=80',
      description:
          'Идеальный перекус до 100 ккал с греческим йогуртом, укропом и чесноком.',
      ingredients: [
        'Огурец — 100 г',
        'Морковь молодая — 70 г',
        'Греческий йогурт 2% — 80 г',
        'Укроп, чеснок, лимонный сок',
      ],
      steps: [
        'Нарежь овощи тонкими брусочками.',
        'Смешай йогурт с мелко нарезанным укропом и щепоткой соли.',
      ],
    ),
    RecipeItem(
      id: 'rec_avocado_egg_toast',
      title: 'Тост с яйцом пашот и творожным сыром',
      category: 'Перекус',
      tags: ['Завтрак', 'Высокобелковый'],
      defaultMeal: MealType.snack,
      kcal: 185,
      protein: 13,
      fat: 8,
      carbs: 16,
      cookMinutes: 7,
      emoji: '🥪',
      imageUrl:
          'https://images.unsplash.com/photo-1525351326368-efbb5cb6812d?auto=format&fit=crop&w=900&q=80',
      description:
          'Лёгкий сбалансированный тост на ржаном хлебце с мягким яйцом пашот и зеленью.',
      ingredients: [
        'Цельнозерновой тост — 35 г',
        'Яйцо куриное — 1 шт',
        'Творожный сыр лёгкий — 20 г',
        'Руккола и молотый чёрный перец',
      ],
      steps: [
        'Подсуши хлеб в тостере и намажь творожный сыр.',
        'Отвари яйцо пашот 3 минуты и выложи сверху с рукколой.',
      ],
    ),
    RecipeItem(
      id: 'rec_chia_berry_cup',
      title: 'Чиа-пудинг с ягодами на миндальном молоке',
      category: 'Перекус',
      tags: ['Веганский', 'Завтрак', 'Мало жира'],
      defaultMeal: MealType.snack,
      kcal: 168,
      protein: 6,
      fat: 7,
      carbs: 20,
      cookMinutes: 5,
      emoji: '🫐',
      imageUrl:
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=900&q=80',
      description:
          'Омега-3, клетчатка и антиоксиданты в лёгком десерте без рафинированного сахара.',
      ingredients: [
        'Семена чиа — 20 г',
        'Миндальное молоко без сахара — 160 мл',
        'Черника / малина — 60 г, капля стевии',
      ],
      steps: [
        'Смешай чиа с миндальным молоком и оставь набухать в холодильнике.',
        'Укрась свежими ягодами перед подачей.',
      ],
    ),
    // --- ОБЕДЫ И УЖИНЫ (300–600 ккал) ---
    RecipeItem(
      id: 'rec_salmon_quinoa_bowl',
      title: 'Боул с запечённым лососем, киноа и авокадо',
      category: 'Обед',
      tags: ['Обед', 'Ужин', 'Высокобелковый'],
      defaultMeal: MealType.lunch,
      kcal: 548,
      protein: 38,
      fat: 24,
      carbs: 44,
      cookMinutes: 25,
      emoji: '🍱',
      imageUrl:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=900&q=80',
      description:
          'Чемпионский боул с полезными Омега-3 жирами, полным аминокислотным профилем киноа и свежим огурцом.',
      ingredients: [
        'Филе лосося — 150 г',
        'Киноа отварная — 140 г',
        'Авокадо — 50 г',
        'Огурец — 70 г, соевый соус 10 мл, кунжут',
      ],
      steps: [
        'Запеки лосось при 190°C 15 минут с лимоном и солью.',
        'Выложи в миску киноа, дольки авокадо, огурец и тёплый лосось.',
        'Посыпь кунжутом и сбрызни соевым соусом.',
      ],
    ),
    RecipeItem(
      id: 'rec_kz_light_besh',
      title: 'Фитнес-сорпа с кониной и овощами (по-казахски)',
      category: 'Обед',
      tags: ['Обед', 'Высокобелковый', 'Низкоуглеводный', 'Мало жира'],
      defaultMeal: MealType.lunch,
      kcal: 365,
      protein: 39,
      fat: 12,
      carbs: 24,
      cookMinutes: 65,
      emoji: '🥣',
      imageUrl:
          'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=900&q=80',
      description:
          'Чистый прозрачный бульон с постной кониной, морковью, картофелем и зеленью — традиционный вкус Казахстана в идеальных макросах.',
      ingredients: [
        'Конина постная (вырезка) — 180 г',
        'Картофель — 100 г',
        'Морковь — 60 г, лук — 50 г',
        'Укроп, петрушка, лавровый лист',
      ],
      steps: [
        'Отвари конину 50 минут на тихом огне, снимая пену для прозрачности.',
        'Добавь крупно нарезанные овощи и вари ещё 15 минут.',
        'Подавай горячей с обилием свежей зелени.',
      ],
    ),
    RecipeItem(
      id: 'rec_tofu_stirfry',
      title: 'Веганский вок с тофу, брокколи и грибами',
      category: 'Ужин',
      tags: ['Ужин', 'Обед', 'Веганский', 'Низкоуглеводный', 'Мало жира'],
      defaultMeal: MealType.dinner,
      kcal: 330,
      protein: 22,
      fat: 11,
      carbs: 34,
      cookMinutes: 18,
      emoji: '🥦',
      imageUrl:
          'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=900&q=80',
      description:
          'Ароматный растительный вок с имбирём, чесноком и обжаренным тофу — 22 г чистого белка без мяса.',
      ingredients: [
        'Тофу плотный — 150 г',
        'Брокколи и болгарский перец — 180 г',
        'Шампиньоны — 80 г',
        'Соевый соус, имбирь, кунжутное масло 5 г',
      ],
      steps: [
        'Обсуши тофу и обжарь кубиками на сильном огне 4 минуты.',
        'Добавь грибы и овощи, готовь 6 минут, помешивая.',
        'Влей соевый соус с тёртым имбирём и прогрей ещё 2 минуты.',
      ],
    ),
    RecipeItem(
      id: 'rec_turkey_buckwheat',
      title: 'Индейка терияки с гречкой и стручковой фасолью',
      category: 'Обед',
      tags: ['Обед', 'Высокобелковый', 'Мало жира'],
      defaultMeal: MealType.lunch,
      kcal: 445,
      protein: 44,
      fat: 8,
      carbs: 48,
      cookMinutes: 22,
      emoji: '🍛',
      imageUrl:
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=900&q=80',
      description:
          'Классика спортивного питания в ресторанной подаче: сочная грудка индейки, рассыпчатая гречка и хрустящая зелёная фасоль.',
      ingredients: [
        'Филе индейки — 190 г',
        'Гречка отварная — 160 г',
        'Стручковая фасоль — 100 г',
        'Соус терияки лайт — 20 г, кунжут',
      ],
      steps: [
        'Обжарь полоски индейки 7 минут на среднем огне.',
        'Добавь стручковую фасоль и соус терияки, потоми 4 минуты.',
        'Подавай с тёплой гречкой.',
      ],
    ),
    RecipeItem(
      id: 'rec_lentil_curry',
      title: 'Крем-карри из красной чечевицы со шпинатом',
      category: 'Обед',
      tags: ['Обед', 'Ужин', 'Веганский', 'Мало жира'],
      defaultMeal: MealType.lunch,
      kcal: 378,
      protein: 19,
      fat: 8,
      carbs: 56,
      cookMinutes: 25,
      emoji: '🌱',
      imageUrl:
          'https://images.unsplash.com/photo-1455619452474-d2be8b1e70cd?auto=format&fit=crop&w=900&q=80',
      description:
          'Пряное согревающее карри с растительным белком, куркумой и молодым шпинатом.',
      ingredients: [
        'Чечевица красная сухая — 80 г',
        'Томаты в собственном соку — 120 г',
        'Шпинат — 50 г',
        'Карри, куркума, кокосовое молоко лайт 50 мл',
      ],
      steps: [
        'Промой чечевицу и провари 12 минут со специями и томатами.',
        'Влей кокосовое молоко и добавь свежий шпинат за 2 минуты до готовности.',
      ],
    ),
    RecipeItem(
      id: 'rec_baked_cod_zucchini',
      title: 'Запечённая треска с цукини и лимонным перцем',
      category: 'Ужин',
      tags: ['Ужин', 'Высокобелковый', 'Низкоуглеводный', 'Мало жира'],
      defaultMeal: MealType.dinner,
      kcal: 255,
      protein: 37,
      fat: 6,
      carbs: 11,
      cookMinutes: 20,
      emoji: '🐟',
      imageUrl:
          'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=900&q=80',
      description:
          'Идеальный поздний ужин: легко усваивается перед сном, почти ноль жиров и 37 г чистого белка.',
      ingredients: [
        'Филе трески — 200 г',
        'Цукини — 160 г',
        'Лимон, чеснок, розмарин, оливковое масло 5 г',
      ],
      steps: [
        'Выложи треску и кружки цукини в форму для запекания.',
        'Сбрызни лимоном и маслом, запекай 18 минут при 190°C.',
      ],
    ),
    RecipeItem(
      id: 'rec_caesar_light',
      title: 'Фитнес-Цезарь с грудкой на гриле и йогуртовой заправкой',
      category: 'Салат',
      tags: ['Салат', 'Обед', 'Высокобелковый', 'Мало жира'],
      defaultMeal: MealType.lunch,
      kcal: 342,
      protein: 36,
      fat: 11,
      carbs: 23,
      cookMinutes: 15,
      emoji: '🥬',
      imageUrl:
          'https://images.unsplash.com/photo-1550304943-4f24f54ddde9?auto=format&fit=crop&w=900&q=80',
      description:
          'Любимый вкус Цезаря в 2 раза легче: заправка на греческом йогурте с пармезаном и дижонской горчицей.',
      ingredients: [
        'Куриная грудка гриль — 150 г',
        'Салат ромэн — 100 г, черри — 60 г',
        'Пармезан — 15 г, цельнозерновые сухарики — 20 г',
        'Йогурт 2% — 40 г + дижонская горчица + чеснок',
      ],
      steps: [
        'Обжарь куриную грудку на сковороде-гриль и нарежь ломтиками.',
        'Смешай соус из йогурта, горчицы, чеснока и части пармезана.',
        'Соедини листья ромэна, черри, курицу и сухарики.',
      ],
    ),
    RecipeItem(
      id: 'rec_beef_burrito_bowl',
      title: 'Стейк-боул с говядиной, рисом басмати и фасолью',
      category: 'Ужин',
      tags: ['Ужин', 'Обед', 'Высокобелковый'],
      defaultMeal: MealType.dinner,
      kcal: 565,
      protein: 45,
      fat: 16,
      carbs: 59,
      cookMinutes: 25,
      emoji: '🥩',
      imageUrl:
          'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=900&q=80',
      description:
          'Плотный послетренировочный ужин для набора мышечной массы и пополнения гликогена.',
      ingredients: [
        'Говяжий стейк (вырезка) — 180 г',
        'Рис басмати отварной — 150 г',
        'Красная фасоль — 70 г, кукуруза — 40 г',
        'Сальса из томатов и кинзы',
      ],
      steps: [
        'Обжарь стейк до прожарки medium по 3 минуты с каждой стороны, дай отдохнуть.',
        'Собери боул с рисом, фасолью, кукурузой и сальсой.',
        'Нарежь стейк тонкими ломтиками и выложи сверху.',
      ],
    ),
  ];

  static List<RecipeItem> filter({
    String query = '',
    String? categoryTag,
    KcalRangeBucket? kcalBucket,
    Set<String>? onlyIds,
  }) {
    final q = query.trim().toLowerCase();
    return recipes.where((r) {
      if (onlyIds != null && !onlyIds.contains(r.id)) return false;
      if (categoryTag != null &&
          categoryTag.isNotEmpty &&
          categoryTag != 'Все' &&
          !r.tags.contains(categoryTag) &&
          r.category != categoryTag) {
        return false;
      }
      if (kcalBucket != null && !kcalBucket.matches(r.kcal)) return false;
      if (q.isNotEmpty) {
        final matchTitle = r.title.toLowerCase().contains(q);
        final matchDesc = r.description.toLowerCase().contains(q);
        final matchTags = r.tags.any((t) => t.toLowerCase().contains(q));
        final matchIng = r.ingredients.any((i) => i.toLowerCase().contains(q));
        if (!matchTitle && !matchDesc && !matchTags && !matchIng) return false;
      }
      return true;
    }).toList();
  }
}

/// База популярных штрих-кодов Казахстана (487...) и СНГ для мгновенного сканера
class KzBarcodeDatabase {
  static const List<BarcodeProduct> products = [
    BarcodeProduct(
      code: '4870002510124',
      brand: 'FoodMaster (KZ)',
      food: FoodItem(
        id: 'bc_fm_tvorog',
        name: 'Творог FoodMaster 5% (пачка)',
        category: 'Молочка',
        emoji: '🧀',
        kcalPer100: 121,
        proteinPer100: 16.0,
        fatPer100: 5.0,
        carbsPer100: 3.0,
        defaultGrams: 180,
        servingLabel: '1 пачка (180 г)',
      ),
    ),
    BarcodeProduct(
      code: '4870003140054',
      brand: 'Амиран (KZ)',
      food: FoodItem(
        id: 'bc_amiran_kefir',
        name: 'Био-кефир Амиран 2.5%',
        category: 'Молочка',
        emoji: '🥛',
        kcalPer100: 53,
        proteinPer100: 3.0,
        fatPer100: 2.5,
        carbsPer100: 4.5,
        defaultGrams: 250,
        servingLabel: '1 стакан (250 мл)',
      ),
    ),
    BarcodeProduct(
      code: '4870005112011',
      brand: 'Цесна (KZ)',
      food: FoodItem(
        id: 'bc_tsesna_oats',
        name: 'Овсяные хлопья Цесна (№1)',
        category: 'Крупы',
        emoji: '🥣',
        kcalPer100: 352,
        proteinPer100: 12.3,
        fatPer100: 6.1,
        carbsPer100: 61.8,
        defaultGrams: 60,
        servingLabel: '1 порция сух. (60 г)',
      ),
    ),
    BarcodeProduct(
      code: '4870142000185',
      brand: 'Рахат (KZ)',
      food: FoodItem(
        id: 'bc_rahat_dark80',
        name: 'Шоколад Рахат тёмный 80%',
        category: 'Сладости',
        emoji: '🍫',
        kcalPer100: 545,
        proteinPer100: 10.2,
        fatPer100: 41.5,
        carbsPer100: 29.0,
        defaultGrams: 20,
        servingLabel: '2 дольки (20 г)',
      ),
    ),
    BarcodeProduct(
      code: '4607025394418',
      brand: 'Bombbar',
      food: FoodItem(
        id: 'bc_bombbar_prot',
        name: 'Протеиновый батончик Bombbar (без сахара)',
        category: 'Спортпит',
        emoji: '💪',
        kcalPer100: 315,
        proteinPer100: 33.3,
        fatPer100: 10.5,
        carbsPer100: 7.5,
        defaultGrams: 60,
        servingLabel: '1 батончик (60 г)',
      ),
    ),
    BarcodeProduct(
      code: '4870204770108',
      brand: 'Адал (KZ)',
      food: FoodItem(
        id: 'bc_adal_milk',
        name: 'Молоко Адал 2.5%',
        category: 'Молочка',
        emoji: '🥛',
        kcalPer100: 54,
        proteinPer100: 2.9,
        fatPer100: 2.5,
        carbsPer100: 4.7,
        defaultGrams: 250,
        servingLabel: '1 стакан (250 мл)',
      ),
    ),
    BarcodeProduct(
      code: '4607065001123',
      brand: 'Teos',
      food: FoodItem(
        id: 'bc_teos_yogurt',
        name: 'Греческий йогурт Teos натуральный 2%',
        category: 'Молочка',
        emoji: '🥣',
        kcalPer100: 67,
        proteinPer100: 8.0,
        fatPer100: 2.0,
        carbsPer100: 4.2,
        defaultGrams: 140,
        servingLabel: '1 баночка (140 г)',
      ),
    ),
    BarcodeProduct(
      code: '5449000131805',
      brand: 'Coca-Cola Zero',
      food: FoodItem(
        id: 'bc_coke_zero',
        name: 'Coca-Cola Zero без сахара',
        category: 'Напитки',
        emoji: '🥤',
        kcalPer100: 0.3,
        proteinPer100: 0.0,
        fatPer100: 0.0,
        carbsPer100: 0.0,
        defaultGrams: 330,
        servingLabel: '1 банка (330 мл)',
      ),
    ),
  ];

  static BarcodeProduct? findByCode(String rawCode) {
    final cleaned = rawCode.replaceAll(RegExp(r'\D'), '');
    if (cleaned.isEmpty) return null;
    for (final p in products) {
      if (p.code == cleaned || p.code.endsWith(cleaned)) return p;
    }
    return null;
  }
}

/// Пресеты ИИ-камеры тарелки (мгновенное распознавание блюда и КБЖУ по фото)
class AiCameraMealCatalog {
  static const List<AiCameraMealPreset> presets = [
    AiCameraMealPreset(
      id: 'ai_chicken_rice_veg',
      detectedLabel: 'Куриная грудка гриль + рис басмати + салат',
      emoji: '🍗',
      confidencePct: 97,
      estimatedGrams: 360,
      imageUrl:
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=700&q=80',
      detectedComponents: ['Куриное филе 160г', 'Рис отварной 130г', 'Овощи 70г'],
      food: FoodItem(
        id: 'ai_plate_1',
        name: 'ИИ-фото: Курица гриль с рисом и овощами',
        category: 'ИИ-Камера',
        emoji: '📷',
        kcalPer100: 132,
        proteinPer100: 14.5,
        fatPer100: 2.8,
        carbsPer100: 12.2,
        defaultGrams: 360,
        servingLabel: '1 тарелка (360 г)',
      ),
    ),
    AiCameraMealPreset(
      id: 'ai_eggs_avocado_breakfast',
      detectedLabel: 'Яичница из 2 яиц + тост с авокадо + кофе',
      emoji: '🍳',
      confidencePct: 95,
      estimatedGrams: 260,
      imageUrl:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=700&q=80',
      detectedComponents: ['2 яйца (110г)', 'Тост (45г)', 'Авокадо (60г)', 'Черри (45г)'],
      food: FoodItem(
        id: 'ai_plate_2',
        name: 'ИИ-фото: Завтрак с яйцами и авокадо-тостом',
        category: 'ИИ-Камера',
        emoji: '📷',
        kcalPer100: 162,
        proteinPer100: 8.6,
        fatPer100: 10.4,
        carbsPer100: 9.2,
        defaultGrams: 260,
        servingLabel: '1 порция (260 г)',
      ),
    ),
    AiCameraMealPreset(
      id: 'ai_beshbarmak_kz',
      detectedLabel: 'Бешбармак с кониной и луковым туздыком',
      emoji: '🥟',
      confidencePct: 94,
      estimatedGrams: 380,
      imageUrl:
          'https://images.unsplash.com/photo-1534939561126-855b8675edd7?auto=format&fit=crop&w=700&q=80',
      detectedComponents: ['Конина отварная 150г', 'Жайма 160г', 'Лук и сорпа 70г'],
      food: FoodItem(
        id: 'ai_plate_3',
        name: 'ИИ-фото: Бешбармак с кониной',
        category: 'ИИ-Камера',
        emoji: '📷',
        kcalPer100: 168,
        proteinPer100: 11.4,
        fatPer100: 6.2,
        carbsPer100: 16.5,
        defaultGrams: 380,
        servingLabel: '1 тарелка (380 г)',
      ),
    ),
    AiCameraMealPreset(
      id: 'ai_salmon_salad',
      detectedLabel: 'Боул с лососем, киноа и свежими овощами',
      emoji: '🥗',
      confidencePct: 96,
      estimatedGrams: 330,
      imageUrl:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=700&q=80',
      detectedComponents: ['Лосось 130г', 'Киноа 110г', 'Овощи и авокадо 90г'],
      food: FoodItem(
        id: 'ai_plate_4',
        name: 'ИИ-фото: Лосось-боул с киноа',
        category: 'ИИ-Камера',
        emoji: '📷',
        kcalPer100: 158,
        proteinPer100: 11.2,
        fatPer100: 7.4,
        carbsPer100: 12.0,
        defaultGrams: 330,
        servingLabel: '1 боул (330 г)',
      ),
    ),
  ];
}

/// Планы и физиологические фазы интервального голодания (вкладка «Голодание»)
class FastingCatalog {
  static const List<FastingPlan> plans = [
    FastingPlan(
      id: '16_8',
      name: '16:8 Классика',
      fastHours: 16,
      eatHours: 8,
      difficulty: 'Хит',
      subtitle: '16 ч голодания • 8 ч окно питания (напр. 12:00–20:00)',
      emoji: '🔥',
    ),
    FastingPlan(
      id: '14_10',
      name: '14:10 Лёгкий старт',
      fastHours: 14,
      eatHours: 10,
      difficulty: 'Новичок',
      subtitle: '14 ч голодания • мягкая адаптация для первых недель',
      emoji: '🌱',
    ),
    FastingPlan(
      id: '18_6',
      name: '18:6 Жиросжигание',
      fastHours: 18,
      eatHours: 6,
      difficulty: 'Средний',
      subtitle: '18 ч голодания • глубокий кетоз и высокая ясность ума',
      emoji: '⚡',
    ),
    FastingPlan(
      id: '20_4',
      name: '20:4 Воин',
      fastHours: 20,
      eatHours: 4,
      difficulty: 'Профи',
      subtitle: '20 ч голодания • максимальная аутофагия и контроль аппетита',
      emoji: '🛡️',
    ),
    FastingPlan(
      id: '12_12',
      name: '12:12 Циркадный',
      fastHours: 12,
      eatHours: 12,
      difficulty: 'Базовый',
      subtitle: '12 ч без ночных перекусов — здоровый сон и ЖКТ',
      emoji: '🌙',
    ),
  ];

  static const List<FastingStage> stages = [
    FastingStage(
      title: 'Усвоение пищи',
      hourRange: '0–4 ч',
      description: 'Организм переваривает последний приём пищи, уровень глюкозы стабилизируется.',
      emoji: '🍽️',
      minHours: 0,
    ),
    FastingStage(
      title: 'Снижение инсулина',
      hourRange: '4–12 ч',
      description: 'Инсулин падает, тело переключается с глюкозы на запасы гликогена в печени.',
      emoji: '📉',
      minHours: 4,
    ),
    FastingStage(
      title: 'Активное жиросжигание',
      hourRange: '12–16 ч',
      description: 'Запускается липолиз и выработка кетонов — жир становится главным топливом.',
      emoji: '🔥',
      minHours: 12,
    ),
    FastingStage(
      title: 'Аутофагия и обновление',
      hourRange: '16+ ч',
      description: 'Клетки запускают глубокую самоочистку и регенерацию, растёт гормон роста.',
      emoji: '✨',
      minHours: 16,
    ),
  ];

  static FastingPlan planById(String id) {
    for (final p in plans) {
      if (p.id == id) return p;
    }
    return plans.first;
  }

  static FastingStage currentStageForHours(double elapsedHours) {
    FastingStage active = stages.first;
    for (final s in stages) {
      if (elapsedHours >= s.minHours) {
        active = s;
      }
    }
    return active;
  }
}

/// Оценка содержания воды в съеденной пище (для YAZIO «+ вода из пищи: X мл»)
int estimateFoodWaterMl(FoodLogEntry entry) {
  final n = entry.foodName.toLowerCase();
  double ratio = 0.35; // средний продукт
  if (n.contains('суп') ||
      n.contains('сорпа') ||
      n.contains('бульон') ||
      n.contains('борщ') ||
      n.contains('чай') ||
      n.contains('кофе') ||
      n.contains('кефир') ||
      n.contains('молок') ||
      n.contains('кумыс') ||
      n.contains('шубат') ||
      n.contains('айран') ||
      n.contains('смузи') ||
      n.contains('арбуз') ||
      n.contains('огур') ||
      n.contains('помидор') ||
      n.contains('томат') ||
      n.contains('салат')) {
    ratio = 0.84;
  } else if (n.contains('яблок') ||
      n.contains('апельсин') ||
      n.contains('ягод') ||
      n.contains('клубник') ||
      n.contains('банан') ||
      n.contains('йогурт') ||
      n.contains('творог') ||
      n.contains('гуляш') ||
      n.contains('овсян') ||
      n.contains('каша') ||
      n.contains('карри')) {
    ratio = 0.68;
  } else if (n.contains('куриц') ||
      n.contains('говядин') ||
      n.contains('конин') ||
      n.contains('индейк') ||
      n.contains('рыб') ||
      n.contains('лосос') ||
      n.contains('тунец') ||
      n.contains('яйц') ||
      n.contains('рис') ||
      n.contains('гречк') ||
      n.contains('картоф') ||
      n.contains('бешбармак')) {
    ratio = 0.48;
  } else if (n.contains('орех') ||
      n.contains('шоколад') ||
      n.contains('батончик') ||
      n.contains('хлеб') ||
      n.contains('печень') ||
      n.contains('сух')) {
    ratio = 0.12;
  }
  return (entry.grams * ratio).round();
}
