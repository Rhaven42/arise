import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/domain/inventory.dart';
import 'package:arise/features/inventory/domain/inventory_rules.dart';
import 'package:arise/features/shop/domain/shop_rules.dart';
import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le statut Soutien ajoute la tenue exclusive sans la porter', () {
    final next = grantSupporter(const Inventory());
    expect(next.supporter, isTrue);
    expect(next.owned, [supporterOutfit.id]);
    expect(next.equipped, isEmpty);
  });

  test('un second octroi (restauration) ne duplique rien', () {
    final once = grantPurchase(const Inventory(), supporterProductId);
    expect(grantPurchase(once, supporterProductId), once);
    final pack = cosmeticPacks.first;
    final withPack = grantPurchase(const Inventory(), pack.id);
    expect(grantPurchase(withPack, pack.id), withPack);
  });

  test('un pack ajoute ses trois tenues sans donner le statut Soutien', () {
    for (final pack in cosmeticPacks) {
      final next = grantPurchase(const Inventory(), pack.id);
      expect(next.owned, pack.itemIds);
      expect(next.supporter, isFalse);
      expect(ownsPack(next, pack), isTrue);
    }
    expect(ownsPack(const Inventory(), cosmeticPacks.first), isFalse);
  });

  test('un produit inconnu ne change rien', () {
    expect(grantPurchase(const Inventory(), 'inconnu'), const Inventory());
  });

  test('chaque tenue de pack existe, est exclusive et a un pack', () {
    final inPacks = [for (final p in cosmeticPacks) ...p.itemIds];
    expect(inPacks.toSet().length, inPacks.length);
    expect(inPacks.toSet(), {for (final i in packItems) i.id});
    for (final id in inPacks) {
      final item = itemById(id);
      expect(item, isNotNull, reason: id);
      expect(item!.isExclusive, isTrue, reason: id);
      expect(itemById(item.spriteId), isNotNull, reason: id);
    }
    expect(storeProductIds, contains(supporterProductId));
    expect(storeProductIds.length, cosmeticPacks.length + 1);
  });

  test('les tenues exclusives survivent au nettoyage et ne se vendent pas', () {
    var inventory = grantSupporter(const Inventory());
    for (final pack in cosmeticPacks) {
      inventory = grantPurchase(inventory, pack.id);
    }
    final clean = sanitizeInventory(inventory);
    expect(clean, inventory);
    final sold = shopArticles().whereType<ItemArticle>().map((a) => a.item.id);
    for (final id in clean.owned) {
      expect(sold, isNot(contains(id)), reason: id);
    }
  });

  test('une ancienne sauvegarde sans statut reste sans Soutien', () {
    expect(Inventory.fromJson(const {}).supporter, isFalse);
  });
}
