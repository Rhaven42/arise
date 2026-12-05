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
    final once = grantSupporter(const Inventory());
    expect(grantSupporter(once), once);
  });

  test('la tenue exclusive survit au nettoyage et ne se vend pas', () {
    final inventory = sanitizeInventory(grantSupporter(const Inventory()));
    expect(inventory.supporter, isTrue);
    expect(inventory.owned, contains(supporterOutfit.id));
    expect(itemById(supporterOutfit.id), supporterOutfit);
    expect(
      shopArticles().whereType<ItemArticle>().map((a) => a.item.id),
      isNot(contains(supporterOutfit.id)),
    );
  });

  test('une ancienne sauvegarde sans statut reste sans Soutien', () {
    expect(Inventory.fromJson(const {}).supporter, isFalse);
  });
}
