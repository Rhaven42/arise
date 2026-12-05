import 'package:arise/core/config/game_config.dart';
import 'package:arise/features/progression/domain/civil_date.dart';
import 'package:arise/features/progression/domain/coins.dart';
import 'package:arise/features/progression/domain/progression_state.dart';
import 'package:arise/features/trials/domain/trials_state.dart';

/// Moments où une vidéo récompensée est proposée (toujours facultative).
/// Les bonus comptés ici sont aussi ceux d'un « Héros Soutien », versés
/// sans vidéo.
enum AdPlacement {
  /// Fin de séance : pièces de la séance doublées.
  sessionCoins,

  /// Montée de niveau : coffre bonus.
  levelUp,

  /// Coffre de série obtenu : second coffre.
  streakChest,

  /// Haut fait débloqué : pièces en plus.
  achievement,

  /// Série perdue : la série est restaurée.
  streakRescue,

  /// Boutique, pièces insuffisantes : pièces en plus.
  shopCoins,

  /// Épreuve ratée : délai de nouvel essai raccourci (repos minimal gardé).
  trialRetry,
}

/// Une vidéo peut-elle être proposée maintenant ? Plafond quotidien (jour
/// local) et délai minimal entre deux vidéos. Un [supporter] (achat
/// « Héros Soutien ») reçoit le bonus sans vidéo : même plafond, sans
/// délai d'attente.
bool canOfferAd(
  ProgressionState state, {
  required DateTime now,
  bool supporter = false,
  GameConfig config = gameConfig,
}) {
  final c = config.adRewards;
  final today = CivilDate.ofLocal(now);
  final viewsToday = state.adDay == today ? state.adViewsOnDay : 0;
  if (viewsToday >= c.maxPerDay) return false;
  final last = state.lastAdAt;
  return supporter ||
      last == null ||
      now.toUtc().difference(last.toUtc()) >=
          Duration(seconds: c.cooldownSeconds);
}

/// Compte une vidéo regardée.
ProgressionState recordAdView(ProgressionState state, {required DateTime now}) {
  final today = CivilDate.ofLocal(now);
  return state.copyWith(
    adDay: today,
    adViewsOnDay: (state.adDay == today ? state.adViewsOnDay : 0) + 1,
    lastAdAt: now.toUtc(),
  );
}

/// Pièces offertes par une vidéo, selon le moment. [base] : pièces de la
/// séance ou du coffre à doubler.
Coins adCoinsReward(
  AdPlacement placement, {
  Coins base = Coins.zero,
  GameConfig config = gameConfig,
}) {
  final c = config.adRewards;
  Coins silver(int n) => Coins.of(silver: n, config: config.coins);
  return switch (placement) {
    AdPlacement.sessionCoins || AdPlacement.streakChest => base,
    AdPlacement.levelUp => silver(c.levelUpBonusSilver),
    AdPlacement.achievement => silver(c.achievementBonusSilver),
    AdPlacement.shopCoins => silver(c.shopBonusSilver),
    AdPlacement.streakRescue || AdPlacement.trialRetry => Coins.zero,
  };
}

/// Verse les pièces d'une vidéo regardée (et la compte).
ProgressionState grantAdCoins(
  ProgressionState state,
  Coins coins, {
  required DateTime now,
}) => recordAdView(
  state.copyWith(coins: state.coins + coins.bronzeTotal),
  now: now,
);

/// Restaure une série perdue de [lostStreak] jours (et compte la vidéo) :
/// la série reprend à sa longueur passée, plus les jours validés depuis.
ProgressionState rescueStreak(
  ProgressionState state,
  int lostStreak, {
  required DateTime now,
}) {
  final streak = state.streakDays + lostStreak;
  return recordAdView(
    state.copyWith(
      streakDays: streak,
      bestStreak: streak > state.bestStreak ? streak : state.bestStreak,
    ),
    now: now,
  );
}

/// Vrai si le délai après la défaite au rang [rank] peut être raccourci :
/// défaite récente, pas encore raccourci, et repos minimal pas atteint.
bool canShortenTrialRest(
  TrialsState trials,
  RankId rank, {
  required DateTime now,
  GameConfig config = gameConfig,
}) {
  final defeat = trials.lastDefeatAt[rank];
  if (defeat == null || trials.restShortened.contains(rank)) return false;
  final minRestEnd = defeat.add(
    Duration(hours: config.adRewards.trialMinRestHours),
  );
  final retryAt = defeat.add(Duration(hours: config.trials.retryCooldownHours));
  return now.isBefore(retryAt) && minRestEnd.isBefore(retryAt);
}

/// Raccourcit le délai de nouvel essai au repos minimal après la défaite.
TrialsState shortenTrialRest(
  TrialsState trials,
  RankId rank, {
  GameConfig config = gameConfig,
}) {
  final defeat = trials.lastDefeatAt[rank];
  if (defeat == null) return trials;
  final saved =
      config.trials.retryCooldownHours - config.adRewards.trialMinRestHours;
  return trials.copyWith(
    lastDefeatAt: {
      ...trials.lastDefeatAt,
      rank: defeat.subtract(Duration(hours: saved)),
    },
    restShortened: {...trials.restShortened, rank},
  );
}

/// Accès à une vidéo récompensée (régie publicitaire). Les vidéos ne
/// s'affichent qu'avec une connexion ; sans elle, rien n'est proposé.
abstract interface class RewardedAdGateway {
  /// Vrai si une vidéo est chargée et prête à être montrée.
  bool get isReady;

  /// Signale chaque changement de disponibilité.
  Stream<bool> get readiness;

  /// Prépare une vidéo (consentement demandé au besoin).
  Future<void> preload();

  /// Montre la vidéo : vrai si elle a été regardée jusqu'à la récompense.
  Future<bool> show();
}
