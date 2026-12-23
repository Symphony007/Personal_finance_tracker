import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/models/models.dart';

/// Current encrypted backup container format version.
const int kCurrentBackupFormatVersion = 1;

/// Highest database schema version this build can restore.
const int kCurrentBackupSchemaVersion = 1;

/// Minimum passphrase length required on backup export.
const int kMinBackupPassphraseLength = 8;

/// Default Argon2id parameters (OWASP baseline: 19 MiB, 2 iterations, p=1).
const int kDefaultArgon2MemoryKib = 19456;
const int kDefaultArgon2Iterations = 2;
const int kDefaultArgon2Parallelism = 1;

/// Typed failures surfaced by backup export, decryption, validation, or restore.
enum BackupErrorKind {
  passphraseTooShort,
  passphraseMismatch,
  invalidEnvelope,
  unsupportedVersion,
  invalidKdfParams,
  authenticationFailed,
  invalidPayload,
  integrityCheckFailed,
  cancelled,
  ioFailed,
}

/// Profile preferences persisted inside the encrypted backup payload.
/// Never contains the database master key or passphrase.
class BackupPrefs {
  const BackupPrefs({
    required this.appearance,
    required this.profileName,
    required this.onboardingCompleted,
  });

  final KAppearanceMode appearance;
  final String profileName;
  final bool onboardingCompleted;
}

/// Versioned full logical snapshot of Koshya data stored inside `.koshya`.
///
/// Includes soft-deleted and voided transactions so restore is lossless.
class BackupPayload {
  const BackupPayload({
    required this.formatVersion,
    required this.appSchemaVersion,
    required this.exportedAt,
    required this.prefs,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.keywordHints,
    required this.pendingDetections,
  });

  final int formatVersion;
  final int appSchemaVersion;
  final DateTime exportedAt;
  final BackupPrefs prefs;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Transaction> transactions;
  final List<KeywordHint> keywordHints;
  final List<PendingDetection> pendingDetections;
}

/// Non-sensitive summary shown before the user confirms replacing local data.
class BackupSummary {
  const BackupSummary({
    required this.formatVersion,
    required this.exportedAt,
    required this.accountCount,
    required this.categoryCount,
    required this.transactionCount,
    required this.activeTransactionCount,
    required this.deletedTransactionCount,
    required this.voidedTransactionCount,
    required this.keywordHintCount,
    required this.pendingDetectionCount,
    required this.earliestDate,
    required this.latestDate,
  });

  final int formatVersion;
  final DateTime exportedAt;
  final int accountCount;
  final int categoryCount;
  final int transactionCount;
  final int activeTransactionCount;
  final int deletedTransactionCount;
  final int voidedTransactionCount;
  final int keywordHintCount;
  final int pendingDetectionCount;
  final LocalDate? earliestDate;
  final LocalDate? latestDate;
}

/// Parsed authenticated header read from a `.koshya` file before decryption.
class BackupHeader {
  const BackupHeader({
    required this.formatVersion,
    required this.kdf,
    required this.kdfMemoryKib,
    required this.kdfIterations,
    required this.kdfParallelism,
    required this.saltBase64,
    required this.cipher,
    required this.nonceBase64,
  });

  final int formatVersion;
  final String kdf;
  final int kdfMemoryKib;
  final int kdfIterations;
  final int kdfParallelism;
  final String saltBase64;
  final String cipher;
  final String nonceBase64;
}

/// Result of parsing or validating a backup envelope or payload.
sealed class BackupOperationResult<T> {
  const BackupOperationResult();
}

final class BackupOperationSuccess<T> extends BackupOperationResult<T> {
  const BackupOperationSuccess(this.value, {this.elapsedMs = 0});

  final T value;
  final int elapsedMs;
}

final class BackupOperationFailure<T> extends BackupOperationResult<T> {
  const BackupOperationFailure(this.kind, this.message);

  final BackupErrorKind kind;
  final String message;
}

/// Returns the default backup filename `Koshya-YYYY-MM-DD.koshya`.
String formatBackupFileName(LocalDate date) {
  return 'Koshya-${date.toIsoString()}.koshya';
}
