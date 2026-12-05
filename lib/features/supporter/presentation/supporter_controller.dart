import 'dart:async';

import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/supporter/data/in_app_supporter_store.dart';
import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'supporter_controller.g.dart';

@Riverpod(keepAlive: true)
SupporterStore supporterStore(Ref ref) => InAppSupporterStore();

/// Produit « Héros Soutien » et son prix, ou `null` hors ligne.
@riverpod
Future<SupporterProduct?> supporterProduct(Ref ref) =>
    ref.watch(supporterStoreProvider).product();

/// Le joueur a l'achat « Héros Soutien ».
@riverpod
bool isSupporter(Ref ref) =>
    ref.watch(inventoryProvider).value?.supporter ?? false;

/// Étape de l'achat en cours.
enum SupporterPhase {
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

/// Achat et restauration de « Héros Soutien ». Écoute le store dès le
/// lancement de l'appli, pour recevoir aussi les achats finis plus tard.
@Riverpod(keepAlive: true)
class SupporterController extends _$SupporterController {
  @override
  SupporterPhase build() {
    final subscription = ref
        .watch(supporterStoreProvider)
        .events
        .listen((event) => unawaited(_onEvent(event)));
    ref.onDispose(subscription.cancel);
    return SupporterPhase.idle;
  }

  Future<void> _onEvent(SupporterPurchaseEvent event) async {
    if (event == SupporterPurchaseEvent.granted) {
      final repository = ref.read(inventoryRepositoryProvider);
      await repository.save(grantSupporter(await repository.read()));
    }
    state = switch (event) {
      SupporterPurchaseEvent.granted => SupporterPhase.granted,
      SupporterPurchaseEvent.pending => SupporterPhase.pending,
      SupporterPurchaseEvent.canceled => SupporterPhase.canceled,
      SupporterPurchaseEvent.failed => SupporterPhase.failed,
    };
  }

  Future<void> buy() async {
    state = SupporterPhase.waiting;
    try {
      if (!await ref.read(supporterStoreProvider).buy()) {
        state = SupporterPhase.failed;
      }
    } on PlatformException {
      state = SupporterPhase.failed;
    }
  }

  Future<void> restore() async {
    state = SupporterPhase.waiting;
    try {
      await ref.read(supporterStoreProvider).restore();
    } on PlatformException {
      state = SupporterPhase.failed;
      return;
    }
    if (state == SupporterPhase.waiting) {
      state = SupporterPhase.nothingToRestore;
    }
  }
}
