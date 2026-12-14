import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/workout_models.dart';
import '../services/billing_service.dart';
import '../services/impulse_sync_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

Future<void> openKinetoProScreen(
  BuildContext context,
  AppState state, {
  String? reason,
}) async {
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => KinetoProScreen(state: state, reason: reason),
    ),
  );
}

class KinetoProScreen extends StatefulWidget {
  final AppState state;
  final String? reason;

  const KinetoProScreen({
    super.key,
    required this.state,
    this.reason,
  });

  @override
  State<KinetoProScreen> createState() => _KinetoProScreenState();
}

class _KinetoProScreenState extends State<KinetoProScreen> {
  String _selectedPlan = 'yearly'; // 'yearly' | 'monthly'
  StreamSubscription<BillingPurchaseEvent>? _eventSub;

  static const List<
      ({String area, String freeText, String proText, IconData icon})>
      _comparisonRows = [
    (
      area: 'Тренировки',
      freeText: 'Базовые программы по всем 10 видам спорта (Новичок / Средний)',
      proText:
          'PRO-уровень, профильные сборы (бокс, дзюдо, MMA), все 30-дневные челленджи (бесплатно — первые 3 дня)',
      icon: Icons.fitness_center_rounded,
    ),
    (
      area: 'Здоровье (16 травм)',
      freeText: 'Полная адаптация под травмы (главная фишка бренда)',
      proText: 'Расширенные протоколы восстановления и ЛФК-комплексы',
      icon: Icons.health_and_safety_rounded,
    ),
    (
      area: 'Конструктор и зал',
      freeText: '1 сохранённая своя тренировка',
      proText:
          'Безлимит шаблонов + дневник рабочих весов и повторений для зала',
      icon: Icons.edit_note_rounded,
    ),
    (
      area: 'Прогресс и трекеры',
      freeText: 'Трекер воды, базовый график недели и веса',
      proText:
          'Полная история без лимита, графики замеров (грудь/талия/бицепс), экспорт данных',
      icon: Icons.show_chart_rounded,
    ),
    (
      area: 'Комфорт',
      freeText: 'Онлайн-режим, базовые звуки',
      proText:
          'Офлайн-загрузка тренировок, полный голосовой тренер, фоновая музыка',
      icon: Icons.headphones_rounded,
    ),
    (
      area: 'Арена Батыра',
      freeText: 'Стандартная энергия за тренировки и воду',
      proText:
          '+2 ⚡ энергии каждый день, 2x XP, эксклюзивные скины (например, «Алтын Адам»)',
      icon: Icons.sports_kabaddi_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final billing = KinetoBillingService.instance;
    billing.addListener(_onBillingChanged);
    _eventSub = billing.events.listen(_onPurchaseEvent);
    billing.initialize();
  }

  @override
  void dispose() {
    KinetoBillingService.instance.removeListener(_onBillingChanged);
    _eventSub?.cancel();
    super.dispose();
  }

  void _onBillingChanged() {
    if (mounted) setState(() {});
  }

  void _onPurchaseEvent(BillingPurchaseEvent event) {
    if (!mounted) return;
    if (event.success) {
      HapticFeedback.heavyImpact();
      widget.state.activatePro(plan: event.plan ?? _selectedPlan);
      SoundService.instance.playWorkoutComplete();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(event.message)),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(event.message)),
      );
    }
  }

  void _activateFounderFreeAccess() {
    HapticFeedback.heavyImpact();
    widget.state.activatePro(plan: 'founder_v1');
    SoundService.instance.playWorkoutComplete();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '🇰🇿 Статус Founder v1.0 активирован бесплатно! +2 ⚡ энергии, 2x XP, скин «Алтын Адам» и все PRO-функции открыты!',
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _openLegalUrl(String url, String title) async {
    ImpulseSyncService.instance.openExternalUrl(url);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title: $url')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPro = widget.state.isPro;
    final billing = KinetoBillingService.instance;
    final mode = billing.runtimeMode;
    final yearly = billing.yearlyProduct;
    final monthly = billing.monthlyProduct;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD700)),
            SizedBox(width: 6),
            Text('Kineto PRO', style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (widget.reason != null && widget.reason!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withAlpha(28),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFFD700).withAlpha(140),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_open_rounded,
                        color: Color(0xFFFFD700),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.reason!,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Hero-карточка Kineto PRO
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFFFD700).withAlpha(48),
                      AppColors.primaryLime.withAlpha(32),
                      Theme.of(context).colorScheme.surface,
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFFFFD700).withAlpha(155),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isPro
                                ? AppColors.primaryLime
                                : const Color(0xFFFFD700),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            isPro
                                ? (widget.state.proPlanType == 'founder_v1'
                                    ? '🇰🇿 FOUNDER v1.0 АКТИВЕН'
                                    : '✓ ПОДПИСКА АКТИВНА')
                                : (mode == BillingRuntimeMode.founderFreeRelease
                                    ? '🇰🇿 FOUNDER FREE v1.0'
                                    : '👑 KINETO PRO'),
                            style: const TextStyle(
                              color: AppColors.darkBg,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (kDebugMode && isPro)
                          TextButton(
                            onPressed: () {
                              widget.state.setFreeMode();
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Включён Free-режим (только Debug)',
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Free (debug)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Тренируйся без границ: Зал, PRO-сборы, ЛФК и «Алтын Адам»',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Базовые тренировки по всем 10 видам спорта и адаптация под все 16 травм — всегда БЕСПЛАТНО.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryDark,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Таблица сравнения Free vs Kineto PRO
              const Text(
                'Что бесплатно, а что в Kineto PRO',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      color: AppColors.primaryLime.withAlpha(22),
                      child: const Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              'Функция',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              'Бесплатно (Free)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 5,
                            child: Text(
                              'Kineto PRO',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFFD700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (int i = 0; i < _comparisonRows.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _comparisonRows[i].icon,
                                    size: 16,
                                    color: AppColors.primaryLime,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _comparisonRows[i].area,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 4,
                              child: Text(
                                _comparisonRows[i].freeText,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondaryDark,
                                  height: 1.32,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 5,
                              child: Text(
                                _comparisonRows[i].proText,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.32,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Блок активации / реального биллинга StoreKit & Google Play
              if (!isPro) ...[
                if (billing.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryLime,
                      ),
                    ),
                  )
                else if (mode == BillingRuntimeMode.nativeStore) ...[
                  const Text(
                    'Выбери подписку (App Store / Google Play)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  if (yearly != null) ...[
                    _PlanTile(
                      selected: _selectedPlan == 'yearly',
                      title: yearly.title.isNotEmpty
                          ? yearly.title
                          : 'Годовой Kineto PRO',
                      subtitle: yearly.description.isNotEmpty
                          ? yearly.description
                          : 'Автопродляемая годовая подписка • отмена в любой момент',
                      price: '${yearly.price} / год',
                      badge: 'ВЫГОДА 50%',
                      onTap: () => setState(() => _selectedPlan = 'yearly'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (monthly != null) ...[
                    _PlanTile(
                      selected: _selectedPlan == 'monthly',
                      title: monthly.title.isNotEmpty
                          ? monthly.title
                          : 'Месячный Kineto PRO',
                      subtitle: monthly.description.isNotEmpty
                          ? monthly.description
                          : 'Автопродляемая месячная подписка • отмена в настройках стора',
                      price: '${monthly.price} / мес',
                      onTap: () => setState(() => _selectedPlan = 'monthly'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD700),
                        foregroundColor: AppColors.darkBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: billing.isPurchaseInProgress
                          ? null
                          : () => billing.buyPlan(_selectedPlan),
                      icon: billing.isPurchaseInProgress
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.darkBg,
                              ),
                            )
                          : const Icon(Icons.workspace_premium_rounded),
                      label: Text(
                        billing.isPurchaseInProgress
                            ? 'Открываем окно оплаты...'
                            : 'Оформить подписку Kineto PRO',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Оплата списывается с вашего аккаунта Apple ID или Google Play при подтверждении покупки. Подписка продлевается автоматически, если не отключить автопродление минимум за 24 часа до окончания текущего периода в настройках учётной записи.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondaryDark,
                      height: 1.35,
                    ),
                  ),
                ] else if (mode == BillingRuntimeMode.founderFreeRelease) ...[
                  // Честный бесплатный ранний релиз v1.0 для Казахстана — без фейковой оплаты!
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00AFCA).withAlpha(24),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF00AFCA).withAlpha(140),
                        width: 1.3,
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('🇰🇿', style: TextStyle(fontSize: 22)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Ранний релиз v1.0 — Founder Free Access',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF38BDF8),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          'В честь запуска Kineto из Казахстана все функции PRO (дневник весов, PRO-сборы, ЛФК, 2x XP и скин «Алтын Адам») открываются первым атлетам версии 1.0 абсолютно бесплатно — без привязки карты и без списаний.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondaryDark,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryLime,
                        foregroundColor: AppColors.darkBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _activateFounderFreeAccess,
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: const Text(
                        'Активировать Founder v1.0 (Бесплатно)',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Строгий платный биллинг недоступен (офлайн / стор не отвечает)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.streakCoral.withAlpha(20),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.streakCoral.withAlpha(120),
                      ),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Не удалось загрузить тарифы App Store / Google Play',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          billing.lastError ??
                              'Проверь интернет-соединение и вход в аккаунт App Store / Google Play.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => billing.initialize(),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Повторить загрузку тарифов'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 14),
              // Обязательные ссылки App Store Guideline 3.1.2 (Restore + Privacy + EULA)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (billing.isStoreAvailable)
                    TextButton.icon(
                      onPressed: billing.isPurchaseInProgress
                          ? null
                          : () => billing.restorePurchases(),
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: const Text(
                        'Восстановить покупки',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  TextButton(
                    onPressed: () => _openLegalUrl(
                      KinetoBillingService.privacyPolicyUrl,
                      'Политика конфиденциальности',
                    ),
                    child: const Text(
                      'Политика конфиденциальности',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openLegalUrl(
                      KinetoBillingService.termsOfUseUrl,
                      'Условия использования (EULA)',
                    ),
                    child: const Text(
                      'Условия использования (EULA)',
                      style: TextStyle(fontSize: 12),
                    ),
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

class _PlanTile extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final String price;
  final String? badge;
  final VoidCallback onTap;

  const _PlanTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.price,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFFFD700).withAlpha(26)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFD700)
                : Theme.of(context).colorScheme.outline,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? const Color(0xFFFFD700) : Colors.grey,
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
                          title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: AppColors.darkBg,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFFD700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
