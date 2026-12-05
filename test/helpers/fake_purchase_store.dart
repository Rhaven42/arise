import 'dart:async';

import 'package:arise/features/supporter/domain/supporter.dart';

/// Store factice : produits disponibles ou non, issue des achats choisie.
class FakePurchaseStore implements PurchaseStore {
  FakePurchaseStore({
    this.available = true,
    this.buyOutcome = PurchaseOutcome.granted,
    this.restored = const [],
  });

  /// Faux : store indisponible (hors ligne), aucun produit.
  bool available;

  /// Issue envoyée après [buy].
  PurchaseOutcome buyOutcome;

  /// Produits rendus par [restore].
  List<String> restored;

  final List<String> bought = [];
  final _events = StreamController<StorePurchaseEvent>.broadcast();

  /// Prix factice d'un produit.
  static String priceOf(String id) =>
      id == supporterProductId ? '2,99 €' : '1,99 €';

  /// Simule un achat terminé hors de l'écran (relivré au lancement).
  void deliver(String productId, PurchaseOutcome outcome) =>
      _events.add(StorePurchaseEvent(productId, outcome));

  @override
  Future<Map<String, StoreProduct>> products(Set<String> ids) async => {
    if (available)
      for (final id in ids) id: StoreProduct(id: id, price: priceOf(id)),
  };

  @override
  Stream<StorePurchaseEvent> get events => _events.stream;

  @override
  Future<bool> buy(String productId) async {
    if (!available) return false;
    bought.add(productId);
    deliver(productId, buyOutcome);
    return true;
  }

  @override
  Future<void> restore() async {
    for (final id in restored) {
      deliver(id, PurchaseOutcome.granted);
    }
  }
}
