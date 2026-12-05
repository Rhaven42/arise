import 'package:freezed_annotation/freezed_annotation.dart';

/// Décalage maximal d'une coiffure, en pixels de la toile du personnage.
const double hairFitMaxShift = 40;

/// Échelles extrêmes d'une coiffure (largeur, hauteur).
const double hairFitMinScale = 0.5;
const double hairFitMaxScale = 1.6;

/// Retouche manuelle de la pose d'une coiffure sur une tête (mode admin) :
/// décalage en pixels et échelles, appliqués après l'ajustement automatique
/// au crâne. L'échelle verticale part du sommet du crâne.
@immutable
class HairFit {
  const HairFit({this.dx = 0, this.dy = 0, this.scaleX = 1, this.scaleY = 1});

  factory HairFit.fromJson(Map<String, dynamic> json) => HairFit(
    dx: (json['dx'] as num?)?.toDouble() ?? 0,
    dy: (json['dy'] as num?)?.toDouble() ?? 0,
    scaleX: (json['scaleX'] as num?)?.toDouble() ?? 1,
    scaleY: (json['scaleY'] as num?)?.toDouble() ?? 1,
  ).clamped();

  static const identity = HairFit();

  /// Décalage horizontal (vers la droite) et vertical (vers le bas).
  final double dx;
  final double dy;
  final double scaleX;
  final double scaleY;

  bool get isIdentity => this == identity;

  /// Même retouche, bornée aux limites admises.
  HairFit clamped() => HairFit(
    dx: dx.clamp(-hairFitMaxShift, hairFitMaxShift),
    dy: dy.clamp(-hairFitMaxShift, hairFitMaxShift),
    scaleX: scaleX.clamp(hairFitMinScale, hairFitMaxScale),
    scaleY: scaleY.clamp(hairFitMinScale, hairFitMaxScale),
  );

  /// Retouche déplacée ou étirée, bornée.
  HairFit nudged({
    double dx = 0,
    double dy = 0,
    double scaleX = 0,
    double scaleY = 0,
  }) => HairFit(
    dx: _round(this.dx + dx),
    dy: _round(this.dy + dy),
    scaleX: _round(this.scaleX + scaleX),
    scaleY: _round(this.scaleY + scaleY),
  ).clamped();

  Map<String, dynamic> toJson() => {
    'dx': dx,
    'dy': dy,
    'scaleX': scaleX,
    'scaleY': scaleY,
  };

  static double _round(double v) => (v * 1000).round() / 1000;

  @override
  bool operator ==(Object other) =>
      other is HairFit &&
      other.dx == dx &&
      other.dy == dy &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY;

  @override
  int get hashCode => Object.hash(dx, dy, scaleX, scaleY);

  @override
  String toString() => 'HairFit(dx: $dx, dy: $dy, sx: $scaleX, sy: $scaleY)';
}

/// Retouches des coiffures : par corps (`dwarf_female`, toutes ses
/// coiffures) ou par corps et coiffure (`dwarf_female/f03`), la seconde
/// l'emportant.
@immutable
class HairFits {
  const HairFits([this.entries = const {}]);

  factory HairFits.fromJson(Map<String, dynamic> json) => HairFits({
    for (final e in json.entries)
      if (e.value is Map<String, dynamic>)
        e.key: HairFit.fromJson(e.value as Map<String, dynamic>),
  });

  final Map<String, HairFit> entries;

  static String keyOf(String bodyId, [String? hairId]) =>
      hairId == null ? bodyId : '$bodyId/$hairId';

  /// Retouche appliquée à la coiffure [hairId] posée sur [bodyId].
  HairFit of(String bodyId, String hairId) =>
      entries[keyOf(bodyId, hairId)] ?? entries[bodyId] ?? HairFit.identity;

  /// Retouches avec celle de [key] remplacée (retirée si neutre).
  HairFits withFit(String key, HairFit fit) => HairFits({
    for (final e in entries.entries)
      if (e.key != key) e.key: e.value,
    if (!fit.isIdentity) key: fit,
  });

  /// Retouches de [other] par-dessus celles-ci.
  HairFits merge(HairFits other) => HairFits({...entries, ...other.entries});

  Map<String, dynamic> toJson() => {
    for (final key in entries.keys.toList()..sort())
      key: entries[key]!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is HairFits &&
      other.entries.length == entries.length &&
      entries.entries.every((e) => other.entries[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    entries.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

/// Stockage local des retouches faites en mode admin.
abstract interface class HairFitStore {
  Future<HairFits> read();

  Future<void> save(HairFits fits);
}
