import 'dart:async';

import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Achats (Héros Soutien, packs) via Google Play Billing ou StoreKit.
///
/// Sans serveur, l'achat est validé par le store lui-même ; la preuve
/// n'est pas revérifiée ailleurs.
class InAppPurchaseStore implements PurchaseStore {
  InAppPurchaseStore();

  final InAppPurchase _iap = InAppPurchase.instance;
  final Map<String, ProductDetails> _details = {};

  @override
  Future<Map<String, StoreProduct>> products(Set<String> ids) async {
    final missing = ids.difference(_details.keys.toSet());
    if (missing.isNotEmpty && await _iap.isAvailable()) {
      final response = await _iap.queryProductDetails(missing);
      for (final details in response.productDetails) {
        _details[details.id] = details;
      }
    }
    return {
      for (final id in ids)
        if (_details[id] case final details?)
          id: StoreProduct(id: id, price: details.price),
    };
  }

  @override
  Stream<StorePurchaseEvent> get events =>
      _iap.purchaseStream.asyncExpand((purchases) async* {
        for (final purchase in purchases) {
          final outcome = switch (purchase.status) {
            PurchaseStatus.purchased ||
            PurchaseStatus.restored => PurchaseOutcome.granted,
            PurchaseStatus.pending => PurchaseOutcome.pending,
            PurchaseStatus.canceled => PurchaseOutcome.canceled,
            PurchaseStatus.error => PurchaseOutcome.failed,
          };
          // Le store relivre l'achat tant qu'il n'est pas confirmé.
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          yield StorePurchaseEvent(purchase.productID, outcome);
        }
      });

  @override
  Future<bool> buy(String productId) async {
    await products({productId});
    final details = _details[productId];
    if (details == null) return false;
    return await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();
}
