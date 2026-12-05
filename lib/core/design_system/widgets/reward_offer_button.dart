import 'dart:async';

import 'package:arise/core/design_system/widgets/arise_button.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Offre facultative « regarder une vidéo contre un bonus » : un bouton
/// secondaire qui disparaît une fois la récompense obtenue. Pour un Héros
/// Soutien ([supporter]), le bonus se prend sans vidéo.
///
/// [onWatch] montre la vidéo et verse la récompense ; il renvoie vrai si
/// elle a été obtenue. En cas d'échec, [failedMessage] est annoncé.
class RewardOfferButton extends StatefulWidget {
  const RewardOfferButton({
    required this.label,
    required this.onWatch,
    required this.failedMessage,
    this.doneMessage,
    this.supporter = false,
    super.key,
  });

  /// Bonus d'un Héros Soutien : pas de vidéo.
  final bool supporter;

  final String label;
  final Future<bool> Function() onWatch;
  final String failedMessage;

  /// Message affiché après la récompense, ou rien.
  final String? doneMessage;

  @override
  State<RewardOfferButton> createState() => _RewardOfferButtonState();
}

class _RewardOfferButtonState extends State<RewardOfferButton> {
  bool _busy = false;
  bool _claimed = false;

  Future<void> _watch() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await widget.onWatch();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _claimed = ok;
    });
    final message = ok ? widget.doneMessage : widget.failedMessage;
    if (message != null) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_claimed) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return AriseButton(
      label: widget.supporter
          ? l10n.rewardOfferSupporter(widget.label)
          : l10n.rewardOfferVideo(widget.label),
      icon: widget.supporter
          ? Icons.workspace_premium_outlined
          : Icons.smart_display_outlined,
      variant: AriseButtonVariant.secondary,
      onPressed: _busy ? null : () => unawaited(_watch()),
    );
  }
}
