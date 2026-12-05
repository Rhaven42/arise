import 'package:arise/core/config/game_config.dart';
import 'package:arise/features/ad_rewards/domain/ad_rewards.dart';
import 'package:arise/features/progression/domain/civil_date.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/domain/progression_state.dart';
import 'package:arise/features/trials/domain/trials_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 5, 18);
  final start = ProgressionState.initial(const CivilDate(2026, 12, 5));
  final ads = gameConfig.adRewards;

  group('plafonds', () {
    test('une vidéo, puis plus rien avant le délai', () {
      expect(canOfferAd(start, now: now), isTrue);
      final after = recordAdView(start, now: now);
      expect(canOfferAd(after, now: now), isFalse);
      expect(
        canOfferAd(after, now: now.add(Duration(seconds: ads.cooldownSeconds))),
        isTrue,
      );
    });

    test('plafond du jour, remis à zéro le lendemain', () {
      var s = start;
      var t = now;
      for (var i = 0; i < ads.maxPerDay; i++) {
        s = recordAdView(s, now: t);
        t = t.add(Duration(seconds: ads.cooldownSeconds));
      }
      expect(s.adViewsOnDay, ads.maxPerDay);
      expect(canOfferAd(s, now: t), isFalse);
      final tomorrow = DateTime(2026, 12, 6, 9);
      expect(canOfferAd(s, now: tomorrow), isTrue);
      expect(recordAdView(s, now: tomorrow).adViewsOnDay, 1);
    });
  });

  test('pièces doublées ou bonus fixe, versées et comptées', () {
    const base = Coins(250);
    expect(adCoinsReward(AdPlacement.sessionCoins, base: base), base);
    expect(adCoinsReward(AdPlacement.streakChest, base: base), base);
    expect(
      adCoinsReward(AdPlacement.levelUp),
      Coins.of(silver: ads.levelUpBonusSilver),
    );
    expect(adCoinsReward(AdPlacement.streakRescue), Coins.zero);
    final paid = grantAdCoins(start, base, now: now);
    expect(paid.coins, 250);
    expect(paid.adViewsOnDay, 1);
  });

  test('la série perdue est restaurée', () {
    final s = rescueStreak(
      start.copyWith(streakDays: 1, bestStreak: 6),
      6,
      now: now,
    );
    expect(s.streakDays, 7);
    expect(s.bestStreak, 7);
  });

  group('épreuve ratée', () {
    final defeat = now.toUtc();
    final trials = TrialsState(lastDefeatAt: {RankId.e: defeat});

    test('le délai se raccourcit une fois, jusqu’au repos minimal', () {
      final soon = now.add(const Duration(hours: 1));
      expect(canShortenTrialRest(trials, RankId.e, now: soon), isTrue);
      final shortened = shortenTrialRest(trials, RankId.e);
      final retryAt = shortened.lastDefeatAt[RankId.e]!.add(
        Duration(hours: gameConfig.trials.retryCooldownHours),
      );
      expect(retryAt, defeat.add(Duration(hours: ads.trialMinRestHours)));
      expect(canShortenTrialRest(shortened, RankId.e, now: soon), isFalse);
    });

    test('rien à raccourcir sans défaite ou après le délai', () {
      expect(
        canShortenTrialRest(const TrialsState(), RankId.e, now: now),
        isFalse,
      );
      expect(
        canShortenTrialRest(
          trials,
          RankId.e,
          now: now.add(const Duration(days: 3)),
        ),
        isFalse,
      );
    });
  });
}
