import 'dart:convert';
import 'dart:io';

import 'package:koshya/data/local/file_appearance_repository.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Atomic JSON file-backed [AppPrefsRepository] sharing `koshya_prefs.json`
/// with [FileAppearanceRepository].
///
/// Missing or corrupted JSON never throws and never touches the database;
/// unknown keys are preserved across writes using temp-then-rename.
class FileAppPrefsRepository implements AppPrefsRepository {
  FileAppPrefsRepository({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const String fileName = FileAppearanceRepository.fileName;
  static const String _keyAppearance = 'appearance';
  static const String _keyProfileName = 'profile_name';
  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyLastBackupAt = 'last_backup_at';

  final Future<Directory> Function() _directoryProvider;
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _prefsFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, fileName));
  }

  Future<Map<String, dynamic>> _readRawMap(File file) async {
    try {
      if (!await file.exists()) return <String, dynamic>{};
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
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
      final data = await _readRawMap(file);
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
      final rawAppearance = data[_keyAppearance];
      final rawName = data[_keyProfileName];
      final rawDone = data[_keyOnboardingCompleted];
      final rawLastBackup = data[_keyLastBackupAt];
      return AppPrefs(
        appearance: KAppearanceMode.fromStorageKey(
          rawAppearance is String ? rawAppearance : null,
        ),
        profileName: rawName is String ? rawName.trim() : '',
        onboardingCompleted: rawDone is bool ? rawDone : false,
        lastBackupAt: rawLastBackup is String
            ? DateTime.tryParse(rawLastBackup)?.toUtc()
            : null,
      );
    } catch (_) {
      return const AppPrefs();
    }
  }

  @override
  Future<void> saveAppearance(KAppearanceMode mode) => _update((data) {
    data[_keyAppearance] = mode.storageKey;
  });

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
  Future<void> applyRestoredPrefs({
    required KAppearanceMode appearance,
    required String profileName,
    required bool onboardingCompleted,
  }) => _update((data) {
    data[_keyAppearance] = appearance.storageKey;
    data[_keyProfileName] = profileName.trim();
    data[_keyOnboardingCompleted] = onboardingCompleted;
  });
}

/// Thin adapter so existing `AppearanceRepository` consumers share a single
/// [AppPrefsRepository] instance without racing writes to `koshya_prefs.json`.
class AppearanceFromAppPrefsRepository implements AppearanceRepository {
  const AppearanceFromAppPrefsRepository(this._prefs);

  final AppPrefsRepository _prefs;

  @override
  Future<KAppearanceMode> load() async => (await _prefs.load()).appearance;

  @override
  Future<void> save(KAppearanceMode mode) => _prefs.saveAppearance(mode);
}
