import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arise/features/avatar/domain/character_appearance.dart';
import 'package:arise/features/avatar/domain/hair_fit.dart';

/// Image RGBA non prémultipliée (4 octets par pixel, ligne par ligne).
class RgbaImage {
  RgbaImage(this.width, this.height, [Uint8List? pixels])
    : pixels = pixels ?? Uint8List(width * height * 4);

  final int width;
  final int height;
  final Uint8List pixels;

  int alphaAt(int x, int y) => pixels[(y * width + x) * 4 + 3];
}

/// Crâne d'un corps : bord gauche, sommet, bord droit (pixels de la toile).
class Skull {
  const Skull(this.left, this.top, this.right);

  factory Skull.fromJson(List<dynamic> json) => Skull(
    (json[0] as num).toDouble(),
    (json[1] as num).toDouble(),
    (json[2] as num).toDouble(),
  );

  final double left;
  final double top;
  final double right;

  double get width => right - left;
  double get centre => (left + right) / 2;
}

/// Repères d'une tête : crâne, sourcils, menton et demi-largeur de la tête
/// à chaque ligne, du sommet du crâne au menton (les coiffures et les barbes
/// épousent la tête).
class HeadFrame {
  const HeadFrame({
    required this.skull,
    required this.brow,
    required this.neck,
    required this.profile,
  });

  factory HeadFrame.fromJson(Map<String, dynamic> json) => HeadFrame(
    skull: Skull.fromJson(json['skull'] as List<dynamic>),
    brow: (json['brow'] as num).toDouble(),
    neck: (json['neck'] as num).toDouble(),
    profile: [
      for (final w in json['profile'] as List<dynamic>) (w as num).toDouble(),
    ],
  );

  final Skull skull;

  /// Ligne des sourcils : la frange s'arrête au-dessus.
  final double brow;

  /// Ligne du menton.
  final double neck;

  /// Demi-largeur de la tête, une valeur par ligne depuis le sommet du crâne.
  final List<double> profile;

  /// Demi-largeur mesurée à la ligne [y], ou `null` hors de la tête (moins
  /// de la moitié du demi-crâne).
  double? halfWidthAt(double y) {
    final i = y.floor() - skull.top.truncate();
    if (i < 0 || i >= profile.length) return null;
    final w = profile[i];
    return w >= 0.25 * skull.width ? w : null;
  }
}

/// Repères d'un corps ou d'un gabarit de tenue.
class BodyFrame {
  const BodyFrame({
    required this.neck,
    required this.top,
    required this.feet,
    required this.centreX,
    required this.torso,
    double? chin,
  }) : chin = chin ?? neck;

  factory BodyFrame.fromJson(Map<String, dynamic> json) {
    return BodyFrame(
      neck: (json['neck'] as num).toDouble(),
      chin: (json['chin'] as num?)?.toDouble(),
      top: (json['top'] as num).toDouble(),
      feet: (json['feet'] as num).toDouble(),
      centreX: (json['cx'] as num).toDouble(),
      torso: (json['torso'] as num).toDouble(),
    );
  }

  final double neck;

  /// Bas réel du menton (contour de la mâchoire) : sous cette ligne, une
  /// tenue remplace le corps.
  final double chin;
  final double top;
  final double feet;
  final double centreX;

  /// Largeur du torse (épaules aux hanches, bras compris).
  final double torso;
}

/// Corps de base : repères, gabarit des tenues, crâne, main, peau.
class BodyMeta {
  const BodyMeta({
    required this.frame,
    required this.gabarit,
    required this.head,
    required this.handX,
    required this.handY,
    required this.skinRef,
  });

  factory BodyMeta.fromJson(Map<String, dynamic> json) {
    final hand = json['hand'] as List<dynamic>;
    final ref = json['skinRef'] as List<dynamic>;
    return BodyMeta(
      frame: BodyFrame.fromJson(json),
      gabarit: json['gabarit'] as String,
      head: HeadFrame.fromJson(json),
      handX: (hand[0] as num).toDouble(),
      handY: (hand[1] as num).toDouble(),
      skinRef: luminanceOf(
        (ref[0] as num).toInt(),
        (ref[1] as num).toInt(),
        (ref[2] as num).toInt(),
      ),
    );
  }

  final BodyFrame frame;
  final String gabarit;
  final HeadFrame head;
  Skull get skull => head.skull;
  final double handX;
  final double handY;

  /// Luminance de la peau dessinée (référence de la recoloration).
  final double skinRef;
}

/// Gabarit de tenue : repères, main (prise de l'arme) et peau dessinée.
class OutfitTemplate {
  const OutfitTemplate({
    required this.frame,
    required this.handX,
    required this.handY,
    required this.skinRef,
  });

  factory OutfitTemplate.fromJson(Map<String, dynamic> json) {
    final hand = json['hand'] as List<dynamic>;
    final ref = json['skinRef'] as List<dynamic>;
    return OutfitTemplate(
      frame: BodyFrame.fromJson(json),
      handX: (hand[0] as num).toDouble(),
      handY: (hand[1] as num).toDouble(),
      skinRef: luminanceOf(
        (ref[0] as num).toInt(),
        (ref[1] as num).toInt(),
        (ref[2] as num).toInt(),
      ),
    );
  }

  final BodyFrame frame;
  final double handX;
  final double handY;

  /// Luminance de la peau nue du gabarit (cou, mains), recolorée à la
  /// teinte du personnage.
  final double skinRef;
}

/// Arme : taille du sprite et prise de la main (fraction de la hauteur).
class WeaponMeta {
  const WeaponMeta(this.width, this.height, this.grip);

  factory WeaponMeta.fromJson(Map<String, dynamic> json) {
    final size = json['size'] as List<dynamic>;
    return WeaponMeta(
      (size[0] as num).toInt(),
      (size[1] as num).toInt(),
      (json['grip'] as num).toDouble(),
    );
  }

  final int width;
  final int height;
  final double grip;
}

/// Repères de tous les sprites (`assets/sprites/sprites.json`, produit par
/// `tool/sprites/build.py`).
class SpriteMeta {
  const SpriteMeta({
    required this.width,
    required this.height,
    required this.skinAlpha,
    required this.frontAlpha,
    required this.bodies,
    required this.templates,
    required this.hairSources,
    required this.weapons,
    this.faceAlpha = 249,
    this.raceBeards = const {},
    this.raceHair = const {},
  });

  factory SpriteMeta.fromJson(Map<String, dynamic> json) {
    final canvas = json['canvas'] as List<dynamic>;
    Map<String, T> map<T>(String key, T Function(dynamic) f) => {
      for (final e in (json[key] as Map<String, dynamic>).entries)
        e.key: f(e.value),
    };
    return SpriteMeta(
      width: (canvas[0] as num).toInt(),
      height: (canvas[1] as num).toInt(),
      skinAlpha: (json['skinAlpha'] as num).toInt(),
      frontAlpha: (json['frontAlpha'] as num).toInt(),
      faceAlpha: (json['faceAlpha'] as num?)?.toInt() ?? 249,
      bodies: map(
        'bodies',
        (v) => BodyMeta.fromJson(v as Map<String, dynamic>),
      ),
      templates: map(
        'templates',
        (v) => OutfitTemplate.fromJson(v as Map<String, dynamic>),
      ),
      hairSources: map(
        'hairSources',
        (v) => HeadFrame.fromJson(v as Map<String, dynamic>),
      ),
      weapons: map(
        'weapons',
        (v) => WeaponMeta.fromJson(v as Map<String, dynamic>),
      ),
      raceBeards: {
        for (final r in json['raceBeards'] as List<dynamic>? ?? const [])
          r as String,
      },
      raceHair: {
        for (final b in json['raceHair'] as List<dynamic>? ?? const [])
          b as String,
      },
    );
  }

  final int width;
  final int height;

  /// Alpha qui marque la peau des corps et la peau nue des tenues.
  final int skinAlpha;

  /// Alpha des pixels d'un corps dessinés devant la coiffure (cornes).
  final int frontAlpha;

  /// Alpha des traits d'un visage dessiné avec sa barbe (yeux, sourcils,
  /// contour) : posés tels quels, sans teinte.
  final int faceAlpha;
  final Map<String, BodyMeta> bodies;
  final Map<String, OutfitTemplate> templates;
  final Map<String, HeadFrame> hairSources;
  final Map<String, WeaponMeta> weapons;

  /// Races dont les barbes sont dessinées sur leur propre visage
  /// (`beards/<race>/bNN.png`, corps masculin) : posées telles quelles.
  final Set<String> raceBeards;

  /// Barbe dessinée sur ce corps même, plutôt qu'adaptée depuis l'humain ?
  bool ownBeard(String bodyId) {
    final i = bodyId.lastIndexOf('_');
    if (i < 0 || bodyId.substring(i + 1) != 'male') return false;
    return raceBeards.contains(bodyId.substring(0, i));
  }

  /// Corps dont les coiffures sont dessinées sur leur propre tête
  /// (`hair/<corps>/<id>.png`) : posées telles quelles.
  final Set<String> raceHair;

  /// Coiffure dessinée sur ce corps même, plutôt qu'adaptée depuis l'humain ?
  bool ownHair(String bodyId) => raceHair.contains(bodyId);
}

/// Déformation d'un calque de tête : ligne source et échelle horizontale de
/// chaque ligne de la toile, centres du crâne cible et source.
class HeadWarp {
  const HeadWarp(this.rows, this.scales, this.targetCentre, this.sourceCentre);

  final List<double> rows;
  final List<double> scales;
  final double targetCentre;
  final double sourceCentre;

  /// Même pose retouchée par [fit] : décalée de (dx, dy), étirée en largeur
  /// autour du centre du crâne et en hauteur à partir de [pivotY].
  HeadWarp fitted(HairFit fit, double pivotY) {
    if (fit.isIdentity) return this;
    final n = rows.length;
    double sourceOf(int y) =>
        pivotY + (y + 0.5 - fit.dy - pivotY) / fit.scaleY - 0.5;
    final fittedRows = List<double>.generate(n, (y) {
      final v = sourceOf(y);
      if (v < 0 || v > n - 1) return -1;
      final i = v.floor();
      if (i + 1 >= n) return rows[i];
      return rows[i] + (rows[i + 1] - rows[i]) * (v - i);
    });
    final fittedScales = List<double>.generate(
      n,
      (y) => scales[sourceOf(y).round().clamp(0, n - 1)] * fit.scaleX,
    );
    return HeadWarp(
      fittedRows,
      fittedScales,
      targetCentre + fit.dx,
      sourceCentre,
    );
  }
}

/// Calques chargés pour une apparence (chemins : [SpriteComposer.paths]).
class SpriteLayers {
  const SpriteLayers({
    required this.body,
    this.outfit,
    this.hair,
    this.beard,
    this.weapon,
  });

  final RgbaImage body;
  final RgbaImage? outfit;
  final RgbaImage? hair;
  final RgbaImage? beard;
  final RgbaImage? weapon;
}

/// Longueur de chaque famille d'armes, en fraction de la hauteur du corps.
const Map<String, double> weaponLength = {
  'sword': 0.5,
  'dagger': 0.28,
  'scimitar': 0.46,
  'axe': 0.5,
  'mace': 0.42,
  'hammer': 0.48,
  'staff': 0.8,
  'halberd': 0.9,
  'bow': 0.62,
  'rifle': 0.6,
  'spear': 0.9,
  'wand': 0.24,
  'scythe': 0.88,
};

/// Hauteur de la bande du cou gardée sous le menton avec une tenue, en
/// fraction de la hauteur du menton aux pieds.
const double neckBandRatio = 0.08;

/// Écart maximal comblé entre le cou et le haut d'une tenue, en fraction de
/// la hauteur du menton aux pieds.
const double neckGapRatio = 0.05;

/// Épaules du corps plus hautes que la tenue (trapèzes du minotaure) :
/// hauteur maximale couverte au-dessus du menton, et hauteur minimale du haut
/// de la tenue étiré, en fraction de la hauteur du menton aux pieds.
const double shoulderRiseRatio = 0.12;
const double shoulderStretchRatio = 0.04;

/// Armes courtes tenues au repos, lame (ou tête) vers le bas ; les armes
/// d'hast, bâtons, arcs et mousquet restent debout.
const Set<String> loweredWeapons = {
  'sword',
  'dagger',
  'scimitar',
  'axe',
  'mace',
  'hammer',
  'wand',
};

/// Demi-axes de la main qui passe devant la poignée d'une arme, en fraction
/// de la hauteur du corps.
const double handRadiusX = 0.026;
const double handRadiusY = 0.036;

/// Hauteur du pommeau d'une arme au repos au-dessus du centre du poing, en
/// fraction de la hauteur du corps.
const double pommelAbove = 0.035;

/// Part centrale du visage (en demi-largeur de tête) où aucune mèche n'est
/// dessinée.
const double faceInner = 0.6;

/// Marge (pixels) de la barbe au-delà du contour de la joue, au-dessus du
/// menton.
const double jawMargin = 0.5;

/// Tête bien plus large que celle de l'humain (rapport des largeurs du
/// crâne) : la coiffure y garde presque ses proportions (échelle verticale
/// d'au moins [wideHeadMinRatio] fois l'horizontale) au lieu d'être écrasée
/// en largeur (naine).
const double wideHeadScale = 1.3;
const double wideHeadMinRatio = 0.9;

/// Part de la teinture dans la couleur d'une tenue teinte.
const double dyeStrength = 0.6;

double luminanceOf(int r, int g, int b) => 0.299 * r + 0.587 * g + 0.114 * b;

/// Recoloration par carte de dégradé : la luminance du pixel (rapportée à
/// [reference]) garde le modelé, [color] donne la teinte. Même formule que
/// `tool/sprites/preview.py`.
(int, int, int) tintPixel(int r, int g, int b, double reference, int color) {
  final k = (luminanceOf(r, g, b) / math.max(reference, 1)).clamp(0.0, 2.2);
  int channel(int c) {
    final v = k <= 1 ? c * k : c + (255 - c) * (k - 1) * 0.55;
    return v.round().clamp(0, 255);
  }

  return (
    channel((color >> 16) & 0xFF),
    channel((color >> 8) & 0xFF),
    channel(color & 0xFF),
  );
}

/// Teinte douce des cheveux et barbes : reflets et ombres resserrés, pour
/// que les reflets clairs du modèle magenta ne virent pas au blanc. Même
/// formule que `tint_hair` dans `tool/sprites/preview.py`.
(int, int, int) tintHairPixel(
  int r,
  int g,
  int b,
  double reference,
  int color,
) {
  final k = (luminanceOf(r, g, b) / math.max(reference, 1)).clamp(0.3, 1.6);
  // Reflets : la couleur s'éclaircit dans sa propre teinte ; le blanc ajouté
  // est dosé selon sa clarté (une barbe noire ne vire pas au gris plat).
  final lift =
      0.35 *
      (luminanceOf((color >> 16) & 0xFF, (color >> 8) & 0xFF, color & 0xFF) /
              140)
          .clamp(0.3, 1.0);
  int channel(int c) {
    if (k <= 1) return (c * k).round().clamp(0, 255);
    final base = math.min(255, c * math.min(k, 1.3));
    return (base + (255 - base) * (k - 1) * lift).round().clamp(0, 255);
  }

  return (
    channel((color >> 16) & 0xFF),
    channel((color >> 8) & 0xFF),
    channel(color & 0xFF),
  );
}

/// Assemble le personnage en pixel art : corps (peau recolorée), tenue
/// adaptée au gabarit, barbe, coiffure posée sur le crâne, arme en main.
class SpriteComposer {
  const SpriteComposer(this.meta, {this.hairFits = const HairFits()});

  final SpriteMeta meta;

  /// Retouches manuelles des coiffures (mode admin).
  final HairFits hairFits;

  /// Fichiers (sous `assets/sprites/`) nécessaires à une apparence.
  ({String body, String? outfit, String? hair, String? beard, String? weapon})
  paths(CharacterAppearance a) {
    final body = meta.bodies[a.bodyId];
    return (
      body: 'bodies/${a.bodyId}.png',
      outfit: a.outfitId == null || body == null
          ? null
          : 'outfits/${a.outfitId}_${body.gabarit}.png',
      hair: switch (a.hairId) {
        null => null,
        final id when meta.ownHair(a.bodyId) => 'hair/${a.bodyId}/$id.png',
        final id => 'hair/$id.png',
      },
      beard: switch (a.beardId) {
        null => null,
        final id when meta.ownBeard(a.bodyId) =>
          'beards/${a.bodyId.substring(0, a.bodyId.lastIndexOf('_'))}/$id.png',
        final id => 'beards/$id.png',
      },
      weapon: a.weaponId == null || !meta.weapons.containsKey(a.weaponId)
          ? null
          : 'weapons/${a.weaponId}.png',
    );
  }

  RgbaImage compose(CharacterAppearance a, SpriteLayers layers) {
    final body = meta.bodies[a.bodyId]!;
    final out = RgbaImage(meta.width, meta.height);
    // Peau visible de la toile (1) : raccord du cou et des épaules.
    final marks = Uint8List(meta.width * meta.height);
    final src = layers.body;
    final neck = body.frame.chin.round();
    final outfit = layers.outfit;
    // Bande du cou sous le menton : avec une tenue, le vrai cou du personnage
    // y reste (pas de marche entre son cou et celui du modèle de la tenue).
    final neckBand =
        neck + (neckBandRatio * (body.frame.feet - body.frame.neck)).round();
    bool ownNeck(int x, int y) =>
        y <= neckBand &&
        x >= 0 &&
        x < src.width &&
        y >= 0 &&
        y < src.height &&
        src.pixels[(y * src.width + x) * 4 + 3] == meta.skinAlpha;
    // Corps : peau recolorée ; avec une tenue, seules la tête et la peau du
    // cou restent (la tenue remplace le reste du corps, peau nue comprise).
    for (var y = 0; y < src.height; y++) {
      if (outfit != null && y > neckBand) break;
      for (var x = 0; x < src.width; x++) {
        final i = (y * src.width + x) * 4;
        final alpha = src.pixels[i + 3];
        if (alpha == 0) continue;
        if (outfit != null && y > neck && alpha != meta.skinAlpha) continue;
        var r = src.pixels[i];
        var g = src.pixels[i + 1];
        var b = src.pixels[i + 2];
        if (alpha == meta.skinAlpha) {
          (r, g, b) = tintPixel(r, g, b, body.skinRef, a.skinColor);
        }
        _put(out, x, y, r, g, b);
        marks[y * out.width + x] = alpha == meta.skinAlpha ? 1 : 0;
      }
    }
    var handX = body.handX;
    var handY = body.handY;
    if (outfit != null) {
      final template = meta.templates[body.gabarit]!;
      final t = template.frame;
      final f = body.frame;
      final sy = (f.feet - f.neck) / (t.feet - t.neck);
      final sx = f.torso / t.torso;
      final originY = f.feet - t.feet * sy;
      final tint = a.outfitTint;
      final ref = tint == null ? 0.0 : _medianLuminance(outfit);
      _place(
        out,
        outfit,
        scaleX: sx,
        scaleY: sy,
        originX: f.centreX - t.centreX * sx,
        originY: originY,
        // Peau du cou de la tenue : celle du personnage la remplace.
        skip: (x, y, alpha) => alpha == meta.skinAlpha && ownNeck(x, y),
        marks: marks,
        skinAlpha: meta.skinAlpha,
        colour: (r, g, b, alpha) {
          // Peau nue de la tenue (cou, mains) : teinte du personnage.
          if (alpha == meta.skinAlpha) {
            return tintPixel(r, g, b, template.skinRef, a.skinColor);
          }
          if (tint == null) return (r, g, b);
          final (tr, tg, tb) = tintPixel(r, g, b, ref, tint);
          int mix(int o, int d) =>
              (o + (d - o) * dyeStrength).round().clamp(0, 255);
          return (mix(r, tr), mix(g, tg), mix(b, tb));
        },
      );
      _fillNeckGap(
        out,
        marks,
        neck,
        (neckGapRatio * (f.feet - f.neck)).round(),
      );
      _stretchShoulders(out, marks, src, body, neck, f.feet - f.neck);
      // L'arme suit la main de la tenue.
      handX = f.centreX + (template.handX - t.centreX) * sx;
      handY = originY + template.handY * sy;
    }
    // Visage intact : le col d'une tenue ne recouvre jamais la
    // peau du visage au-dessus du menton, ni le contour du bas du visage
    // (sur la largeur de la mâchoire : le menton du gnome repose sur ses
    // épaules).
    if (outfit != null) {
      final cx = body.head.skull.centre;
      final jaw = _jawHalf(body, neck);
      for (var y = 0; y <= neck && y < src.height; y++) {
        final half = body.head.halfWidthAt(y.toDouble()) ?? jaw;
        for (var x = 0; x < src.width; x++) {
          final i = (y * src.width + x) * 4;
          final alpha = src.pixels[i + 3];
          if (alpha == 0) continue;
          var r = src.pixels[i];
          var g = src.pixels[i + 1];
          var b = src.pixels[i + 2];
          if (alpha == meta.skinAlpha) {
            (r, g, b) = tintPixel(r, g, b, body.skinRef, a.skinColor);
          } else if (alpha == meta.frontAlpha ||
              (x + 0.5 - cx).abs() > half + 1) {
            continue;
          }
          _put(out, x, y, r, g, b);
        }
      }
    }
    final beard = layers.beard;
    // Barbe dessinée sur ce visage : posée telle quelle (pose identité).
    final beardSource = meta.ownBeard(a.bodyId)
        ? body.head
        : meta.hairSources['beard'];
    if (beard != null && beardSource != null) {
      final ref = _medianLuminance(beard, only: 255);
      final color = a.beardColor ?? a.hairColor;
      // Barbe dessinée avec son visage (nain) : la peau prend la teinte du
      // personnage, les traits restent tels quels, la barbe celle choisie.
      _warp(
        out,
        beard,
        headWarp(beardSource, body.head, meta.height, hugJaw: true),
        (r, g, b, alpha) {
          if (alpha == meta.skinAlpha) {
            return tintPixel(r, g, b, body.skinRef, a.skinColor);
          }
          if (alpha == meta.faceAlpha) return (r, g, b);
          return tintHairPixel(r, g, b, ref, color);
        },
        // Au-dessus du menton, la barbe suit le contour du visage : rien
        // au-delà de la joue.
        skip: (x, y) {
          if (y > body.head.neck) return false;
          final half = body.head.halfWidthAt(y.toDouble());
          return half != null &&
              (x + 0.5 - body.head.skull.centre).abs() > half + jawMargin;
        },
      );
    }
    final hair = layers.hair;
    // Coiffure dessinée sur cette tête : posée telle quelle (pose identité).
    final hairSource = switch (a.hairId) {
      null => null,
      _ when meta.ownHair(a.bodyId) => body.head,
      final id => meta.hairSources[id.startsWith('m') ? 'male' : 'female'],
    };
    final hairId = a.hairId;
    if (hair != null && hairSource != null && hairId != null) {
      final ref = _medianLuminance(hair);
      final brow = body.head.brow;
      _warp(
        out,
        hair,
        headWarp(
          hairSource,
          body.head,
          meta.height,
        ).fitted(hairFits.of(a.bodyId, hairId), body.head.skull.top),
        (r, g, b, _) => tintHairPixel(r, g, b, ref, a.hairColor),
        // Visage dégagé : pas de mèche sur le centre du visage (yeux, nez,
        // bouche) entre sourcils et menton ; les mèches qui tombent sur les
        // joues restent entières.
        skip: (x, y) {
          if (y < brow + 1 || y > body.frame.neck) return false;
          if (src.alphaAt(x, y) != meta.skinAlpha) return false;
          final half = body.head.halfWidthAt(y.toDouble());
          return half != null &&
              (x + 0.5 - body.head.skull.centre).abs() < faceInner * half;
        },
      );
    }
    // Cornes devant la coiffure.
    for (var y = 0; y <= neck && y < src.height; y++) {
      for (var x = 0; x < src.width; x++) {
        final i = (y * src.width + x) * 4;
        if (src.pixels[i + 3] != meta.frontAlpha) continue;
        _put(out, x, y, src.pixels[i], src.pixels[i + 1], src.pixels[i + 2]);
      }
    }
    final weapon = layers.weapon;
    final w = a.weaponId == null ? null : meta.weapons[a.weaponId];
    if (weapon != null && w != null) {
      final kind = a.weaponId!.split('_').first;
      final length =
          (weaponLength[kind] ?? 0.5) * (body.frame.feet - body.frame.top);
      final s = length / w.height;
      // La main passe devant la poignée : l'arme est tenue, pas collée.
      final size = body.frame.feet - body.frame.top;
      final rx = handRadiusX * size;
      final ry = handRadiusY * size;
      final hand = <(int, int, int, int, int)>[
        for (var y = (handY - ry).floor(); y <= (handY + ry).ceil(); y++)
          for (var x = (handX - rx).floor(); x <= (handX + rx).ceil(); x++)
            if (x >= 0 &&
                y >= 0 &&
                x < out.width &&
                y < out.height &&
                math.pow((x + 0.5 - handX) / rx, 2) +
                        math.pow((y + 0.5 - handY) / ry, 2) <=
                    1 &&
                out.pixels[(y * out.width + x) * 4 + 3] != 0)
              (
                x,
                y,
                out.pixels[(y * out.width + x) * 4],
                out.pixels[(y * out.width + x) * 4 + 1],
                out.pixels[(y * out.width + x) * 4 + 2],
              ),
      ];
      // Arme courte au repos : retournée, la poignée reste dans la main.
      final lowered = loweredWeapons.contains(kind);
      _place(
        out,
        lowered ? _flipped(weapon) : weapon,
        scaleX: s,
        scaleY: s,
        originX: handX - w.width * s / 2,
        // Au repos, le pommeau dépasse juste au-dessus du poing ; debout,
        // la poignée de l'arme est dans la main.
        originY: lowered
            ? handY - pommelAbove * size
            : handY - w.grip * w.height * s,
      );
      for (final (x, y, r, g, b) in hand) {
        _put(out, x, y, r, g, b);
      }
    }
    return out;
  }

  /// Pose d'un calque de tête dessiné sur [source] sur la tête [target] :
  /// pour chaque ligne de la toile, ligne source et échelle horizontale.
  /// Verticalement, sommet → sourcils → menton de la source sur ceux de la
  /// cible ; horizontalement, la demi-largeur de la tête à chaque ligne (la
  /// coiffure épouse le crâne au-dessus des sourcils, la barbe la mâchoire
  /// avec [hugJaw]). Même calcul que `tool/sprites/preview.py`.
  static HeadWarp headWarp(
    HeadFrame source,
    HeadFrame target,
    int height, {
    bool hugJaw = false,
  }) {
    final ss = source.skull;
    final ds = target.skull;
    final s = ds.width / ss.width;
    final sb = source.brow;
    final sn = source.neck;
    final db = target.brow;
    final dn = target.neck;
    final lo = !hugJaw && s > wideHeadScale ? wideHeadMinRatio * s : 0.6 * s;
    final sy1 = ((db - ds.top) / (sb - ss.top)).clamp(lo, 1.4 * s);
    final sy2 = ((dn - db) / (sn - sb)).clamp(lo, 1.4 * s);
    final chin = db + (sn - sb) * sy2;
    final rows = List<double>.generate(height, (y) {
      final yc = y + 0.5;
      if (yc < db) return sb - (db - yc) / sy1;
      if (yc < chin) return sb + (yc - db) / sy2;
      return sn + (yc - chin) / s;
    });
    final scales = List<double?>.generate(height, (y) {
      final yc = y + 0.5;
      // Barbe : sous le menton, l'échelle du crâne. Coiffure : sous les
      // sourcils, la largeur du front continue (pas de marche aux joues).
      if (hugJaw && yc >= chin) return s;
      if (!hugJaw && yc >= db) return null;
      if (hugJaw && yc < db) return null;
      final wd = target.halfWidthAt(y.toDouble());
      final ws = source.halfWidthAt(rows[y]);
      if (wd == null || ws == null) return null;
      return (wd / ws).clamp(0.75 * s, 1.35 * s);
    });
    if (hugJaw) {
      // Barbe : une seule échelle (moyenne sur la mâchoire), pour garder sa
      // forme sur une mâchoire très différente (menton pointu, bajoues).
      final jaw = [
        for (var y = 0; y < height; y++)
          if (scales[y] case final k? when y + 0.5 >= db && y + 0.5 < chin) k,
      ];
      final k = jaw.isEmpty ? s : jaw.reduce((a, b) => a + b) / jaw.length;
      // Même échelle à la verticale, calée sur le menton du corps : pas
      // d'étirement.
      final beardRows = List<double>.generate(
        height,
        (y) => sn + (y + 0.5 - dn) / k,
      );
      return HeadWarp(beardRows, List.filled(height, k), ds.centre, ss.centre);
    }
    // Lignes sans mesure (au-dessus du crâne) : échelle de la ligne mesurée
    // la plus proche.
    final known = [
      for (var y = 0; y < height; y++)
        if (scales[y] != null && rows[y] >= 0) y,
    ];
    final filled = List<double>.generate(height, (y) {
      final k = scales[y];
      if (k != null) return k;
      if (known.isEmpty) return s;
      var best = known.first;
      for (final i in known) {
        if ((i - y).abs() < (best - y).abs()) best = i;
      }
      return scales[best]!;
    });
    return HeadWarp(rows, filled, ds.centre, ss.centre);
  }

  static void _warp(
    RgbaImage out,
    RgbaImage layer,
    HeadWarp warp,
    (int, int, int) Function(int r, int g, int b, int alpha) colour, {
    bool Function(int x, int y)? skip,
  }) {
    for (var y = 0; y < out.height; y++) {
      final r = warp.rows[y].floor();
      if (r < 0 || r >= layer.height) continue;
      final k = warp.scales[y];
      for (var x = 0; x < out.width; x++) {
        final c = (warp.sourceCentre + (x + 0.5 - warp.targetCentre) / k)
            .floor();
        if (c < 0 || c >= layer.width) continue;
        final i = (r * layer.width + c) * 4;
        if (layer.pixels[i + 3] == 0) continue;
        if (skip != null && skip(x, y)) continue;
        final (cr, cg, cb) = colour(
          layer.pixels[i],
          layer.pixels[i + 1],
          layer.pixels[i + 2],
          layer.pixels[i + 3],
        );
        _put(out, x, y, cr, cg, cb);
      }
    }
  }

  /// Raccord entre le cou et le haut de la tenue : dans chaque colonne, la
  /// fente vide sous la peau du cou prend la couleur du premier
  /// pixel de tenue en dessous, si elle ne dépasse pas [gap] pixels. Sans ça,
  /// un trait vide barre la gorge des races au cou épais (minotaure).
  static void _fillNeckGap(RgbaImage img, Uint8List marks, int neck, int gap) {
    final g = gap < 1 ? 1 : gap;
    final y0 = neck - g < 1 ? 1 : neck - g;
    final y1 = neck + g + 1 < img.height ? neck + g + 1 : img.height;
    for (var x = 0; x < img.width; x++) {
      for (var y = y0; y < y1; y++) {
        if (img.alphaAt(x, y) != 0 || marks[(y - 1) * img.width + x] != 1) {
          continue;
        }
        var end = y;
        while (end < img.height && end - y <= g && img.alphaAt(x, end) == 0) {
          end++;
        }
        if (end < img.height && end - y <= g) {
          final from = (end * img.width + x) * 4;
          for (var k = y; k < end; k++) {
            final to = (k * img.width + x) * 4;
            img.pixels.setRange(to, to + 4, img.pixels, from);
            marks[k * img.width + x] = marks[end * img.width + x];
          }
        }
        break;
      }
    }
  }

  /// Demi-largeur de la mâchoire : la plus étroite du profil de la tête
  /// entre la bouche et le menton.
  static double _jawHalf(BodyMeta body, int neck) {
    final head = body.head;
    double? jaw;
    for (var y = (neck - 0.3 * (neck - head.brow)).floor(); y <= neck; y++) {
      final half = head.halfWidthAt(y.toDouble());
      if (half != null && (jaw == null || half < jaw)) jaw = half;
    }
    return jaw ?? 0.25 * head.skull.width;
  }

  /// Trapèzes et épaules du corps plus hauts que la tenue : le haut de la
  /// tenue est étiré, colonne par colonne, jusqu'à leur sommet (ligne lissée
  /// sur 5 colonnes). Le cou, sous la mâchoire, reste nu. Même
  /// calcul que `stretch_shoulders` dans `tool/sprites/preview.py`.
  void _stretchShoulders(
    RgbaImage img,
    Uint8List marks,
    RgbaImage src,
    BodyMeta body,
    int neck,
    double span,
  ) {
    final w = img.width;
    final h = img.height;
    final cx = body.head.skull.centre;
    final rise = (shoulderRiseRatio * span).round();
    final keepMin = math.max(2, (shoulderStretchRatio * span).round());
    // Cou : sous la mâchoire (sa demi-largeur la plus étroite entre la
    // bouche et le menton) ; au-delà, trapèzes et épaules, même en peau
    // (minotaure).
    final neckHalf = _jawHalf(body, neck);
    final left = (cx - neckHalf).floor();
    final right = (cx + neckHalf).floor();
    final tops = List<int?>.filled(w, null);
    for (var x = 0; x < w && x < src.width; x++) {
      if (x >= left - 1 && x <= right + 1) continue;
      for (var y = neck; y >= math.max(0, neck - rise); y--) {
        final half = body.head.halfWidthAt(y.toDouble());
        final inside = half != null && (x + 0.5 - cx).abs() <= half + 1;
        if (y >= src.height) continue;
        final alpha = src.alphaAt(x, y);
        if (inside || alpha == 0 || alpha == meta.frontAlpha) break;
        tops[x] = y;
      }
    }
    for (var x = 0; x < w; x++) {
      if (tops[x] == null) continue;
      final near = [
        for (var k = math.max(0, x - 2); k <= math.min(w - 1, x + 2); k++)
          ?tops[k],
      ]..sort();
      final top = near[near.length ~/ 2];
      var from = neck + 1;
      while (from < h && from - neck <= rise && img.alphaAt(x, from) == 0) {
        from++;
      }
      if (from >= h || from - neck > rise || from <= top) continue;
      if (marks[from * w + x] == 1) continue;
      final end = math.min<int>(h, from + math.max<int>(keepMin, from - top));
      final count = end - from;
      final pixels = Uint8List(count * 4);
      final skin = Uint8List(count);
      for (var k = 0; k < count; k++) {
        final i = ((from + k) * w + x) * 4;
        pixels.setRange(k * 4, k * 4 + 4, img.pixels, i);
        skin[k] = marks[(from + k) * w + x];
      }
      final n = end - top;
      for (var k = 0; k < n; k++) {
        final j = ((k + 0.5) * count / n).floor();
        final i = ((top + k) * w + x) * 4;
        img.pixels.setRange(i, i + 4, pixels, j * 4);
        marks[(top + k) * w + x] = skin[j];
      }
    }
  }

  static void _put(RgbaImage img, int x, int y, int r, int g, int b) {
    if (x < 0 || y < 0 || x >= img.width || y >= img.height) return;
    final i = (y * img.width + x) * 4;
    img.pixels
      ..[i] = r
      ..[i + 1] = g
      ..[i + 2] = b
      ..[i + 3] = 255;
  }

  /// Pose [layer] mis à l'échelle au plus proche voisin, origine en
  /// (originX, originY) ; [colour] recolore chaque pixel.
  static void _place(
    RgbaImage out,
    RgbaImage layer, {
    required double scaleX,
    required double scaleY,
    required double originX,
    required double originY,
    (int, int, int) Function(int r, int g, int b, int alpha)? colour,
    bool Function(int x, int y, int alpha)? skip,
    Uint8List? marks,
    int skinAlpha = -1,
  }) {
    final nw = math.max(1, (layer.width * scaleX).round());
    final nh = math.max(1, (layer.height * scaleY).round());
    final ox = originX.round();
    final oy = originY.round();
    for (var j = 0; j < nh; j++) {
      final y = oy + j;
      if (y < 0 || y >= out.height) continue;
      final sy = math.min(layer.height - 1, (j / scaleY).floor());
      for (var i = 0; i < nw; i++) {
        final x = ox + i;
        if (x < 0 || x >= out.width) continue;
        final sx = math.min(layer.width - 1, (i / scaleX).floor());
        final k = (sy * layer.width + sx) * 4;
        final alpha = layer.pixels[k + 3];
        if (alpha == 0) continue;
        if (skip != null && skip(x, y, alpha)) continue;
        var r = layer.pixels[k];
        var g = layer.pixels[k + 1];
        var b = layer.pixels[k + 2];
        if (colour != null) (r, g, b) = colour(r, g, b, alpha);
        _put(out, x, y, r, g, b);
        if (marks != null) {
          marks[y * out.width + x] = alpha == skinAlpha ? 1 : 0;
        }
      }
    }
  }

  /// [layer] retourné de haut en bas.
  static RgbaImage _flipped(RgbaImage layer) {
    final out = RgbaImage(layer.width, layer.height);
    final row = layer.width * 4;
    for (var y = 0; y < layer.height; y++) {
      out.pixels.setRange(
        y * row,
        (y + 1) * row,
        layer.pixels,
        (layer.height - 1 - y) * row,
      );
    }
    return out;
  }

  static double _medianLuminance(RgbaImage layer, {int? only}) {
    final values = <double>[];
    for (var i = 0; i < layer.pixels.length; i += 4) {
      if (layer.pixels[i + 3] == 0) continue;
      if (only != null && layer.pixels[i + 3] != only) continue;
      values.add(
        luminanceOf(layer.pixels[i], layer.pixels[i + 1], layer.pixels[i + 2]),
      );
    }
    if (values.isEmpty) return 128;
    values.sort();
    return values[values.length ~/ 2];
  }
}
