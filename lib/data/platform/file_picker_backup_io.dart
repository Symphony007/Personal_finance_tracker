import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/domain/backup/backup_crypto.dart';

/// Maximum accepted `.koshya` file size (50 MiB) checked before buffering.
const int kMaxBackupFileBytes = 50 * 1024 * 1024;

/// Android SAF-backed [BackupFilePicker] using `file_picker` (`saveFile` /
/// `pickFile` with in-memory bytes so zero unencrypted temp files touch disk).
class NativeBackupFilePicker implements BackupFilePicker {
  const NativeBackupFilePicker();

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/octet-stream',
      dialogTitle: 'Save Koshya backup',
    );
    return savedUri != null;
  }

  @override
  Future<Uint8List?> pickEncryptedFile() async {
    // Use FileType.any because Android SAF does not map `.koshya` to a built-in
    // MIME type; check file length and magic header before buffering fully.
    final file = await FilePicker.pickFile(
      type: FileType.any,
      dialogTitle: 'Choose Koshya backup',
    );
    if (file == null) return null;
    try {
      final len = await file.length();
      if (len != null && len > kMaxBackupFileBytes) {
        throw const FormatException(
          'This file is too large to be a Koshya backup.',
        );
      }
      final builder = BytesBuilder(copy: false);
      var total = 0;
      var checkedMagic = false;
      await for (final chunk in file.readAsByteStream()) {
        total += chunk.length;
        if (total > kMaxBackupFileBytes) {
          throw const FormatException(
            'This file is too large to be a Koshya backup.',
          );
        }
        builder.add(chunk);
        if (!checkedMagic && total >= kBackupMagicBytes.length) {
          final head = builder.toBytes();
          for (var i = 0; i < kBackupMagicBytes.length; i++) {
            if (head[i] != kBackupMagicBytes[i]) {
              // Return just the short head so callers surface invalidEnvelope
              // without reading the rest of a huge non-backup file.
              return Uint8List.sublistView(head, 0, kBackupMagicBytes.length);
            }
          }
          checkedMagic = true;
        }
      }
      return builder.takeBytes();
    } finally {
      // Best-effort cleanup of the encrypted copy file_picker places in cacheDir.
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}
    }
  }
}
