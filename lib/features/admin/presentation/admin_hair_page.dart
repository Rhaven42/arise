import 'dart:async';

import 'package:arise/core/theme/arise_spacing.dart';
import 'package:arise/features/admin/domain/admin_rules.dart';
import 'package:arise/features/avatar/domain/character_appearance.dart';
import 'package:arise/features/avatar/domain/hair_fit.dart';
import 'package:arise/features/avatar/presentation/character_renderer.dart';
import 'package:arise/features/avatar/presentation/hair_fit_providers.dart';
import 'package:arise/features/character_creation/domain/character_rules.dart';
import 'package:arise/features/character_creation/domain/character_sheet.dart';
import 'package:arise/features/character_creation/presentation/character_labels.dart';
import 'package:arise/features/character_creation/presentation/character_providers.dart';
import 'package:arise/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Mode admin : retouche de la pose des coiffures (position, largeur,
/// hauteur) sur chaque race et sexe, essayée en direct puis enregistrée.
class AdminHairPage extends ConsumerStatefulWidget {
  const AdminHairPage({super.key});

  static const saveKey = Key('admin-hair-save');
  static const exportKey = Key('admin-hair-export');
  static const allStylesKey = Key('admin-hair-all-styles');
  static const rightKey = Key('admin-hair-right');

  @override
  ConsumerState<AdminHairPage> createState() => _AdminHairPageState();
}

class _AdminHairPageState extends ConsumerState<AdminHairPage> {
  CharacterSheet? _sheet;
  bool _allStyles = false;

  CharacterSheet _current() {
    final sheet = _sheet;
    if (sheet != null) return sheet;
    final saved = ref.read(savedCharacterProvider).value;
    final base = saved ?? defaultSheet();
    final styles = hairStylesFor(base.race, base.sex);
    return base.hairStyle > 0
        ? base
        : base.copyWith(hairStyle: styles.length > 1 ? styles[1] : 0);
  }

  void _setSheet(CharacterSheet sheet) {
    final styles = hairStylesFor(sheet.race, sheet.sex).skip(1).toList();
    setState(
      () => _sheet = styles.contains(sheet.hairStyle) || styles.isEmpty
          ? sheet
          : sheet.copyWith(hairStyle: styles.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(savedCharacterProvider);
    final fits = ref.watch(hairFitEditorProvider).value ?? const HairFits();
    final editor = ref.read(hairFitEditorProvider.notifier);
    final sheet = _current();
    final appearance = CharacterAppearance.of(sheet);
    final bodyId = appearance.bodyId;
    final hairId = appearance.hairId;
    final key = HairFits.keyOf(bodyId, _allStyles ? null : hairId);
    final fit = _allStyles
        ? fits.entries[bodyId] ?? HairFit.identity
        : hairId == null
        ? HairFit.identity
        : fits.of(bodyId, hairId);
    final renderer = ref.watch(characterRendererProvider);
    final styles = hairStylesFor(sheet.race, sheet.sex).skip(1).toList();

    void nudge({double dx = 0, double dy = 0, double sx = 0, double sy = 0}) =>
        editor.preview(key, fit.nudged(dx: dx, dy: dy, scaleX: sx, scaleY: sy));

    Widget step(IconData icon, String label, VoidCallback onTap, {Key? k}) =>
        IconButton.filledTonal(
          key: k,
          tooltip: label,
          icon: Icon(icon),
          onPressed: hairId == null ? null : onTap,
        );

    const shift = AdminHairSteps.shift;
    const scale = AdminHairSteps.scale;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminHairTitle),
        actions: [
          IconButton(
            key: AdminHairPage.exportKey,
            tooltip: l10n.adminHairExport,
            icon: const Icon(Icons.ios_share),
            onPressed: () => unawaited(_export(context)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AriseSpacing.md),
        children: [
          Wrap(
            spacing: AriseSpacing.sm,
            runSpacing: AriseSpacing.sm,
            children: [
              DropdownButton<CharacterRace>(
                value: sheet.race,
                items: [
                  for (final race in CharacterRace.values)
                    DropdownMenuItem(
                      value: race,
                      child: Text(raceLabel(l10n, race, sheet.sex)),
                    ),
                ],
                onChanged: (race) =>
                    race == null ? null : _setSheet(changeRace(sheet, race)),
              ),
              SegmentedButton<CharacterSex>(
                segments: [
                  ButtonSegment(
                    value: CharacterSex.female,
                    label: Text(l10n.adminHairFemale),
                  ),
                  ButtonSegment(
                    value: CharacterSex.male,
                    label: Text(l10n.adminHairMale),
                  ),
                ],
                selected: {sheet.sex},
                onSelectionChanged: (s) => _setSheet(changeSex(sheet, s.first)),
              ),
            ],
          ),
          const SizedBox(height: AriseSpacing.sm),
          DropdownButton<int>(
            isExpanded: true,
            value: styles.contains(sheet.hairStyle) ? sheet.hairStyle : null,
            items: [
              for (final style in styles)
                DropdownMenuItem(
                  value: style,
                  child: Text(
                    '${hairStyleLabel(l10n, sheet.sex, style)} '
                    '(${sheet.sex.name[0]}${style.toString().padLeft(2, '0')})',
                  ),
                ),
            ],
            onChanged: (style) => style == null
                ? null
                : _setSheet(sheet.copyWith(hairStyle: style)),
          ),
          SizedBox(height: 320, child: renderer.build(appearance: appearance)),
          SwitchListTile(
            key: AdminHairPage.allStylesKey,
            value: _allStyles,
            onChanged: (v) => setState(() => _allStyles = v),
            title: Text(l10n.adminHairAllStyles),
            subtitle: Text(l10n.adminHairAllStylesHint),
          ),
          Text(
            l10n.adminHairValues(
              fit.dx.toStringAsFixed(0),
              fit.dy.toStringAsFixed(0),
              (fit.scaleX * 100).round(),
              (fit.scaleY * 100).round(),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AriseSpacing.sm),
          _ControlRow(
            label: l10n.adminHairPosition,
            children: [
              step(
                Icons.arrow_back,
                l10n.adminHairLeft,
                () => nudge(dx: -shift),
              ),
              step(
                Icons.arrow_upward,
                l10n.adminHairUp,
                () => nudge(dy: -shift),
              ),
              step(
                Icons.arrow_downward,
                l10n.adminHairDown,
                () => nudge(dy: shift),
              ),
              step(
                Icons.arrow_forward,
                l10n.adminHairRight,
                () => nudge(dx: shift),
                k: AdminHairPage.rightKey,
              ),
            ],
          ),
          _ControlRow(
            label: l10n.adminHairWidth,
            children: [
              step(
                Icons.remove,
                l10n.adminHairNarrower,
                () => nudge(sx: -scale),
              ),
              step(Icons.add, l10n.adminHairWider, () => nudge(sx: scale)),
            ],
          ),
          _ControlRow(
            label: l10n.adminHairHeight,
            children: [
              step(
                Icons.remove,
                l10n.adminHairShorter,
                () => nudge(sy: -scale),
              ),
              step(Icons.add, l10n.adminHairTaller, () => nudge(sy: scale)),
            ],
          ),
          const SizedBox(height: AriseSpacing.md),
          Wrap(
            spacing: AriseSpacing.sm,
            runSpacing: AriseSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton(
                onPressed: () => editor.preview(key, HairFit.identity),
                child: Text(l10n.adminHairReset),
              ),
              OutlinedButton(
                onPressed: editor.hasChanges ? editor.revert : null,
                child: Text(l10n.adminHairCancel),
              ),
              FilledButton(
                key: AdminHairPage.saveKey,
                onPressed: editor.hasChanges
                    ? () => unawaited(_save(context))
                    : null,
                child: Text(l10n.adminHairSave),
              ),
            ],
          ),
          const SizedBox(height: AriseSpacing.md),
          Text(l10n.adminHairHelp),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(hairFitEditorProvider.notifier).save();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.adminHairSaved)));
  }

  /// Copie les retouches enregistrées et ouvre le partage.
  Future<void> _export(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final json = ref.read(hairFitEditorProvider.notifier).export();
    await Clipboard.setData(ClipboardData(text: json));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.adminHairCopied)));
    await SharePlus.instance.share(
      ShareParams(text: json, subject: l10n.adminHairExportSubject),
    );
  }
}

class _ControlRow extends StatelessWidget {
  const _ControlRow({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AriseSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Wrap(spacing: AriseSpacing.xs, children: children),
      ],
    ),
  );
}
