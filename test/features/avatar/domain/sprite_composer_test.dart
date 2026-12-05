import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:arise/features/avatar/domain/character_appearance.dart';
import 'package:arise/features/avatar/domain/sprite_composer.dart';
import 'package:arise/features/character_creation/domain/character_rules.dart';
import 'package:arise/features/character_creation/domain/character_sheet.dart';
import 'package:arise/features/inventory/domain/equipment.dart';
import 'package:flutter_test/flutter_test.dart';

const Map<String, Object> _head = {
  'skull': [3, 0, 7],
  'brow': 2,
  'neck': 5,
  'profile': [2, 2, 2, 2, 2, 2],
};

/// Toile 10 × 20 : tête au-dessus de la ligne 5, peau marquée par l'alpha.
Map<String, Object> _metaJson() => {
  'canvas': [10, 20],
  'skinAlpha': 254,
  'frontAlpha': 253,
  'bodies': {
    'human_male': {
      'gabarit': 'mm',
      'skull': [3, 0, 7],
      'brow': 2,
      'neck': 5,
      'profile': [2, 2, 2, 2, 2, 2],
      'top': 0,
      'feet': 19,
      'cx': 5,
      'torso': 6,
      'hand': [2, 12],
      'skinRef': [200, 150, 100],
    },
  },
  'templates': {
    'mm': {
      'neck': 5,
      'top': 0,
      'feet': 19,
      'cx': 5,
      'torso': 6,
      'hand': [7, 14],
      'skinRef': [100, 100, 100],
    },
  },
  'hairSources': {'male': _head, 'female': _head, 'beard': _head},
  'weapons': {
    'sword_warden': {
      'size': [1, 4],
      'grip': 0.75,
    },
  },
};

SpriteMeta _meta() => SpriteMeta.fromJson(_metaJson());

RgbaImage _fill(int w, int h, bool Function(int x, int y) on, List<int> rgba) {
  final img = RgbaImage(w, h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (!on(x, y)) continue;
      final i = (y * w + x) * 4;
      img.pixels.setAll(i, rgba);
    }
  }
  return img;
}

List<int> _px(RgbaImage img, int x, int y) {
  final i = (y * img.width + x) * 4;
  return img.pixels.sublist(i, i + 4);
}

void main() {
  final composer = SpriteComposer(_meta());
  // Corps : peau sur la tête (lignes 0-4) et les mains, chemise ailleurs.
  final body = _fill(10, 20, (x, y) => x >= 2 && x <= 7, [90, 60, 40, 255]);
  for (var y = 0; y < 5; y++) {
    for (var x = 3; x < 7; x++) {
      body.pixels.setAll((y * 10 + x) * 4, [200, 150, 100, 254]);
    }
  }

  test('cheveux et barbe : reflets et ombres resserrés', () {
    // Reflet très clair : la couleur s'éclaircit dans sa teinte (× 1,3),
    // avec un peu de blanc dosé selon sa clarté ; jamais blanc.
    const lift = 0.35 * 0.4471;
    expect(tintHairPixel(255, 255, 255, 100, 0xFF5A371E), (
      (117 + 138 * 0.6 * lift).round(),
      (71.5 + 183.5 * 0.6 * lift).round(),
      (39 + 216 * 0.6 * lift).round(),
    ));
    // Barbe noire : ses reflets restent sombres, pas gris clair.
    final (r, _, _) = tintHairPixel(255, 255, 255, 100, 0xFF1C1512);
    expect(r, lessThan(60));
    // Ombre profonde : 30 % de la couleur au moins.
    expect(tintHairPixel(0, 0, 0, 100, 0xFF5A371E), (27, 17, 9));
  });

  test('la peau prend la teinte choisie, avec le même modelé', () {
    expect(tintPixel(200, 150, 100, luminanceOf(200, 150, 100), 0xFFC8963C), (
      200,
      150,
      60,
    ));
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFF00FF00,
        hairColor: 0,
      ),
      SpriteLayers(body: body),
    );
    expect(_px(out, 4, 2), [0, 255, 0, 255]);
    // La chemise ne change pas.
    expect(_px(out, 4, 10), [90, 60, 40, 255]);
  });

  test('une tenue remplace les vêtements sous le cou, pas la tête', () {
    final outfit = _fill(10, 20, (x, y) => y > 5 && x >= 3 && x <= 6, [
      10,
      20,
      30,
      255,
    ]);
    // Cou nu de la tenue : peau du gabarit, recolorée à la teinte choisie.
    outfit.pixels.setAll((6 * 10 + 4) * 4, [100, 100, 100, 254]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8966A,
        hairColor: 0,
        outfitId: 'awakened_leather',
      ),
      SpriteLayers(body: body, outfit: outfit),
    );
    expect(_px(out, 4, 10), [10, 20, 30, 255]);
    expect(_px(out, 4, 6), [200, 150, 106, 255]);
    // Hors de la tenue, les vêtements de base ont disparu.
    expect(_px(out, 2, 10)[3], 0);
    expect(_px(out, 4, 2)[3], 255);
  });

  test('coiffure posée sur le crâne et arme dans la main', () {
    final hair = _fill(10, 20, (x, y) => y == 0 && x >= 3 && x <= 6, [
      120,
      60,
      200,
      255,
    ]);
    final weapon = _fill(1, 4, (x, y) => true, [250, 250, 250, 255]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8966A,
        hairColor: 0xFF102030,
        hairId: 'm01',
        weaponId: 'sword_warden',
      ),
      SpriteLayers(body: body, hair: hair, weapon: weapon),
    );
    // Cheveux recolorés (luminance de référence = la leur).
    expect(_px(out, 4, 0), [16, 32, 48, 255]);
    // Épée au repos : tenue à la main (2, 12), lame vers le bas.
    expect(_px(out, 2, 12).take(3), [250, 250, 250]);
    expect(_px(out, 2, 18).take(3), [250, 250, 250]);
    expect(_px(out, 2, 8).take(3), [90, 60, 40]);
    expect(loweredWeapons, containsAll(['sword', 'dagger', 'axe']));
    // Le pommeau dépasse juste au-dessus du poing (3,5 % de 19 px ≈ 1 px).
    expect(_px(out, 2, 11).take(3), [250, 250, 250]);
    expect(_px(out, 2, 10).take(3), [90, 60, 40]);
    expect(loweredWeapons, isNot(contains('staff')));
  });

  test('avec une tenue, le vrai cou reste sous le menton', () {
    final neckBody = RgbaImage(10, 20, Uint8List.fromList(body.pixels));
    // Peau du cou du corps (plus sombre) juste sous le menton.
    neckBody.pixels.setAll((6 * 10 + 4) * 4, [100, 75, 50, 254]);
    final outfit = _fill(10, 20, (x, y) => y > 5 && x >= 3 && x <= 6, [
      10,
      20,
      30,
      255,
    ]);
    outfit.pixels.setAll((6 * 10 + 4) * 4, [100, 100, 100, 254]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8966A,
        hairColor: 0,
        outfitId: 'awakened_leather',
      ),
      SpriteLayers(body: neckBody, outfit: outfit),
    );
    // La peau du cou du personnage l'emporte sur celle du modèle.
    expect(_px(out, 4, 6), [100, 75, 53, 255]);
    // Le tissu de la tenue reste dessiné.
    expect(_px(out, 3, 6), [10, 20, 30, 255]);
  });

  test('pas de trait vide entre le cou et une tenue qui commence plus bas', () {
    // Cou nu (peau) jusqu'au menton, ligne 5.
    final neckBody = RgbaImage(10, 20, Uint8List.fromList(body.pixels));
    neckBody.pixels.setAll((5 * 10 + 4) * 4, [200, 150, 100, 254]);
    // Tenue posée une ligne sous le menton : la fente sous le cou est
    // comblée, pas celle sous la chemise.
    final outfit = _fill(10, 20, (x, y) => y > 6 && x >= 3 && x <= 6, [
      10,
      20,
      30,
      255,
    ]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8966A,
        hairColor: 0,
        outfitId: 'awakened_leather',
      ),
      SpriteLayers(body: neckBody, outfit: outfit),
    );
    expect(_px(out, 4, 6), [10, 20, 30, 255]);
    expect(_px(out, 5, 6)[3], 0);
    // Hors de la tenue, rien n'est inventé.
    expect(_px(out, 2, 6)[3], 0);
  });

  test('la tenue couvre les trapèzes plus hauts que son épaule', () {
    // Corps aux épaules hautes (chemise dès la ligne 3 sur toute la largeur)
    // et cou nu sous le menton (ligne 7).
    final traps = _fill(10, 20, (x, y) => y >= 3, [90, 60, 40, 255]);
    for (var y = 0; y < 5; y++) {
      for (var x = 3; x < 7; x++) {
        traps.pixels.setAll((y * 10 + x) * 4, [200, 150, 100, 254]);
      }
    }
    for (final x in [4, 5]) {
      traps.pixels.setAll((7 * 10 + x) * 4, [200, 150, 100, 254]);
    }
    final outfit = _fill(10, 20, (x, y) => y > 6, [10, 20, 30, 255]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8966A,
        hairColor: 0,
        outfitId: 'awakened_leather',
      ),
      SpriteLayers(body: traps, outfit: outfit),
    );
    // Épaule : la tenue étirée monte jusqu'au sommet du trapèze.
    expect(_px(out, 0, 3), [10, 20, 30, 255]);
    expect(_px(out, 9, 4), [10, 20, 30, 255]);
    // Le visage n'est pas couvert.
    expect(_px(out, 4, 3)[0], isNot(10));
  });

  test('barbe dessinée avec son visage : peau teintée, traits intacts', () {
    final beard = RgbaImage(10, 20)
      // Barbe (teinte de la barbe), joue (peau) et œil (gardé tel quel).
      ..pixels.setAll((4 * 10 + 4) * 4, [200, 50, 150, 255])
      ..pixels.setAll((3 * 10 + 4) * 4, [200, 150, 100, 254])
      ..pixels.setAll((2 * 10 + 4) * 4, [20, 30, 40, 249]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFF00FF00,
        hairColor: 0,
        beardColor: 0xFF5A371E,
        beardId: 'b01',
      ),
      SpriteLayers(body: body, beard: beard),
    );
    expect(_px(out, 4, 3), [0, 255, 0, 255]);
    expect(_px(out, 4, 2), [20, 30, 40, 255]);
    expect(_px(out, 4, 4).take(3), isNot([200, 50, 150]));
  });

  test('la frange laisse le visage dégagé et les cornes passent devant', () {
    final horned = RgbaImage(10, 20, Uint8List.fromList(body.pixels));
    // Corne à gauche du crâne, sur la ligne 1.
    horned.pixels.setAll((1 * 10 + 2) * 4, [30, 20, 10, 253]);
    // Mèches sur toute la tête, jusqu'au menton.
    final hair = _fill(10, 20, (x, y) => y < 5 && x >= 2 && x <= 7, [
      120,
      60,
      200,
      255,
    ]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFF00FF00,
        hairColor: 0xFF102030,
        hairId: 'f01',
      ),
      SpriteLayers(body: horned, hair: hair),
    );
    // Au-dessus des sourcils : cheveux.
    expect(_px(out, 4, 1), [16, 32, 48, 255]);
    // Sous les sourcils, sur la peau du visage : pas de mèche.
    expect(_px(out, 4, 4), [0, 255, 0, 255]);
    // Hors de la peau (bord du visage) : la mèche reste.
    expect(_px(out, 2, 4), [16, 32, 48, 255]);
    // Sur la joue, hors du centre du visage : la mèche reste aussi.
    expect(_px(out, 6, 4), [16, 32, 48, 255]);
    // La corne est dessinée par-dessus la coiffure.
    expect(_px(out, 2, 1), [30, 20, 10, 255]);
  });

  test('au-dessus du menton, la barbe ne dépasse pas la joue', () {
    final beard = _fill(10, 20, (x, y) => y >= 3 && y <= 8, [40, 30, 20, 255]);
    final out = composer.compose(
      const CharacterAppearance(
        bodyId: 'human_male',
        skinColor: 0xFFC8963C,
        hairColor: 0xFF000000,
        beardId: 'b01',
      ),
      SpriteLayers(body: body, beard: beard),
    );
    // Ligne 4 (au-dessus du menton) : joue large de 2 pixels autour du
    // centre 5, plus la marge.
    expect(_px(out, 1, 4)[3], 0);
    expect(_px(out, 3, 4), isNot([200, 150, 100, 255]));
    // Ligne 7 (sous le menton) : la barbe tombe librement.
    expect(_px(out, 1, 7)[3], 255);
  });

  test('la tête cible épouse sa forme : échelle par ligne', () {
    const source = HeadFrame(
      skull: Skull(0, 0, 10),
      brow: 4,
      neck: 8,
      profile: [5, 5, 5, 5, 5, 5, 5, 5, 5],
    );
    // Tête deux fois plus large, front plus bas.
    const target = HeadFrame(
      skull: Skull(0, 0, 20),
      brow: 6,
      neck: 14,
      profile: [6, 8, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10],
    );
    final warp = SpriteComposer.headWarp(source, target, 30);
    // Sommet → sourcils : 6 lignes pour 4 ; tête très large (échelle 2),
    // la coiffure garde ses proportions : au moins 0,9 × 2.
    expect(warp.rows[5], closeTo(4 - 0.5 / 1.8, 1e-9));
    // Crâne plus étroit en haut : échelle 6/5 bornée à 0,75 × 2.
    expect(warp.scales[0], 1.5);
    expect(warp.scales[3], 2);
    // Sous les sourcils, l'échelle du crâne.
    expect(warp.scales[20], 2);

    // Barbe : une seule échelle (celle de la mâchoire), la même à la
    // verticale, calée sur le menton du corps.
    final beard = SpriteComposer.headWarp(source, target, 30, hugJaw: true);
    expect(beard.scales.toSet(), {2});
    expect(beard.rows[14], closeTo(8 + 0.5 / 2, 1e-9));
    expect(beard.rows[20], closeTo(8 + 6.5 / 2, 1e-9));

    // Tête de largeur proche de l'humain (échelle 1,2) : bornes 0,6–1,4.
    const near = HeadFrame(
      skull: Skull(0, 0, 12),
      brow: 4,
      neck: 8,
      profile: [6, 6, 6, 6, 6, 6, 6, 6, 6],
    );
    final flat = SpriteComposer.headWarp(source, near, 30);
    expect(flat.rows[3], closeTo(4 - 0.5 / 1, 1e-9));
  });

  test('les repères réels couvrent chaque race, tenue et arme', () {
    final meta = SpriteMeta.fromJson(
      jsonDecode(File('assets/sprites/sprites.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final real = SpriteComposer(meta);
    for (final race in CharacterRace.values) {
      for (final sex in CharacterSex.values) {
        final id = '${race.id}_${sex.name}';
        expect(meta.bodies, contains(id));
        for (final item in [...outfitCatalog, ...bossRewardItems]) {
          final p = real.paths(
            CharacterAppearance(
              bodyId: id,
              skinColor: 0,
              hairColor: 0,
              hairId: sex == CharacterSex.male ? 'm10' : 'f10',
              beardId: 'b06',
              outfitId: item.spriteId,
              weaponId: weaponCatalog.first.id,
            ),
          );
          for (final path in [p.body, p.outfit, p.hair, p.beard, p.weapon]) {
            expect(
              File('assets/sprites/$path').existsSync(),
              isTrue,
              reason: path,
            );
          }
        }
      }
    }
    // Barbes dessinées sur le visage de la race, pour les hommes seulement.
    expect(meta.ownBeard('goblin_male'), isTrue);
    expect(meta.ownBeard('goblin_female'), isFalse);
    expect(meta.ownBeard('human_male'), isFalse);
    String? beardOf(String body) => real
        .paths(
          CharacterAppearance(
            bodyId: body,
            skinColor: 0,
            hairColor: 0,
            beardId: 'b02',
          ),
        )
        .beard;
    expect(beardOf('goblin_male'), 'beards/goblin/b02.png');
    expect(beardOf('high_elf_male'), 'beards/b02.png');
    // Coiffures dessinées sur la tête de certains corps.
    expect(meta.ownHair('gnome_female'), isTrue);
    expect(meta.ownHair('minotaur_female'), isTrue);
    expect(meta.ownHair('dwarf_female'), isFalse);
    String? hairOf(String body, String id) => real
        .paths(
          CharacterAppearance(
            bodyId: body,
            skinColor: 0,
            hairColor: 0,
            hairId: id,
          ),
        )
        .hair;
    expect(hairOf('orc_male', 'm15'), 'hair/orc_male/m15.png');
    expect(hairOf('orc_female', 'f15'), 'hair/orc_female/f15.png');
    expect(hairOf('elf_female', 'f15'), 'hair/f15.png');
    // Chaque coiffure proposée existe pour chaque corps.
    for (final race in CharacterRace.values) {
      for (final sex in CharacterSex.values) {
        for (final style in hairStylesFor(race, sex).skip(1)) {
          final id = '${sex.name[0]}${style.toString().padLeft(2, '0')}';
          final path = hairOf('${race.id}_${sex.name}', id);
          expect(
            File('assets/sprites/$path').existsSync(),
            isTrue,
            reason: path,
          );
        }
      }
    }
    for (final w in weaponCatalog) {
      expect(meta.weapons, contains(w.id));
      expect(weaponLength, contains(w.id.split('_').first));
    }
  });

  test('chaque dossier de sprites est déclaré dans pubspec.yaml', () {
    // Flutter n'embarque pas les sous-dossiers : un dossier oublié = calques
    // introuvables dans l'appli.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dirs = {
      for (final f in Directory('assets/sprites').listSync(recursive: true))
        if (f is File && f.path.endsWith('.png'))
          '${f.parent.path.replaceAll(r'\\', '/')}/',
    };
    expect(dirs, isNotEmpty);
    for (final dir in dirs) {
      expect(pubspec, contains('- $dir\n'), reason: dir);
    }
  });
}
