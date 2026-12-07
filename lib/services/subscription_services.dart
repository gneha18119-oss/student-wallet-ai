import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';

class SubscriptionService {
  static const String premiumProductId = 'premium_monthly_99';

  final InAppPurchase _iap = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _subscription;

  ProductDetails? premiumProduct;

  bool available = false;
  bool isPremium = false;

  Future<void> initialize({
    required void Function(bool premium) onEntitlementChanged,
    required void Function(String message) onMessage,
  }) async {
    available = await _iap.isAvailable();

    if (!available) {
      onMessage('Google Play Billing is unavailable on this device.');
      return;
    }

    final response = await _iap.queryProductDetails({
      premiumProductId,
    });

    if (response.error != null) {
      onMessage(response.error!.message);
    }

    if (response.productDetails.isNotEmpty) {
      premiumProduct = response.productDetails.first;
    }

    _subscription = _iap.purchaseStream.listen(
      (purchases) async {
        for (final purchase in purchases) {
          if (purchase.productID == premiumProductId &&
              (purchase.status == PurchaseStatus.purchased ||
                  purchase.status == PurchaseStatus.restored)) {
            // Production: verify the purchase token on a secure backend.
            isPremium = true;
            onEntitlementChanged(true);
          }

          if (purchase.status == PurchaseStatus.error) {
            onMessage(
              purchase.error?.message ?? 'Purchase failed',
            );
          }

          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
        }
      },
      onError: (Object error) {
        onMessage(error.toString());
      },
    );
  }

  Future<void> buyPremium() async {
    final product = premiumProduct;

    if (product == null) {
      throw Exception(
        'Premium product not found. Configure it in Google Play Console first.',
      );
    }

    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(
        productDetails: product,
      ),
    );
  }

  Future<void> restore() {
    return _iap.restorePurchases();
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
