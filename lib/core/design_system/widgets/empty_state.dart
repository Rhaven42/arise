import 'package:arise/core/design_system/widgets/arise_button.dart';
import 'package:arise/core/theme/arise_colors.dart';
import 'package:arise/core/theme/arise_spacing.dart';
import 'package:flutter/material.dart';

/// État vide d'une liste : grande icône, message et action éventuelle
/// (« Aller à la boutique », « Créer »…).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.all(AriseSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 56, color: AriseColors.gold),
          ),
          const SizedBox(height: AriseSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (label != null && onAction != null) ...[
            const SizedBox(height: AriseSpacing.md),
            AriseButton(
              label: label,
              onPressed: onAction,
              variant: AriseButtonVariant.secondary,
            ),
          ],
        ],
      ),
    );
  }
}
