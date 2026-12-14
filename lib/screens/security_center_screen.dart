import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../theme/app_theme.dart';

Future<void> openSecurityCenterScreen(
  BuildContext context,
  AppState state,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SecurityCenterScreen(state: state),
    ),
  );
}

/// Глобальная защитная оболочка приложения:
/// 1. Перехватывает сворачивание приложения (AppLifecycleState) и закрывает экран шторой приватности
///    (защита медицинских данных о травмах и личных чатов от скриншотов в меню недавних приложений)
/// 2. Автоматически блокирует сессию PIN-кодом после возврата из фонового режима
/// 3. Показывает полноэкранный криптографический экран ввода PIN-кода поверх любых маршрутов
class KinetoPrivacyLifecycleShield extends StatefulWidget {
  final AppState state;
  final Widget child;

  const KinetoPrivacyLifecycleShield({
    super.key,
    required this.state,
    required this.child,
  });

  @override
  State<KinetoPrivacyLifecycleShield> createState() =>
      _KinetoPrivacyLifecycleShieldState();
}

class _KinetoPrivacyLifecycleShieldState
    extends State<KinetoPrivacyLifecycleShield> with WidgetsBindingObserver {
  bool _inBackground = false;
  late bool _locked = widget.state.isSessionLocked;

  void _onStateChanged() {
    if (_locked != widget.state.isSessionLocked && mounted) {
      setState(() => _locked = widget.state.isSessionLocked);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.addListener(_onStateChanged);
  }

  @override
  void didUpdateWidget(covariant KinetoPrivacyLifecycleShield oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_onStateChanged);
      _locked = widget.state.isSessionLocked;
      widget.state.addListener(_onStateChanged);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    final hiding = lifecycleState == AppLifecycleState.inactive ||
        lifecycleState == AppLifecycleState.hidden ||
        lifecycleState == AppLifecycleState.paused;
    if (lifecycleState == AppLifecycleState.paused &&
        KinetoSecurityService.instance.hasPinConfigured) {
      widget.state.lockSessionNow();
    }
    if (_inBackground != hiding && mounted) {
      setState(() => _inBackground = hiding);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showPrivacyCurtain =
        _inBackground && widget.state.privacyBlurEnabled;
    final showPinLock = widget.state.isSessionLocked &&
        KinetoSecurityService.instance.hasPinConfigured;

    return Stack(
      children: [
        widget.child,
        if (showPinLock) KinetoPinLockOverlay(state: widget.state),
        if (showPrivacyCurtain)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF0B0E14),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime.withAlpha(32),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryLime.withAlpha(140),
                          width: 1.6,
                        ),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: AppColors.primaryLime,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'KINETO SHIELD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Личные данные и чаты скрыты в фоновом режиме',
                      style: TextStyle(
                        color: AppColors.textSecondaryDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class KinetoPinLockOverlay extends StatefulWidget {
  final AppState state;
  const KinetoPinLockOverlay({super.key, required this.state});

  @override
  State<KinetoPinLockOverlay> createState() => _KinetoPinLockOverlayState();
}

class _KinetoPinLockOverlayState extends State<KinetoPinLockOverlay> {
  String _entered = '';
  String? _errorText;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldownTicker() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (!KinetoSecurityService.instance.isPinTemporarilyLocked) {
        t.cancel();
        setState(() => _errorText = null);
      } else {
        setState(() {});
      }
    });
  }

  void _tapDigit(String d) {
    if (KinetoSecurityService.instance.isPinTemporarilyLocked) {
      _startCooldownTicker();
      return;
    }
    if (_entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered += d;
      _errorText = null;
    });
    if (_entered.length == 4) {
      final ok = widget.state.unlockSessionWithPin(_entered);
      if (!ok) {
        HapticFeedback.heavyImpact();
        final sec = KinetoSecurityService.instance;
        setState(() {
          _entered = '';
          _errorText = sec.isPinTemporarilyLocked
              ? 'Защита от перебора: подождите ${sec.pinLockRemainingSeconds} сек.'
              : 'Неверный PIN-код (осталось ${5 - sec.failedPinAttempts} поп.)';
        });
        if (sec.isPinTemporarilyLocked) {
          _startCooldownTicker();
        }
      }
    }
  }

  void _backspace() {
    if (_entered.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sec = KinetoSecurityService.instance;
    final lockedSec = sec.pinLockRemainingSeconds;

    return Positioned.fill(
      child: Material(
        color: const Color(0xFF0B0E14),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLime.withAlpha(32),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryLime,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: AppColors.primaryLime,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Kineto Shield • Введите PIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lockedSec > 0
                          ? 'Защита от взлома: блок на $lockedSec сек.'
                          : 'Доступ к личным чатам и данным здоровья защищён',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: lockedSec > 0
                            ? const Color(0xFFEF4444)
                            : AppColors.textSecondaryDark,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final filled = i < _entered.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          margin: const EdgeInsets.symmetric(horizontal: 9),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled
                                ? AppColors.primaryLime
                                : Colors.transparent,
                            border: Border.all(
                              color: filled
                                  ? AppColors.primaryLime
                                  : Colors.white38,
                              width: 2,
                            ),
                          ),
                        );
                      }),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),
                    for (final row in const [
                      ['1', '2', '3'],
                      ['4', '5', '6'],
                      ['7', '8', '9'],
                      ['', '0', '<'],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: row.map((key) {
                            if (key.isEmpty) {
                              return const SizedBox(width: 68, height: 56);
                            }
                            if (key == '<') {
                              return SizedBox(
                                width: 68,
                                height: 56,
                                child: IconButton(
                                  onPressed: _backspace,
                                  icon: const Icon(
                                    Icons.backspace_outlined,
                                    color: Colors.white70,
                                  ),
                                ),
                              );
                            }
                            return SizedBox(
                              width: 68,
                              height: 56,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white24),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () => _tapDigit(key),
                                child: Text(
                                  key,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SecurityCenterScreen extends StatefulWidget {
  final AppState state;
  const SecurityCenterScreen({super.key, required this.state});

  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}

class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  void _showSetPinDialog() {
    final pin1Ctrl = TextEditingController();
    final pin2Ctrl = TextEditingController();
    String? err;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Установить 4-значный PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PIN хешируется алгоритмом PBKDF2-HMAC-SHA256 (15 000 итераций + криптографическая соль) и никогда не хранится в открытом виде.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: pin1Ctrl,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Новый PIN (4 цифры)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pin2Ctrl,
                obscureText: true,
                maxLength: 4,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Повторите PIN',
                  border: OutlineInputBorder(),
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 6),
                Text(
                  err!,
                  style: const TextStyle(
                    color: Color(0xFFEF4444),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryLime,
                foregroundColor: AppColors.darkBg,
              ),
              onPressed: () async {
                final p1 = pin1Ctrl.text.trim();
                final p2 = pin2Ctrl.text.trim();
                if (p1.length != 4) {
                  setModal(() => err = 'Введите ровно 4 цифры');
                  return;
                }
                if (p1 != p2) {
                  setModal(() => err = 'PIN-коды не совпадают');
                  return;
                }
                await KinetoSecurityService.instance.setAppPin(p1);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('🛡️ PIN-блокировка Kineto Shield включена!'),
                    ),
                  );
                }
              },
              child: const Text('Сохранить PIN'),
            ),
          ],
        ),
      ),
    );
  }

  void _showApiKeyVaultDialog() {
    final ctrl = TextEditingController(text: widget.state.geminiApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сейф API-ключа озвучки'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ключ шифруется алгоритмом ChaCha20-HMAC-SHA256 в локальном сейфе и передаётся строго через защищённый HTTPS-заголовок x-goog-api-key (без утечки в URL).',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondaryDark,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Секретный ключ API (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          if (widget.state.geminiApiKey.isNotEmpty)
            TextButton(
              onPressed: () {
                widget.state.updateVoiceSettings(apiKey: '');
                KinetoSecurityService.instance.recordAudit(
                  title: 'API-ключ удалён из зашифрованного сейфа',
                  detail: 'Секретный ключ очищен пользователем.',
                );
                Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text(
                'Удалить ключ',
                style: TextStyle(color: Color(0xFFEF4444)),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryLime,
              foregroundColor: AppColors.darkBg,
            ),
            onPressed: () {
              widget.state.updateVoiceSettings(apiKey: ctrl.text.trim());
              KinetoSecurityService.instance.recordAudit(
                title: 'API-ключ сохранён в AEAD-сейф',
                detail: 'Зашифрован ключом устройства ChaCha20-HMAC-SHA256.',
              );
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Зашифровать и сохранить'),
          ),
        ],
      ),
    );
  }

  void _confirmZeroize() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Экстренное уничтожение данных?'),
        content: const Text(
          'Все локальные ключи шифрования, переписки в «Импульсе», заметки, сохранённые API-ключи и инвайт-код будут криптографически уничтожены и заменены новыми.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await widget.state.emergencyZeroizeAllData();
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      '🧹 Все ключи и чувствительные данные криптографически очищены.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Уничтожить (Zeroize)'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final sec = KinetoSecurityService.instance;
        final score = widget.state.securityScorePercent;
        final hasPin = sec.hasPinConfigured;
        final fp = sec.identityFingerprint.isEmpty
            ? 'Инициализация...'
            : sec.identityFingerprint;
        final roomFp =
            KinetoSecurityService.roomSafetyFingerprint(widget.state.myInviteCode);

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield_rounded, color: AppColors.primaryLime),
                SizedBox(width: 8),
                Text(
                  'Kineto Shield',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            actions: [
              if (hasPin)
                IconButton(
                  tooltip: 'Заблокировать приложение сейчас',
                  onPressed: () {
                    widget.state.lockSessionNow();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primaryLime,
                  ),
                ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  // Карточка индекса защищённости
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primaryLime.withAlpha(38),
                          AppColors.xpBlue.withAlpha(28),
                          Theme.of(context).colorScheme.surface,
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.primaryLime.withAlpha(140),
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              width: 64,
                              height: 64,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CircularProgressIndicator(
                                    value: score / 100.0,
                                    strokeWidth: 7,
                                    backgroundColor: Colors.white12,
                                    color: score >= 90
                                        ? AppColors.primaryLime
                                        : AppColors.xpBlue,
                                  ),
                                  Center(
                                    child: Text(
                                      '$score%',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    score >= 95
                                        ? 'Максимальная киберзащита активна'
                                        : 'Многоуровневая защита Kineto Shield',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    hasPin
                                        ? 'Ваши чаты, здоровье, ключи и подписка защищены криптографией.'
                                        : 'Включите 4-значный PIN-код ниже, чтобы довести уровень защиты до 100%.',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondaryDark,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _ShieldPill('ChaCha20-HMAC AEAD Сейф'),
                            _ShieldPill('E2EE Чаты и WebRTC'),
                            _ShieldPill('Anti-Tamper Подпись PRO'),
                            _ShieldPill('SHA-256 Ослепление каналов'),
                            _ShieldPill('Anti-Spoofing & DDoS Лимиты'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 1. Контроль доступа и приватность
                  const Text(
                    'Контроль доступа и шифрование',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.enhanced_encryption_rounded,
                            color: AppColors.primaryLime,
                          ),
                          title: const Text(
                            'Сквозное шифрование «Импульса» (E2EE)',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: const Text(
                            'Шифрует сообщения, планы тренера и WebRTC SDP до отправки в сеть',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: widget.state.e2eeEnabled,
                          activeThumbColor: AppColors.primaryLime,
                          onChanged: widget.state.setE2eeEnabled,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          secondary: const Icon(
                            Icons.visibility_off_outlined,
                            color: AppColors.xpBlue,
                          ),
                          title: const Text(
                            'Штора приватности при сворачивании',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: const Text(
                            'Скрывает вес, диагнозы травм и чаты в меню недавних приложений',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: widget.state.privacyBlurEnabled,
                          activeThumbColor: AppColors.primaryLime,
                          onChanged: widget.state.setPrivacyBlurEnabled,
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: Icon(
                            hasPin
                                ? Icons.lock_rounded
                                : Icons.lock_open_rounded,
                            color: hasPin
                                ? AppColors.primaryLime
                                : const Color(0xFFFFB020),
                          ),
                          title: Text(
                            hasPin
                                ? 'PIN-код приложения активен'
                                : 'Установить PIN-код на вход (+15% к защите)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            hasPin
                                ? 'PBKDF2-HMAC-SHA256 • Автоблокировка при сворачивании и защита от перебора'
                                : 'Защищает приложение, если телефон или ноутбук попадёт в чужие руки',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: hasPin
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: _showSetPinDialog,
                                      child: const Text('Сменить'),
                                    ),
                                    TextButton(
                                      onPressed: () async {
                                        await sec.disableAppPin();
                                        setState(() {});
                                      },
                                      child: const Text(
                                        'Выкл',
                                        style: TextStyle(
                                            color: Color(0xFFEF4444)),
                                      ),
                                    ),
                                  ],
                                )
                              : FilledButton.tonal(
                                  onPressed: _showSetPinDialog,
                                  child: const Text('Включить'),
                                ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.key_rounded,
                            color: AppColors.xpBlue,
                          ),
                          title: const Text(
                            'Зашифрованный сейф API-ключа озвучки',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            'Статус: ${KinetoSecurityService.maskSecretKey(widget.state.geminiApiKey)} • Заголовок x-goog-api-key',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _showApiKeyVaultDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. Криптографические отпечатки и ротация ключей
                  const Text(
                    'Криптографические ключи и отпечатки',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FingerprintRow(
                            label: 'Отпечаток вашей личности (Anti-Spoofing ID)',
                            value: fp,
                          ),
                          const SizedBox(height: 10),
                          _FingerprintRow(
                            label:
                                'Ключ вашей комнаты (${widget.state.myInviteCode})',
                            value: roomFp,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await widget.state
                                        .rotateSecurityIdentityAndInviteCode();
                                    if (context.mounted) {
                                      setState(() {});
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '🔑 Ключи обновлены! Новый защищённый код: ${widget.state.myInviteCode}',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.autorenew_rounded),
                                  label: const Text('Ротация ключей и кода'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                  side: const BorderSide(
                                    color: Color(0x66EF4444),
                                  ),
                                ),
                                onPressed: _confirmZeroize,
                                icon: const Icon(Icons.delete_forever_rounded),
                                label: const Text('Zeroize'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3. Журнал событий кибербезопасности
                  const Text(
                    'Журнал событий безопасности (Audit Log)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: sec.auditLog.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(18),
                            child: Text('Подозрительных событий не обнаружено.'),
                          )
                        : Column(
                            children: [
                              for (int i = 0;
                                  i < sec.auditLog.length && i < 12;
                                  i++) ...[
                                if (i > 0) const Divider(height: 1),
                                _AuditTile(entry: sec.auditLog[i]),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShieldPill extends StatelessWidget {
  final String text;
  const _ShieldPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLime.withAlpha(24),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.primaryLime.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.verified_user_rounded,
            size: 13,
            color: AppColors.primaryLime,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _FingerprintRow extends StatelessWidget {
  final String label;
  final String value;
  const _FingerprintRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondaryDark,
                ),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.xpBlue,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Скопировать отпечаток',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Криптографический отпечаток скопирован'),
              ),
            );
          },
          icon: const Icon(Icons.copy_rounded, size: 18),
        ),
      ],
    );
  }
}

class _AuditTile extends StatelessWidget {
  final SecurityAuditEntry entry;
  const _AuditTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (entry.severity) {
      SecuritySeverity.critical => (
          const Color(0xFFEF4444),
          Icons.gpp_bad_rounded,
        ),
      SecuritySeverity.warning => (
          const Color(0xFFFFB020),
          Icons.shield_outlined,
        ),
      SecuritySeverity.info => (
          AppColors.primaryLime,
          Icons.verified_user_rounded,
        ),
    };

    return ListTile(
      dense: true,
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        entry.title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        entry.detail,
        style: const TextStyle(fontSize: 11.5),
      ),
      trailing: Text(
        entry.timeLabel,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.textSecondaryDark,
        ),
      ),
    );
  }
}
