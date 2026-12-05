import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/domain/inventory.dart';

/// Identifiant de l'achat unique « Héros Soutien » dans les stores
/// (produit non consommable, à créer sous ce nom dans Play Console et
/// App Store Connect).
const String supporterProductId = 'hero_supporter';

/// Active le statut « Héros Soutien » : bonus sans vidéo et tenue
/// exclusive ajoutée à l'inventaire (sans la porter d'office).
Inventory grantSupporter(Inventory inventory) => inventory.copyWith(
  supporter: true,
  owned: inventory.owned.contains(supporterOutfit.id)
      ? inventory.owned
      : [...inventory.owned, supporterOutfit.id],
);

/// Issue d'une demande d'achat ou de restauration auprès du store.
enum SupporterPurchaseEvent {
  /// Achat payé ou restauré : le statut est accordé.
  granted,

  /// Paiement en attente (validation du store, paiement différé).
  pending,

  /// Achat annulé par le joueur.
  canceled,

  /// Échec (store indisponible, paiement refusé).
  failed,
}

/// Produit tel que le store le présente (prix localisé).
class SupporterProduct {
  const SupporterProduct({required this.price});

  /// Prix affiché par le store, dans la devise du joueur.
  final String price;
}

/// Accès au store (Google Play, App Store). Sans connexion ou sans store,
/// [product] renvoie `null` et l'achat n'est pas proposé.
abstract interface class SupporterStore {
  /// Produit « Héros Soutien », ou `null` s'il est indisponible.
  Future<SupporterProduct?> product();

  /// Résultats des achats et restaurations, y compris ceux terminés
  /// après un redémarrage de l'appli.
  Stream<SupporterPurchaseEvent> get events;

  /// Lance l'achat ; le résultat arrive dans [events]. Faux si le store
  /// n'a pas pu l'ouvrir.
  Future<bool> buy();

  /// Demande au store les achats déjà faits (nouveau téléphone,
  /// réinstallation) ; le résultat arrive dans [events].
  Future<void> restore();
}
