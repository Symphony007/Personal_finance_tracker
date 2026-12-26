import 'dart:io';

import 'package:drift/drift.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';

/// Restores `<db>.pre_restore.bak` back to `<db>` if a previous app kill
/// happened right after moving the old database out of the way and before
/// renaming the staging database into place.
Future<void> recoverInterruptedRestoreIfNeeded(File dbFile) async {
  final bakFile = File('${dbFile.path}.pre_restore.bak');
  final stagingFile = File('${dbFile.path}.restore.staging');
  if (!await dbFile.exists() && await bakFile.exists()) {
    await bakFile.rename(dbFile.path);
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecarBak = File('${dbFile.path}$suffix.pre_restore.bak');
      final sidecar = File('${dbFile.path}$suffix');
      if (await sidecarBak.exists() && !await sidecar.exists()) {
        await sidecarBak.rename(sidecar.path);
      }
    }
  }
  // Clean up orphaned staging and pre-restore backup files when live DB exists.
  if (await dbFile.exists()) {
    if (await stagingFile.exists()) {
      try {
        await _deleteDbAndSidecars(stagingFile);
      } catch (_) {}
    }
    if (await bakFile.exists()) {
      try {
        await bakFile.delete();
      } catch (_) {}
    }
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecarBak = File('${dbFile.path}$suffix.pre_restore.bak');
      if (await sidecarBak.exists()) {
        try {
          await sidecarBak.delete();
        } catch (_) {}
      }
    }
  }
}

/// Returns `true` when `PRAGMA wal_checkpoint(TRUNCATE);` completed cleanly
/// with `busy == 0`. Never swallows errors so uncheckpointed WAL frames cannot
/// be discarded silently.
Future<bool> _checkpointWalTruncateCleanly(KoshyaDatabase db) async {
  try {
    final rows = await db
        .customSelect('PRAGMA wal_checkpoint(TRUNCATE);')
        .get();
    if (rows.isEmpty) return false;
    final busy = rows.first.data['busy'];
    if (busy is int) return busy == 0;
    return rows.first.data.values.first == 0;
  } catch (_) {
    return false;
  }
}

/// Populates an encrypted staging database with [payload] and verifies cipher,
/// `integrity_check`, `foreign_key_check`, exact row counts for all 5 tables,
/// and a clean WAL checkpoint before closing it.
///
/// Cleans up [stagingFile] and its sidecars on any failure.
Future<BackupOperationResult<void>> populateAndVerifyStagingDb({
  required File stagingFile,
  required String hexKey,
  required BackupPayload payload,
  required Clock clock,
  Future<void> Function(KoshyaDatabase db)? beforeVerifyForTesting,
}) async {
  KoshyaDatabase? stagingDb;
  try {
    await _deleteDbAndSidecars(stagingFile);

    final db = KoshyaDatabase.encryptedFile(
      file: stagingFile,
      hexKey: hexKey,
      clock: clock,
    );
    stagingDb = db;

    // Trigger onCreate schema + cipher checks first.
    await db.customSelect('SELECT 1;').getSingle();

    await db.transaction(() async {
      await db.customStatement('PRAGMA defer_foreign_keys = ON;');
      // Remove the default seeded Cash/UPI accounts so exact backed-up IDs
      // are restored verbatim.
      await db.delete(db.accounts).go();

      await db.batch((b) {
        if (payload.accounts.isNotEmpty) {
          b.insertAll(db.accounts, [
            for (final a in payload.accounts)
              AccountsCompanion.insert(
                id: a.id,
                name: a.name,
                kind: a.kind.name,
                openingPaise: a.openingBalance.paise,
                archivedAt: Value(a.archivedAt?.toUtc().toIso8601String()),
              ),
          ]);
        }
        if (payload.categories.isNotEmpty) {
          b.insertAll(db.categories, [
            for (final c in payload.categories)
              CategoriesCompanion.insert(
                id: c.id,
                kind: c.kind.name,
                name: c.name,
                nameKey: c.nameKey,
                iconKey: Value(c.iconKey),
                createdAt: c.createdAt.toUtc().toIso8601String(),
                archivedAt: Value(c.archivedAt?.toUtc().toIso8601String()),
              ),
          ]);
        }
        if (payload.transactions.isNotEmpty) {
          b.insertAll(db.transactions, [
            for (final t in payload.transactions)
              TransactionsCompanion.insert(
                id: t.id,
                type: t.type.name,
                status: t.status.name,
                amountPaise: t.amount.paise,
                occurredOn: t.occurredOn.toIsoString(),
                occurredTime: Value(t.occurredTime?.toIsoString()),
                accountId: t.accountId,
                toAccountId: Value(t.toAccountId),
                categoryId: Value(t.categoryId),
                refundOfId: Value(t.refundOfId),
                note: Value(t.note),
                source: t.source.name,
                createdAt: t.createdAt.toUtc().toIso8601String(),
                updatedAt: t.updatedAt.toUtc().toIso8601String(),
                deletedAt: Value(t.deletedAt?.toUtc().toIso8601String()),
              ),
          ]);
        }
        if (payload.keywordHints.isNotEmpty) {
          b.insertAll(db.keywordHints, [
            for (final h in payload.keywordHints)
              KeywordHintsCompanion.insert(
                token: h.token,
                categoryId: h.categoryId,
                hits: h.hits,
              ),
          ]);
        }
        if (payload.pendingDetections.isNotEmpty) {
          b.insertAll(db.pendingDetections, [
            for (final d in payload.pendingDetections)
              PendingDetectionsCompanion.insert(
                id: d.id,
                amountPaise: d.amount.paise,
                direction: d.direction.name,
                occurredOn: d.occurredOn.toIsoString(),
                counterparty: d.counterparty,
                reference: d.reference,
                state: d.state.name,
              ),
          ]);
        }
      });
    });

    if (beforeVerifyForTesting != null) {
      await beforeVerifyForTesting(stagingDb);
    }

    // Mandatory integrity & encryption verification before touching live DB.
    final cipherRow = await stagingDb
        .customSelect('PRAGMA cipher;')
        .getSingle();
    if (cipherRow.data.values.first?.toString() != kKoshyaCipherName) {
      await stagingDb.close();
      stagingDb = null;
      await _deleteDbAndSidecars(stagingFile);
      return const BackupOperationFailure(
        BackupErrorKind.integrityCheckFailed,
        'Restored database failed the encryption check.',
      );
    }

    final integrityRow = await stagingDb
        .customSelect('PRAGMA integrity_check;')
        .getSingle();
    final integrityText =
        integrityRow.data.values.first?.toString().toLowerCase() ?? '';
    if (integrityText != 'ok') {
      await stagingDb.close();
      stagingDb = null;
      await _deleteDbAndSidecars(stagingFile);
      return const BackupOperationFailure(
        BackupErrorKind.integrityCheckFailed,
        'Restored database failed the integrity check.',
      );
    }

    final fkRows = await stagingDb
        .customSelect('PRAGMA foreign_key_check;')
        .get();
    if (fkRows.isNotEmpty) {
      await stagingDb.close();
      stagingDb = null;
      await _deleteDbAndSidecars(stagingFile);
      return const BackupOperationFailure(
        BackupErrorKind.integrityCheckFailed,
        'Restored database has broken references.',
      );
    }

    final accCount = (await stagingDb.select(stagingDb.accounts).get()).length;
    final catCount =
        (await stagingDb.select(stagingDb.categories).get()).length;
    final txCount =
        (await stagingDb.select(stagingDb.transactions).get()).length;
    final hintCount =
        (await stagingDb.select(stagingDb.keywordHints).get()).length;
    final pendingCount =
        (await stagingDb.select(stagingDb.pendingDetections).get()).length;
    if (accCount != payload.accounts.length ||
        catCount != payload.categories.length ||
        txCount != payload.transactions.length ||
        hintCount != payload.keywordHints.length ||
        pendingCount != payload.pendingDetections.length) {
      await stagingDb.close();
      stagingDb = null;
      await _deleteDbAndSidecars(stagingFile);
      return const BackupOperationFailure(
        BackupErrorKind.integrityCheckFailed,
        'Restored record counts do not match the backup.',
      );
    }

    if (!await _checkpointWalTruncateCleanly(stagingDb)) {
      await stagingDb.close();
      stagingDb = null;
      await _deleteDbAndSidecars(stagingFile);
      return const BackupOperationFailure(
        BackupErrorKind.integrityCheckFailed,
        'Could not finalize the restored database safely.',
      );
    }

    await stagingDb.close();
    stagingDb = null;
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${stagingFile.path}$suffix');
      if (await sidecar.exists()) await sidecar.delete();
    }
    return const BackupOperationSuccess<void>(null);
  } catch (_) {
    try {
      await stagingDb?.close();
    } catch (_) {}
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
    return const BackupOperationFailure(
      BackupErrorKind.ioFailed,
      'Restore failed. Your existing data was left untouched.',
    );
  }
}

Future<void> _deleteDbAndSidecars(File baseFile) async {
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    final f = File('${baseFile.path}$suffix');
    if (await f.exists()) {
      await f.delete();
    }
  }
}

/// Callback invoked after the staging encrypted DB is verified and closed so
/// the host app widget can replace its active [OpenedKoshyaDatabase] instance.
typedef RestoreHostSwapCallback = Future<BackupOperationResult<void>> Function({
  required File stagingFile,
  required BackupPrefs restoredPrefs,
});

/// Real Drift + SQLite3 Multiple Ciphers implementation of [BackupService].
class DriftBackupService implements BackupService {
  DriftBackupService({
    required this.databaseProvider,
    required this.databasePath,
    required this.keyStore,
    required this.prefsRepo,
    required this.clock,
    required this.onSwapDatabase,
    this.runCryptoInIsolate = true,
    this.memoryKib = kDefaultArgon2MemoryKib,
    this.iterations = kDefaultArgon2Iterations,
    this.parallelism = kDefaultArgon2Parallelism,
    this.afterStagingVerifiedForTesting,
  });

  final KoshyaDatabase Function() databaseProvider;
  final String databasePath;
  final DatabaseKeyStore keyStore;
  final AppPrefsRepository prefsRepo;
  final Clock clock;
  final RestoreHostSwapCallback onSwapDatabase;
  final bool runCryptoInIsolate;
  final int memoryKib;
  final int iterations;
  final int parallelism;

  /// Optional test hook invoked after the staging DB passes integrity checks
  /// and before the live database is touched (simulates interrupted restore).
  final Future<void> Function(File stagingFile)? afterStagingVerifiedForTesting;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async {
    if (passphrase.length < kMinBackupPassphraseLength) {
      return const BackupOperationFailure(
        BackupErrorKind.passphraseTooShort,
        'Passphrase must be at least 8 characters.',
      );
    }

    try {
      final db = databaseProvider();
      final prefs = await prefsRepo.load();
      final exportedAt = clock.nowUtc();
      final today = clock.today();

      final snapshot = await db.transaction(() async {
        final accountRows = await db.select(db.accounts).get();
        final categoryRows = await db.select(db.categories).get();
        final txRows = await db.select(db.transactions).get();
        final hintRows = await db.select(db.keywordHints).get();
        final pendingRows = await db.select(db.pendingDetections).get();
        return (
          accounts: accountRows.map(accountFromRow).toList(growable: false),
          categories: categoryRows.map(categoryFromRow).toList(growable: false),
          transactions: txRows.map(transactionFromRow).toList(growable: false),
          keywordHints: hintRows
              .map(
                (r) => KeywordHint(
                  token: r.token,
                  categoryId: r.categoryId,
                  hits: r.hits,
                ),
              )
              .toList(growable: false),
          pendingDetections: pendingRows
              .map(pendingDetectionFromRow)
              .toList(growable: false),
        );
      });

      final payload = BackupPayload(
        formatVersion: kCurrentBackupFormatVersion,
        appSchemaVersion: db.schemaVersion,
        exportedAt: exportedAt,
        prefs: BackupPrefs(
          profileName: prefs.profileName,
          onboardingCompleted: prefs.onboardingCompleted,
        ),
        accounts: snapshot.accounts,
        categories: snapshot.categories,
        transactions: snapshot.transactions,
        keywordHints: snapshot.keywordHints,
        pendingDetections: snapshot.pendingDetections,
      );
      final plaintext = encodeBackupPayload(payload);
      final encrypted = await encryptBackupBytes(
        plaintextBytes: plaintext,
        passphrase: passphrase,
        memoryKib: memoryKib,
        iterations: iterations,
        parallelism: parallelism,
        runInIsolate: runCryptoInIsolate,
      );
      if (encrypted is BackupOperationFailure<Uint8List>) {
        return BackupOperationFailure(encrypted.kind, encrypted.message);
      }
      final ok = encrypted as BackupOperationSuccess<Uint8List>;

      var activeCount = 0;
      var deletedCount = 0;
      var voidedCount = 0;
      LocalDate? earliest;
      LocalDate? latest;
      for (final tx in snapshot.transactions) {
        if (tx.isDeleted) {
          deletedCount++;
        } else {
          activeCount++;
          if (tx.isVoided) voidedCount++;
        }
        if (earliest == null || tx.occurredOn < earliest) {
          earliest = tx.occurredOn;
        }
        if (latest == null || tx.occurredOn > latest) latest = tx.occurredOn;
      }

      return BackupOperationSuccess(
        ExportBackupArtifact(
          fileName: formatBackupFileName(today),
          bytes: ok.value,
          summary: BackupSummary(
            formatVersion: payload.formatVersion,
            exportedAt: exportedAt,
            accountCount: snapshot.accounts.length,
            categoryCount: snapshot.categories.length,
            transactionCount: snapshot.transactions.length,
            activeTransactionCount: activeCount,
            deletedTransactionCount: deletedCount,
            voidedTransactionCount: voidedCount,
            keywordHintCount: snapshot.keywordHints.length,
            pendingDetectionCount: snapshot.pendingDetections.length,
            earliestDate: earliest,
            latestDate: latest,
          ),
          elapsedMs: ok.elapsedMs,
          exportedAt: exportedAt,
        ),
        elapsedMs: ok.elapsedMs,
      );
    } catch (_) {
      return const BackupOperationFailure(
        BackupErrorKind.ioFailed,
        'Could not prepare backup data.',
      );
    }
  }

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    final decrypted = await decryptBackupBytes(
      fileBytes: fileBytes,
      passphrase: passphrase,
      runInIsolate: runCryptoInIsolate,
    );
    if (decrypted is BackupOperationFailure<Uint8List>) {
      return BackupOperationFailure(decrypted.kind, decrypted.message);
    }
    final okBytes = decrypted as BackupOperationSuccess<Uint8List>;
    final validated = parseAndValidateBackupPayload(okBytes.value);
    if (validated
        is BackupOperationFailure<
          ({BackupPayload payload, BackupSummary summary})
        >) {
      return BackupOperationFailure(validated.kind, validated.message);
    }
    final okPayload =
        validated
            as BackupOperationSuccess<
              ({BackupPayload payload, BackupSummary summary})
            >;
    return BackupOperationSuccess(
      PreparedRestore(
        payload: okPayload.value.payload,
        summary: okPayload.value.summary,
        elapsedMs: okBytes.elapsedMs,
      ),
      elapsedMs: okBytes.elapsedMs,
    );
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    final stagingFile = File('$databasePath.restore.staging');
    try {
      await stagingFile.parent.create(recursive: true);

      final hexKey = await keyStore.readKey();
      if (hexKey == null || !isValidDatabaseHex256Key(hexKey)) {
        return const BackupOperationFailure(
          BackupErrorKind.integrityCheckFailed,
          'Cannot read the device encryption key.',
        );
      }

      final verified = await populateAndVerifyStagingDb(
        stagingFile: stagingFile,
        hexKey: hexKey,
        payload: prepared.payload,
        clock: clock,
      );
      if (verified is BackupOperationFailure<void>) {
        return verified;
      }

      if (afterStagingVerifiedForTesting != null) {
        await afterStagingVerifiedForTesting!(stagingFile);
      }

      return await onSwapDatabase(
        stagingFile: stagingFile,
        restoredPrefs: prepared.payload.prefs,
      );
    } catch (_) {
      try {
        await _deleteDbAndSidecars(stagingFile);
      } catch (_) {}
      return const BackupOperationFailure(
        BackupErrorKind.ioFailed,
        'Restore failed. Your existing data was left untouched.',
      );
    }
  }
}

/// Shared atomic file swap helper used by `_KoshyaDbHost` and tests.
///
/// Closes [currentDb], moves `dbFile` to `.pre_restore.bak`, renames
/// [stagingFile] into place, reopens & verifies the new encrypted DB, and
/// restores the previous file if anything fails.
Future<({OpenedKoshyaDatabase? opened, BackupOperationResult<void> result})>
swapEncryptedDatabaseAtomically({
  required OpenedKoshyaDatabase currentDb,
  required File stagingFile,
  required DatabaseKeyStore keyStore,
  required AppPrefsRepository prefsRepo,
  required BackupPrefs restoredPrefs,
  Clock? clock,
  Future<void> Function(File file)? deleteBackupFileForTesting,
}) async {
  final dbFile = File(currentDb.databasePath);
  final bakFile = File('${dbFile.path}.pre_restore.bak');
  final sidecarBaks = <(File orig, File bak)>[];
  var movedOldToBak = false;
  var movedStagingToLive = false;
  OpenedKoshyaDatabase? reopened;

  Future<OpenedKoshyaDatabase?> tryReopenOld() async {
    try {
      return await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: keyStore,
        clock: clock,
      );
    } catch (_) {
      return null;
    }
  }

  // Abort BEFORE disposing currentDb or touching sidecars if WAL checkpoint
  // fails or is busy so recent WAL commits can never be discarded.
  if (!await _checkpointWalTruncateCleanly(currentDb.database)) {
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
    return (
      opened: currentDb,
      result: const BackupOperationFailure<void>(
        BackupErrorKind.ioFailed,
        'Database is busy. Please try restoring again; your data was left untouched.',
      ),
    );
  }

  try {
    await currentDb.repositories.dispose();

    if (await bakFile.exists()) await bakFile.delete();
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${dbFile.path}$suffix');
      final sidecarBak = File('${dbFile.path}$suffix.pre_restore.bak');
      if (await sidecarBak.exists()) await sidecarBak.delete();
      if (await sidecar.exists()) {
        await sidecar.rename(sidecarBak.path);
        sidecarBaks.add((sidecar, sidecarBak));
      }
    }

    await dbFile.rename(bakFile.path);
    movedOldToBak = true;

    await stagingFile.rename(dbFile.path);
    movedStagingToLive = true;

    reopened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
      recoverInterruptedRestore: false,
    );
    // Final smoke check before discarding the old database backup.
    await reopened.database.customSelect('SELECT count(*) FROM account;').get();

    await prefsRepo.applyRestoredPrefs(
      profileName: restoredPrefs.profileName,
      onboardingCompleted: true,
    );
  } catch (_) {
    if (reopened != null) {
      try {
        await reopened.repositories.dispose();
      } catch (_) {}
    }
    if (movedStagingToLive) {
      try {
        await _deleteDbAndSidecars(dbFile);
      } catch (_) {}
    }
    if (movedOldToBak && await bakFile.exists()) {
      try {
        await bakFile.rename(dbFile.path);
      } catch (_) {}
    }
    for (final (orig, sidecarBak) in sidecarBaks) {
      if (await sidecarBak.exists()) {
        try {
          await sidecarBak.rename(orig.path);
        } catch (_) {}
      }
    }
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
    final fallbackOpened = await tryReopenOld();
    return (
      opened: fallbackOpened,
      result: BackupOperationFailure<void>(
        BackupErrorKind.integrityCheckFailed,
        fallbackOpened != null
            ? 'Could not switch to the restored backup. Your previous data is intact.'
            : 'Could not switch to the restored backup or reopen your previous database. Your original file was left untouched.',
      ),
    );
  }

  // Post-swap cleanup: swap has already succeeded; never roll back or touch
  // the newly opened database if removing old backup files fails.
  final deleteBak = deleteBackupFileForTesting ?? (File f) => f.delete();
  try {
    if (await bakFile.exists()) {
      await deleteBak(bakFile);
    }
  } catch (_) {}
  for (final (_, sidecarBak) in sidecarBaks) {
    try {
      if (await sidecarBak.exists()) {
        await deleteBak(sidecarBak);
      }
    } catch (_) {}
  }
  return (opened: reopened, result: const BackupOperationSuccess<void>(null));
}

/// Restores a validated backup when the existing database cannot be opened
/// (missing/wrong key or damaged file).
///
/// Safety guarantees:
/// - Never creates an empty database on cancel or failure.
/// - Never deletes the old unreadable file; preserves it as
///   `<db>.unreadable.bak.<stamp>`.
/// - Verifies cipher, `integrity_check`, `foreign_key_check`, and row counts
///   on a staging encrypted file BEFORE touching `<db>` or the Keystore key.
Future<({OpenedKoshyaDatabase? opened, BackupOperationResult<void> result})>
recoverFromUnreadableDatabase({
  required File dbFile,
  required PreparedRestore prepared,
  required DatabaseKeyStore keyStore,
  required AppPrefsRepository prefsRepo,
  required Clock clock,
}) async {
  final stagingFile = File('${dbFile.path}.restore.staging');
  var movedOldToBak = false;
  var movedStagingToLive = false;
  File? bakFile;
  final sidecarBaks = <(File orig, File bak)>[];

  try {
    await dbFile.parent.create(recursive: true);

    final String? existingKey;
    try {
      existingKey = await keyStore.readKey();
    } catch (_) {
      return (
        opened: null,
        result: const BackupOperationFailure<void>(
          BackupErrorKind.ioFailed,
          'Could not read the existing encryption key safely. Your database and key were left untouched.',
        ),
      );
    }
    if (existingKey != null && !isValidDatabaseHex256Key(existingKey)) {
      return (
        opened: null,
        result: const BackupOperationFailure<void>(
          BackupErrorKind.ioFailed,
          'The existing encryption key could not be verified. Your database and key were left untouched.',
        ),
      );
    }
    final reuseExistingKey = existingKey != null;
    final candidateKey = reuseExistingKey
        ? existingKey
        : generateDatabaseHexKey256();

    final verified = await populateAndVerifyStagingDb(
      stagingFile: stagingFile,
      hexKey: candidateKey,
      payload: prepared.payload,
      clock: clock,
    );
    if (verified is BackupOperationFailure<void>) {
      return (opened: null, result: verified);
    }

    final stamp = clock
        .nowUtc()
        .toIso8601String()
        .replaceAll(':', '')
        .replaceAll('.', '');
    if (await dbFile.exists()) {
      bakFile = File('${dbFile.path}.unreadable.bak.$stamp');
      await dbFile.rename(bakFile.path);
      movedOldToBak = true;
    }
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${dbFile.path}$suffix');
      if (await sidecar.exists()) {
        final sBak = File('${dbFile.path}$suffix.unreadable.bak.$stamp');
        await sidecar.rename(sBak.path);
        sidecarBaks.add((sidecar, sBak));
      }
    }

    if (!reuseExistingKey) {
      await keyStore.writeKey(candidateKey);
    }

    await stagingFile.rename(dbFile.path);
    movedStagingToLive = true;

    final reopened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
    );
    await reopened.database.customSelect('SELECT count(*) FROM account;').get();

    await prefsRepo.applyRestoredPrefs(
      profileName: prepared.payload.prefs.profileName,
      onboardingCompleted: true,
    );
    return (opened: reopened, result: const BackupOperationSuccess<void>(null));
  } catch (_) {
    if (movedStagingToLive) {
      try {
        await _deleteDbAndSidecars(dbFile);
      } catch (_) {}
    }
    if (movedOldToBak && bakFile != null && await bakFile.exists()) {
      try {
        await bakFile.rename(dbFile.path);
      } catch (_) {}
    }
    for (final (orig, sBak) in sidecarBaks) {
      if (await sBak.exists()) {
        try {
          await sBak.rename(orig.path);
        } catch (_) {}
      }
    }
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
    return (
      opened: null,
      result: const BackupOperationFailure<void>(
        BackupErrorKind.ioFailed,
        'Could not restore backup. Your original database file was left untouched.',
      ),
    );
  }
}
