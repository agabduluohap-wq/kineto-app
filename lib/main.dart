import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'l10n/app_strings.dart';
import 'models/workout_models.dart';
import 'screens/call_screen.dart';
import 'screens/direct_screen.dart';
import 'screens/home_screen.dart';
import 'screens/nutrition_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/security_center_screen.dart';
import 'screens/workouts_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ограничиваем кэш декодированных изображений — защита от утечек RAM и фризов
  PaintingBinding.instance.imageCache.maximumSize = 80;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 60 << 20; // 60 МБ
  final state = AppState();
  await state.loadFromStorage();
  state.startImpulseSync();
  runApp(KinetoApp(state: state));
}

/// Корневой виджет: пересобирает MaterialApp ТОЛЬКО при смене темы, языка или статуса онбординга,
/// а не при каждом нажатии кнопки внутри приложения!
class KinetoApp extends StatefulWidget {
  final AppState state;
  const KinetoApp({super.key, required this.state});

  @override
  State<KinetoApp> createState() => _KinetoAppState();
}

class _KinetoAppState extends State<KinetoApp> {
  late bool _isDark = widget.state.isDark;
  late bool _onboardingCompleted = widget.state.onboardingCompleted;

  void _onAppRootStateChanged() {
    final darkNow = widget.state.isDark;
    final onbNow = widget.state.onboardingCompleted;
    if (darkNow != _isDark || onbNow != _onboardingCompleted) {
      if (mounted) {
        setState(() {
          _isDark = darkNow;
          _onboardingCompleted = onbNow;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onAppRootStateChanged);
  }

  @override
  void didUpdateWidget(covariant KinetoApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_onAppRootStateChanged);
      _isDark = widget.state.isDark;
      _onboardingCompleted = widget.state.onboardingCompleted;
      widget.state.addListener(_onAppRootStateChanged);
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_onAppRootStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kineto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: KinetoPrivacyLifecycleShield(
            state: widget.state,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: _onboardingCompleted
          ? MainShell(state: widget.state)
          : ListenableBuilder(
              listenable: widget.state,
              builder: (_, _) => OnboardingScreen(state: widget.state),
            ),
    );
  }
}

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final ValueNotifier<int> _impulseMode = ValueNotifier<int>(0);
  final ValueNotifier<int> _workoutsTab = ValueNotifier<int>(0);

  // Отслеживаем только оболочечные поля, чтобы MainShell не пересобирался на каждый клик внутри экранов
  late String _lang = widget.state.language;
  late int _unread = widget.state.totalUnreadMessages;
  IncomingCallEvent? _incoming;
  late String _userName = widget.state.userName;
  late int _level = widget.state.level;
  late int _streak = widget.state.streak;
  late bool _isCoachMode = widget.state.isCoachMode;
  late bool _isDark = widget.state.isDark;

  void _onSubTabChanged() {
    if (mounted) setState(() {});
  }

  void _onShellStateChanged() {
    final s = widget.state;
    if (s.language != _lang ||
        s.totalUnreadMessages != _unread ||
        s.incomingCall?.callId != _incoming?.callId ||
        s.userName != _userName ||
        s.level != _level ||
        s.streak != _streak ||
        s.isCoachMode != _isCoachMode ||
        s.isDark != _isDark) {
      _lang = s.language;
      _unread = s.totalUnreadMessages;
      _incoming = s.incomingCall;
      _userName = s.userName;
      _level = s.level;
      _streak = s.streak;
      _isCoachMode = s.isCoachMode;
      _isDark = s.isDark;
      if (mounted) setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _incoming = widget.state.incomingCall;
    _impulseMode.addListener(_onSubTabChanged);
    _workoutsTab.addListener(_onSubTabChanged);
    widget.state.addListener(_onShellStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onShellStateChanged);
    _impulseMode.removeListener(_onSubTabChanged);
    _workoutsTab.removeListener(_onSubTabChanged);
    _impulseMode.dispose();
    _workoutsTab.dispose();
    super.dispose();
  }

  void _openWorkoutsCatalog() {
    _workoutsTab.value = 0;
    setState(() => _currentIndex = 1);
  }

  void _openKzGyms() {
    _workoutsTab.value = 3;
    setState(() => _currentIndex = 1);
  }

  void _openCoachFeed() {
    _impulseMode.value = 0;
    setState(() => _currentIndex = 2);
  }

  void _openImpulseChats() {
    _impulseMode.value = 1;
    setState(() => _currentIndex = 2);
  }

  void _acceptIncomingCall(IncomingCallEvent call) {
    widget.state.dismissIncomingCall();
    final conv = widget.state.getConversation(call.callerPeerId) ??
        widget.state.joinByInviteCode(
          call.roomCode,
          customName: call.callerName,
        );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          conversation: conv,
          state: widget.state,
          initialVideo: call.isVideo,
          isIncoming: true,
          callId: call.callId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.state.language;
    final unread = widget.state.totalUnreadMessages;
    final incoming = widget.state.incomingCall;
    final isWide = MediaQuery.of(context).size.width >= 860;

    final screens = [
      _LazyTabSlot(
        active: _currentIndex == 0,
        state: widget.state,
        builder: (_) => HomeScreen(
          state: widget.state,
          onOpenChallenges: () {
            _workoutsTab.value = 2;
            setState(() => _currentIndex = 1);
          },
          onOpenKzGyms: _openKzGyms,
          onOpenDirect: _openImpulseChats,
          onOpenCoachFeed: _openCoachFeed,
          onOpenNutrition: () => setState(() => _currentIndex = 3),
        ),
      ),
      _LazyTabSlot(
        active: _currentIndex == 1,
        state: widget.state,
        builder: (_) => WorkoutsScreen(
          state: widget.state,
          tabNotifier: _workoutsTab,
        ),
      ),
      _LazyTabSlot(
        active: _currentIndex == 2,
        state: widget.state,
        builder: (_) => DirectScreen(
          state: widget.state,
          modeNotifier: _impulseMode,
        ),
      ),
      _LazyTabSlot(
        active: _currentIndex == 3,
        state: widget.state,
        builder: (_) => NutritionScreen(state: widget.state),
      ),
      _LazyTabSlot(
        active: _currentIndex == 4,
        state: widget.state,
        builder: (_) => ProgressScreen(
          state: widget.state,
          onOpenDirect: _openImpulseChats,
        ),
      ),
      _LazyTabSlot(
        active: _currentIndex == 5,
        state: widget.state,
        builder: (_) => ProfileScreen(
          state: widget.state,
          onOpenDirect: _openImpulseChats,
        ),
      ),
    ];

    final mainContent = Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isWide ? 820 : double.infinity),
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
        ),
        // Живой баннер входящего аудио/видеозвонка в «Импульсе»
        if (incoming != null)
          Positioned(
            top: 14,
            left: 16,
            right: 16,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Material(
                    elevation: 14,
                    borderRadius: BorderRadius.circular(22),
                    color: AppColors.darkSurfaceElevated,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.primaryLime,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                AppColors.primaryLime.withAlpha(40),
                            child: Text(incoming.callerEmoji,
                                style: const TextStyle(fontSize: 22)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  incoming.isVideo
                                      ? '📹 Входящий видеозвонок'
                                      : '📞 Входящий аудиозвонок',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryLime,
                                  ),
                                ),
                                Text(
                                  '${incoming.callerName} (${incoming.callerHandle})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: widget.state.declineIncomingCall,
                            icon: const Icon(Icons.call_end_rounded),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primaryLime,
                              foregroundColor: AppColors.darkBg,
                            ),
                            onPressed: () => _acceptIncomingCall(incoming),
                            icon: Icon(incoming.isVideo
                                ? Icons.videocam_rounded
                                : Icons.call_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    if (isWide) {
      // Премиальная десктоп/веб-компоновка с боковой панелью NavigationRail
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 220,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primaryLime,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.bolt_rounded,
                                color: AppColors.darkBg, size: 22),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KINETO',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                'PRO • v20.0',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.xpBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    _RailItem(
                      icon: Icons.local_fire_department_outlined,
                      activeIcon: Icons.local_fire_department,
                      label: AppStrings.t(lang, 'nav_home'),
                      selected: _currentIndex == 0,
                      onTap: () => setState(() => _currentIndex = 0),
                    ),
                    _RailItem(
                      icon: Icons.fitness_center_outlined,
                      activeIcon: Icons.fitness_center,
                      label: AppStrings.t(lang, 'nav_workouts'),
                      selected: _currentIndex == 1 && _workoutsTab.value != 3,
                      onTap: _openWorkoutsCatalog,
                    ),
                    _RailItem(
                      icon: Icons.location_city_outlined,
                      activeIcon: Icons.location_city_rounded,
                      label: 'Залы РК 🇰🇿',
                      selected: _currentIndex == 1 && _workoutsTab.value == 3,
                      onTap: _openKzGyms,
                    ),
                    _RailItem(
                      icon: Icons.explore_outlined,
                      activeIcon: Icons.explore_rounded,
                      label: 'Лента тренеров',
                      selected: _currentIndex == 2 && _impulseMode.value == 0,
                      onTap: _openCoachFeed,
                    ),
                    _RailItem(
                      icon: Icons.hub_outlined,
                      activeIcon: Icons.hub_rounded,
                      label: AppStrings.t(lang, 'nav_direct'),
                      badgeCount: unread,
                      selected: _currentIndex == 2 && _impulseMode.value == 1,
                      onTap: _openImpulseChats,
                    ),
                    _RailItem(
                      icon: Icons.restaurant_outlined,
                      activeIcon: Icons.restaurant_rounded,
                      label: AppStrings.t(lang, 'nav_nutrition'),
                      selected: _currentIndex == 3,
                      onTap: () => setState(() => _currentIndex = 3),
                    ),
                    _RailItem(
                      icon: Icons.bar_chart_outlined,
                      activeIcon: Icons.bar_chart,
                      label: AppStrings.t(lang, 'nav_progress'),
                      selected: _currentIndex == 4,
                      onTap: () => setState(() => _currentIndex = 4),
                    ),
                    _RailItem(
                      icon: Icons.person_outline,
                      activeIcon: Icons.person,
                      label: AppStrings.t(lang, 'nav_profile'),
                      selected: _currentIndex == 5,
                      onTap: () => setState(() => _currentIndex = 5),
                    ),
                    const Spacer(),
                    // Мини-карточка атлета внизу сайдбара
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  AppColors.primaryLime.withAlpha(45),
                              child: Text(
                                widget.state.isCoachMode ? '🏆' : '⚡',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.state.userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Ур. ${widget.state.level} • 🔥 ${widget.state.streak}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Сменить тему',
                              onPressed: () => widget.state
                                  .toggleTheme(!widget.state.isDark),
                              icon: Icon(
                                widget.state.isDark
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: mainContent),
          ],
        ),
      );
    }

    return Scaffold(
      body: mainContent,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            HapticFeedback.lightImpact();
            setState(() => _currentIndex = index);
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.local_fire_department_outlined),
              selectedIcon: const Icon(Icons.local_fire_department),
              label: AppStrings.t(lang, 'nav_home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.fitness_center_outlined),
              selectedIcon: const Icon(Icons.fitness_center),
              label: AppStrings.t(lang, 'nav_workouts'),
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.hub_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.hub_rounded),
              ),
              label: AppStrings.t(lang, 'nav_direct'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.restaurant_outlined),
              selectedIcon: const Icon(Icons.restaurant_rounded),
              label: AppStrings.t(lang, 'nav_nutrition'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart),
              label: AppStrings.t(lang, 'nav_progress'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: AppStrings.t(lang, 'nav_profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LazyTabSlot extends StatefulWidget {
  final bool active;
  final AppState state;
  final WidgetBuilder builder;

  const _LazyTabSlot({
    required this.active,
    required this.state,
    required this.builder,
  });

  @override
  State<_LazyTabSlot> createState() => _LazyTabSlotState();
}

class _LazyTabSlotState extends State<_LazyTabSlot> {
  bool _hasMounted = false;
  bool _dirtyWhileHidden = false;

  void _onStateChanged() {
    if (!mounted) return;
    if (widget.active) {
      setState(() {});
    } else {
      // Не тратим CPU на пересборку скрытой вкладки — обновим мгновенно при её открытии!
      _dirtyWhileHidden = true;
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) _hasMounted = true;
    widget.state.addListener(_onStateChanged);
  }

  @override
  void didUpdateWidget(covariant _LazyTabSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_onStateChanged);
      widget.state.addListener(_onStateChanged);
    }
    if (widget.active) {
      if (!_hasMounted) {
        _hasMounted = true;
      }
      if (_dirtyWhileHidden) {
        _dirtyWhileHidden = false;
      }
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasMounted) return const SizedBox.shrink();
    // TickerMode(enabled: active) полностью ставит на паузу все 60fps-анимации в скрытых вкладках!
    return TickerMode(
      enabled: widget.active,
      child: RepaintBoundary(
        child: widget.builder(context),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _RailItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = AppColors.primaryLime.withAlpha(32);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: AppColors.primaryLime.withAlpha(110))
                : null,
          ),
          child: Row(
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 21,
                color: selected
                    ? AppColors.primaryLime
                    : AppColors.textSecondaryDark,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.primaryLime : null,
                  ),
                ),
              ),
              if (badgeCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLime,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppColors.darkBg,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}