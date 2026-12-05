import 'dart:convert';

import 'package:arise/features/avatar/data/file_hair_fit_store.dart';
import 'package:arise/features/avatar/domain/hair_fit.dart';
import 'package:arise/features/avatar/presentation/sprite_character_renderer.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hair_fit_providers.g.dart';

@Riverpod(keepAlive: true)
HairFitStore hairFitStore(Ref ref) => const FileHairFitStore();

/// Retouches des coiffures (mode admin) : appliquées en direct à tous les
/// personnages affichés, enregistrées sur le téléphone à la validation,
/// exportables en JSON pour être intégrées à l'appli.
@Riverpod(keepAlive: true)
class HairFitEditor extends _$HairFitEditor {
  HairFits _saved = const HairFits();

  @override
  Future<HairFits> build() async {
    await SpriteAtlas.load();
    return _saved = SpriteAtlas.hairFits.value;
  }

  HairFits get _current => state.value ?? _saved;

  /// Vrai si des retouches ne sont pas encore enregistrées.
  bool get hasChanges => _current != _saved;

  /// Essaie une retouche (visible tout de suite, pas encore enregistrée).
  void preview(String key, HairFit fit) => _apply(_current.withFit(key, fit));

  /// Enregistre les retouches sur le téléphone.
  Future<void> save() async {
    final fits = _current;
    await ref.read(hairFitStoreProvider).save(fits);
    _saved = fits;
    state = AsyncData(fits);
  }

  /// Abandonne les essais non enregistrés.
  void revert() => _apply(_saved);

  /// Retouches enregistrées, au format de `assets/sprites/hair_fits.json`.
  String export() =>
      const JsonEncoder.withIndent('  ').convert(_saved.toJson());

  void _apply(HairFits fits) {
    SpriteAtlas.hairFits.value = fits;
    state = AsyncData(fits);
  }
}
