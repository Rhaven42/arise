import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:arise/features/ad_rewards/presentation/ad_rewards_controller.dart';
import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/profile/presentation/profile_providers.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:arise/features/supporter/presentation/supporter_controller.dart';
import 'package:arise/features/supporter/presentation/supporter_page.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_purchase_store.dart';
import '../../../helpers/fake_rewarded_ad_gateway.dart';
import '../../../helpers/test_app.dart';

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        locale: Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SupporterPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('acheter accorde le statut et la tenue exclusive', (
    tester,
  ) async {
    final store = FakePurchaseStore();
    final container = createTestContainer(store: store);
    addTearDown(container.dispose);
    await _pump(tester, container);

    expect(find.textContaining('2,99 €'), findsOneWidget);
    await tester.tap(find.byKey(SupporterPage.buyKey));
    await tester.pumpAndSettle();

    final inventory = await container.read(inventoryRepositoryProvider).read();
    expect(inventory.supporter, isTrue);
    expect(inventory.owned, contains(supporterOutfit.id));
    expect(find.text('Merci ! Tu es Héros Soutien.'), findsOneWidget);
    expect(find.byKey(SupporterPage.buyKey), findsNothing);
  });

  testWidgets('achat annulé : rien n’est accordé', (tester) async {
    final store = FakePurchaseStore(buyOutcome: PurchaseOutcome.canceled);
    final container = createTestContainer(store: store);
    addTearDown(container.dispose);
    await _pump(tester, container);

    await tester.tap(find.byKey(SupporterPage.buyKey));
    await tester.pumpAndSettle();

    final inventory = await container.read(inventoryRepositoryProvider).read();
    expect(inventory.supporter, isFalse);
    expect(find.text('Achat annulé.'), findsOneWidget);
  });

  testWidgets('store indisponible : pas de bouton d’achat', (tester) async {
    final container = createTestContainer(
      store: FakePurchaseStore(available: false),
    );
    addTearDown(container.dispose);
    await _pump(tester, container);

    expect(find.byKey(SupporterPage.buyKey), findsNothing);
    expect(
      find.byKey(SupporterPage.packBuyKey(cosmeticPacks.first.id)),
      findsNothing,
    );
    await tester.scrollUntilVisible(
      find.byKey(SupporterPage.restoreKey),
      200,
    );
    expect(find.byKey(SupporterPage.restoreKey), findsOneWidget);
  });

  testWidgets('restaurer sans achat le signale', (tester) async {
    final container = createTestContainer();
    addTearDown(container.dispose);
    await _pump(tester, container);

    await tester.scrollUntilVisible(
      find.byKey(SupporterPage.restoreKey),
      200,
    );
    await tester.tap(find.byKey(SupporterPage.restoreKey));
    await tester.pumpAndSettle();

    expect(
      find.text('Aucun achat à restaurer sur ce compte du store.'),
      findsOneWidget,
    );
  });

  testWidgets('un pack acheté rejoint le sac', (tester) async {
    final store = FakePurchaseStore();
    final container = createTestContainer(store: store);
    addTearDown(container.dispose);
    await _pump(tester, container);

    final pack = cosmeticPacks.last;
    final buy = find.byKey(SupporterPage.packBuyKey(pack.id));
    await tester.scrollUntilVisible(buy, 200);
    await tester.tap(buy);
    await tester.pumpAndSettle();

    expect(store.bought, [pack.id]);
    final inventory = await container.read(inventoryRepositoryProvider).read();
    expect(inventory.owned, containsAll(pack.itemIds));
    expect(inventory.supporter, isFalse);
    expect(find.byKey(SupporterPage.packBuyKey(pack.id)), findsNothing);
  });

  testWidgets('restaurer rend le Soutien et les packs', (tester) async {
    final store = FakePurchaseStore(
      restored: [supporterProductId, cosmeticPacks.first.id],
    );
    final container = createTestContainer(store: store);
    addTearDown(container.dispose);
    await _pump(tester, container);

    await tester.scrollUntilVisible(
      find.byKey(SupporterPage.restoreKey),
      200,
    );
    await tester.tap(find.byKey(SupporterPage.restoreKey));
    await tester.pumpAndSettle();

    final inventory = await container.read(inventoryRepositoryProvider).read();
    expect(inventory.supporter, isTrue);
    expect(ownsPack(inventory, cosmeticPacks.first), isTrue);
  });

  test('un achat relivré au lancement est accordé', () async {
    final store = FakePurchaseStore();
    final container = createTestContainer(store: store);
    addTearDown(container.dispose);
    container.listen(purchaseControllerProvider, (_, _) {});

    store.deliver(supporterProductId, PurchaseOutcome.granted);
    await pumpEventQueue();

    final inventory = await container.read(inventoryRepositoryProvider).read();
    expect(inventory.supporter, isTrue);
  });

  test('un Héros Soutien reçoit le bonus sans vidéo ni attente', () async {
    final ads = FakeRewardedAdGateway();
    final container = createTestContainer(ads: ads);
    addTearDown(container.dispose);
    await container.read(profileRepositoryProvider).saveProfile(sampleProfile);
    final repository = container.read(inventoryRepositoryProvider);
    await repository.save(grantSupporter(await repository.read()));
    container
      ..listen(playerProfileProvider, (_, _) {})
      ..listen(progressionControllerProvider, (_, _) {})
      ..listen(inventoryProvider, (_, _) {})
      ..listen(adOfferModeProvider, (_, _) {});
    await container.read(progressionControllerProvider.future);
    await container.read(inventoryProvider.future);

    expect(container.read(adOfferModeProvider), AdOfferMode.supporter);
    final controller = container.read(adRewardsControllerProvider.notifier);
    expect(
      await controller.claimCoins(
        AdPlacement.sessionCoins,
        base: const Coins(50),
      ),
      isTrue,
    );
    expect(await controller.claimCoins(AdPlacement.levelUp), isTrue);
    expect(ads.shown, 0);
    final state = container.read(progressionControllerProvider).value!.state;
    expect(state.adViewsOnDay, 2);
    expect(container.read(adOfferModeProvider), AdOfferMode.supporter);
  });
}
