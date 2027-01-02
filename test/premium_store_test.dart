import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fuelprices/premium.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeStore extends InAppPurchasePlatform {
  FakeStore(this.available);
  final Future<bool> Function() available;
  final purchases = StreamController<List<PurchaseDetails>>.broadcast();
  int restores = 0;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => purchases.stream;
  @override
  Future<bool> isAvailable() => available();
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async => ProductDetailsResponse(
    productDetails: [for (final id in ids) ProductDetails(id: id, title: id, description: '', price: '1', rawPrice: 1, currencyCode: 'EUR')],
    notFoundIDs: const [],
  );
  @override
  Future<void> restorePurchases({String? applicationUserName}) async => restores++;
}

Future<Premium> premiumWith(List<FakeStore> stores) async {
  SharedPreferences.setMockInitialValues({});
  var i = 0;
  return Premium(
    await SharedPreferences.getInstance(),
    openStore: () => stores[i++],
    storeTimeout: const Duration(milliseconds: 20),
    retryDelay: Duration.zero,
  );
}

void main() {
  test('a hanging and a refused connection are retried', () async {
    final good = FakeStore(() async => true);
    final p = await premiumWith([FakeStore(() => Completer<bool>().future), FakeStore(() async => false), good]);
    await p.start();
    expect(p.storeReady, isTrue);
    expect(p.products.length, 3);
    expect(p.error, isNull);
    expect(good.restores, 1);

    good.purchases.add([
      PurchaseDetails(
        productID: idYear,
        verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: ''),
        transactionDate: '0',
        status: PurchaseStatus.restored,
      ),
    ]);
    await pumpEventQueue();
    expect(p.isPremium, isTrue);
  });

  test('start works again after all attempts failed, and does nothing once connected', () async {
    final good = FakeStore(() async => true);
    final p = await premiumWith([for (var i = 0; i < 3; i++) FakeStore(() async => false), good]);
    await p.start();
    expect(p.storeReady, isFalse);
    await p.start();
    expect(p.storeReady, isTrue);
    await p.start();
    expect(good.restores, 1);
  });
}
