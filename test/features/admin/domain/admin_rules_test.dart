import 'package:arise/core/config/game_config.dart';
import 'package:arise/features/admin/domain/admin_rules.dart';
import 'package:arise/features/progression/domain/civil_date.dart';
import 'package:arise/features/progression/domain/level_curve.dart';
import 'package:arise/features/progression/domain/progression_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = ProgressionState.initial(const CivilDate(2026, 12, 5));

  test('l’XP ajoutée passe par la règle de gain (niveaux, pièces)', () {
    final next = adminGrantXp(start, AdminAmounts.xp);
    expect(next.totalXp, AdminAmounts.xp);
    expect(next.level, greaterThan(0));
    expect(next.coins, greaterThan(0));
  });

  test('niveau suivant, même bloqué en fin de rang', () {
    final last = lastLevelOfRank(RankId.e)!;
    final blocked = start.copyWith(level: last);
    expect(blocked.isRankLocked, isTrue);
    final next = adminLevelUp(blocked);
    expect(next.level, last + 1);
    expect(next.defeatedBosses, contains(RankId.e));
  });

  test('pièces, points, série et boucliers plafonnés', () {
    var s = adminGrantCoins(start, AdminAmounts.coinsBronze);
    expect(s.coins, AdminAmounts.coinsBronze);
    s = adminGrantStatPoints(s, 5);
    expect(s.freeStatPoints, 5);
    s = adminExtendStreak(s, 7);
    expect((s.streakDays, s.bestStreak), (7, 7));
    for (var i = 0; i < 10; i++) {
      s = adminGrantShield(s);
    }
    expect(s.shields, gameConfig.streaks.maxShields);
  });
}
