import 'package:arise/features/avatar/domain/hair_fit.dart';
import 'package:arise/features/avatar/domain/sprite_composer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HairFits', () {
    test('le réglage d’une coiffure l’emporte sur celui du corps', () {
      const body = HairFit(dy: 2);
      const style = HairFit(dx: -3);
      final fits = const HairFits()
          .withFit(HairFits.keyOf('dwarf_female'), body)
          .withFit(HairFits.keyOf('dwarf_female', 'f03'), style);
      expect(fits.of('dwarf_female', 'f03'), style);
      expect(fits.of('dwarf_female', 'f04'), body);
      expect(fits.of('human_female', 'f03'), HairFit.identity);
    });

    test('un réglage neutre est retiré', () {
      final fits = const HairFits()
          .withFit('orc_male', const HairFit(dx: 1))
          .withFit('orc_male', HairFit.identity);
      expect(fits.entries, isEmpty);
    });

    test('aller-retour JSON et fusion', () {
      final fits = const HairFits().withFit(
        'gnome_male/m02',
        const HairFit(dx: 1, dy: -2, scaleX: 1.1, scaleY: 0.9),
      );
      expect(HairFits.fromJson(fits.toJson()), fits);
      final merged = fits.merge(
        const HairFits({'gnome_male/m02': HairFit(dy: 4)}),
      );
      expect(merged.of('gnome_male', 'm02'), const HairFit(dy: 4));
    });
  });

  test('les retouches restent bornées', () {
    final fit = HairFit.identity.nudged(dx: 100, scaleY: -5);
    expect(fit.dx, hairFitMaxShift);
    expect(fit.scaleY, hairFitMinScale);
    expect(
      HairFit.fromJson(const {'dy': -999, 'scaleX': 9}),
      const HairFit(dy: -hairFitMaxShift, scaleX: hairFitMaxScale),
    );
  });

  group('HeadWarp.fitted', () {
    final warp = HeadWarp(
      List.generate(20, (y) => y + 0.5),
      List.filled(20, 1),
      10,
      10,
    );

    test('sans retouche, la pose est inchangée', () {
      expect(identical(warp.fitted(HairFit.identity, 0), warp), isTrue);
    });

    test('le décalage déplace la coiffure', () {
      final moved = warp.fitted(const HairFit(dx: 3, dy: 2), 0);
      expect(moved.targetCentre, 13);
      // La ligne 5 de la toile montre ce qui était en ligne 3.
      expect(moved.rows[5], closeTo(warp.rows[3], 1e-9));
      expect(moved.rows[0], lessThan(0));
    });

    test('les échelles étirent depuis le pivot', () {
      final scaled = warp.fitted(const HairFit(scaleX: 1.5, scaleY: 2), 4);
      expect(scaled.scales[10], closeTo(1.5, 1e-9));
      // Ligne 4 + 2 × 3 = 10 : montre la ligne 4 + 3 d'origine.
      expect(scaled.rows[9], closeTo(4 + (9.5 - 4) / 2, 1e-9));
    });
  });
}
