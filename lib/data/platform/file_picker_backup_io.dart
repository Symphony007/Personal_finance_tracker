import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:koshya/data/repositories/backup_service.dart';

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
    // MIME type; Koshya validates the file header immediately after reading.
    final file = await FilePicker.pickFile(
      type: FileType.any,
      dialogTitle: 'Choose Koshya backup',
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}
