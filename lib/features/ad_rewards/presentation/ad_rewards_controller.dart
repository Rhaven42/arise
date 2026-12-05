import 'dart:async';

import 'package:arise/core/config/game_config.dart';
import 'package:arise/core/utils/clock.dart';
import 'package:arise/features/ad_rewards/data/google_rewarded_ad_gateway.dart';
import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:arise/features/trials/presentation/trials_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ad_rewards_controller.g.dart';

@Riverpod(keepAlive: true)
RewardedAdGateway rewardedAdGateway(Ref ref) => GoogleRewardedAdGateway();

/// Une vidéo est chargée (connexion et consentement obtenus).
@Riverpod(keepAlive: true)
Stream<bool> rewardedAdReady(Ref ref) async* {
  final gateway = ref.watch(rewardedAdGatewayProvider);
  unawaited(gateway.preload());
  yield gateway.isReady;
  yield* gateway.readiness;
}

/// Une vidéo récompensée peut être proposée maintenant : vidéo prête,
/// plafond du jour et délai entre deux vidéos respectés.
@riverpod
bool adOfferAvailable(Ref ref) {
  final ready = ref.watch(rewardedAdReadyProvider).value ?? false;
  final progression = ref.watch(progressionControllerProvider).value?.state;
  if (!ready || progression == null) return false;
  return canOfferAd(progression, now: ref.watch(clockProvider)());
}

/// Vidéos récompensées : montre la vidéo, puis verse la récompense calculée
/// par les règles de `ad_rewards/domain`.
@Riverpod(keepAlive: true)
class AdRewardsController extends _$AdRewardsController {
  @override
  void build() {}

  DateTime _now() => ref.read(clockProvider)();

  Future<bool> _show() => ref.read(rewardedAdGatewayProvider).show();

  /// Pièces offertes ([base] : pièces de la séance ou du coffre à doubler).
  Future<bool> claimCoins(
    AdPlacement placement, {
    Coins base = Coins.zero,
  }) async {
    if (!await _show()) return false;
    final current = (await ref.read(progressionControllerProvider.future))
        .state;
    await ref
        .read(progressionControllerProvider.notifier)
        .replace(
          grantAdCoins(
            current,
            adCoinsReward(placement, base: base),
            now: _now(),
          ),
        );
    return true;
  }

  /// Série perdue de [lostStreak] jours restaurée.
  Future<bool> claimStreakRescue(int lostStreak) async {
    if (!await _show()) return false;
    final controller = ref.read(progressionControllerProvider.notifier);
    final current = (await ref.read(progressionControllerProvider.future))
        .state;
    await controller.replace(rescueStreak(current, lostStreak, now: _now()));
    await controller.dismissReport();
    return true;
  }

  /// Délai après une épreuve ratée raccourci (repos minimal gardé).
  Future<bool> claimTrialRest(RankId rank) async {
    if (!await _show()) return false;
    final repository = ref.read(trialsRepositoryProvider);
    final trials = await ref.read(trialsStateProvider.future);
    final current = (await ref.read(progressionControllerProvider.future))
        .state;
    final progression = recordAdView(current, now: _now());
    await repository.saveOutcome(
      trials: shortenTrialRest(trials, rank),
      progression: progression,
    );
    await ref.read(progressionControllerProvider.notifier).adopt(progression);
    ref.invalidate(trialAccessNowProvider);
    return true;
  }
}
