import 'dart:convert';
import 'dart:io';

import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Plain JSON file-backed [AppearanceRepository] stored in the app support
/// directory (`koshya_prefs.json`). Zero database schema changes.
class FileAppearanceRepository implements AppearanceRepository {
  FileAppearanceRepository({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const String fileName = 'koshya_prefs.json';
  static const String _keyAppearance = 'appearance';

  final Future<Directory> Function() _directoryProvider;

  Future<File> _prefsFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, fileName));
  }

  @override
  Future<KAppearanceMode> load() async {
    try {
      final file = await _prefsFile();
      if (!await file.exists()) return KAppearanceMode.dark;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return KAppearanceMode.fromStorageKey(
          decoded[_keyAppearance] as String?,
        );
      }
      return KAppearanceMode.dark;
    } catch (_) {
      return KAppearanceMode.dark;
    }
  }

  @override
  Future<void> save(KAppearanceMode mode) async {
    final file = await _prefsFile();
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = <String, dynamic>{};
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {
      // Overwrite corrupt JSON cleanly with the new preference.
    }

    data[_keyAppearance] = mode.storageKey;
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(file.path);
  }
}
