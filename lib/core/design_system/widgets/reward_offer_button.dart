import 'dart:async';

import 'package:arise/core/design_system/widgets/arise_button.dart';
import 'package:flutter/material.dart';

/// Offre facultative « regarder une vidéo contre un bonus » : un bouton
/// secondaire qui disparaît une fois la récompense obtenue.
///
/// [onWatch] montre la vidéo et verse la récompense ; il renvoie vrai si
/// elle a été obtenue. En cas d'échec, [failedMessage] est annoncé.
class RewardOfferButton extends StatefulWidget {
  const RewardOfferButton({
    required this.label,
    required this.onWatch,
    required this.failedMessage,
    this.doneMessage,
    super.key,
  });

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
    return AriseButton(
      label: widget.label,
      icon: Icons.smart_display_outlined,
      variant: AriseButtonVariant.secondary,
      onPressed: _busy ? null : () => unawaited(_watch()),
    );
  }
}
