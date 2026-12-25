import 'dart:convert';
import 'dart:io';

import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Atomic JSON file-backed [AppPrefsRepository] stored in `koshya_prefs.json`.
///
/// Missing or corrupted JSON never throws and never touches the database;
/// unknown keys (including legacy `appearance`) are preserved across writes
/// using temp-then-rename.
class FileAppPrefsRepository implements AppPrefsRepository {
  FileAppPrefsRepository({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const String fileName = 'koshya_prefs.json';
  static const String _keyProfileName = 'profile_name';
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyLastBackupAt = 'last_backup_at';
  static const String _keyHideInRecents = 'hide_in_recents';

  final Future<Directory> Function() _directoryProvider;
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _prefsFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, fileName));
  }

  Future<Map<String, dynamic>> _readRawMap(
    File file, {
    bool backupIfCorrupt = false,
  }) async {
    try {
      if (!await file.exists()) return <String, dynamic>{};
      final rawText = await file.readAsString();
      try {
        final decoded = jsonDecode(rawText);
        if (decoded is Map<String, dynamic>) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
      if (backupIfCorrupt) {
        final stamp = DateTime.now()
            .toUtc()
            .toIso8601String()
            .replaceAll(':', '')
            .replaceAll('.', '');
        final corruptBackup = File('${file.path}.corrupt.$stamp');
        if (!await corruptBackup.exists()) {
          await corruptBackup.writeAsString(rawText, flush: true);
        }
      }
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _update(void Function(Map<String, dynamic> data) mutate) {
    final next = _writeQueue.then((_) => _performUpdate(mutate));
    // Keep the queue alive even if an earlier write fails unexpectedly.
    _writeQueue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _performUpdate(
    void Function(Map<String, dynamic> data) mutate,
  ) async {
    try {
      final file = await _prefsFile();
      await file.parent.create(recursive: true);
      final data = await _readRawMap(file, backupIfCorrupt: true);
      mutate(data);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(jsonEncode(data), flush: true);
      await tmp.rename(file.path);
    } catch (_) {
      // Best-effort prefs write must never crash the app or disturb SQLite.
    }
  }

  @override
  Future<AppPrefs> load() async {
    try {
      final file = await _prefsFile();
      final data = await _readRawMap(file);
      final rawName = data[_keyProfileName];
      final rawDone = data[_keyOnboardingCompleted];
      final rawLastBackup = data[_keyLastBackupAt];
      final rawHide = data[_keyHideInRecents];
      return AppPrefs(
        profileName: rawName is String ? rawName.trim() : '',
        onboardingCompleted: rawDone is bool ? rawDone : false,
        lastBackupAt: rawLastBackup is String
            ? DateTime.tryParse(rawLastBackup)?.toUtc()
            : null,
        hideInRecents: rawHide is bool ? rawHide : false,
      );
    } catch (_) {
      return const AppPrefs();
    }
  }

  @override
  Future<void> saveProfileName(String name) => _update((data) {
    data[_keyProfileName] = name.trim();
  });

  @override
  Future<void> markOnboardingCompleted({String? profileName}) =>
      _update((data) {
        if (profileName != null) {
          data[_keyProfileName] = profileName.trim();
        }
        data[_keyOnboardingCompleted] = true;
      });

  @override
  Future<void> saveLastBackupAt(DateTime timestampUtc) => _update((data) {
    data[_keyLastBackupAt] = timestampUtc.toUtc().toIso8601String();
  });

  @override
  Future<void> saveHideInRecents(bool enabled) => _update((data) {
    data[_keyHideInRecents] = enabled;
  });

  @override
  Future<void> applyRestoredPrefs({
    required String profileName,
    required bool onboardingCompleted,
  }) => _update((data) {
    data[_keyProfileName] = profileName.trim();
    data[_keyOnboardingCompleted] = onboardingCompleted;
  });
}
