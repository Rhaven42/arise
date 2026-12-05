import 'dart:async';

import 'package:arise/core/design_system/widgets/arise_button.dart';
import 'package:arise/core/design_system/widgets/system_window.dart';
import 'package:arise/core/theme/arise_colors.dart';
import 'package:arise/core/theme/arise_spacing.dart';
import 'package:arise/features/avatar/domain/character_appearance.dart';
import 'package:arise/features/avatar/presentation/character_renderer.dart';
import 'package:arise/features/character_creation/presentation/character_providers.dart';
import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/domain/inventory.dart';
import 'package:arise/features/inventory/domain/inventory_rules.dart';
import 'package:arise/features/inventory/presentation/inventory_labels.dart';
import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/supporter/presentation/supporter_controller.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Achat unique « Héros Soutien » : avantages, tenue exclusive portée par
/// le héros, achat et restauration.
class SupporterPage extends ConsumerWidget {
  const SupporterPage({super.key});

  static const buyKey = Key('supporter-buy');
  static const restoreKey = Key('supporter-restore');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final supporter = ref.watch(isSupporterProvider);
    final phase = ref.watch(supporterControllerProvider);
    final product = ref.watch(supporterProductProvider);
    final sheet = ref.watch(savedCharacterProvider).value;
    final inventory = ref.watch(inventoryProvider).value ?? const Inventory();
    final controller = ref.read(supporterControllerProvider.notifier);
    final outfitName = itemLabel(l10n, supporterOutfit);
    final busy = phase == SupporterPhase.waiting;

    Widget perk(IconData icon, String text) => ListTile(
      leading: Icon(icon, color: AriseColors.gold),
      title: Text(text),
    );

    final price = product.value?.price;
    final status = l10n.supporterPhase(phase.name);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.supporterTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AriseSpacing.md),
        children: [
          if (sheet != null)
            SizedBox(
              height: 260,
              child: ref
                  .watch(characterRendererProvider)
                  .build(
                    appearance: CharacterAppearance.of(
                      sheet,
                      loadout: loadoutOf(inventory, tryOn: supporterOutfit),
                    ),
                  ),
            ),
          SystemWindow(
            header: l10n.systemWindowHeader,
            title: l10n.supporterTitle,
            child: Text(
              supporter ? l10n.supporterOwned : l10n.supporterIntro,
              style: textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: AriseSpacing.sm),
          perk(Icons.workspace_premium_outlined, l10n.supporterPerkBonus),
          perk(Icons.checkroom, l10n.supporterPerkOutfit(outfitName)),
          perk(Icons.balance, l10n.supporterPerkFair),
          const SizedBox(height: AriseSpacing.md),
          if (supporter)
            Text(l10n.supporterOwnedHint, textAlign: TextAlign.center)
          else ...[
            if (product.hasValue && price == null)
              Text(l10n.supporterUnavailable, textAlign: TextAlign.center),
            if (price != null)
              AriseButton(
                key: buyKey,
                label: l10n.supporterBuy(price),
                icon: Icons.workspace_premium,
                onPressed: busy ? null : () => unawaited(controller.buy()),
              ),
            const SizedBox(height: AriseSpacing.sm),
            AriseButton(
              key: restoreKey,
              label: l10n.supporterRestore,
              variant: AriseButtonVariant.secondary,
              onPressed: busy ? null : () => unawaited(controller.restore()),
            ),
          ],
          if (status.isNotEmpty && !supporter) ...[
            const SizedBox(height: AriseSpacing.md),
            Semantics(
              liveRegion: true,
              child: Text(status, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    );
  }
}
