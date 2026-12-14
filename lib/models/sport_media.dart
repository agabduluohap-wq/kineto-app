import 'package:flutter/material.dart';

class SportVisual {
  final String maleImageUrl;
  final String femaleImageUrl;
  final Color accentColor;
  final String taglineMale;
  final String taglineFemale;

  const SportVisual({
    required this.maleImageUrl,
    required this.femaleImageUrl,
    required this.accentColor,
    required this.taglineMale,
    required this.taglineFemale,
  });

  String imageForGender(String gender) =>
      gender == 'female' ? femaleImageUrl : maleImageUrl;

  String taglineForGender(String gender) =>
      gender == 'female' ? taglineFemale : taglineMale;
}

class SportMedia {
  static const Map<String, SportVisual> bySport = {
    'Бокс': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1517438322307-e67111335449?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFFFF5E3A),
      taglineMale: 'Скорость рук, удар и выносливость',
      taglineFemale: 'Фитбокс: рельеф, кардио и антистресс',
    ),
    'MMA': SportVisual(
      // Реальный боец MMA в октагоне (клетке) в перчатках
      maleImageUrl:
          'https://images.pexels.com/photos/5424537/pexels-photo-5424537.jpeg?auto=compress&cs=tinysrgb&w=900',
      // Реальная тренировка MMA в октагоне с девушкой
      femaleImageUrl:
          'https://images.pexels.com/photos/8612518/pexels-photo-8612518.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFFEF4444),
      taglineMale: 'Ударка, борьба и характер в октагоне',
      taglineFemale: 'Самооборона, тонус и взрывная форма',
    ),
    'Борьба': SportVisual(
      // Реальная борьба / грэпплинг на борцовском ковре
      maleImageUrl:
          'https://images.pexels.com/photos/11392224/pexels-photo-11392224.jpeg?auto=compress&cs=tinysrgb&w=900',
      femaleImageUrl:
          'https://images.pexels.com/photos/11392321/pexels-photo-11392321.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFFF59E0B),
      taglineMale: 'Мощь корпуса, шеи и взрывные проходы',
      taglineFemale: 'Сильный кор, баланс и выносливость',
    ),
    'Дзюдо': SportVisual(
      // Реальные дзюдоисты в дзюдоги на татами (не каратэ!)
      maleImageUrl:
          'https://images.pexels.com/photos/15545733/pexels-photo-15545733.jpeg?auto=compress&cs=tinysrgb&w=900',
      femaleImageUrl:
          'https://images.pexels.com/photos/6765021/pexels-photo-6765021.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFF00AFCA),
      taglineMale: 'Тандоку-рэнсю, учи-коми, хват и партер',
      taglineFemale: 'Координация, гибкость и техника бросков',
    ),
    'Силовые': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1518310383802-640c2de311b2?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFFC8FF00),
      taglineMale: 'Масса, рельеф и стальная сила',
      taglineFemale: 'Упругие ягодицы, тонус и стройный силуэт',
    ),
    'Кроссфит': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFFF97316),
      taglineMale: 'Тяжёлые WOD и максимальный функционал',
      taglineFemale: 'Жиросжигание и атлетичный рельеф',
    ),
    'Функционал': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFF38BDF8),
      taglineMale: 'Атлетизм, скорость и контроль тела',
      taglineFemale: 'Энергия, пресс и подтянутое тело',
    ),
    'Кардио и HIIT': SportVisual(
      maleImageUrl:
          'https://images.pexels.com/photos/1552242/pexels-photo-1552242.jpeg?auto=compress&cs=tinysrgb&w=900',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1538805060514-97d9cc17730c?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFFEC4899),
      taglineMale: 'Сушка, выносливость и взрывной пульс',
      taglineFemale: 'Сжигание калорий и лёгкость за 15 мин',
    ),
    'Растяжка': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.pexels.com/photos/4662356/pexels-photo-4662356.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFF10B981),
      taglineMale: 'Мобилити суставов и защита от травм',
      taglineFemale: 'Грация, шпагат и здоровая спина',
    ),
    'Йога': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1506126613408-eca07ce68773?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1575052814086-f385e2e2ad1b?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFF6366F1),
      taglineMale: 'Баланс, восстановление и фокус',
      taglineFemale: 'Гармония, гибкость и антистресс',
    ),
    'Пресс и Кор': SportVisual(
      maleImageUrl:
          'https://images.pexels.com/photos/2294361/pexels-photo-2294361.jpeg?auto=compress&cs=tinysrgb&w=900',
      femaleImageUrl:
          'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?auto=format&fit=crop&w=900&q=80',
      accentColor: Color(0xFF00E5A0),
      taglineMale: 'Рельефные 6 кубиков, нижний пресс и стальной кор',
      taglineFemale: 'Плоский живот, тонкая талия и сильный кор',
    ),
    'Жиросжигание': SportVisual(
      maleImageUrl:
          'https://images.pexels.com/photos/1552242/pexels-photo-1552242.jpeg?auto=compress&cs=tinysrgb&w=900',
      femaleImageUrl:
          'https://images.pexels.com/photos/3757954/pexels-photo-3757954.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFFFF4D6D),
      taglineMale: 'Табата, минус бока и ускорение метаболизма',
      taglineFemale: 'Минус калории, сушка и стройность дома за 12 мин',
    ),
    'Ягодицы и Ноги': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.pexels.com/photos/1552249/pexels-photo-1552249.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFFA855F7),
      taglineMale: 'Взрывные ноги, квадрицепсы и сильные ягодицы',
      taglineFemale: 'Упругие ягодицы, стройные бёдра и красивый силуэт',
    ),
    'Рельеф и Осанка': SportVisual(
      maleImageUrl:
          'https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?auto=format&fit=crop&w=900&q=80',
      femaleImageUrl:
          'https://images.pexels.com/photos/4498606/pexels-photo-4498606.jpeg?auto=compress&cs=tinysrgb&w=900',
      accentColor: Color(0xFF38BDF8),
      taglineMale: 'Тонус всего тела, рельеф рук и здоровая спина',
      taglineFemale: 'Красивые руки, королевская осанка и заряд энергии',
    ),
  };

  static SportVisual of(String sport) {
    return bySport[sport] ?? bySport['Силовые']!;
  }
}
