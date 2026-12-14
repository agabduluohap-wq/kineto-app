// Модели «Ленты тренеров» (Instagram Explore + Reels формат) для Kineto

import 'package:flutter/material.dart';

class CoachProfile {
  final String id;
  final String name;
  final String handle;
  final String roomCode;
  final String city;
  final String sport;
  final String specialty;
  final String avatarEmoji;
  final String avatarImageUrl;
  final int accentColorValue;
  final bool isVerified;
  final double rating;
  final int studentsCount;
  final int experienceYears;
  final String priceLabel;
  final List<String> formatTags;
  final List<String> achievements;
  final String bio;
  final String? linkedConversationId;

  const CoachProfile({
    required this.id,
    required this.name,
    required this.handle,
    required this.roomCode,
    required this.city,
    required this.sport,
    required this.specialty,
    required this.avatarEmoji,
    required this.avatarImageUrl,
    required this.accentColorValue,
    this.isVerified = true,
    this.rating = 4.9,
    this.studentsCount = 120,
    this.experienceYears = 6,
    required this.priceLabel,
    required this.formatTags,
    required this.achievements,
    required this.bio,
    this.linkedConversationId,
  });

  Color get accentColor => Color(accentColorValue);
}

class ReelComment {
  final String id;
  final String authorName;
  final String authorHandle;
  final String text;
  final String timeLabel;

  const ReelComment({
    required this.id,
    required this.authorName,
    required this.authorHandle,
    required this.text,
    required this.timeLabel,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorName': authorName,
        'authorHandle': authorHandle,
        'text': text,
        'timeLabel': timeLabel,
      };

  factory ReelComment.fromJson(Map<String, dynamic> j) => ReelComment(
        id: j['id']?.toString() ?? 'c_0',
        authorName: j['authorName']?.toString() ?? 'Атлет',
        authorHandle: j['authorHandle']?.toString() ?? '@athlete',
        text: j['text']?.toString() ?? '',
        timeLabel: j['timeLabel']?.toString() ?? 'сейчас',
      );
}

class CoachReelPost {
  final String id;
  final String coachId;
  final String coachName;
  final String coachHandle;
  final String coachEmoji;
  final String city;
  final String sport;
  final String title;
  final String description;
  final List<String> skillTags;
  final String thumbnailUrl;
  final int viewsCount;
  final int likesCount;
  final String durationLabel;
  final String demoExerciseQuery;
  final String? customDemoExerciseId;
  final bool isUserPublished;

  const CoachReelPost({
    required this.id,
    required this.coachId,
    required this.coachName,
    required this.coachHandle,
    required this.coachEmoji,
    required this.city,
    required this.sport,
    required this.title,
    required this.description,
    required this.skillTags,
    required this.thumbnailUrl,
    required this.viewsCount,
    required this.likesCount,
    this.durationLabel = '0:24',
    required this.demoExerciseQuery,
    this.customDemoExerciseId,
    this.isUserPublished = false,
  });

  /// Форматирует счётчик просмотров в точном стиле Instagram («414 тыс.», «1,2 млн»)
  static String formatCount(int count) {
    if (count >= 1000000) {
      final m = count / 1000000.0;
      return '${m.toStringAsFixed(1).replaceAll('.', ',')} млн';
    }
    if (count >= 1000) {
      final k = count / 1000.0;
      if (k >= 100) {
        return '${k.round()} тыс.';
      }
      return '${k.toStringAsFixed(1).replaceAll('.', ',')} тыс.';
    }
    return '$count';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'coachId': coachId,
        'coachName': coachName,
        'coachHandle': coachHandle,
        'coachEmoji': coachEmoji,
        'city': city,
        'sport': sport,
        'title': title,
        'description': description,
        'skillTags': skillTags,
        'thumbnailUrl': thumbnailUrl,
        'viewsCount': viewsCount,
        'likesCount': likesCount,
        'durationLabel': durationLabel,
        'demoExerciseQuery': demoExerciseQuery,
        'customDemoExerciseId': customDemoExerciseId,
        'isUserPublished': isUserPublished,
      };

  factory CoachReelPost.fromJson(Map<String, dynamic> j) => CoachReelPost(
        id: j['id']?.toString() ?? 'reel_custom',
        coachId: j['coachId']?.toString() ?? 'coach_me',
        coachName: j['coachName']?.toString() ?? 'Тренер',
        coachHandle: j['coachHandle']?.toString() ?? '@coach',
        coachEmoji: j['coachEmoji']?.toString() ?? '⚡',
        city: j['city']?.toString() ?? 'Алматы',
        sport: j['sport']?.toString() ?? 'Функционал',
        title: j['title']?.toString() ?? 'Навык тренера',
        description: j['description']?.toString() ?? '',
        skillTags: (j['skillTags'] is List)
            ? (j['skillTags'] as List).map((e) => e.toString()).toList()
            : const ['#тренировка'],
        thumbnailUrl: j['thumbnailUrl']?.toString() ?? '',
        viewsCount: (j['viewsCount'] as num?)?.toInt() ?? 120,
        likesCount: (j['likesCount'] as num?)?.toInt() ?? 14,
        durationLabel: j['durationLabel']?.toString() ?? '0:25',
        demoExerciseQuery: j['demoExerciseQuery']?.toString() ?? 'Приседания',
        customDemoExerciseId: j['customDemoExerciseId']?.toString(),
        isUserPublished: j['isUserPublished'] != false,
      );
}

class CoachFeedCatalog {
  static const List<CoachProfile> coaches = [
    CoachProfile(
      id: 'coach_arman',
      name: 'Арман Сериков',
      handle: '@arman_box',
      roomCode: 'KIN-ARMAN',
      city: 'Алматы',
      sport: 'Бокс',
      specialty: 'Бокс & MMA • Мастер спорта РК',
      avatarEmoji: '🥊',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFFFF5E3A,
      rating: 4.9,
      studentsCount: 342,
      experienceYears: 9,
      priceLabel: '15 000 ₸ / мес • 1-я бесплатно',
      formatTags: ['Онлайн 1-на-1', 'Зал Алматы', 'Видео-разбор'],
      achievements: ['МС РК по боксу', '120+ учеников с нуля', 'Спарринг-подготовка'],
      bio:
          'Ставлю быстрый жёсткий удар, защиту корпусом и работу ног с нуля. Личное ведение, разбор твоих видео в «Импульсе» и живые видеозвонки.',
      linkedConversationId: 'coach_arman',
    ),
    CoachProfile(
      id: 'coach_aigerim',
      name: 'Айгерим Нурлан',
      handle: '@aigerim_mob',
      roomCode: 'KIN-AIGR',
      city: 'Астана',
      sport: 'Йога',
      specialty: 'Йога, Мобилити & Здоровая спина',
      avatarEmoji: '🧘‍♀️',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1575052814086-f385e2e2ad1b?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFF38BDF8,
      rating: 5.0,
      studentsCount: 294,
      experienceYears: 7,
      priceLabel: '12 000 ₸ / мес • пробный урок',
      formatTags: ['Онлайн видео', 'ЛФК и спина', 'Мини-группы'],
      achievements: ['Сертификат Yoga Alliance 500h', 'Реабилитация коленей и поясницы'],
      bio:
          'Убираю зажимы в спине и шее, ставлю безопасные балансы и асаны. Программа подстраивается под твой график и травмы.',
      linkedConversationId: 'coach_aigerim',
    ),
    CoachProfile(
      id: 'coach_bekzat',
      name: 'Бекзат Толегенов',
      handle: '@bekzat_wrestle',
      roomCode: 'KIN-BEKZ',
      city: 'Шымкент',
      sport: 'Борьба',
      specialty: 'Вольная борьба & Грэпплинг',
      avatarEmoji: '🤼',
      avatarImageUrl:
          'https://images.pexels.com/photos/11392224/pexels-photo-11392224.jpeg?auto=compress&cs=tinysrgb&w=600',
      accentColorValue: 0xFFF59E0B,
      rating: 4.9,
      studentsCount: 218,
      experienceYears: 11,
      priceLabel: '14 000 ₸ / мес',
      formatTags: ['Ковёр / Зал', 'Онлайн СФП', 'Разбор проходов'],
      achievements: ['МСМК по вольной борьбе', 'Призёр Азии', 'СФП для бойцов'],
      bio:
          'Проходы в ноги, проход в пятку, защита спролом и борцовская выносливость. Обучаю и новичков, и выступающих спортсменов.',
    ),
    CoachProfile(
      id: 'coach_timur',
      name: 'Тимур Алимов',
      handle: '@timur_mma_kz',
      roomCode: 'KIN-TIMR',
      city: 'Алматы',
      sport: 'MMA',
      specialty: 'Профессиональный MMA & Клинч',
      avatarEmoji: '🔥',
      avatarImageUrl:
          'https://images.pexels.com/photos/5424537/pexels-photo-5424537.jpeg?auto=compress&cs=tinysrgb&w=600',
      accentColorValue: 0xFFEF4444,
      rating: 4.9,
      studentsCount: 186,
      experienceYears: 8,
      priceLabel: '18 000 ₸ / мес',
      formatTags: ['Октагон Алматы', 'Онлайн-лагерь', 'Видео-связь'],
      achievements: ['Рекорд 9-2 PRO MMA', 'Связки ударка → борьба'],
      bio:
          'Учу связывать руки, лоу-кики и переводы в партер. Готовлю форму под 5 раундов без «забивки» мышц.',
    ),
    CoachProfile(
      id: 'coach_dinara',
      name: 'Динара Касымова',
      handle: '@dinara_strong',
      roomCode: 'KIN-DINA',
      city: 'Астана',
      sport: 'Силовые',
      specialty: 'Силовые в зале & Рельеф + КБЖУ',
      avatarEmoji: '🏋️‍♀️',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1518310383802-640c2de311b2?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFFC8FF00,
      rating: 5.0,
      studentsCount: 428,
      experienceYears: 7,
      priceLabel: '13 000 ₸ / мес',
      formatTags: ['Зал + Дневник весов', 'Питание КБЖУ', 'Онлайн'],
      achievements: ['Чемпионка по фитнес-бикини', '400+ трансформаций'],
      bio:
          'Ставлю чистую технику приседа, румынской тяги и жима + веду питание по КБЖУ без жёстких голодовок.',
    ),
    CoachProfile(
      id: 'coach_sanzhar',
      name: 'Санжар Есенов',
      handle: '@sanzhar_judo',
      roomCode: 'KIN-SANZ',
      city: 'Караганда',
      sport: 'Дзюдо',
      specialty: 'Дзюдо • Чёрный пояс 3 дан',
      avatarEmoji: '🥋',
      avatarImageUrl:
          'https://images.pexels.com/photos/15545733/pexels-photo-15545733.jpeg?auto=compress&cs=tinysrgb&w=600',
      accentColorValue: 0xFF00AFCA,
      rating: 4.9,
      studentsCount: 164,
      experienceYears: 12,
      priceLabel: '14 000 ₸ / мес',
      formatTags: ['Татами', 'Учи-коми онлайн', 'Дети и взрослые'],
      achievements: ['Чёрный пояс 3 дан', 'Подсечки и кудзуси', 'Сила хвата'],
      bio:
          'Чистые броски через спину и бедро, подсечки в темп, страховка укэми и контроль в партере нэ-вадза.',
    ),
    CoachProfile(
      id: 'coach_ruslan',
      name: 'Руслан Сабитов',
      handle: '@ruslan_wod',
      roomCode: 'KIN-RUSL',
      city: 'Алматы',
      sport: 'Кроссфит',
      specialty: 'Кроссфит & Тяжёлая атлетика',
      avatarEmoji: '⚡',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFFF97316,
      rating: 4.8,
      studentsCount: 265,
      experienceYears: 8,
      priceLabel: '15 000 ₸ / мес',
      formatTags: ['Кроссфит-бокс', 'Онлайн WOD', 'Техника штанги'],
      achievements: ['CrossFit Level 2', 'Взятие/рывок штанги', 'Выносливость'],
      bio:
          'Учу мощному взятию на грудь, трастерам, выходам силой и тактике прохождения жёстких WOD-комплексов.',
    ),
    CoachProfile(
      id: 'coach_madina',
      name: 'Мадина Омарова',
      handle: '@madina_stretch',
      roomCode: 'KIN-MADI',
      city: 'Алматы',
      sport: 'Растяжка',
      specialty: 'Шпагат, Осанка & Гибкость тела',
      avatarEmoji: '🩰',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFF10B981,
      rating: 5.0,
      studentsCount: 512,
      experienceYears: 6,
      priceLabel: '11 000 ₸ / мес',
      formatTags: ['Дома онлайн', 'Шпагат с нуля', 'МФР и мобилити'],
      achievements: ['500+ учеников сели на шпагат', 'Без боли и хруста'],
      bio:
          'Мягкая методика гибкости для тех, кто «деревянный с детства». Раскрываем таз, плечи и убираем зажимы за 20 минут в день.',
    ),
    CoachProfile(
      id: 'coach_erlan',
      name: 'Ерлан Муратов',
      handle: '@erlan_hiit',
      roomCode: 'KIN-ERLN',
      city: 'Астана',
      sport: 'Кардио и HIIT',
      specialty: 'Жиросжигание, Бег & HIIT',
      avatarEmoji: '🏃',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFFEC4899,
      rating: 4.9,
      studentsCount: 315,
      experienceYears: 7,
      priceLabel: '12 000 ₸ / мес',
      formatTags: ['Онлайн сушка', 'Дома без зала', 'Контроль пульса'],
      achievements: ['Марафонец 2:48', 'Программы -8 кг за 60 дней'],
      bio:
          'Сжигаем лишний жир через умный HIIT, Concept2, скакалку и точный баланс «Съел / Сжёг» без вреда для коленей.',
    ),
    CoachProfile(
      id: 'coach_alisher',
      name: 'Алишер Болатов',
      handle: '@alisher_func',
      roomCode: 'KIN-ALSH',
      city: 'Алматы',
      sport: 'Функционал',
      specialty: 'Функциональный атлетизм & Кор',
      avatarEmoji: '🦅',
      avatarImageUrl:
          'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?auto=format&fit=crop&w=600&q=80',
      accentColorValue: 0xFFA855F7,
      rating: 4.9,
      studentsCount: 198,
      experienceYears: 6,
      priceLabel: '13 500 ₸ / мес',
      formatTags: ['Онлайн 1-на-1', 'TRX / Гири', 'Сильный кор'],
      achievements: ['ОФП для игровиков и бойцов', 'Взрывная координация'],
      bio:
          'Развиваю реальную силу, баланс и взрывную скорость всего тела с гирями, TRX и собственным весом.',
    ),
  ];

  static CoachProfile? coachById(String id) {
    for (final c in coaches) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// 18 эффектных роликов навыков (как в Instagram Explore — 6 рядов по 3 плитки!)
  static const List<CoachReelPost> initialReels = [
    CoachReelPost(
      id: 'reel_1',
      coachId: 'coach_arman',
      coachName: 'Арман Сериков',
      coachHandle: '@arman_box',
      coachEmoji: '🥊',
      city: 'Алматы',
      sport: 'Бокс',
      title: 'Двойка + нырок под боковой хук',
      description:
          'Показываю, как за 15 минут поставить взрывную двойку с мгновенным уходом от встречного хука и контратакой в корпус. Приходи на бесплатную пробную сессию!',
      skillTags: ['#бокс', '#двойка', '#защита', '#алматы'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?auto=format&fit=crop&w=700&q=80',
      viewsCount: 414000,
      likesCount: 28400,
      durationLabel: '0:24',
      demoExerciseQuery: 'Защита: Нырки под боковые удары',
    ),
    CoachReelPost(
      id: 'reel_2',
      coachId: 'coach_ruslan',
      coachName: 'Руслан Сабитов',
      coachHandle: '@ruslan_wod',
      coachEmoji: '⚡',
      city: 'Алматы',
      sport: 'Кроссфит',
      title: 'Взятие штанги 110 кг на грудь',
      description:
          'Разбираем тройное разгибание и быстрый подсед под штангу — без боли в пояснице и кистях. Веду онлайн-группу по кроссфиту и тяжёлой атлетике!',
      skillTags: ['#кроссфит', '#штанга', '#тяжелаяатлетика'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=700&q=80',
      viewsCount: 1200000,
      likesCount: 84200,
      durationLabel: '0:31',
      demoExerciseQuery: 'Взятие на грудь с гантелями',
    ),
    CoachReelPost(
      id: 'reel_3',
      coachId: 'coach_bekzat',
      coachName: 'Бекзат Толегенов',
      coachHandle: '@bekzat_wrestle',
      coachEmoji: '🤼',
      city: 'Шымкент',
      sport: 'Борьба',
      title: 'Проход в пятку (Ankle Pick) за 0.4 сек',
      description:
          'Срыв шеи → загрузка передней ноги → молниеносный захват пятки! Смотри 3D-разбор с партнёром прямо здесь и записывайся на разбор твоей борьбы.',
      skillTags: ['#борьба', '#проходвпятку', '#грэпплинг'],
      thumbnailUrl:
          'https://images.pexels.com/photos/11392224/pexels-photo-11392224.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 580000,
      likesCount: 41900,
      durationLabel: '0:19',
      demoExerciseQuery: 'Проход в пятку',
    ),
    CoachReelPost(
      id: 'reel_4',
      coachId: 'coach_timur',
      coachName: 'Тимур Алимов',
      coachHandle: '@timur_mma_kz',
      coachEmoji: '🔥',
      city: 'Алматы',
      sport: 'MMA',
      title: 'Джеб → Проход в две ноги у сетки',
      description:
          'Как спрятать проход за быстрым джебом и перевести соперника даже если он выше на голову. Нажми «3D» чтобы покрутить приём на 360°!',
      skillTags: ['#mma', '#октагон', '#проходвдвеноги'],
      thumbnailUrl:
          'https://images.pexels.com/photos/5424537/pexels-photo-5424537.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 920000,
      likesCount: 63500,
      durationLabel: '0:28',
      demoExerciseQuery: 'Джеб + Проход в две ноги',
    ),
    CoachReelPost(
      id: 'reel_5',
      coachId: 'coach_madina',
      coachName: 'Мадина Омарова',
      coachHandle: '@madina_stretch',
      coachEmoji: '🩰',
      city: 'Алматы',
      sport: 'Растяжка',
      title: 'Шпагат + Поза Лягушки без боли',
      description:
          '3 упражнения на раскрытие тазобедренных, которые снимают зажим с первого дня. Подходит абсолютно всем, даже если не дотягиваешься до пола!',
      skillTags: ['#растяжка', '#шпагат', '#мобилити'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=700&q=80',
      viewsCount: 730000,
      likesCount: 59100,
      durationLabel: '0:35',
      demoExerciseQuery: 'Поза Лягушки',
    ),
    CoachReelPost(
      id: 'reel_6',
      coachId: 'coach_dinara',
      coachName: 'Динара Касымова',
      coachHandle: '@dinara_strong',
      coachEmoji: '🏋️‍♀️',
      city: 'Астана',
      sport: 'Силовые',
      title: 'Ягодичный мост со штангой: 3 ошибки',
      description:
          'Почему у многих болит поясница вместо ягодиц? Показываю правильный подкрут таза и идеальную амплитуду. Записывайся на ведение в зале + КБЖУ!',
      skillTags: ['#силовые', '#зал', '#ягодицы', '#астана'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1518310383802-640c2de311b2?auto=format&fit=crop&w=700&q=80',
      viewsCount: 482000,
      likesCount: 37400,
      durationLabel: '0:27',
      demoExerciseQuery: 'Ягодичный мост со штангой',
    ),
    CoachReelPost(
      id: 'reel_7',
      coachId: 'coach_sanzhar',
      coachName: 'Санжар Есенов',
      coachHandle: '@sanzhar_judo',
      coachEmoji: '🥋',
      city: 'Караганда',
      sport: 'Дзюдо',
      title: 'Связка О-учи-гари → Сэой-нагэ',
      description:
          'Классический обманный зацеп с мгновенным подворотом на бросок через спину. Разбираю захват, кудзуси и тайминг ног с учениками онлайн и на татами.',
      skillTags: ['#дзюдо', '#бросок', '#татами', '#учикоми'],
      thumbnailUrl:
          'https://images.pexels.com/photos/15545733/pexels-photo-15545733.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 265000,
      likesCount: 19800,
      durationLabel: '0:22',
      demoExerciseQuery: 'Связка: О-учи-гари',
    ),
    CoachReelPost(
      id: 'reel_8',
      coachId: 'coach_aigerim',
      coachName: 'Айгерим Нурлан',
      coachHandle: '@aigerim_mob',
      coachEmoji: '🧘‍♀️',
      city: 'Астана',
      sport: 'Йога',
      title: 'Поза Вороны (Бакасана): первый баланс!',
      description:
          'Секрет не в силе рук, а в точке взгляда и переносе веса вперёд. Научу держать баланс на руках за 2 недели мягких тренировок.',
      skillTags: ['#йога', '#бакасана', '#баланс', '#здороваяспина'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1575052814086-f385e2e2ad1b?auto=format&fit=crop&w=700&q=80',
      viewsCount: 318000,
      likesCount: 26700,
      durationLabel: '0:33',
      demoExerciseQuery: 'Поза Вороны',
    ),
    CoachReelPost(
      id: 'reel_9',
      coachId: 'coach_erlan',
      coachName: 'Ерлан Муратов',
      coachHandle: '@erlan_hiit',
      coachEmoji: '🏃',
      city: 'Астана',
      sport: 'Кардио и HIIT',
      title: 'Concept2 + Конькобежец: -450 ккал за 20 мин',
      description:
          'Показываю взрывной протокол Табата без ударной нагрузки на колени. Идеально для быстрой сушки в связке с трекером «Съел / Сжёг»!',
      skillTags: ['#hiit', '#сушка', '#кардио', '#concept2'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?auto=format&fit=crop&w=700&q=80',
      viewsCount: 194000,
      likesCount: 14200,
      durationLabel: '0:21',
      demoExerciseQuery: 'Гребной тренажёр Concept2',
    ),
    CoachReelPost(
      id: 'reel_10',
      coachId: 'coach_alisher',
      coachName: 'Алишер Болатов',
      coachHandle: '@alisher_func',
      coachEmoji: '🦅',
      city: 'Алматы',
      sport: 'Функционал',
      title: 'Гиря + Медвежья походка для стального кора',
      description:
          'Забудь про бесконечные скручивания. Вот 2 движения, которые делают пресс каменным и дают взрывную силу для любого спорта.',
      skillTags: ['#функционал', '#гиря', '#кор', '#офп'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?auto=format&fit=crop&w=700&q=80',
      viewsCount: 287000,
      likesCount: 21500,
      durationLabel: '0:26',
      demoExerciseQuery: 'Махи гирей',
    ),
    CoachReelPost(
      id: 'reel_11',
      coachId: 'coach_arman',
      coachName: 'Арман Сериков',
      coachHandle: '@arman_box',
      coachEmoji: '🥊',
      city: 'Алматы',
      sport: 'Бокс',
      title: 'Тяжёлый мешок: удар по печени + сайд-степ',
      description:
          'Как вложить весь вес корпуса в короткий левый хук по печени и сразу уйти с линии контратаки. Беру 3 новых учеников на этот месяц!',
      skillTags: ['#бокс', '#печень', '#мешок', '#спарринг'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1517438322307-e67111335449?auto=format&fit=crop&w=700&q=80',
      viewsCount: 645000,
      likesCount: 49300,
      durationLabel: '0:29',
      demoExerciseQuery: 'Удар по печени',
    ),
    CoachReelPost(
      id: 'reel_12',
      coachId: 'coach_timur',
      coachName: 'Тимур Алимов',
      coachHandle: '@timur_mma_kz',
      coachEmoji: '🔥',
      city: 'Алматы',
      sport: 'MMA',
      title: 'Граунд-энд-паунд из маунта: контроль таза',
      description:
          'Как наносить жёсткие удары сверху и не отдать сопернику мост. Включай 3D-вид с партнёром, чтобы увидеть точную постановку коленей!',
      skillTags: ['#mma', '#граундэндпаунд', '#партер'],
      thumbnailUrl:
          'https://images.pexels.com/photos/8612518/pexels-photo-8612518.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 810000,
      likesCount: 61400,
      durationLabel: '0:23',
      demoExerciseQuery: 'Граунд-энд-паунд: удары из маунта',
    ),
    CoachReelPost(
      id: 'reel_13',
      coachId: 'coach_dinara',
      coachName: 'Динара Касымова',
      coachHandle: '@dinara_strong',
      coachEmoji: '🏋️‍♀️',
      city: 'Астана',
      sport: 'Силовые',
      title: 'Тяга верхнего блока: включаем широчайшие',
      description:
          'Почему у новичков устают бицепсы вместо спины? Покажу 1 секрет с лопатками — и ты почувствуешь спину с первого подхода!',
      skillTags: ['#спина', '#зал', '#техника', '#силовые'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?auto=format&fit=crop&w=700&q=80',
      viewsCount: 356000,
      likesCount: 24900,
      durationLabel: '0:20',
      demoExerciseQuery: 'Тяга верхнего блока к груди',
    ),
    CoachReelPost(
      id: 'reel_14',
      coachId: 'coach_bekzat',
      coachName: 'Бекзат Толегенов',
      coachHandle: '@bekzat_wrestle',
      coachEmoji: '🤼',
      city: 'Шымкент',
      sport: 'Борьба',
      title: 'Подныривание под руку + заход за спину',
      description:
          'Любимый приём вольников! Не борись силой в лоб — поднырни под локоть соперника и забери спину за 1 секунду.',
      skillTags: ['#вольнаяборьба', '#подныривание', '#заходзаспину'],
      thumbnailUrl:
          'https://images.pexels.com/photos/11392321/pexels-photo-11392321.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 448000,
      likesCount: 33200,
      durationLabel: '0:18',
      demoExerciseQuery: 'Подныривание под руку',
    ),
    CoachReelPost(
      id: 'reel_15',
      coachId: 'coach_madina',
      coachName: 'Мадина Омарова',
      coachHandle: '@madina_stretch',
      coachEmoji: '🩰',
      city: 'Алматы',
      sport: 'Растяжка',
      title: 'Раскрытие грудного «Книжка» + Поза щенка',
      description:
          'Сидишь за ноутбуком весь день? Эти 2 позы за 5 минут расправляют плечи, убирают сутулость и снимают тяжесть в пояснице.',
      skillTags: ['#осанка', '#растяжка', '#спина', '#антистресс'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1518611012118-696072aa579a?auto=format&fit=crop&w=700&q=80',
      viewsCount: 529000,
      likesCount: 44100,
      durationLabel: '0:30',
      demoExerciseQuery: 'Книжка» лёжа',
    ),
    CoachReelPost(
      id: 'reel_16',
      coachId: 'coach_aigerim',
      coachName: 'Айгерим Нурлан',
      coachHandle: '@aigerim_mob',
      coachEmoji: '🧘‍♀️',
      city: 'Астана',
      sport: 'Йога',
      title: 'Поза Воина II → Поза Треугольника',
      description:
          'Показываю идеальную отстройку коленей, стоп и таза, чтобы ноги укреплялись, а суставы оставались в 100% безопасности.',
      skillTags: ['#йога', '#позавоина', '#гибкость'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=700&q=80',
      viewsCount: 234000,
      likesCount: 18600,
      durationLabel: '0:34',
      demoExerciseQuery: 'Поза Воина II',
    ),
    CoachReelPost(
      id: 'reel_17',
      coachId: 'coach_ruslan',
      coachName: 'Руслан Сабитов',
      coachHandle: '@ruslan_wod',
      coachEmoji: '⚡',
      city: 'Алматы',
      sport: 'Кроссфит',
      title: 'Скоростные бёрпи + Assault AirBike',
      description:
          'Как держать высокий темп в комплексе и не «сдохнуть» на 2-й минуте: техника дыхания и экономичный подъём в бёрпи.',
      skillTags: ['#бёрпи', '#airbike', '#кроссфит', '#выносливость'],
      thumbnailUrl:
          'https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?auto=format&fit=crop&w=700&q=80',
      viewsCount: 392000,
      likesCount: 27100,
      durationLabel: '0:22',
      demoExerciseQuery: 'Велотренажёр Assault AirBike',
    ),
    CoachReelPost(
      id: 'reel_18',
      coachId: 'coach_sanzhar',
      coachName: 'Санжар Есенов',
      coachHandle: '@sanzhar_judo',
      coachEmoji: '🥋',
      city: 'Караганда',
      sport: 'Дзюдо',
      title: 'Нэ-вадза: креветка и выход из удержания',
      description:
          'Зажали в партере? Показываю раму предплечьями, уход тазом «креветкой» и мгновенный возврат гарда. Провожу живые разборы!',
      skillTags: ['#дзюдо', '#партер', '#креветка', '#самооборона'],
      thumbnailUrl:
          'https://images.pexels.com/photos/6765021/pexels-photo-6765021.jpeg?auto=compress&cs=tinysrgb&w=700',
      viewsCount: 178000,
      likesCount: 13900,
      durationLabel: '0:25',
      demoExerciseQuery: 'Креветка назад',
    ),
  ];

  static Map<String, List<ReelComment>> buildDefaultComments() => {
        'reel_1': const [
          ReelComment(
            id: 'rc_1',
            authorName: 'Данияр',
            authorHandle: '@daniyar_fit',
            text: 'После этого разбора наконец-то перестал заваливаться на нырке 🔥 Записался на пробную!',
            timeLabel: '2 ч',
          ),
          ReelComment(
            id: 'rc_2',
            authorName: 'Нурлан',
            authorHandle: '@nurlan_kz',
            text: 'Топ техника, Арман! В 3D особенно чётко видно работу задней ноги 🥊',
            timeLabel: '5 ч',
          ),
        ],
        'reel_2': const [
          ReelComment(
            id: 'rc_3',
            authorName: 'Асылбек',
            authorHandle: '@asyl_lift',
            text: '110 кг так легко залетели 💪 Хочу к тебе поставить взятие!',
            timeLabel: '1 ч',
          ),
        ],
        'reel_3': const [
          ReelComment(
            id: 'rc_4',
            authorName: 'Еркебулан',
            authorHandle: '@erke_mma',
            text: 'Чистейший проход в пятку! Сразу видно школу Шымкента 🤼',
            timeLabel: '3 ч',
          ),
        ],
      };
}
