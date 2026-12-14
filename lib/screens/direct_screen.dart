import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/workout_models.dart';
import '../services/impulse_sync_service.dart';
import '../theme/app_theme.dart';
import 'call_screen.dart';
import 'chat_room_screen.dart';
import 'coach_feed_screen.dart';
import 'coach_plan_builder_screen.dart';

class DirectScreen extends StatefulWidget {
  final AppState state;
  final ValueNotifier<int>? modeNotifier;

  const DirectScreen({
    super.key,
    required this.state,
    this.modeNotifier,
  });

  @override
  State<DirectScreen> createState() => _DirectScreenState();
}

class _DirectScreenState extends State<DirectScreen> {
  String _search = '';
  String _filter = 'all'; // all | live | coach | student
  int _localMode = 0; // 0 = Лента тренеров (Instagram Explore), 1 = Чаты и звонки

  int get _activeMode => widget.modeNotifier?.value ?? _localMode;

  void _setMode(int mode) {
    HapticFeedback.selectionClick();
    if (widget.modeNotifier != null) {
      widget.modeNotifier!.value = mode;
    }
    setState(() => _localMode = mode);
  }

  @override
  void initState() {
    super.initState();
    widget.modeNotifier?.addListener(_onModeChanged);
  }

  @override
  void dispose() {
    widget.modeNotifier?.removeListener(_onModeChanged);
    super.dispose();
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  void _openChat(DirectConversation conv) {
    HapticFeedback.selectionClick();
    widget.state.markConversationRead(conv.id);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(conversation: conv, state: widget.state),
      ),
    );
  }

  void _openQuickCall(DirectConversation conv, {required bool video}) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          conversation: conv,
          state: widget.state,
          initialVideo: video,
        ),
      ),
    );
  }

  void _copyMyInvite() {
    final code = widget.state.myInviteCode;
    final appLink = widget.state.buildAppInviteLink();
    final roomUrl = 'https://meet.jit.si/KinetoImpulse${code.replaceAll('-', '')}';
    final text =
        'Привет! Добавляйся ко мне в Kineto «Импульс» ⚡\nМой ник: ${widget.state.userHandle}\nКод комнаты: $code\nСсылка в приложение: $appLink\nРезервная видеокомната: $roomUrl';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Код $code и приглашение скопированы! Отправь другу — он сможет сразу написать и позвонить по сети.',
        ),
      ),
    );
  }

  void _showServerSettingsSheet() {
    ImpulseServerMode selectedMode = widget.state.impulseServerMode;
    final urlCtrl =
        TextEditingController(text: widget.state.customImpulseServerUrl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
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
                    Icon(Icons.dns_rounded, color: AppColors.primaryLime),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Сеть и сервер «Импульса»',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ValueListenableBuilder<ImpulseStatusInfo>(
                  valueListenable: ImpulseSyncService.instance.statusNotifier,
                  builder: (context, info, _) {
                    final dotColor = switch (info.status) {
                      ImpulseNetStatus.connected => AppColors.primaryLime,
                      ImpulseNetStatus.connecting ||
                      ImpulseNetStatus.reconnecting =>
                        AppColors.morningAmber,
                      ImpulseNetStatus.offline => AppColors.streakCoral,
                    };
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: dotColor.withAlpha(24),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: dotColor.withAlpha(110)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${info.shortLabel} • ${info.endpointLabel}',
                              style: const TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                SegmentedButton<ImpulseServerMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ImpulseServerMode.cloudRelay,
                      icon: Icon(Icons.public_rounded, size: 17),
                      label: Text('Облако (Интернет)'),
                    ),
                    ButtonSegment(
                      value: ImpulseServerMode.customServer,
                      icon: Icon(Icons.storage_rounded, size: 17),
                      label: Text('Свой сервер'),
                    ),
                  ],
                  selected: {selectedMode},
                  onSelectionChanged: (s) =>
                      setModalState(() => selectedMode = s.first),
                ),
                const SizedBox(height: 10),
                Text(
                  selectedMode == ImpulseServerMode.cloudRelay
                      ? 'Работает сразу через интернет между любыми устройствами. Друг вводит твой код ${widget.state.myInviteCode} — и вы сразу переписываетесь и созваниваетесь по WebRTC!'
                      : 'Подключение к выделенному серверу Kineto (server/kineto_server.dart) в локальной Wi-Fi сети или на Render / VPS.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryDark,
                    height: 1.35,
                  ),
                ),
                if (selectedMode == ImpulseServerMode.customServer) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Адрес WebSocket-сервера Kineto',
                      hintText: 'wss://impulse.kineto.kz/ws или ws://localhost:8787/ws',
                      prefixIcon: Icon(Icons.link_rounded),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Builder(
                  builder: (_) {
                    final ice = ImpulseTopicHelper.effectiveIceServers;
                    final stunCount = ice.where((e) => !e.isTurn).length;
                    final turnCount = ice.where((e) => e.isTurn).length;
                    final hasTlsTurn = ice.any(
                      (e) => e.urls.toLowerCase().startsWith('turns:'),
                    );
                    final hasDedicatedEnv =
                        ImpulseTopicHelper.envProductionServerUrl.isNotEmpty;
                    return Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.xpBlue.withAlpha(18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.xpBlue.withAlpha(90),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.hub_rounded,
                            size: 18,
                            color: AppColors.xpBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Глобальная связь WebRTC: $stunCount STUN + $turnCount TURN${hasTlsTurn ? " (вкл. 443 TLS)" : ""} • ${hasDedicatedEnv ? "Always-On сервер прошит" : "Облачный ретранслятор готов"}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          widget.state.reconnectImpulse();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Переподключаемся к серверу...')),
                          );
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Обновить'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryLime,
                          foregroundColor: AppColors.darkBg,
                        ),
                        onPressed: () {
                          final err = widget.state.setImpulseServerConfig(
                            mode: selectedMode,
                            customUrl: urlCtrl.text,
                          );
                          if (err != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('🛡️ $err'),
                                backgroundColor: const Color(0xFFEF4444),
                              ),
                            );
                            return;
                          }
                          Navigator.pop(ctx);
                        },
                        child: const Text(
                          'Подключить',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showJoinByCodeSheet() {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    ContactRole role =
        widget.state.isCoachMode ? ContactRole.student : ContactRole.coach;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.hub_rounded, color: AppColors.primaryLime),
                  SizedBox(width: 8),
                  Text(
                    'Подключить реального человека',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Введи код комнаты (например KIN-7A4K) или @никнейм тренера/ученика, чтобы открыть общий чат и видеокомнату.',
                style:
                    TextStyle(fontSize: 13, color: AppColors.textSecondaryDark),
              ),
              const SizedBox(height: 14),
              SegmentedButton<ContactRole>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ContactRole.coach,
                    icon: Icon(Icons.workspace_premium_outlined, size: 17),
                    label: Text('Тренер'),
                  ),
                  ButtonSegment(
                    value: ContactRole.student,
                    icon: Icon(Icons.school_outlined, size: 17),
                    label: Text('Ученик'),
                  ),
                  ButtonSegment(
                    value: ContactRole.buddy,
                    icon: Icon(Icons.group_outlined, size: 17),
                    label: Text('Напарник'),
                  ),
                ],
                selected: {role},
                onSelectionChanged: (s) => setModalState(() => role = s.first),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Код приглашения или @handle',
                  hintText: 'KIN-4829 или @trainer_kz',
                  prefixIcon: Icon(Icons.qr_code_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Имя контакта (необязательно)',
                  hintText: 'Например: Тренер Нурлан',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryLime,
                    foregroundColor: AppColors.darkBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    final raw = codeCtrl.text.trim();
                    if (raw.isEmpty) return;
                    final conv = widget.state.joinByInviteCode(
                      raw,
                      customName: nameCtrl.text,
                      role: role,
                    );
                    Navigator.pop(ctx);
                    _openChat(conv);
                  },
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text(
                    'Подключиться в Импульсе',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final aiConv = widget.state.conversations.cast<DirectConversation?>().firstWhere(
          (c) => c != null && c.isAiAssistant,
          orElse: () => null,
        );
    final realPeople =
        widget.state.conversations.where((c) => !c.isAiAssistant).toList();
    final onlinePeople = realPeople.where((c) => c.isOnline).toList();

    final filtered = realPeople.where((c) {
      if (_filter == 'live' && !c.isLivePeer) return false;
      if (_filter == 'coach' && c.role != ContactRole.coach) return false;
      if (_filter == 'student' && c.role != ContactRole.student) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return c.name.toLowerCase().contains(q) ||
            c.handle.toLowerCase().contains(q) ||
            c.roomCode.toLowerCase().contains(q) ||
            c.specialty.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final mode = _activeMode;
    final unreadCount = widget.state.totalUnreadMessages;

    return SafeArea(
      child: Column(
        children: [
          // Переключатель «🎬 Лента тренеров (Instagram)» ↔ «💬 Чаты и звонки»
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.explore_rounded, size: 17),
                    label: Text(
                      'Лента тренеров',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: const Icon(Icons.hub_rounded, size: 17),
                    label: Text(
                      unreadCount > 0 ? 'Чаты ($unreadCount)' : 'Чаты и звонки',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (s) => _setMode(s.first),
              ),
            ),
          ),
          if (mode == 0)
            Expanded(
              child: CoachFeedView(state: widget.state),
            )
          else
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Шапка «Импульс»
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        AppStrings.t(lang, 'nav_direct'),
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(width: 8),
                      ValueListenableBuilder<ImpulseStatusInfo>(
                        valueListenable:
                            ImpulseSyncService.instance.statusNotifier,
                        builder: (context, netInfo, _) {
                          final dotCol = switch (netInfo.status) {
                            ImpulseNetStatus.connected => AppColors.primaryLime,
                            ImpulseNetStatus.connecting ||
                            ImpulseNetStatus.reconnecting =>
                              AppColors.morningAmber,
                            ImpulseNetStatus.offline => AppColors.streakCoral,
                          };
                          return InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: _showServerSettingsSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: dotCol.withAlpha(30),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: dotCol.withAlpha(145),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: dotCol,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    netInfo.isOnline
                                        ? (widget.state.livePeersCount > 0
                                            ? 'СЕТЬ • ${widget.state.livePeersCount}'
                                            : 'СЕТЬ OK')
                                        : 'СЕРВЕР...',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: dotCol,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  Text(
                    widget.state.isCoachMode
                        ? 'Кабинет тренера • Живые ученики и видеосвязь'
                        : 'Реальные тренеры, атлеты и видеокомнаты',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryLime,
                  foregroundColor: AppColors.darkBg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _showJoinByCodeSheet,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text(
                  'Войти по коду',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Карточка твоего реального ID и кода приглашения
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.impulsePurple.withAlpha(42),
                  AppColors.xpBlue.withAlpha(32),
                ],
              ),
              border: Border.all(
                color: AppColors.xpBlue.withAlpha(110),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppColors.primaryLime,
                      child: Text(
                        widget.state.isCoachMode ? '🏆' : '⚡',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.state.userName} (${widget.state.userHandle})',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            'Твой код Импульса: ${widget.state.myInviteCode}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryLime,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _copyMyInvite,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text(
                        'Поделиться',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Передай другу код ${widget.state.myInviteCode} — он вводит его в «Войти по коду», и вы сразу общаетесь и созваниваетесь по WebRTC через интернет.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondaryDark,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Настройки сервера',
                      onPressed: _showServerSettingsSheet,
                      icon: const Icon(Icons.dns_outlined,
                          size: 20, color: AppColors.xpBlue),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Переключатель роли: Режим Ученика / Режим Тренера
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.directions_run_rounded, size: 18),
                  label: Text('Режим Ученика'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.sports_rounded, size: 18),
                  label: Text('Режим Тренера'),
                ),
              ],
              selected: {widget.state.isCoachMode},
              onSelectionChanged: (s) {
                HapticFeedback.selectionClick();
                widget.state.setCoachMode(s.first);
                widget.state.broadcastPresence();
                setState(() {
                  _filter = s.first ? 'student' : 'all';
                });
              },
            ),
          ),
          const SizedBox(height: 12),

          // Конструктор индивидуального плана тренировок для учеников (для тренера)
          if (widget.state.isCoachMode) ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryLime,
                  foregroundColor: AppColors.darkBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CoachPlanBuilderScreen(state: widget.state),
                    ),
                  );
                },
                icon: const Icon(Icons.assignment_add),
                label: const Text(
                  'Составить индивидуальный план ученику',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Закреплённая компактная карточка Кино AI-Коуч (отделена от реальных людей!)
          if (aiConv != null) ...[
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryLime.withAlpha(38),
                  child: Text(aiConv.avatarEmoji,
                      style: const TextStyle(fontSize: 22)),
                ),
                title: Row(
                  children: [
                    Text(
                      aiConv.name,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.impulsePurple.withAlpha(40),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'AI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.impulsePurple,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: const Text(
                  'Подбор тренировок 24/7 • мгновенные ответы',
                  style: TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openChat(aiConv),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Поиск по реальным людям, @handle и коду комнаты
          TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: 'Поиск по имени, @нику, коду или спорту...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Лента «Сейчас в Импульсе»
          if (onlinePeople.isNotEmpty) ...[
            const Text(
              'Сейчас в Импульсе • быстрый звонок',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondaryDark,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: onlinePeople.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final c = onlinePeople[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openChat(c),
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: c.isLivePeer
                                        ? AppColors.primaryLime
                                        : c.accentColor,
                                    width: 2.2,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 25,
                                  backgroundColor: c.accentColor.withAlpha(38),
                                  child: Text(
                                    c.avatarEmoji,
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 2,
                                bottom: 2,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLime,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(context)
                                          .scaffoldBackgroundColor,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            c.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Фильтры реальных контактов
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'Все люди (${realPeople.length})',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'LIVE (${widget.state.livePeersCount})',
                  selected: _filter == 'live',
                  onTap: () => setState(() => _filter = 'live'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Тренеры',
                  selected: _filter == 'coach',
                  onTap: () => setState(() => _filter = 'coach'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Ученики',
                  selected: _filter == 'student',
                  onTap: () => setState(() => _filter = 'student'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Список реальных диалогов
          if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.hub_outlined,
                        size: 40, color: AppColors.textSecondaryDark),
                    const SizedBox(height: 10),
                    const Text(
                      'В этом фильтре пока пусто',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: _showJoinByCodeSheet,
                      icon: const Icon(Icons.add),
                      label: const Text('Подключить человека по коду'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...filtered.map((conv) => _ConversationCard(
                  conversation: conv,
                  onTap: () => _openChat(conv),
                  onAudioCall: () => _openQuickCall(conv, video: false),
                  onVideoCall: () => _openQuickCall(conv, video: true),
                )),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      showCheckmark: false,
      label: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? AppColors.darkBg : null,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primaryLime,
      onSelected: (_) => onTap(),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  final DirectConversation conversation;
  final VoidCallback onTap;
  final VoidCallback onAudioCall;
  final VoidCallback onVideoCall;

  const _ConversationCard({
    required this.conversation,
    required this.onTap,
    required this.onAudioCall,
    required this.onVideoCall,
  });

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: c.accentColor.withAlpha(42),
                    child: Text(c.avatarEmoji,
                        style: const TextStyle(fontSize: 25)),
                  ),
                  if (c.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 13,
                        height: 13,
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
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (c.isVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              size: 15, color: AppColors.xpBlue),
                        ],
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.isLivePeer
                                ? AppColors.primaryLime.withAlpha(40)
                                : c.accentColor.withAlpha(32),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            c.roleLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: c.isLivePeer
                                  ? AppColors.primaryLime
                                  : c.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${c.handle} • ${c.specialty}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.xpBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.lastMessagePreview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: c.unreadCount > 0
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: c.unreadCount > 0
                            ? Theme.of(context).colorScheme.onSurface
                            : AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        c.lastTimeLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondaryDark,
                        ),
                      ),
                      if (c.unreadCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${c.unreadCount}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppColors.darkBg,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: onAudioCall,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.xpBlue.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.call_rounded,
                              size: 16, color: AppColors.xpBlue),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: onVideoCall,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime.withAlpha(35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.videocam_rounded,
                              size: 16, color: AppColors.primaryLime),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
