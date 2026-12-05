import 'dart:convert';
import 'dart:io';

import 'package:arise/features/avatar/domain/hair_fit.dart';
import 'package:path_provider/path_provider.dart';

/// Retouches des coiffures du mode admin, dans un fichier JSON de
/// l'application (elles ne quittent le téléphone que par un export).
class FileHairFitStore implements HairFitStore {
  const FileHairFitStore();

  static const fileName = 'hair_fits.json';

  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/$fileName');

  @override
  Future<HairFits> read() async {
    final file = await _file();
    if (!file.existsSync()) return const HairFits();
    try {
      final json = jsonDecode(await file.readAsString());
      return json is Map<String, dynamic>
          ? HairFits.fromJson(json)
          : const HairFits();
    } on FormatException {
      return const HairFits();
    }
  }

  @override
  Future<void> save(HairFits fits) async {
    final file = await _file();
    await file.writeAsString(jsonEncode(fits.toJson()));
  }
}
