import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/domain/inventory.dart';

/// Identifiant de l'achat unique « Héros Soutien » dans les stores
/// (produit non consommable, à créer sous ce nom dans Play Console et
/// App Store Connect).
const String supporterProductId = 'hero_supporter';

/// Pack cosmétique vendu en argent réel (produit non consommable du même
/// identifiant dans les stores) : des tenues exclusives, sans avantage de
/// jeu.
class CosmeticPack {
  const CosmeticPack({required this.id, required this.itemIds});

  /// Identifiant du produit dans les stores.
  final String id;

  /// Tenues du pack (identifiants de `packItems`).
  final List<String> itemIds;
}

/// Packs en vente, dans l'ordre d'affichage.
const List<CosmeticPack> cosmeticPacks = [
  CosmeticPack(
    id: 'pack_shadow',
    itemIds: [
      'pack_eclipse_knight',
      'pack_midnight_stalker',
      'pack_veil_reaper',
    ],
  ),
  CosmeticPack(
    id: 'pack_frost',
    itemIds: ['pack_glacier_plate', 'pack_snow_ranger', 'pack_ice_queen_gown'],
  ),
  CosmeticPack(
    id: 'pack_flame',
    itemIds: ['pack_phoenix_plate', 'pack_lava_scale', 'pack_ember_samurai'],
  ),
];

/// Tous les produits vendus dans les stores.
Set<String> get storeProductIds => {
  supporterProductId,
  for (final pack in cosmeticPacks) pack.id,
};

/// Active le statut « Héros Soutien » : bonus sans vidéo et tenue
/// exclusive ajoutée à l'inventaire (sans la porter d'office).
Inventory grantSupporter(Inventory inventory) =>
    _withItems(inventory, [supporterOutfit.id]).copyWith(supporter: true);

/// Le pack est déjà possédé (toutes ses tenues sont dans le sac).
bool ownsPack(Inventory inventory, CosmeticPack pack) =>
    pack.itemIds.every(inventory.owned.contains);

/// Accorde l'achat [productId] (Soutien ou pack) ; un produit inconnu ne
/// change rien. Rejouer un achat (restauration) ne duplique rien.
Inventory grantPurchase(Inventory inventory, String productId) {
  if (productId == supporterProductId) return grantSupporter(inventory);
  for (final pack in cosmeticPacks) {
    if (pack.id == productId) return _withItems(inventory, pack.itemIds);
  }
  return inventory;
}

Inventory _withItems(Inventory inventory, List<String> itemIds) =>
    inventory.copyWith(
      owned: [
        ...inventory.owned,
        for (final id in itemIds)
          if (!inventory.owned.contains(id)) id,
      ],
    );

/// Issue d'une demande d'achat ou de restauration auprès du store.
enum PurchaseOutcome {
  /// Achat payé ou restauré : il est accordé.
  granted,

  /// Paiement en attente (validation du store, paiement différé).
  pending,

  /// Achat annulé par le joueur.
  canceled,

  /// Échec (store indisponible, paiement refusé).
  failed,
}

/// Résultat reçu du store pour un produit.
class StorePurchaseEvent {
  const StorePurchaseEvent(this.productId, this.outcome);

  final String productId;
  final PurchaseOutcome outcome;
}

/// Produit tel que le store le présente (prix localisé).
class StoreProduct {
  const StoreProduct({required this.id, required this.price});

  final String id;

  /// Prix affiché par le store, dans la devise du joueur.
  final String price;
}

/// Accès au store (Google Play, App Store). Sans connexion ou sans store,
/// [products] ne renvoie rien et aucun achat n'est proposé.
abstract interface class PurchaseStore {
  /// Produits disponibles parmi [ids], par identifiant.
  Future<Map<String, StoreProduct>> products(Set<String> ids);

  /// Résultats des achats et restaurations, y compris ceux terminés
  /// après un redémarrage de l'appli.
  Stream<StorePurchaseEvent> get events;

  /// Lance l'achat de [productId] ; le résultat arrive dans [events]. Faux
  /// si le store n'a pas pu l'ouvrir.
  Future<bool> buy(String productId);

  /// Demande au store les achats déjà faits (nouveau téléphone,
  /// réinstallation) ; les résultats arrivent dans [events].
  Future<void> restore();
}
