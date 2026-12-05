import 'dart:async';

import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Achat « Héros Soutien » via Google Play Billing ou StoreKit.
///
/// Sans serveur, l'achat est validé par le store lui-même ; la preuve
/// n'est pas revérifiée ailleurs.
class InAppSupporterStore implements SupporterStore {
  InAppSupporterStore();

  final InAppPurchase _iap = InAppPurchase.instance;
  ProductDetails? _details;

  @override
  Future<SupporterProduct?> product() async {
    final details = await _productDetails();
    return details == null ? null : SupporterProduct(price: details.price);
  }

  Future<ProductDetails?> _productDetails() async {
    if (_details != null) return _details;
    if (!await _iap.isAvailable()) return null;
    final response = await _iap.queryProductDetails({supporterProductId});
    for (final details in response.productDetails) {
      if (details.id == supporterProductId) return _details = details;
    }
    return null;
  }

  @override
  Stream<SupporterPurchaseEvent> get events =>
      _iap.purchaseStream.asyncExpand((purchases) async* {
        for (final purchase in purchases) {
          if (purchase.productID != supporterProductId) continue;
          final event = switch (purchase.status) {
            PurchaseStatus.purchased ||
            PurchaseStatus.restored => SupporterPurchaseEvent.granted,
            PurchaseStatus.pending => SupporterPurchaseEvent.pending,
            PurchaseStatus.canceled => SupporterPurchaseEvent.canceled,
            PurchaseStatus.error => SupporterPurchaseEvent.failed,
          };
          // Le store relivre l'achat tant qu'il n'est pas confirmé.
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          yield event;
        }
      });

  @override
  Future<bool> buy() async {
    final details = await _productDetails();
    if (details == null) return false;
    return await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();
}
