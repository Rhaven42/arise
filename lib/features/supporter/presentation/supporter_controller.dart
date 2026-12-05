import 'dart:async';

import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/supporter/data/in_app_purchase_store.dart';
import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'supporter_controller.g.dart';

@Riverpod(keepAlive: true)
PurchaseStore purchaseStore(Ref ref) => InAppPurchaseStore();

/// Produits vendus (Soutien, packs) et leurs prix ; vide hors ligne.
@riverpod
Future<Map<String, StoreProduct>> storeProducts(Ref ref) =>
    ref.watch(purchaseStoreProvider).products(storeProductIds);

/// Le joueur a l'achat « Héros Soutien ».
@riverpod
bool isSupporter(Ref ref) =>
    ref.watch(inventoryProvider).value?.supporter ?? false;

/// Étape de l'achat en cours.
enum PurchasePhase {
  idle,

  /// Fenêtre du store ouverte ou restauration demandée.
  waiting,

  /// Paiement en attente de validation par le store.
  pending,
  canceled,
  failed,

  /// Restauration terminée sans achat trouvé.
  nothingToRestore,
  granted,
}

/// Dernier achat suivi : produit concerné (ou `null` pour une
/// restauration) et étape.
typedef PurchaseStatus = ({String? productId, PurchasePhase phase});

/// Achats en argent réel (Héros Soutien, packs) et restauration. Écoute
/// le store dès le lancement de l'appli, pour recevoir aussi les achats
/// finis plus tard.
@Riverpod(keepAlive: true)
class PurchaseController extends _$PurchaseController {
  @override
  PurchaseStatus build() {
    final subscription = ref
        .watch(purchaseStoreProvider)
        .events
        .listen((event) => unawaited(_onEvent(event)));
    ref.onDispose(subscription.cancel);
    return (productId: null, phase: PurchasePhase.idle);
  }

  /// Octrois enchaînés : une restauration rend plusieurs achats d'un
  /// coup, et chacun doit relire l'inventaire déjà enrichi du précédent.
  Future<void> _grants = Future.value();

  Future<void> _onEvent(StorePurchaseEvent event) async {
    if (event.outcome == PurchaseOutcome.granted) {
      final repository = ref.read(inventoryRepositoryProvider);
      await (_grants = _grants.then(
        (_) async => await repository.save(
          grantPurchase(await repository.read(), event.productId),
        ),
      ));
    }
    state = (
      productId: event.productId,
      phase: switch (event.outcome) {
        PurchaseOutcome.granted => PurchasePhase.granted,
        PurchaseOutcome.pending => PurchasePhase.pending,
        PurchaseOutcome.canceled => PurchasePhase.canceled,
        PurchaseOutcome.failed => PurchasePhase.failed,
      },
    );
  }

  Future<void> buy(String productId) async {
    state = (productId: productId, phase: PurchasePhase.waiting);
    try {
      if (!await ref.read(purchaseStoreProvider).buy(productId)) {
        state = (productId: productId, phase: PurchasePhase.failed);
      }
    } on PlatformException {
      state = (productId: productId, phase: PurchasePhase.failed);
    }
  }

  Future<void> restore() async {
    state = (productId: null, phase: PurchasePhase.waiting);
    try {
      await ref.read(purchaseStoreProvider).restore();
    } on PlatformException {
      state = (productId: null, phase: PurchasePhase.failed);
      return;
    }
    if (state.phase == PurchasePhase.waiting) {
      state = (productId: null, phase: PurchasePhase.nothingToRestore);
    }
  }
}
