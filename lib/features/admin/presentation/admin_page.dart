import 'dart:async';

import 'package:arise/core/router/app_routes.dart';
import 'package:arise/core/theme/arise_colors.dart';
import 'package:arise/core/theme/arise_spacing.dart';
import 'package:arise/features/admin/domain/admin_rules.dart';
import 'package:arise/features/progression/domain/progression_state.dart';
import 'package:arise/features/progression/presentation/progression_providers.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mode admin (versions de test) : réglages du jeu pour essayer chaque
/// étape sans attendre, et retouche des coiffures.
class AdminPage extends ConsumerWidget {
  const AdminPage({super.key});

  static const hairKey = Key('admin-hair');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(progressionControllerProvider).value?.state;

    Future<void> apply(
      ProgressionState Function(ProgressionState) change,
      String done,
    ) async {
      final controller = ref.read(progressionControllerProvider.notifier);
      final current = (await ref.read(progressionControllerProvider.future))
          .state;
      await controller.replace(change(current));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(done)));
    }

    Widget action(
      IconData icon,
      String label,
      ProgressionState Function(ProgressionState) change,
    ) => ListTile(
      leading: Icon(icon, color: AriseColors.gold),
      title: Text(label),
      onTap: () => unawaited(apply(change, l10n.adminDone(label))),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AriseSpacing.sm),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AriseSpacing.md,
              vertical: AriseSpacing.sm,
            ),
            child: Text(l10n.adminIntro),
          ),
          ListTile(
            key: hairKey,
            leading: Icon(
              Icons.face_retouching_natural,
              color: AriseColors.gold,
            ),
            title: Text(l10n.adminHairTile),
            subtitle: Text(l10n.adminHairTileHint),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppRoutes.adminHair),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AriseSpacing.md),
            child: Text(
              state == null
                  ? ''
                  : l10n.adminHeroSummary(
                      state.level,
                      state.totalXp,
                      state.shields,
                      state.streakDays,
                    ),
            ),
          ),
          action(
            Icons.auto_awesome,
            l10n.adminGrantXp(AdminAmounts.xp),
            (s) => adminGrantXp(s, AdminAmounts.xp),
          ),
          action(Icons.trending_up, l10n.adminLevelUp, adminLevelUp),
          action(Icons.shield_moon, l10n.adminDefeatBoss, adminDefeatBoss),
          action(
            Icons.paid,
            l10n.adminGrantCoins,
            (s) => adminGrantCoins(s, AdminAmounts.coinsBronze),
          ),
          action(Icons.shield, l10n.adminGrantShield, adminGrantShield),
          action(
            Icons.add_circle_outline,
            l10n.adminGrantStatPoints(AdminAmounts.statPoints),
            (s) => adminGrantStatPoints(s, AdminAmounts.statPoints),
          ),
          action(
            Icons.local_fire_department,
            l10n.adminExtendStreak(AdminAmounts.streakDays),
            (s) => adminExtendStreak(s, AdminAmounts.streakDays),
          ),
        ],
      ),
    );
  }
}
