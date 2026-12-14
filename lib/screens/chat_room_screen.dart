import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/impulse_sync_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import 'call_screen.dart';
import 'coach_plan_builder_screen.dart';
import 'workout_player_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  final DirectConversation conversation;
  final AppState state;

  const ChatRoomScreen({
    super.key,
    required this.conversation,
    required this.state,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _isTyping = false;
  bool _isRecordingVoice = false;
  int _recordSec = 0;
  Timer? _recordTimer;
  String? _playingVoiceId;
  Timer? _voicePlayTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.markConversationRead(widget.conversation.id);
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _recordTimer?.cancel();
    _voicePlayTimer?.cancel();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollCtrl.hasClients) return;
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openCall({required bool video}) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          conversation: widget.conversation,
          state: widget.state,
          initialVideo: video,
        ),
      ),
    );
  }

  void _copyRoomInvite() {
    final url = widget.state.buildVideoRoomUrl(widget.conversation);
    final text =
        'Присоединяйся ко мне в Kineto «Импульс»!\nКод комнаты: ${widget.conversation.roomCode}\nВидеокомната: $url';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Приглашение и ссылка на видеокомнату скопированы!'),
      ),
    );
  }

  void _sendText(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    _msgCtrl.clear();

    widget.state.sendDirectMessage(
      widget.conversation.id,
      ChatMessage(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.text,
        text: text,
        timeLabel: AppState.nowTimeLabel(),
      ),
    );
    _scrollToBottom();

    // Честное разделение: автоответы ТОЛЬКО от Кино AI-Коуча, реальные люди отвечают сами!
    if (widget.conversation.isAiAssistant) {
      _scheduleAiReply(text);
    }
  }

  void _toggleVoiceRecording() {
    HapticFeedback.mediumImpact();
    if (!_isRecordingVoice) {
      setState(() {
        _isRecordingVoice = true;
        _recordSec = 1;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _recordSec++);
      });
    } else {
      _recordTimer?.cancel();
      final duration = _recordSec.clamp(1, 120);
      setState(() {
        _isRecordingVoice = false;
        _recordSec = 0;
      });
      SoundService.instance.playCountdownBeep();
      widget.state.sendDirectMessage(
        widget.conversation.id,
        ChatMessage(
          id: 'v_${DateTime.now().millisecondsSinceEpoch}',
          isMe: true,
          type: ChatMessageType.voice,
          text: 'Голосовое сообщение',
          voiceDurationSec: duration,
          timeLabel: AppState.nowTimeLabel(),
        ),
      );
      _scrollToBottom();
      if (widget.conversation.isAiAssistant) {
        _scheduleAiReply('голосовое');
      }
    }
  }

  void _togglePlayVoice(ChatMessage msg) {
    HapticFeedback.selectionClick();
    if (_playingVoiceId == msg.id) {
      _voicePlayTimer?.cancel();
      setState(() => _playingVoiceId = null);
      return;
    }
    SoundService.instance.playRestStart();
    setState(() => _playingVoiceId = msg.id);
    _voicePlayTimer?.cancel();
    _voicePlayTimer = Timer(
      Duration(seconds: (msg.voiceDurationSec ?? 5).clamp(2, 6)),
      () {
        if (mounted) setState(() => _playingVoiceId = null);
      },
    );
  }

  void _showAttachWorkoutSheet() {
    final allWorkouts = [
      ...widget.state.customWorkouts,
      ...sampleWorkouts.take(8),
    ];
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
              Text(
                widget.state.isCoachMode
                    ? 'Назначить тренировку ученику'
                    : 'Поделиться тренировкой в «Импульс»',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: allWorkouts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final w = allWorkouts[i];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryLime.withAlpha(35),
                        child: Icon(w.icon, color: AppColors.primaryLime),
                      ),
                      title: Text(
                        w.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle:
                          Text('${w.sport} • ${w.durationMin} мин • ${w.level}'),
                      trailing: const Icon(Icons.send_rounded,
                          color: AppColors.primaryLime),
                      onTap: () {
                        Navigator.pop(ctx);
                        widget.state.sendDirectMessage(
                          widget.conversation.id,
                          ChatMessage(
                            id: 'wk_${DateTime.now().millisecondsSinceEpoch}',
                            isMe: true,
                            type: ChatMessageType.workout,
                            text: widget.state.isCoachMode
                                ? 'Назначил тебе тренировку на сегодня 💪'
                                : 'Давай сделаем эту тренировку!',
                            workoutId: w.id,
                            workoutTitle: w.title,
                            workoutSport: w.sport,
                            workoutMinutes: w.durationMin,
                            timeLabel: AppState.nowTimeLabel(),
                          ),
                        );
                        _scrollToBottom();
                        if (widget.conversation.isAiAssistant) {
                          _scheduleAiReply('тренировка');
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _scheduleAiReply(String userText) {
    final lower = userText.toLowerCase();
    setState(() => _isTyping = true);

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final conv = widget.conversation;
      ChatMessage reply;
      if (lower.contains('трениров') ||
          lower.contains('план') ||
          lower.contains('назнач')) {
        final rec = widget.state.recommendedWorkout;
        reply = ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isMe: false,
          type: ChatMessageType.workout,
          text:
              'Подобрал оптимальную тренировку под твоё самочувствие (${widget.state.dailyReadiness}) и цель «${widget.state.userGoal}» 👇',
          workoutId: rec.id,
          workoutTitle: rec.title,
          workoutSport: rec.sport,
          workoutMinutes: rec.durationMin,
          timeLabel: AppState.nowTimeLabel(),
        );
      } else if (lower.contains('тяжел') || lower.contains('устал')) {
        reply = ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Понимаю! Выбери «Устал» в чек-ине на Главной или активируй «День восстановления» ❄️ — серия сохранится, а мышцы восстановятся.',
          timeLabel: AppState.nowTimeLabel(),
        );
      } else {
        reply = ChatMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isMe: false,
          type: ChatMessageType.text,
          text:
              'Я на связи 24/7 🐆 Могу составить план на сегодня, а если нужен живой разбор техники — открой диалог с реальным тренером в «Импульсе» и нажми 📹!',
          timeLabel: AppState.nowTimeLabel(),
        );
      }

      widget.state.receiveDirectReply(conv.id, reply);
      setState(() => _isTyping = false);
      _scrollToBottom();
    });
  }

  @override
  Widget build(BuildContext context) {
    final conv = widget.conversation;
    final quickChips = conv.isAiAssistant
        ? const [
            'Подбери тренировку 🏋️',
            'Сегодня чувствую усталость',
            'Совет по питанию и воде',
          ]
        : widget.state.isCoachMode
            ? const [
                'Отличная работа! 🔥',
                'Заходи в видеокомнату 📹',
                'Проверь осанку и дыхание',
                'Возьми день восстановления ❄️',
              ]
            : const [
                'Проверь технику по видео 📹',
                'Назначь тренировку 🏋️',
                'Когда удобно созвониться? 📞',
                'Выполнил сегодняшнюю цель 💪',
              ];

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.surface,
            titleSpacing: 0,
            title: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: conv.accentColor.withAlpha(45),
                      child: Text(conv.avatarEmoji,
                          style: const TextStyle(fontSize: 20)),
                    ),
                    if (conv.isOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.surface,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              conv.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (conv.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified,
                                size: 15, color: AppColors.xpBlue),
                          ],
                        ],
                      ),
                      Text(
                        _isTyping
                            ? 'печатает...'
                            : '${conv.handle} • ${conv.isLivePeer ? 'LIVE в сети' : conv.city}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _isTyping || conv.isLivePeer
                              ? AppColors.primaryLime
                              : AppColors.xpBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (!conv.isAiAssistant) ...[
                IconButton(
                  tooltip: widget.state.e2eeEnabled
                      ? 'Сквозное шифрование E2EE активно (проверить ключ)'
                      : 'Шифрование E2EE отключено',
                  onPressed: () {
                    final roomFp = KinetoSecurityService.roomSafetyFingerprint(
                        conv.roomCode);
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Row(
                          children: [
                            Icon(
                              widget.state.e2eeEnabled
                                  ? Icons.enhanced_encryption_rounded
                                  : Icons.no_encryption_gmailerrorred_rounded,
                              color: AppColors.primaryLime,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text('Защита чата Kineto Shield'),
                            ),
                          ],
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.state.e2eeEnabled
                                  ? 'Сообщения, индивидуальные планы и WebRTC-звонки в этой комнате зашифрованы сквозным шифрованием ChaCha20-HMAC-SHA256. Ни сервер, ни посредники не могут их прочитать.'
                                  : 'Включите сквозное шифрование E2EE в разделе Профиль → Кибербезопасность.',
                              style: const TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Криптографический отпечаток комнаты (сверьте с собеседником):',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              roomFp,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w900,
                                color: AppColors.xpBlue,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        actions: [
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLime,
                              foregroundColor: AppColors.darkBg,
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Понятно'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: Icon(
                    widget.state.e2eeEnabled
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded,
                    size: 19,
                    color: widget.state.e2eeEnabled
                        ? AppColors.primaryLime
                        : Colors.orangeAccent,
                  ),
                ),
                if (widget.state.isCoachMode)
                  IconButton(
                    tooltip: 'Составить индивидуальный план',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CoachPlanBuilderScreen(
                            state: widget.state,
                            initialStudent: conv,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.assignment_add,
                        color: AppColors.morningAmber),
                  ),
                IconButton(
                  tooltip: 'Аудиозвонок',
                  onPressed: () => _openCall(video: false),
                  icon: const Icon(Icons.call_rounded, color: AppColors.xpBlue),
                ),
                IconButton(
                  tooltip: 'Видеозвонок (камера + WebRTC)',
                  onPressed: () => _openCall(video: true),
                  icon: const Icon(Icons.videocam_rounded,
                      color: AppColors.primaryLime),
                ),
              ],
              const SizedBox(width: 4),
            ],
          ),
          body: Column(
            children: [
              // Информационная полоска комнаты и приглашения реального человека
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                color: conv.accentColor.withAlpha(22),
                child: Row(
                  children: [
                    Icon(
                      conv.isAiAssistant
                          ? Icons.auto_awesome_rounded
                          : Icons.hub_rounded,
                      size: 16,
                      color: conv.accentColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        conv.isAiAssistant
                            ? 'AI-помощник Kineto • мгновенные ответы 24/7'
                            : 'Комната ${conv.roomCode} • ${conv.isLivePeer ? 'Реальный собеседник подключён' : 'Пригласи по ссылке для видеосвязи'}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!conv.isAiAssistant)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _copyRoomInvite,
                        icon: const Icon(Icons.share_rounded, size: 15),
                        label: const Text(
                          'Пригласить',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),

              // Список сообщений
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  itemCount: conv.messages.length,
                  itemBuilder: (context, index) {
                    final msg = conv.messages[index];
                    return _buildMessageBubble(context, msg);
                  },
                ),
              ),

              // Быстрые подсказки
              SizedBox(
                height: 40,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  scrollDirection: Axis.horizontal,
                  itemCount: quickChips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ActionChip(
                    label: Text(
                      quickChips[i],
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => _sendText(quickChips[i]),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Нижняя панель ввода
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                          color: Theme.of(context).colorScheme.outline),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Отправить тренировку',
                        onPressed: _showAttachWorkoutSheet,
                        icon: const Icon(Icons.fitness_center_rounded,
                            color: AppColors.primaryLime),
                      ),
                      Expanded(
                        child: _isRecordingVoice
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.streakCoral.withAlpha(35),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: AppColors.streakCoral),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.fiber_manual_record,
                                        color: AppColors.streakCoral, size: 16),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Запись голосового • 00:${_recordSec.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.streakCoral,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : TextField(
                                controller: _msgCtrl,
                                textInputAction: TextInputAction.send,
                                onSubmitted: _sendText,
                                decoration: InputDecoration(
                                  hintText: 'Сообщение в Импульс...',
                                  filled: true,
                                  fillColor:
                                      Theme.of(context).scaffoldBackgroundColor,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(22),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: _isRecordingVoice
                            ? 'Отправить голосовое'
                            : 'Записать голосовое',
                        style: IconButton.styleFrom(
                          backgroundColor: _isRecordingVoice
                              ? AppColors.streakCoral
                              : AppColors.xpBlue.withAlpha(35),
                          foregroundColor: _isRecordingVoice
                              ? Colors.white
                              : AppColors.xpBlue,
                        ),
                        onPressed: _toggleVoiceRecording,
                        icon: Icon(_isRecordingVoice
                            ? Icons.stop_rounded
                            : Icons.mic_rounded),
                      ),
                      if (!_isRecordingVoice) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Отправить',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primaryLime,
                            foregroundColor: AppColors.darkBg,
                          ),
                          onPressed: () => _sendText(_msgCtrl.text),
                          icon: const Icon(Icons.send_rounded),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(BuildContext context, ChatMessage msg) {
    final isMe = msg.isMe;
    final align = isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final bubbleBg = isMe
        ? AppColors.primaryLime
        : Theme.of(context).colorScheme.surface;
    final textColor = isMe
        ? AppColors.darkBg
        : Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: bubbleBg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isMe ? 18 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 18),
              ),
              border: isMe
                  ? null
                  : Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (msg.type == ChatMessageType.workout)
                  _buildWorkoutCardContent(context, msg, textColor, isMe)
                else if (msg.type == ChatMessageType.voice)
                  _buildVoiceContent(msg, textColor, isMe)
                else if (msg.type == ChatMessageType.callLog)
                  _buildCallLogContent(msg, textColor, isMe)
                else
                  Text(
                    msg.text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      msg.timeLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: isMe
                            ? AppColors.darkBg.withAlpha(165)
                            : AppColors.textSecondaryDark,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.done_all_rounded,
                        size: 14,
                        color: AppColors.darkBg.withAlpha(190),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkoutCardContent(
      BuildContext context, ChatMessage msg, Color textColor, bool isMe) {
    final workout = widget.state.findWorkoutById(msg.workoutId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (msg.text.isNotEmpty) ...[
          Text(
            msg.text,
            style: TextStyle(
                color: textColor, fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isMe
                ? AppColors.darkBg.withAlpha(24)
                : Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isMe
                    ? AppColors.darkBg
                    : AppColors.primaryLime.withAlpha(35),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  size: 18,
                  color: AppColors.primaryLime,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msg.workoutTitle ?? 'Тренировка Kineto',
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${msg.workoutSport ?? 'Фитнес'} • ${msg.workoutMinutes ?? 15} мин',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isMe
                            ? AppColors.darkBg.withAlpha(180)
                            : AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              if (workout != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        isMe ? AppColors.darkBg : AppColors.primaryLime,
                    foregroundColor:
                        isMe ? AppColors.primaryLime : AppColors.darkBg,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WorkoutPreviewScreen(
                          workout: workout,
                          state: widget.state,
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'Начать',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceContent(ChatMessage msg, Color textColor, bool isMe) {
    final playing = _playingVoiceId == msg.id;
    return InkWell(
      onTap: () => _togglePlayVoice(msg),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isMe ? AppColors.darkBg : AppColors.xpBlue,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: isMe ? AppColors.primaryLime : Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: List.generate(12, (i) {
                  final barH = 8.0 + ((i * 7) % 14);
                  return Container(
                    width: 3,
                    height: playing ? (barH + 4) : barH,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      color: playing
                          ? (isMe ? AppColors.darkBg : AppColors.primaryLime)
                          : textColor.withAlpha(140),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 4),
              Text(
                'Голосовое • 00:${(msg.voiceDurationSec ?? 12).toString().padLeft(2, '0')}',
                style: TextStyle(
                  color: textColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCallLogContent(ChatMessage msg, Color textColor, bool isMe) {
    final isVid = msg.isVideoCall == true;
    final sec = msg.callDurationSec ?? 0;
    final mm = (sec ~/ 60).toString().padLeft(2, '0');
    final ss = (sec % 60).toString().padLeft(2, '0');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isVid ? Icons.videocam_rounded : Icons.call_rounded,
          color: isMe ? AppColors.darkBg : AppColors.xpBlue,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isVid ? 'Видеозвонок' : 'Аудиозвонок',
              style: TextStyle(
                  color: textColor, fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
            Text(
              sec > 0 ? 'Длительность $mm:$ss' : 'Звонок завершён',
              style: TextStyle(
                color: isMe
                    ? AppColors.darkBg.withAlpha(180)
                    : AppColors.textSecondaryDark,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: isMe ? AppColors.darkBg : AppColors.primaryLime,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
          ),
          onPressed: () {
            if (isVid) {
              final url = widget.state.buildVideoRoomUrl(widget.conversation);
              ImpulseSyncService.instance.openExternalUrl(url);
            }
            _openCall(video: isVid);
          },
          child: const Text('Повторить',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        ),
      ],
    );
  }
}
