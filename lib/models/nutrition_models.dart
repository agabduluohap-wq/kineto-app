// Модели КБЖУ, приёмов пищи и баланса «Съел / Сжёг» для Kineto

enum MealType {
  breakfast,
  lunch,
  dinner,
  snack;

  String get title {
    switch (this) {
      case MealType.breakfast:
        return 'Завтрак';
      case MealType.lunch:
        return 'Обед';
      case MealType.dinner:
        return 'Ужин';
      case MealType.snack:
        return 'Перекус';
    }
  }

  String get emoji {
    switch (this) {
      case MealType.breakfast:
        return '🌅';
      case MealType.lunch:
        return '☀️';
      case MealType.dinner:
        return '🌙';
      case MealType.snack:
        return '🍎';
    }
  }

  String get recommendedShareLabel {
    switch (this) {
      case MealType.breakfast:
        return '25–30% нормы';
      case MealType.lunch:
        return '35–40% нормы';
      case MealType.dinner:
        return '20–25% нормы';
      case MealType.snack:
        return '10–15% нормы';
    }
  }

  static MealType fromString(String? raw) {
    for (final v in MealType.values) {
      if (v.name == raw) return v;
    }
    return MealType.lunch;
  }
}

class FoodItem {
  final String id;
  final String name;
  final String category;
  final String emoji;
  final double kcalPer100;
  final double proteinPer100;
  final double fatPer100;
  final double carbsPer100;
  final double defaultGrams;
  final String servingLabel;
  final String keywords;
  final bool isCustom;

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.emoji,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.fatPer100,
    required this.carbsPer100,
    this.defaultGrams = 100,
    this.servingLabel = '100 г',
    this.keywords = '',
    this.isCustom = false,
  });

  double kcalFor(double grams) => (kcalPer100 * grams) / 100.0;
  double proteinFor(double grams) => (proteinPer100 * grams) / 100.0;
  double fatFor(double grams) => (fatPer100 * grams) / 100.0;
  double carbsFor(double grams) => (carbsPer100 * grams) / 100.0;

  bool matchesQuery(String queryLower) {
    if (queryLower.isEmpty) return true;
    return name.toLowerCase().contains(queryLower) ||
        category.toLowerCase().contains(queryLower) ||
        keywords.toLowerCase().contains(queryLower);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'emoji': emoji,
        'kcalPer100': kcalPer100,
        'proteinPer100': proteinPer100,
        'fatPer100': fatPer100,
        'carbsPer100': carbsPer100,
        'defaultGrams': defaultGrams,
        'servingLabel': servingLabel,
        'keywords': keywords,
        'isCustom': isCustom,
      };

  factory FoodItem.fromJson(Map<String, dynamic> j) => FoodItem(
        id: j['id']?.toString() ?? 'custom_food',
        name: j['name']?.toString() ?? 'Продукт',
        category: j['category']?.toString() ?? 'Свои продукты',
        emoji: j['emoji']?.toString() ?? '🍽️',
        kcalPer100: (j['kcalPer100'] as num?)?.toDouble() ?? 100,
        proteinPer100: (j['proteinPer100'] as num?)?.toDouble() ?? 0,
        fatPer100: (j['fatPer100'] as num?)?.toDouble() ?? 0,
        carbsPer100: (j['carbsPer100'] as num?)?.toDouble() ?? 0,
        defaultGrams: (j['defaultGrams'] as num?)?.toDouble() ?? 100,
        servingLabel: j['servingLabel']?.toString() ?? '100 г',
        keywords: j['keywords']?.toString() ?? '',
        isCustom: j['isCustom'] != false,
      );
}

class FoodLogEntry {
  final String id;
  final String foodId;
  final String foodName;
  final String emoji;
  final MealType mealType;
  final double grams;
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  final String timeLabel;

  const FoodLogEntry({
    required this.id,
    required this.foodId,
    required this.foodName,
    required this.emoji,
    required this.mealType,
    required this.grams,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'foodId': foodId,
        'foodName': foodName,
        'emoji': emoji,
        'mealType': mealType.name,
        'grams': grams,
        'kcal': kcal,
        'protein': protein,
        'fat': fat,
        'carbs': carbs,
        'timeLabel': timeLabel,
      };

  factory FoodLogEntry.fromJson(Map<String, dynamic> j) => FoodLogEntry(
        id: j['id']?.toString() ?? 'log_0',
        foodId: j['foodId']?.toString() ?? '',
        foodName: j['foodName']?.toString() ?? 'Продукт',
        emoji: j['emoji']?.toString() ?? '🍽️',
        mealType: MealType.fromString(j['mealType']?.toString()),
        grams: (j['grams'] as num?)?.toDouble() ?? 100,
        kcal: (j['kcal'] as num?)?.toDouble() ?? 0,
        protein: (j['protein'] as num?)?.toDouble() ?? 0,
        fat: (j['fat'] as num?)?.toDouble() ?? 0,
        carbs: (j['carbs'] as num?)?.toDouble() ?? 0,
        timeLabel: j['timeLabel']?.toString() ?? '',
      );
}

class ExtraBurnEntry {
  final String id;
  final String title;
  final String emoji;
  final int minutes;
  final int kcal;
  final String timeLabel;

  const ExtraBurnEntry({
    required this.id,
    required this.title,
    required this.emoji,
    required this.minutes,
    required this.kcal,
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'minutes': minutes,
        'kcal': kcal,
        'timeLabel': timeLabel,
      };

  factory ExtraBurnEntry.fromJson(Map<String, dynamic> j) => ExtraBurnEntry(
        id: j['id']?.toString() ?? 'burn_0',
        title: j['title']?.toString() ?? 'Активность',
        emoji: j['emoji']?.toString() ?? '🔥',
        minutes: (j['minutes'] as num?)?.toInt() ?? 20,
        kcal: (j['kcal'] as num?)?.toInt() ?? 120,
        timeLabel: j['timeLabel']?.toString() ?? '',
      );
}

class ActivityBurnPreset {
  final String title;
  final String emoji;
  final int defaultMinutes;
  final double kcalPerMinPer75Kg;

  const ActivityBurnPreset({
    required this.title,
    required this.emoji,
    required this.defaultMinutes,
    required this.kcalPerMinPer75Kg,
  });

  int estimateKcal(int minutes, double weightKg) {
    final weightFactor = (weightKg / 75.0).clamp(0.6, 1.8);
    return (kcalPerMinPer75Kg * minutes * weightFactor).round();
  }
}

const List<ActivityBurnPreset> kActivityBurnPresets = [
  ActivityBurnPreset(
    title: 'Быстрая ходьба',
    emoji: '🚶',
    defaultMinutes: 30,
    kcalPerMinPer75Kg: 5.2,
  ),
  ActivityBurnPreset(
    title: '10 000 шагов за день',
    emoji: '👟',
    defaultMinutes: 75,
    kcalPerMinPer75Kg: 4.6,
  ),
  ActivityBurnPreset(
    title: 'Бег трусцой',
    emoji: '🏃',
    defaultMinutes: 25,
    kcalPerMinPer75Kg: 10.5,
  ),
  ActivityBurnPreset(
    title: 'Велосипед',
    emoji: '🚴',
    defaultMinutes: 30,
    kcalPerMinPer75Kg: 8.4,
  ),
  ActivityBurnPreset(
    title: 'Плавание',
    emoji: '🏊',
    defaultMinutes: 30,
    kcalPerMinPer75Kg: 9.2,
  ),
  ActivityBurnPreset(
    title: 'Футбол / Баскетбол',
    emoji: '⚽',
    defaultMinutes: 45,
    kcalPerMinPer75Kg: 9.0,
  ),
  ActivityBurnPreset(
    title: 'Спарринг / Мешок',
    emoji: '🥊',
    defaultMinutes: 30,
    kcalPerMinPer75Kg: 11.2,
  ),
  ActivityBurnPreset(
    title: 'Зал (силовая сессия)',
    emoji: '🏋️',
    defaultMinutes: 45,
    kcalPerMinPer75Kg: 6.8,
  ),
  ActivityBurnPreset(
    title: 'Скакалка',
    emoji: '⚡',
    defaultMinutes: 15,
    kcalPerMinPer75Kg: 12.5,
  ),
  ActivityBurnPreset(
    title: 'Активная уборка / быт',
    emoji: '🧹',
    defaultMinutes: 40,
    kcalPerMinPer75Kg: 3.8,
  ),
];
