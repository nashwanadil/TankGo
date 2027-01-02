// The prepaid-plan switch is only reachable through parts the plugin marks for tests (see [PrepaidBillingClient]).
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
// ignore: implementation_imports
import 'package:in_app_purchase_android/src/billing_client_wrappers/pending_purchases_params_wrapper.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const idTrip = 'tankgo_trip_1m';
const idYear = 'tankgo_yearly';
const idLife = 'tankgo_lifetime';
const productIds = {idTrip, idYear, idLife};

/// Auto-renewing subscriptions: Play reports them only while active, and the purchase carries no expiry.
const renewingIds = {idYear};

/// How long an active subscription stays unlocked without a fresh confirmation from Play (offline use).
const renewGrace = Duration(days: 7);

/// Free users see this many days of history; Premium sees everything.
const freeDays = 30;

/// Dev-only unlock for testing without Play Console (`--dart-define=PREMIUM_DEBUG=true`).
const premiumDebug = bool.fromEnvironment('PREMIUM_DEBUG');

/// Entitlement length per product; null = forever.
Duration? entitlementFor(String id) => switch (id) {
  idTrip => const Duration(days: 31),
  idYear => const Duration(days: 367),
  _ => null,
};

/// Connects with prepaid plans enabled from the first call. Reconnecting to switch them on raced with the first
/// connection and could leave the app without a store until the next launch.
class PrepaidBillingClient extends BillingClient {
  PrepaidBillingClient(super.onPurchasesUpdated, super.alternativeBillingListener, {super.api});

  @override
  Future<BillingResultWrapper> startConnection({
    required OnBillingServiceDisconnected onBillingServiceDisconnected,
    BillingChoiceMode billingChoiceMode = BillingChoiceMode.playBillingOnly,
    PendingPurchasesParamsWrapper? pendingPurchasesParams,
  }) => super.startConnection(
    onBillingServiceDisconnected: onBillingServiceDisconnected,
    billingChoiceMode: billingChoiceMode,
    pendingPurchasesParams: const PendingPurchasesParamsWrapper(enablePrepaidPlans: true),
  );
}

/// Client-side entitlement store (no server validation) backed by Play Billing.
class Premium extends ChangeNotifier {
  Premium(
    this._p, {
    this.billing = true,
    DateTime Function()? now,
    InAppPurchasePlatform Function()? openStore,
    this.storeTimeout = const Duration(seconds: 10),
    this.retryDelay = const Duration(seconds: 2),
  }) : _now = now ?? DateTime.now,
       _openStore = openStore ?? _defaultStore;
  final SharedPreferences _p;
  final bool billing;
  final DateTime Function() _now;
  final InAppPurchasePlatform Function() _openStore;
  final Duration storeTimeout;
  final Duration retryDelay;

  List<ProductDetails> products = const [];
  bool storeReady = false;
  bool busy = false;
  bool _starting = false;
  InAppPurchasePlatform? _store;
  String? error;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool get lifetime => _p.getBool('p_life') ?? false;
  DateTime? get until {
    final v = _p.getInt('p_until');
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  /// Remote switch (`v1/config.json` → `premiumFree`): everything unlocked, e.g. during the closed test.
  /// It is not a purchase: switching it off on the server takes the unlock away again.
  bool get remoteFree => _p.getBool('p_free') ?? false;

  Future<void> setRemoteFree(bool v) async {
    if (v == remoteFree) return;
    await _p.setBool('p_free', v);
    notifyListeners();
  }

  bool get isPremium => lifetime || remoteFree || (until?.isAfter(_now()) ?? false);

  /// [renewing]: a still-active subscription seen now; it unlocks for [renewGrace] from now, so a cancelled
  /// subscription ends at most a week after Play stops reporting it (never a whole extra period).
  Future<void> grant(String id, DateTime when, {bool renewing = false}) async {
    if (renewing) {
      final end = _now().add(renewGrace);
      final cur = until;
      if (cur == null || end.isAfter(cur)) await _p.setInt('p_until', end.millisecondsSinceEpoch);
      notifyListeners();
      return;
    }
    final d = entitlementFor(id);
    if (d == null) {
      await _p.setBool('p_life', true);
    } else {
      final end = when.add(d);
      final cur = until;
      if (cur == null || end.isAfter(cur)) await _p.setInt('p_until', end.millisecondsSinceEpoch);
    }
    notifyListeners();
  }

  /// Connects to the store, up to three times. Called at launch and again when the paywall opens without a store.
  Future<void> start() async {
    if (!billing || kIsWeb || _starting || (storeReady && products.isNotEmpty)) return;
    _starting = true;
    error = null;
    for (var i = 0; i < 3; i++) {
      if (i > 0) await Future<void>.delayed(retryDelay * i);
      try {
        await _connect();
        if (storeReady) break;
      } catch (e) {
        error = '$e';
      }
    }
    _starting = false;
    notifyListeners();
  }

  Future<void> _connect() async {
    if (!storeReady) {
      await _sub?.cancel();
      final store = _store = _openStore();
      _sub = store.purchaseStream.listen(_onPurchases, onError: (Object e) => _fail('$e'));
      // A lost connection callback would otherwise wait forever.
      storeReady = await store.isAvailable().timeout(storeTimeout);
      if (!storeReady) return;
    }
    error = null;
    final r = await _store!.queryProductDetails(productIds);
    products = r.productDetails..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
    await _store!.restorePurchases();
  }

  /// On Android `InAppPurchase.instance` is not used: it registers a client without prepaid plans (tankgo_trip_1m).
  static InAppPurchasePlatform _defaultStore() {
    if (defaultTargetPlatform != TargetPlatform.android) {
      InAppPurchase.instance;
      return InAppPurchasePlatform.instance;
    }
    return InAppPurchasePlatform.instance = InAppPurchaseAndroidPlatform(
      manager: BillingClientManager(billingClientFactory: PrepaidBillingClient.new),
    );
  }

  ProductDetails? product(String id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> buy(String id) async {
    final p = product(id);
    if (p == null) return;
    error = null;
    busy = true;
    notifyListeners();
    try {
      await _store!.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p));
    } catch (e) {
      _fail('$e');
    }
  }

  Future<void> restore() async {
    if (!storeReady) return;
    busy = true;
    notifyListeners();
    try {
      await _store!.restorePurchases();
    } catch (e) {
      _fail('$e');
    }
    busy = false;
    notifyListeners();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final d in list) {
      switch (d.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final ms = int.tryParse(d.transactionDate ?? '');
          await grant(d.productID, ms == null ? _now() : DateTime.fromMillisecondsSinceEpoch(ms), renewing: renewingIds.contains(d.productID));
          busy = false;
        case PurchaseStatus.error:
          _fail(d.error?.message ?? 'error');
        case PurchaseStatus.canceled:
          busy = false;
        case PurchaseStatus.pending:
          break;
      }
      if (d.pendingCompletePurchase) await _store!.completePurchase(d);
    }
    notifyListeners();
  }

  void _fail(String m) {
    error = m;
    busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
