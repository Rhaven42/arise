import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:arise/features/ad_rewards/presentation/ad_rewards_controller.dart';
import 'package:arise/features/profile/presentation/profile_providers.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_rewarded_ad_gateway.dart';
import '../../../helpers/test_app.dart';

/// Riverpod met en pause les fournisseurs sans auditeur : on écoute ceux
/// que le test lit.
Future<ProviderContainer> _container([FakeRewardedAdGateway? ads]) async {
  final container = createTestContainer(ads: ads);
  addTearDown(container.dispose);
  await container.read(profileRepositoryProvider).saveProfile(sampleProfile);
  container
    ..listen(playerProfileProvider, (_, _) {})
    ..listen(progressionControllerProvider, (_, _) {})
    ..listen(rewardedAdReadyProvider, (_, _) {})
    ..listen(adOfferAvailableProvider, (_, _) {});
  await container.read(progressionControllerProvider.future);
  return container;
}

void main() {
  test('une vidéo regardée double les pièces de la séance', () async {
    final ads = FakeRewardedAdGateway(ready: true);
    final container = await _container(ads);

    final ok = await container
        .read(adRewardsControllerProvider.notifier)
        .claimCoins(AdPlacement.sessionCoins, base: const Coins(120));

    expect(ok, isTrue);
    final state = container.read(progressionControllerProvider).value!.state;
    expect(state.coins, 120);
    expect(state.adViewsOnDay, 1);
    expect(ads.shown, 1);
  });

  test('vidéo interrompue : aucune récompense', () async {
    final ads = FakeRewardedAdGateway(ready: true, rewarded: false);
    final container = await _container(ads);

    final ok = await container
        .read(adRewardsControllerProvider.notifier)
        .claimCoins(AdPlacement.levelUp);

    expect(ok, isFalse);
    final state = container.read(progressionControllerProvider).value!.state;
    expect(state.coins, 0);
    expect(state.adViewsOnDay, 0);
  });

  test('sans vidéo prête, rien n’est proposé', () async {
    final container = await _container();
    await container.read(rewardedAdReadyProvider.future);
    expect(container.read(adOfferAvailableProvider), isFalse);
  });
}
