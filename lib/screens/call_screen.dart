import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/impulse_sync_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/webrtc_call_engine.dart';

class CallScreen extends StatefulWidget {
  final DirectConversation conversation;
  final AppState state;
  final bool initialVideo;
  final bool isIncoming;
  final String? callId;

  const CallScreen({
    super.key,
    required this.conversation,
    required this.state,
    required this.initialVideo,
    this.isIncoming = false,
    this.callId,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late bool _isVideo;
  late final String _callId;
  late final WebRtcCallEngine _rtc;

  bool _isConnected = false;
  bool _micMuted = false;
  bool _speakerOn = true;
  bool _cameraOn = true;
  bool _frontCamera = true;
  bool _swapSelfToMain = false;
  bool _showFormGrid = false;
  bool _showSyncTimer = false;
  int _syncTimerSec = 45;
  bool _syncTimerRunning = false;
  bool _closing = false;

  int _elapsedSec = 0;
  bool _pendingAcceptReceived = false;
  bool _receivedRemoteOffer = false;
  Timer? _callTimer;
  Timer? _ringTimer;
  Timer? _acceptRetryTimer;
  Timer? _aiConnectTimer;
  Timer? _syncIntervalTimer;
  StreamSubscription<Map<String, dynamic>>? _signalSub;
  late final AnimationController _pulseCtrl;

  bool get _isAiCall => widget.conversation.isAiAssistant;

  @override
  void initState() {
    super.initState();
    _isVideo = widget.initialVideo;
    _cameraOn = widget.initialVideo;
    _callId = widget.callId ??
        'call_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(9999)}';

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _rtc = WebRtcCallEngine(
      onSignal: (type, payload) {
        widget.state.sendCallSignal(
          widget.conversation,
          type: type,
          callId: _callId,
          extra: payload,
        );
      },
    );
    _rtc.linkState.addListener(_onRtcLinkChanged);

    SoundService.instance.playCountdownBeep();

    if (_isAiCall) {
      _rtc.statusHint.value = 'Подключение к AI-коучу...';
      _aiConnectTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        SoundService.instance.playExerciseStart('Функционал');
        setState(() => _isConnected = true);
        _rtc.statusHint.value = 'AI-Коуч на связи';
        _startElapsedTimer();
      });
    } else {
      _signalSub = widget.state.callSignals.listen(_handleSignal);
      _startRealCallFlow();
    }
  }

  Future<void> _startRealCallFlow() async {
    await _rtc.initMedia(video: _isVideo);
    if (!mounted || _closing) return;

    if (widget.isIncoming) {
      _rtc.linkState.value = WebRtcLinkState.negotiating;
      _rtc.statusHint.value = 'Приняли звонок — устанавливаем связь...';
      _sendAccept();
      int acceptRetries = 0;
      _acceptRetryTimer = Timer.periodic(const Duration(milliseconds: 2500), (t) {
        if (!mounted || _closing || _receivedRemoteOffer || _isConnected) {
          t.cancel();
          return;
        }
        acceptRetries++;
        if (acceptRetries >= 6) {
          t.cancel();
          return;
        }
        _sendAccept();
      });
    } else {
      if (_pendingAcceptReceived) {
        _pendingAcceptReceived = false;
        _rtc.startOffer();
        return;
      }
      _rtc.linkState.value = WebRtcLinkState.ringing;
      _rtc.statusHint.value =
          'Вызываем ${widget.conversation.name} по сети...';
      _sendRing();
      int attempts = 0;
      _ringTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        if (!mounted ||
            _closing ||
            _rtc.linkState.value != WebRtcLinkState.ringing) {
          timer.cancel();
          return;
        }
        attempts++;
        if (attempts >= 15) {
          timer.cancel();
          _rtc.statusHint.value =
              'Нет ответа. Убедись, что друг открыл Kineto и ввёл код комнаты.';
          return;
        }
        _sendRing();
      });
    }
  }

  void _sendAccept() {
    widget.state.sendCallSignal(
      widget.conversation,
      type: 'call_accept',
      callId: _callId,
    );
  }

  void _sendRing() {
    widget.state.sendLiveCallRing(
      widget.conversation,
      isVideo: _isVideo,
      callId: _callId,
    );
  }

  void _onRtcLinkChanged() {
    if (!mounted) return;
    if (_rtc.linkState.value == WebRtcLinkState.connected && !_isConnected) {
      _ringTimer?.cancel();
      SoundService.instance.playExerciseStart('Функционал');
      setState(() => _isConnected = true);
      _startElapsedTimer();
    } else {
      setState(() {});
    }
  }

  void _handleSignal(Map<String, dynamic> pkt) {
    if (!mounted || _closing) return;
    final pktCallId = pkt['callId']?.toString() ?? '';
    final pktRoom = pkt['roomCode']?.toString().toUpperCase() ?? '';
    final myRoom = widget.conversation.roomCode.toUpperCase();
    if (pktCallId.isNotEmpty && pktCallId != _callId) {
      if (pktRoom.isEmpty || pktRoom != myRoom) return;
    }

    final type = pkt['type']?.toString() ?? '';
    switch (type) {
      case 'call_accept':
        if (!widget.isIncoming) {
          if (_rtc.linkState.value == WebRtcLinkState.ringing) {
            _ringTimer?.cancel();
            _rtc.startOffer();
          } else if (_rtc.linkState.value == WebRtcLinkState.idle) {
            // Ответ пришёл, пока локальная камера ещё открывается — стартуем сразу после initMedia()
            _pendingAcceptReceived = true;
          }
        }
        break;
      case 'rtc_offer':
        final sdp = pkt['sdp']?.toString() ?? '';
        if (sdp.isNotEmpty) {
          _receivedRemoteOffer = true;
          _acceptRetryTimer?.cancel();
          _rtc.handleRemoteOffer(sdp);
        }
        break;
      case 'rtc_answer':
        final sdp = pkt['sdp']?.toString() ?? '';
        if (sdp.isNotEmpty) {
          _rtc.handleRemoteAnswer(sdp);
        }
        break;
      case 'rtc_ice':
        _rtc.handleRemoteIce(pkt);
        break;
      case 'call_decline':
        _finishRemote('Собеседник отклонил звонок');
        break;
      case 'call_end':
        _finishRemote('Собеседник завершил звонок');
        break;
      case 'call_timer_sync':
        final sec = (pkt['sec'] as num?)?.toInt() ?? 45;
        final running = pkt['running'] == true;
        _applyRemoteTimer(sec, running);
        break;
    }
  }

  void _finishRemote(String message) {
    if (_closing || !mounted) return;
    _closing = true;
    _ringTimer?.cancel();
    _acceptRetryTimer?.cancel();
    _callTimer?.cancel();
    _syncIntervalTimer?.cancel();
    SoundService.instance.playRestStart();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
    Navigator.of(context).pop();
  }

  void _startElapsedTimer() {
    _callTimer?.cancel();
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSec++);
    });
  }

  void _applyRemoteTimer(int sec, bool running) {
    _syncIntervalTimer?.cancel();
    setState(() {
      _showSyncTimer = true;
      _syncTimerSec = sec;
      _syncTimerRunning = running;
    });
    if (running) {
      _runLocalSyncCountdown();
    }
  }

  void _runLocalSyncCountdown() {
    _syncIntervalTimer?.cancel();
    _syncIntervalTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_syncTimerSec > 1) {
        setState(() => _syncTimerSec--);
        if (_syncTimerSec <= 3) {
          SoundService.instance.playCountdownBeep();
        }
      } else {
        _syncIntervalTimer?.cancel();
        SoundService.instance.playRestStart();
        setState(() {
          _syncTimerSec = 0;
          _syncTimerRunning = false;
        });
      }
    });
  }

  void _toggleSyncTimer() {
    HapticFeedback.lightImpact();
    if (_syncTimerRunning) {
      _syncIntervalTimer?.cancel();
      setState(() => _syncTimerRunning = false);
      if (!_isAiCall) {
        widget.state.sendCallSignal(
          widget.conversation,
          type: 'call_timer_sync',
          callId: _callId,
          extra: {'sec': _syncTimerSec, 'running': false},
        );
      }
      return;
    }
    setState(() {
      _showSyncTimer = true;
      _syncTimerRunning = true;
      if (_syncTimerSec <= 0) _syncTimerSec = 45;
    });
    SoundService.instance.playExerciseStart(widget.conversation.specialty);
    if (!_isAiCall) {
      widget.state.sendCallSignal(
        widget.conversation,
        type: 'call_timer_sync',
        callId: _callId,
        extra: {'sec': _syncTimerSec, 'running': true},
      );
    }
    _runLocalSyncCountdown();
  }

  void _copyInviteForFriend() {
    final link = widget.state.buildAppInviteLink();
    final room = widget.conversation.roomCode;
    final text =
        'Заходи в Kineto «Импульс» — я тебе звоню! 📞\nКод комнаты: $room\nСсылка: $link';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Код комнаты и ссылка скопированы — отправь другу!'),
      ),
    );
  }

  void _openBackupWebRtcRoom() {
    final url = widget.state.buildVideoRoomUrl(widget.conversation);
    Clipboard.setData(ClipboardData(text: url));
    ImpulseSyncService.instance.openExternalUrl(url);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Резервная видеокомната (Jitsi) открыта и ссылка скопирована:\n$url',
        ),
      ),
    );
  }

  void _endCall() {
    if (_closing) return;
    _closing = true;
    HapticFeedback.mediumImpact();
    _callTimer?.cancel();
    _ringTimer?.cancel();
    _acceptRetryTimer?.cancel();
    _aiConnectTimer?.cancel();
    _syncIntervalTimer?.cancel();
    SoundService.instance.playRestStart();

    if (!_isAiCall) {
      widget.state.sendCallSignal(
        widget.conversation,
        type: 'call_end',
        callId: _callId,
      );
    }

    widget.state.sendDirectMessage(
      widget.conversation.id,
      ChatMessage(
        id: 'call_${DateTime.now().millisecondsSinceEpoch}',
        isMe: true,
        type: ChatMessageType.callLog,
        text: _isConnected
            ? (_isVideo ? 'Видеозвонок завершён' : 'Аудиозвонок завершён')
            : (_isVideo ? 'Пропущенный видеозвонок' : 'Пропущенный аудиозвонок'),
        timeLabel: AppState.nowTimeLabel(),
        isVideoCall: _isVideo,
        callDurationSec: _elapsedSec,
      ),
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showInCallQuickChat() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Быстрая заметка в «Импульс»',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Заметка по технике, весу или повторам...',
                      hintStyle:
                          const TextStyle(color: AppColors.textSecondaryDark),
                      filled: true,
                      fillColor: AppColors.darkBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                  onPressed: () {
                    final text = ctrl.text.trim();
                    if (text.isNotEmpty) {
                      widget.state.sendDirectMessage(
                        widget.conversation.id,
                        ChatMessage(
                          id: 'incall_${DateTime.now().millisecondsSinceEpoch}',
                          isMe: true,
                          type: ChatMessageType.text,
                          text: '📌 [Во время звонка] $text',
                          timeLabel: AppState.nowTimeLabel(),
                        ),
                      );
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(int sec) {
    final mm = (sec ~/ 60).toString().padLeft(2, '0');
    final ss = (sec % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  void dispose() {
    _signalSub?.cancel();
    _callTimer?.cancel();
    _ringTimer?.cancel();
    _acceptRetryTimer?.cancel();
    _aiConnectTimer?.cancel();
    _syncIntervalTimer?.cancel();
    _rtc.linkState.removeListener(_onRtcLinkChanged);
    _rtc.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conv = widget.conversation;
    final accent = conv.accentColor;

    return Scaffold(
      backgroundColor: const Color(0xFF07090E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Всегда смонтированный элемент удалённого WebRTC-потока (обеспечивает звук даже в аудиорежиме!)
          ValueListenableBuilder<bool>(
            valueListenable: _rtc.hasRemoteVideo,
            builder: (context, hasRemoteVid, _) {
              final showRemoteFullscreen =
                  hasRemoteVid && _isVideo && !_swapSelfToMain;
              return Positioned.fill(
                child: Opacity(
                  opacity: showRemoteFullscreen ? 1.0 : 0.01,
                  child: IgnorePointer(
                    child: _rtc.buildRemoteVideo(),
                  ),
                ),
              );
            },
          ),

          // 2. Фон студии ИЛИ локальная камера на весь экран (когда нажали «Моя камера»)
          ValueListenableBuilder<bool>(
            valueListenable: _rtc.hasRemoteVideo,
            builder: (context, hasRemoteVid, _) {
              if (_isVideo && _swapSelfToMain) {
                return _rtc.buildLocalVideo(compact: false);
              }
              if (hasRemoteVid && _isVideo) {
                return const SizedBox.shrink();
              }
              return RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (context, child) {
                    final wave = math.sin(_pulseCtrl.value * math.pi * 2);
                    return Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, _isVideo ? -0.22 : -0.1),
                          radius: 1.15 + wave * 0.05,
                          colors: [
                            accent.withAlpha(_isVideo ? 85 : 65),
                            const Color(0xFF101522),
                            const Color(0xFF07090E),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // 3. Центральный аватар + реальный статус WebRTC (когда удалённого видео ещё нет)
          ValueListenableBuilder<bool>(
            valueListenable: _rtc.hasRemoteVideo,
            builder: (context, hasRemoteVid, _) {
              if ((_isVideo && _swapSelfToMain) || (_isVideo && hasRemoteVid)) {
                return const SizedBox.shrink();
              }
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (context, child) {
                            final r = _pulseCtrl.value;
                            return Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 145 + r * 70,
                                  height: 145 + r * 70,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: accent
                                          .withAlpha(((1 - r) * 120).round()),
                                      width: 2,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 140,
                                  height: 140,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: accent.withAlpha(40),
                                    border: Border.all(
                                      color: accent.withAlpha(210),
                                      width: 2.8,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withAlpha(80),
                                        blurRadius: 34,
                                      ),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    conv.avatarEmoji,
                                    style: const TextStyle(fontSize: 62),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 18),
                      ValueListenableBuilder<String>(
                        valueListenable: _rtc.statusHint,
                        builder: (context, hint, _) {
                          final failed =
                              _rtc.linkState.value == WebRtcLinkState.failed;
                          return Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(155),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: _isConnected
                                        ? AppColors.primaryLime
                                        : (failed
                                            ? AppColors.streakCoral
                                            : Colors.white24),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _isConnected
                                            ? AppColors.primaryLime
                                            : (failed
                                                ? AppColors.streakCoral
                                                : AppColors.morningAmber),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        hint,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!_isConnected && !_isAiCall) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: Colors.white30),
                                      ),
                                      onPressed: _copyInviteForFriend,
                                      icon: const Icon(Icons.share_rounded,
                                          size: 16),
                                      label: Text(
                                        'Код ${conv.roomCode}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    FilledButton.tonalIcon(
                                      onPressed: _openBackupWebRtcRoom,
                                      icon: const Icon(
                                          Icons.video_call_rounded,
                                          size: 18),
                                      label: const Text(
                                        'Видеокомната (резерв)',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // 4. Биомеханическая сетка техники поверх видео
          if (_isVideo && _showFormGrid)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _FormCheckGridPainter(),
                  size: Size.infinite,
                ),
              ),
            ),

          // 5. Верхняя панель: имя, таймер, инструменты звонка
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _endCall,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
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
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                if (conv.isVerified) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.verified,
                                      size: 16, color: AppColors.xpBlue),
                                ],
                              ],
                            ),
                            Text(
                              _isConnected
                                  ? '${_isVideo ? 'Видеозвонок WebRTC' : 'Аудиозвонок WebRTC'} • ${_formatDuration(_elapsedSec)}'
                                  : (widget.isIncoming
                                      ? 'Подключаем звонок...'
                                      : 'Ожидание ответа ${conv.handle}...'),
                              style: TextStyle(
                                color: _isConnected
                                    ? AppColors.primaryLime
                                    : Colors.white70,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.xpBlue.withAlpha(220),
                          foregroundColor: AppColors.darkBg,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        onPressed: _openBackupWebRtcRoom,
                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                        label: const Text(
                          'Комната',
                          style: TextStyle(
                              fontSize: 11.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_isVideo)
                        _CallPillChip(
                          icon: Icons.grid_on_rounded,
                          label: _showFormGrid ? 'Сетка: ВКЛ' : 'Сетка техники',
                          active: _showFormGrid,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showFormGrid = !_showFormGrid);
                          },
                        ),
                      if (_isVideo)
                        _CallPillChip(
                          icon: Icons.flip_to_front_rounded,
                          label: _swapSelfToMain ? 'Собеседник' : 'Моя камера',
                          active: _swapSelfToMain,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                                () => _swapSelfToMain = !_swapSelfToMain);
                          },
                        ),
                      _CallPillChip(
                        icon: Icons.timer_outlined,
                        label: _showSyncTimer
                            ? 'Таймер: $_syncTimerSec с'
                            : 'Совм. таймер',
                        active: _showSyncTimer,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _showSyncTimer = !_showSyncTimer);
                        },
                      ),
                      _CallPillChip(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Чат',
                        active: false,
                        onTap: _showInCallQuickChat,
                      ),
                    ],
                  ),

                  if (_showSyncTimer) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(190),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: AppColors.primaryLime.withAlpha(160)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bolt, color: AppColors.primaryLime),
                          const SizedBox(width: 8),
                          Text(
                            '00:${_syncTimerSec.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Spacer(),
                          for (final preset in [30, 45, 60])
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: InkWell(
                                onTap: () {
                                  _syncIntervalTimer?.cancel();
                                  setState(() {
                                    _syncTimerSec = preset;
                                    _syncTimerRunning = false;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white12,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$preset с',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryLime,
                              foregroundColor: AppColors.darkBg,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            onPressed: _toggleSyncTimer,
                            child: Text(
                              _syncTimerRunning ? 'Стоп' : 'Старт',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 6. Реальное окно вашей веб-камеры (PiP)
          if (_isVideo && !_swapSelfToMain)
            Positioned(
              right: 16,
              bottom: 155,
              child: GestureDetector(
                onTap: () => setState(() => _swapSelfToMain = true),
                child: Container(
                  width: 112,
                  height: 154,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: const Color(0xFF141925),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.primaryLime.withAlpha(185),
                      width: 1.8,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, blurRadius: 16),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ValueListenableBuilder<bool>(
                        valueListenable: _rtc.hasLocalVideo,
                        builder: (context, hasCam, _) {
                          if (!hasCam || !_cameraOn) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _cameraOn
                                        ? Icons.videocam_outlined
                                        : Icons.videocam_off_rounded,
                                    color: Colors.white54,
                                    size: 26,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _cameraOn ? 'Камера...' : 'Выкл',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return _rtc.buildLocalVideo(compact: true);
                        },
                      ),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Вы • LIVE',
                            style: TextStyle(
                              color: AppColors.primaryLime,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 7. Нижняя панель управления звонком
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface.withAlpha(240),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _RoundCallControl(
                      icon: _micMuted
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      label: _micMuted ? 'Без звука' : 'Микрофон',
                      active: !_micMuted,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() => _micMuted = !_micMuted);
                        _rtc.setMicMuted(_micMuted);
                      },
                    ),
                    _RoundCallControl(
                      icon: _isVideo && _cameraOn
                          ? Icons.videocam_rounded
                          : Icons.videocam_off_rounded,
                      label: _isVideo ? 'Камера' : 'Вкл видео',
                      active: _isVideo && _cameraOn,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          if (!_isVideo) {
                            _isVideo = true;
                            _cameraOn = true;
                          } else {
                            _cameraOn = !_cameraOn;
                          }
                        });
                        _rtc.setCameraEnabled(_cameraOn);
                      },
                    ),
                    _RoundCallControl(
                      icon: _speakerOn
                          ? Icons.volume_up_rounded
                          : Icons.hearing_rounded,
                      label: _speakerOn ? 'Динамик' : 'Тихо',
                      active: _speakerOn,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() => _speakerOn = !_speakerOn);
                      },
                    ),
                    if (_isVideo)
                      _RoundCallControl(
                        icon: Icons.cameraswitch_rounded,
                        label: 'Зеркало',
                        active: _frontCamera,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setState(() => _frontCamera = !_frontCamera);
                          _rtc.setMirrored(_frontCamera);
                        },
                      ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: _endCall,
                          borderRadius: BorderRadius.circular(99),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: const BoxDecoration(
                              color: Color(0xFFEF4444),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.call_end_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Завершить',
                          style: TextStyle(
                            color: Color(0xFFFCA5A5),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallPillChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CallPillChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryLime : Colors.black.withAlpha(155),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: active ? AppColors.primaryLime : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? AppColors.darkBg : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: active ? AppColors.darkBg : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundCallControl extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RoundCallControl({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: active ? Colors.white12 : Colors.white.withAlpha(10),
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? Colors.white30 : Colors.white12,
              ),
            ),
            child: Icon(
              icon,
              color: active ? Colors.white : Colors.white54,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            color: active ? Colors.white70 : Colors.white38,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _FormCheckGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.primaryLime.withAlpha(65)
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 4; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int i = 1; i <= 3; i++) {
      final x = size.width * i / 4;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final centerPaint = Paint()
      ..color = AppColors.xpBlue.withAlpha(120)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
