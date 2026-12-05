import 'dart:async';

import 'package:arise/features/supporter/domain/supporter.dart';

/// Store factice : produit disponible ou non, issue de l'achat choisie.
class FakeSupporterStore implements SupporterStore {
  FakeSupporterStore({
    this.price = '2,99 €',
    this.buyResult = SupporterPurchaseEvent.granted,
    this.restoreResult,
  });

  /// Prix affiché, ou `null` si le store est indisponible.
  String? price;

  /// Issue envoyée après [buy].
  SupporterPurchaseEvent buyResult;

  /// Issue envoyée après [restore], ou rien (aucun achat à restaurer).
  SupporterPurchaseEvent? restoreResult;

  int buys = 0;
  final _events = StreamController<SupporterPurchaseEvent>.broadcast();

  /// Simule un achat terminé hors de l'écran (relivré au lancement).
  void deliver(SupporterPurchaseEvent event) => _events.add(event);

  @override
  Future<SupporterProduct?> product() async => switch (price) {
    final String p => SupporterProduct(price: p),
    null => null,
  };

  @override
  Stream<SupporterPurchaseEvent> get events => _events.stream;

  @override
  Future<bool> buy() async {
    if (price == null) return false;
    buys++;
    _events.add(buyResult);
    return true;
  }

  @override
  Future<void> restore() async {
    final result = restoreResult;
    if (result != null) _events.add(result);
  }
}
