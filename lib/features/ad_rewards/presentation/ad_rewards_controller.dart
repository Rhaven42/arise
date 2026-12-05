import 'dart:async';

import 'package:arise/core/config/game_config.dart';
import 'package:arise/core/utils/clock.dart';
import 'package:arise/features/ad_rewards/data/google_rewarded_ad_gateway.dart';
import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:arise/features/supporter/presentation/supporter_controller.dart';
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

/// Façon d'obtenir un bonus : en regardant une vidéo, ou directement pour
/// un « Héros Soutien ».
enum AdOfferMode { video, supporter }

/// Bonus proposable maintenant (plafond du jour et délai respectés) et sa
/// forme, ou `null`. Un Héros Soutien ne charge jamais de vidéo.
@riverpod
AdOfferMode? adOfferMode(Ref ref) {
  final progression = ref.watch(progressionControllerProvider).value?.state;
  if (progression == null) return null;
  final supporter = ref.watch(isSupporterProvider);
  final now = ref.watch(clockProvider)();
  if (!canOfferAd(progression, now: now, supporter: supporter)) return null;
  if (supporter) return AdOfferMode.supporter;
  final ready = ref.watch(rewardedAdReadyProvider).value ?? false;
  return ready ? AdOfferMode.video : null;
}

/// Vidéos récompensées : montre la vidéo (sauf Héros Soutien), puis verse
/// la récompense calculée par les règles de `ad_rewards/domain`.
@Riverpod(keepAlive: true)
class AdRewardsController extends _$AdRewardsController {
  @override
  void build() {}

  DateTime _now() => ref.read(clockProvider)();

  /// Vidéo regardée jusqu'au bout, ou bonus direct d'un Héros Soutien.
  Future<bool> _show() async =>
      (await ref.read(inventoryRepositoryProvider).read()).supporter ||
      await ref.read(rewardedAdGatewayProvider).show();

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
