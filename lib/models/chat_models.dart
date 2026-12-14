import 'package:flutter/material.dart';

enum ContactRole { coach, student, buddy }

enum ChatMessageType { text, workout, voice, callLog }

class IncomingCallEvent {
  final String callId;
  final String callerPeerId;
  final String callerName;
  final String callerHandle;
  final String callerEmoji;
  final String roomCode;
  final bool isVideo;

  const IncomingCallEvent({
    required this.callId,
    required this.callerPeerId,
    required this.callerName,
    required this.callerHandle,
    required this.callerEmoji,
    required this.roomCode,
    required this.isVideo,
  });
}

class ChatMessage {
  final String id;
  final bool isMe;
  final ChatMessageType type;
  final String text;
  final String timeLabel;
  final bool isRead;
  final String? workoutId;
  final String? workoutTitle;
  final String? workoutSport;
  final int? workoutMinutes;
  final int? voiceDurationSec;
  final bool? isVideoCall;
  final int? callDurationSec;

  const ChatMessage({
    required this.id,
    required this.isMe,
    required this.type,
    required this.text,
    required this.timeLabel,
    this.isRead = true,
    this.workoutId,
    this.workoutTitle,
    this.workoutSport,
    this.workoutMinutes,
    this.voiceDurationSec,
    this.isVideoCall,
    this.callDurationSec,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'isMe': isMe,
        'type': type.name,
        'text': text,
        'timeLabel': timeLabel,
        'isRead': isRead,
        'workoutId': workoutId,
        'workoutTitle': workoutTitle,
        'workoutSport': workoutSport,
        'workoutMinutes': workoutMinutes,
        'voiceDurationSec': voiceDurationSec,
        'isVideoCall': isVideoCall,
        'callDurationSec': callDurationSec,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) {
    final typeName = j['type']?.toString() ?? 'text';
    final parsedType = ChatMessageType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => ChatMessageType.text,
    );
    return ChatMessage(
      id: j['id']?.toString() ?? 'msg',
      isMe: j['isMe'] == true,
      type: parsedType,
      text: j['text']?.toString() ?? '',
      timeLabel: j['timeLabel']?.toString() ?? '',
      isRead: j['isRead'] != false,
      workoutId: j['workoutId']?.toString(),
      workoutTitle: j['workoutTitle']?.toString(),
      workoutSport: j['workoutSport']?.toString(),
      workoutMinutes: (j['workoutMinutes'] as num?)?.toInt(),
      voiceDurationSec: (j['voiceDurationSec'] as num?)?.toInt(),
      isVideoCall: j['isVideoCall'] as bool?,
      callDurationSec: (j['callDurationSec'] as num?)?.toInt(),
    );
  }
}

class DirectConversation {
  final String id;
  final String name;
  final String handle;
  final String roomCode;
  final String avatarEmoji;
  final int accentColorValue;
  final ContactRole role;
  final String specialty;
  final String city;
  final double rating;
  bool isOnline;
  final bool isVerified;
  final bool isAiAssistant;
  bool isLivePeer;
  final String bio;
  int unreadCount;
  final int studentStreak;
  final String studentGoal;
  final List<ChatMessage> messages;

  DirectConversation({
    required this.id,
    required this.name,
    required this.handle,
    required this.roomCode,
    required this.avatarEmoji,
    required this.accentColorValue,
    required this.role,
    required this.specialty,
    required this.city,
    this.rating = 4.9,
    this.isOnline = true,
    this.isVerified = false,
    this.isAiAssistant = false,
    this.isLivePeer = false,
    this.bio = '',
    this.unreadCount = 0,
    this.studentStreak = 0,
    this.studentGoal = 'Сила',
    required this.messages,
  });

  Color get accentColor => Color(accentColorValue);

  String get roleLabel {
    if (isAiAssistant) return 'AI-Коуч';
    if (isLivePeer) return 'LIVE';
    switch (role) {
      case ContactRole.coach:
        return 'Тренер';
      case ContactRole.student:
        return 'Ученик';
      case ContactRole.buddy:
        return 'Атлет';
    }
  }

  String get lastMessagePreview {
    if (messages.isEmpty) return 'Начните диалог в Импульсе';
    final last = messages.last;
    switch (last.type) {
      case ChatMessageType.text:
        return last.text;
      case ChatMessageType.workout:
        return '🏋️ Тренировка: ${last.workoutTitle ?? last.text}';
      case ChatMessageType.voice:
        return '🎤 Голосовое (${last.voiceDurationSec ?? 8} сек)';
      case ChatMessageType.callLog:
        final isVid = last.isVideoCall == true;
        final sec = last.callDurationSec ?? 0;
        final mm = (sec ~/ 60).toString().padLeft(2, '0');
        final ss = (sec % 60).toString().padLeft(2, '0');
        return isVid ? '📹 Видеозвонок • $mm:$ss' : '📞 Аудиозвонок • $mm:$ss';
    }
  }

  String get lastTimeLabel => messages.isEmpty ? '' : messages.last.timeLabel;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'handle': handle,
        'roomCode': roomCode,
        'avatarEmoji': avatarEmoji,
        'accentColorValue': accentColorValue,
        'role': role.name,
        'specialty': specialty,
        'city': city,
        'rating': rating,
        'isOnline': isOnline,
        'isVerified': isVerified,
        'isAiAssistant': isAiAssistant,
        'isLivePeer': isLivePeer,
        'bio': bio,
        'unreadCount': unreadCount,
        'studentStreak': studentStreak,
        'studentGoal': studentGoal,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory DirectConversation.fromJson(Map<String, dynamic> j) {
    final roleName = j['role']?.toString() ?? 'coach';
    final parsedRole = ContactRole.values.firstWhere(
      (e) => e.name == roleName,
      orElse: () => ContactRole.coach,
    );
    final id = j['id']?.toString() ?? 'conv';
    return DirectConversation(
      id: id,
      name: j['name']?.toString() ?? 'Контакт',
      handle: j['handle']?.toString() ?? '@${id.replaceAll('_', '')}',
      roomCode: j['roomCode']?.toString() ?? 'KIN-LIVE',
      avatarEmoji: j['avatarEmoji']?.toString() ?? '💪',
      accentColorValue: (j['accentColorValue'] as num?)?.toInt() ?? 0xFFC8FF00,
      role: parsedRole,
      specialty: j['specialty']?.toString() ?? 'Фитнес',
      city: j['city']?.toString() ?? 'Алматы',
      rating: (j['rating'] as num?)?.toDouble() ?? 4.9,
      isOnline: j['isOnline'] == true,
      isVerified: j['isVerified'] == true,
      isAiAssistant: j['isAiAssistant'] == true,
      isLivePeer: j['isLivePeer'] == true,
      bio: j['bio']?.toString() ?? '',
      unreadCount: (j['unreadCount'] as num?)?.toInt() ?? 0,
      studentStreak: (j['studentStreak'] as num?)?.toInt() ?? 0,
      studentGoal: j['studentGoal']?.toString() ?? 'Сила',
      messages: (j['messages'] is List)
          ? (j['messages'] as List)
              .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
    );
  }
}

class CoachPlanDay {
  final String dayLabel;
  final String title;
  final String sport;
  final int rounds;
  final int roundRestSec;
  final String coachNotes;
  final List<String> exerciseIds;

  const CoachPlanDay({
    required this.dayLabel,
    required this.title,
    required this.sport,
    this.rounds = 3,
    this.roundRestSec = 45,
    this.coachNotes = '',
    required this.exerciseIds,
  });

  Map<String, dynamic> toJson() => {
        'dayLabel': dayLabel,
        'title': title,
        'sport': sport,
        'rounds': rounds,
        'roundRestSec': roundRestSec,
        'coachNotes': coachNotes,
        'exerciseIds': exerciseIds,
      };

  factory CoachPlanDay.fromJson(Map<String, dynamic> j) => CoachPlanDay(
        dayLabel: j['dayLabel']?.toString() ?? 'День 1',
        title: j['title']?.toString() ?? 'Тренировка',
        sport: j['sport']?.toString() ?? 'Функционал',
        rounds: (j['rounds'] as num?)?.toInt() ?? 3,
        roundRestSec: (j['roundRestSec'] as num?)?.toInt() ?? 45,
        coachNotes: j['coachNotes']?.toString() ?? '',
        exerciseIds: (j['exerciseIds'] is List)
            ? (j['exerciseIds'] as List).map((e) => e.toString()).toList()
            : [],
      );
}

class CoachTrainingPlan {
  final String id;
  final String title;
  final String coachName;
  final String coachHandle;
  final String studentId;
  final String studentName;
  final String goal;
  final String notes;
  final String createdAtLabel;
  final List<CoachPlanDay> days;
  final Set<int> completedDayIndices;

  CoachTrainingPlan({
    required this.id,
    required this.title,
    required this.coachName,
    required this.coachHandle,
    required this.studentId,
    required this.studentName,
    required this.goal,
    this.notes = '',
    required this.createdAtLabel,
    required this.days,
    Set<int>? completedDayIndices,
  }) : completedDayIndices = completedDayIndices ?? {};

  double get progress =>
      days.isEmpty ? 0.0 : (completedDayIndices.length / days.length).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'coachName': coachName,
        'coachHandle': coachHandle,
        'studentId': studentId,
        'studentName': studentName,
        'goal': goal,
        'notes': notes,
        'createdAtLabel': createdAtLabel,
        'days': days.map((d) => d.toJson()).toList(),
        'completedDayIndices': completedDayIndices.toList(),
      };

  factory CoachTrainingPlan.fromJson(Map<String, dynamic> j) =>
      CoachTrainingPlan(
        id: j['id']?.toString() ?? 'plan',
        title: j['title']?.toString() ?? 'Индивидуальный план',
        coachName: j['coachName']?.toString() ?? 'Тренер',
        coachHandle: j['coachHandle']?.toString() ?? '@coach',
        studentId: j['studentId']?.toString() ?? '',
        studentName: j['studentName']?.toString() ?? 'Ученик',
        goal: j['goal']?.toString() ?? 'Сила',
        notes: j['notes']?.toString() ?? '',
        createdAtLabel: j['createdAtLabel']?.toString() ?? 'Сегодня',
        days: (j['days'] is List)
            ? (j['days'] as List)
                .map((e) => CoachPlanDay.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : [],
        completedDayIndices: (j['completedDayIndices'] is List)
            ? (j['completedDayIndices'] as List)
                .map((e) => (e as num).toInt())
                .toSet()
            : {},
      );
}

List<DirectConversation> buildDefaultConversations() {
  return [
    DirectConversation(
      id: 'kino_ai_coach',
      name: 'Кино • AI-Коуч 24/7',
      handle: '@kino_ai',
      roomCode: 'KIN-AI24',
      avatarEmoji: '🐆',
      accentColorValue: 0xFFC8FF00,
      role: ContactRole.coach,
      specialty: 'Мгновенный подбор плана и разбор нагрузки',
      city: 'Kineto AI',
      rating: 5.0,
      isOnline: true,
      isVerified: true,
      isAiAssistant: true,
      bio: 'Умный помощник Kineto. Отвечает мгновенно 24/7, пока твой живой тренер на тренировке.',
      unreadCount: 0,
      messages: [
        const ChatMessage(
          id: 'm_ai1',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Салем! Я Кино AI-Коуч 🐆 Могу подобрать тренировку под твоё самочувствие прямо сейчас. А для общения и видеозвонков с реальными людьми — пригласи тренера или ученика по коду в «Импульсе»!',
          timeLabel: 'Сейчас',
        ),
      ],
    ),
    DirectConversation(
      id: 'coach_arman',
      name: 'Арман Сериков',
      handle: '@arman_box',
      roomCode: 'KIN-ARMAN',
      avatarEmoji: '🥊',
      accentColorValue: 0xFFFF5E3A,
      role: ContactRole.coach,
      specialty: 'Бокс & MMA • Мастер спорта',
      city: 'Алматы',
      rating: 4.9,
      isOnline: true,
      isVerified: true,
      bio: 'Живые тренировки 1-на-1, видео-разбор стойки и ударной техники. Подключайся в комнату по видеосвязи!',
      unreadCount: 1,
      messages: [
        const ChatMessage(
          id: 'm_a1',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Салем! Приглашаю в «Импульс» — отправляй отчёты после тренировок или запускай видеокомнату, разберём технику вживую 🥊',
          timeLabel: '10:15',
        ),
        const ChatMessage(
          id: 'm_a2',
          isMe: false,
          type: ChatMessageType.workout,
          text: 'Стартовый блок на скорость рук и работу ног',
          workoutId: 'wk_boxing_day',
          workoutTitle: 'Бокс: Взрывная работа ног и рук',
          workoutSport: 'Бокс',
          workoutMinutes: 16,
          timeLabel: '10:16',
        ),
      ],
    ),
    DirectConversation(
      id: 'coach_aigerim',
      name: 'Айгерим Нурлан',
      handle: '@aigerim_mob',
      roomCode: 'KIN-AIGR',
      avatarEmoji: '🧘‍♀️',
      accentColorValue: 0xFF38BDF8,
      role: ContactRole.coach,
      specialty: 'Йога, Мобилити & Реабилитация',
      city: 'Астана',
      rating: 5.0,
      isOnline: true,
      isVerified: true,
      bio: 'Безопасный фитнес при травмах коленей и спины. Индивидуальные видео-сессии.',
      unreadCount: 0,
      messages: [
        const ChatMessage(
          id: 'm_g1',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Привет! Если чувствуешь скованность в спине или плечах — пиши сюда, можем созвониться в видеокомнате 🌿',
          timeLabel: '09:41',
        ),
      ],
    ),
    DirectConversation(
      id: 'student_daniyar',
      name: 'Данияр Кайратов',
      handle: '@daniyar_fit',
      roomCode: 'KIN-DANI',
      avatarEmoji: '🔥',
      accentColorValue: 0xFFF59E0B,
      role: ContactRole.student,
      specialty: 'Ученик • Похудение и выносливость',
      city: 'Алматы',
      rating: 5.0,
      isOnline: true,
      isVerified: false,
      bio: 'Прохожу челлендж 30 дней MMA. Ищу тренера и напарников по видеосвязи.',
      unreadCount: 0,
      studentStreak: 6,
      studentGoal: 'Похудение',
      messages: [
        const ChatMessage(
          id: 'm_d1',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Привет! Закрыл 6-й день серии — готов подключиться на совместный видео-разбор приседа!',
          timeLabel: '11:20',
        ),
      ],
    ),
  ];
}
