import 'dart:async';

import 'package:arise/core/design_system/widgets/arise_button.dart';
import 'package:arise/core/design_system/widgets/stone_frame.dart';
import 'package:arise/core/design_system/widgets/system_window.dart';
import 'package:arise/core/theme/arise_colors.dart';
import 'package:arise/core/theme/arise_spacing.dart';
import 'package:arise/features/avatar/domain/character_appearance.dart';
import 'package:arise/features/avatar/presentation/character_renderer.dart';
import 'package:arise/features/character_creation/domain/character_sheet.dart';
import 'package:arise/features/character_creation/presentation/character_providers.dart';
import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:arise/features/inventory/domain/inventory.dart';
import 'package:arise/features/inventory/domain/inventory_rules.dart';
import 'package:arise/features/inventory/presentation/inventory_labels.dart';
import 'package:arise/features/inventory/presentation/inventory_providers.dart';
import 'package:arise/features/supporter/domain/supporter.dart';
import 'package:arise/features/supporter/presentation/supporter_controller.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Achats en argent réel : « Héros Soutien » (avantages, tenue portée par
/// le héros) et packs de tenues, avec restauration des achats.
class SupporterPage extends ConsumerWidget {
  const SupporterPage({super.key});

  static const buyKey = Key('supporter-buy');
  static const restoreKey = Key('supporter-restore');
  static Key packBuyKey(String packId) => Key('pack-buy-$packId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final supporter = ref.watch(isSupporterProvider);
    final status = ref.watch(purchaseControllerProvider);
    final products = ref.watch(storeProductsProvider);
    final prices = products.value ?? const <String, StoreProduct>{};
    final sheet = ref.watch(savedCharacterProvider).value;
    final inventory = ref.watch(inventoryProvider).value ?? const Inventory();
    final controller = ref.read(purchaseControllerProvider.notifier);
    final busy = status.phase == PurchasePhase.waiting;

    /// Message de l'achat en cours, sous le produit concerné.
    Widget? statusFor(String? productId) {
      final text = l10n.purchasePhase(status.phase.name);
      if (text.isEmpty || status.productId != productId) return null;
      return Padding(
        padding: const EdgeInsets.only(top: AriseSpacing.sm),
        child: Semantics(
          liveRegion: true,
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
    }

    Widget perk(IconData icon, String text) => ListTile(
      leading: Icon(icon, color: AriseColors.gold),
      title: Text(text),
    );

    final supporterPrice = prices[supporterProductId]?.price;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.supportStoreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AriseSpacing.md),
        children: [
          if (sheet != null)
            SizedBox(
              height: 240,
              child: _HeroWearing(
                sheet: sheet,
                inventory: inventory,
                item: supporterOutfit,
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
          perk(
            Icons.checkroom,
            l10n.supporterPerkOutfit(itemLabel(l10n, supporterOutfit)),
          ),
          perk(Icons.balance, l10n.supporterPerkFair),
          if (supporter)
            Text(l10n.supporterOwnedHint, textAlign: TextAlign.center)
          else if (supporterPrice != null)
            AriseButton(
              key: buyKey,
              label: l10n.supporterBuy(supporterPrice),
              icon: Icons.workspace_premium,
              onPressed: busy
                  ? null
                  : () => unawaited(controller.buy(supporterProductId)),
            ),
          ?statusFor(supporterProductId),
          const SizedBox(height: AriseSpacing.lg),
          Text(l10n.packsTitle, style: textTheme.titleLarge),
          const SizedBox(height: AriseSpacing.xs),
          Text(l10n.packsIntro),
          for (final pack in cosmeticPacks) ...[
            const SizedBox(height: AriseSpacing.md),
            StoneFrame(
              child: Padding(
                padding: const EdgeInsets.all(AriseSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.packName(pack.id), style: textTheme.titleMedium),
                    if (sheet != null)
                      SizedBox(
                        height: 150,
                        child: Row(
                          children: [
                            for (final id in pack.itemIds)
                              if (itemById(id) case final item?)
                                Expanded(
                                  child: _HeroWearing(
                                    sheet: sheet,
                                    inventory: inventory,
                                    item: item,
                                  ),
                                ),
                          ],
                        ),
                      ),
                    for (final id in pack.itemIds)
                      if (itemById(id) case final item?)
                        Text('• ${itemLabel(l10n, item)}'),
                    const SizedBox(height: AriseSpacing.sm),
                    if (ownsPack(inventory, pack))
                      Text(l10n.packOwned, textAlign: TextAlign.center)
                    else if (prices[pack.id] case final product?)
                      AriseButton(
                        key: packBuyKey(pack.id),
                        label: l10n.packBuy(product.price),
                        variant: AriseButtonVariant.secondary,
                        onPressed: busy
                            ? null
                            : () => unawaited(controller.buy(pack.id)),
                      ),
                    ?statusFor(pack.id),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AriseSpacing.lg),
          if (products.hasValue && prices.isEmpty)
            Text(l10n.supporterUnavailable, textAlign: TextAlign.center),
          AriseButton(
            key: restoreKey,
            label: l10n.supporterRestore,
            variant: AriseButtonVariant.secondary,
            onPressed: busy ? null : () => unawaited(controller.restore()),
          ),
          ?statusFor(null),
        ],
      ),
    );
  }
}

/// Le héros du joueur, la tenue [item] sur le dos.
class _HeroWearing extends ConsumerWidget {
  const _HeroWearing({
    required this.sheet,
    required this.inventory,
    required this.item,
  });

  final CharacterSheet sheet;
  final Inventory inventory;
  final EquipmentItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(characterRendererProvider)
      .build(
        appearance: CharacterAppearance.of(
          sheet,
          loadout: loadoutOf(inventory, tryOn: item),
        ),
      );
}
