import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Режим биллинга Kineto PRO.
enum BillingRuntimeMode {
  /// Реальные подписки App Store (StoreKit 2) / Google Play Billing.
  nativeStore,

  /// Официальный бесплатный ранний релиз v1.0 для первых атлетов (Founder Access)
  /// без фейковой оплаты — соответствует Apple App Store Guideline 3.1.1.
  founderFreeRelease,

  /// Платёжный магазин временно недоступен (например, нет Google Play / сеть офлайн).
  unavailable,
}

class BillingPurchaseEvent {
  final bool success;
  final bool restored;
  final String? plan;
  final String message;

  const BillingPurchaseEvent({
    required this.success,
    this.restored = false,
    this.plan,
    required this.message,
  });
}

/// Сервис подписок Kineto PRO на базе официального `in_app_purchase`
/// (Apple StoreKit / Google Play Billing).
///
/// Продукты в App Store Connect и Google Play Console:
/// - `kineto_pro_monthly` (автопродляемая подписка, 1 мес)
/// - `kineto_pro_yearly`  (автопродляемая подписка, 1 год)
///
/// Флаги сборки (`--dart-define`):
/// - `KINETO_FOUNDER_FREE=true`  (по умолчанию для v1.0 раннего релиза Казахстана)
/// - `KINETO_FOUNDER_FREE=false` (строгий продакшн-биллинг только через StoreKit / Google Play)
/// - `KINETO_PRIVACY_URL=https://...`
/// - `KINETO_TERMS_URL=https://...`
class KinetoBillingService extends ChangeNotifier {
  KinetoBillingService._();
  static final KinetoBillingService instance = KinetoBillingService._();

  static const String monthlyProductId = 'kineto_pro_monthly';
  static const String yearlyProductId = 'kineto_pro_yearly';
  static const Set<String> allProductIds = {
    monthlyProductId,
    yearlyProductId,
  };

  /// По умолчанию `true` для быстрого прохождения модерации v1.0 до настройки
  /// платных подписок в App Store Connect / Google Play Console.
  /// Для включения платных подписок в v1.1 собирайте с:
  /// `--dart-define=KINETO_FOUNDER_FREE=false`
  static const bool founderFreeReleaseFlag =
      bool.fromEnvironment('KINETO_FOUNDER_FREE', defaultValue: true);

  static const String privacyPolicyUrl = String.fromEnvironment(
    'KINETO_PRIVACY_URL',
    defaultValue: 'https://kineto.kz/privacy.html',
  );

  static const String termsOfUseUrl = String.fromEnvironment(
    'KINETO_TERMS_URL',
    defaultValue: 'https://kineto.kz/terms.html',
  );

  static const String supportUrl = String.fromEnvironment(
    'KINETO_SUPPORT_URL',
    defaultValue: 'https://kineto.kz/support.html',
  );

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  final StreamController<BillingPurchaseEvent> _eventsController =
      StreamController<BillingPurchaseEvent>.broadcast();

  bool _initialized = false;
  bool _loading = false;
  bool _purchaseInProgress = false;
  bool _storeAvailable = false;
  String? _lastError;
  final Map<String, ProductDetails> _products = {};

  Stream<BillingPurchaseEvent> get events => _eventsController.stream;
  bool get isInitialized => _initialized;
  bool get isLoading => _loading;
  bool get isPurchaseInProgress => _purchaseInProgress;
  bool get isStoreAvailable => _storeAvailable;
  String? get lastError => _lastError;
  Map<String, ProductDetails> get products => Map.unmodifiable(_products);

  ProductDetails? get yearlyProduct => _products[yearlyProductId];
  ProductDetails? get monthlyProduct => _products[monthlyProductId];

  bool get _isSupportedStorePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  bool get _isRunningInTest {
    try {
      final bindingName = WidgetsBinding.instance.runtimeType.toString();
      return bindingName.contains('Test');
    } catch (_) {
      return false;
    }
  }

  /// Текущий активный режим экрана подписок.
  BillingRuntimeMode get runtimeMode {
    if (_storeAvailable && _products.isNotEmpty) {
      return BillingRuntimeMode.nativeStore;
    }
    if (founderFreeReleaseFlag) {
      return BillingRuntimeMode.founderFreeRelease;
    }
    return BillingRuntimeMode.unavailable;
  }

  String planKeyForProductId(String productId) {
    if (productId == yearlyProductId) return 'yearly';
    if (productId == monthlyProductId) return 'monthly';
    return 'pro';
  }

  String productIdForPlanKey(String planKey) {
    return planKey == 'monthly' ? monthlyProductId : yearlyProductId;
  }

  Future<void> initialize() async {
    if (_initialized && !_loading) return;
    _loading = true;
    _lastError = null;
    notifyListeners();

    if (!_isSupportedStorePlatform || _isRunningInTest) {
      _storeAvailable = false;
      _initialized = true;
      _loading = false;
      notifyListeners();
      return;
    }

    try {
      final iap = InAppPurchase.instance;
      final available = await iap.isAvailable();
      _storeAvailable = available;

      if (available) {
        _purchaseSub ??= iap.purchaseStream.listen(
          _handlePurchaseUpdates,
          onDone: () {
            _purchaseSub?.cancel();
            _purchaseSub = null;
          },
          onError: (Object error) {
            _purchaseInProgress = false;
            _lastError = 'Ошибка биллинга: $error';
            _eventsController.add(
              BillingPurchaseEvent(
                success: false,
                message: _lastError!,
              ),
            );
            notifyListeners();
          },
        );

        final response = await iap.queryProductDetails(allProductIds);
        _products.clear();
        for (final p in response.productDetails) {
          _products[p.id] = p;
        }
        if (response.error != null) {
          _lastError = response.error!.message;
        }
      }
    } catch (e) {
      _storeAvailable = false;
      _lastError = 'Магазин покупок недоступен: $e';
    } finally {
      _initialized = true;
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> buyPlan(String planKey) async {
    if (_purchaseInProgress) return;
    final productId = productIdForPlanKey(planKey);
    final details = _products[productId];
    if (!_storeAvailable || details == null) {
      _eventsController.add(
        const BillingPurchaseEvent(
          success: false,
          message:
              'Тариф ещё не опубликован в App Store / Google Play. Проверь соединение и попробуй снова.',
        ),
      );
      return;
    }

    _purchaseInProgress = true;
    _lastError = null;
    notifyListeners();

    try {
      final param = PurchaseParam(productDetails: details);
      final started =
          await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
      if (!started) {
        _purchaseInProgress = false;
        _eventsController.add(
          const BillingPurchaseEvent(
            success: false,
            message: 'Не удалось открыть окно оплаты стора.',
          ),
        );
        notifyListeners();
      }
    } catch (e) {
      _purchaseInProgress = false;
      _lastError = '$e';
      _eventsController.add(
        BillingPurchaseEvent(
          success: false,
          message: 'Ошибка запуска оплаты: $e',
        ),
      );
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (!_storeAvailable || !_isSupportedStorePlatform || _isRunningInTest) {
      _eventsController.add(
        const BillingPurchaseEvent(
          success: false,
          message:
              'Восстановление покупок доступно на устройствах с App Store или Google Play.',
        ),
      );
      return;
    }
    _purchaseInProgress = true;
    _lastError = null;
    notifyListeners();
    try {
      await InAppPurchase.instance.restorePurchases();
      // Если активных покупок нет, поток может не прислать событие — снимаем индикатор через таймер.
      Future<void>.delayed(const Duration(seconds: 4), () {
        if (_purchaseInProgress) {
          _purchaseInProgress = false;
          notifyListeners();
        }
      });
    } catch (e) {
      _purchaseInProgress = false;
      _eventsController.add(
        BillingPurchaseEvent(
          success: false,
          message: 'Не удалось восстановить покупки: $e',
        ),
      );
      notifyListeners();
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _purchaseInProgress = true;
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (purchase.pendingCompletePurchase) {
            try {
              await InAppPurchase.instance.completePurchase(purchase);
            } catch (_) {}
          }
          _purchaseInProgress = false;
          final plan = planKeyForProductId(purchase.productID);
          final isRestored = purchase.status == PurchaseStatus.restored;
          _eventsController.add(
            BillingPurchaseEvent(
              success: true,
              restored: isRestored,
              plan: plan,
              message: isRestored
                  ? '✅ Покупка Kineto PRO успешно восстановлена!'
                  : '👑 Подписка Kineto PRO успешно оформлена!',
            ),
          );
          notifyListeners();
          break;
        case PurchaseStatus.error:
          if (purchase.pendingCompletePurchase) {
            try {
              await InAppPurchase.instance.completePurchase(purchase);
            } catch (_) {}
          }
          _purchaseInProgress = false;
          _lastError = purchase.error?.message ?? 'Ошибка оплаты';
          _eventsController.add(
            BillingPurchaseEvent(
              success: false,
              message: 'Оплата не завершена: $_lastError',
            ),
          );
          notifyListeners();
          break;
        case PurchaseStatus.canceled:
          if (purchase.pendingCompletePurchase) {
            try {
              await InAppPurchase.instance.completePurchase(purchase);
            } catch (_) {}
          }
          _purchaseInProgress = false;
          _eventsController.add(
            const BillingPurchaseEvent(
              success: false,
              message: 'Покупка отменена пользователем.',
            ),
          );
          notifyListeners();
          break;
      }
    }
  }
}
