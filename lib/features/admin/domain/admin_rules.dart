import 'package:arise/core/config/game_config.dart';
import 'package:arise/features/progression/domain/level_curve.dart';
import 'package:arise/features/progression/domain/progression_rules.dart';
import 'package:arise/features/progression/domain/progression_state.dart';

/// Réglages du mode admin (versions de test uniquement) : ils passent par
/// les règles du jeu (gain d'XP) pour garder une progression cohérente.

/// Ajoute [xp] points d'expérience, comme une séance (niveaux, pièces et
/// points de stat compris).
ProgressionState adminGrantXp(ProgressionState state, int xp) =>
    addXp(state, xp).state;

/// Passe directement au niveau suivant (boss du rang vaincu au besoin).
ProgressionState adminLevelUp(ProgressionState state) {
  if (state.isAtMaxLevel) return state;
  final unlocked = adminDefeatBoss(state);
  return adminGrantXp(
    unlocked,
    xpToNextLevel(unlocked.level) - unlocked.xpInLevel,
  );
}

/// Marque le boss du rang actuel comme vaincu (le niveau n'est plus
/// bloqué en fin de rang).
ProgressionState adminDefeatBoss(ProgressionState state) =>
    state.copyWith(defeatedBosses: {...state.defeatedBosses, state.rank});

/// Ajoute des pièces (en bronze).
ProgressionState adminGrantCoins(ProgressionState state, int bronze) =>
    state.copyWith(coins: state.coins + bronze);

/// Ajoute des boucliers de série, dans la limite du jeu.
ProgressionState adminGrantShield(
  ProgressionState state, {
  GameConfig config = gameConfig,
}) => state.copyWith(
  shields: (state.shields + 1).clamp(0, config.streaks.maxShields),
);

/// Ajoute des points de stat libres.
ProgressionState adminGrantStatPoints(ProgressionState state, int points) =>
    state.copyWith(freeStatPoints: state.freeStatPoints + points);

/// Allonge la série de [days] jours (record compris).
ProgressionState adminExtendStreak(ProgressionState state, int days) {
  final streak = state.streakDays + days;
  return state.copyWith(
    streakDays: streak,
    bestStreak: streak > state.bestStreak ? streak : state.bestStreak,
  );
}

/// Quantités ajoutées par les boutons du mode admin.
abstract final class AdminAmounts {
  static const xp = 1000;
  static const coinsBronze = 10000;
  static const statPoints = 5;
  static const streakDays = 7;
}

/// Pas des réglages de coiffure : pixels et part de l'échelle.
abstract final class AdminHairSteps {
  static const shift = 1.0;
  static const scale = 0.02;
}
