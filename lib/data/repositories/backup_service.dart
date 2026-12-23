import 'dart:typed_data';

import 'package:koshya/domain/backup/backup.dart';

/// Encrypted backup file bytes ready to hand straight to the OS save picker.
class ExportBackupArtifact {
  const ExportBackupArtifact({
    required this.fileName,
    required this.bytes,
    required this.summary,
    required this.elapsedMs,
    required this.exportedAt,
  });

  final String fileName;
  final Uint8List bytes;
  final BackupSummary summary;
  final int elapsedMs;
  final DateTime exportedAt;
}

/// Decrypted, fully validated backup ready for user confirmation before swap.
class PreparedRestore {
  const PreparedRestore({
    required this.payload,
    required this.summary,
    required this.elapsedMs,
  });

  final BackupPayload payload;
  final BackupSummary summary;
  final int elapsedMs;
}

/// Platform-neutral file picker contract so `main_preview.dart` never imports
/// `file_picker` or native plugins.
abstract interface class BackupFilePicker {
  /// Opens the OS save dialog to write [bytes] directly without creating an
  /// unencrypted temp file. Returns `false` if the user cancelled.
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  });

  /// Opens the OS document picker and returns raw bytes, or `null` if cancelled.
  Future<Uint8List?> pickEncryptedFile();
}

/// Orchestrates encrypted backup export, validation, and atomic DB replacement.
abstract interface class BackupService {
  /// Builds an encrypted `.koshya` snapshot in memory off the UI thread.
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  });

  /// Decrypts and strictly validates every record in [fileBytes].
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  });

  /// Atomically replaces the active database & prefs with [prepared].
  /// Keeps the previous database intact if staging, integrity checks, or swap
  /// fail.
  Future<BackupOperationResult<void>> applyRestore(PreparedRestore prepared);
}
