import 'dart:typed_data';

import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/domain/backup/backup.dart';

/// Preview-safe fake [BackupFilePicker] (keeps `main_preview.dart` pure).
class InMemoryBackupFilePicker implements BackupFilePicker {
  Uint8List? lastSavedBytes;
  String? lastSavedFileName;

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    lastSavedFileName = fileName;
    lastSavedBytes = Uint8List.fromList(bytes);
    return true;
  }

  @override
  Future<Uint8List?> pickEncryptedFile() async => lastSavedBytes;
}

/// Preview-safe [BackupService] stub (no Drift or native file plugins).
class InMemoryBackupService implements BackupService {
  const InMemoryBackupService();

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async {
    return const BackupOperationFailure(
      BackupErrorKind.ioFailed,
      'Encrypted backups run on the Android app build.',
    );
  }

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    return const BackupOperationFailure(
      BackupErrorKind.ioFailed,
      'Backup restore runs on the Android app build.',
    );
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    return const BackupOperationFailure(
      BackupErrorKind.ioFailed,
      'Backup restore runs on the Android app build.',
    );
  }
}
