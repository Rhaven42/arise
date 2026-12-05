import 'package:arise/features/avatar/domain/hair_fit.dart';

/// Retouches des coiffures gardées en mémoire (pas de fichier).
class FakeHairFitStore implements HairFitStore {
  HairFits saved = const HairFits();

  @override
  Future<HairFits> read() async => saved;

  @override
  Future<void> save(HairFits fits) async => saved = fits;
}
