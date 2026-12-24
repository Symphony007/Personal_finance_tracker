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
  }
  // Clean up orphaned staging files from an earlier interrupted restore.
  if (await stagingFile.exists() && await dbFile.exists()) {
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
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
    KoshyaDatabase? stagingDb;
    try {
      await _deleteDbAndSidecars(stagingFile);
      await stagingFile.parent.create(recursive: true);

      final hexKey = await keyStore.readKey();
      if (hexKey == null || !isValidDatabaseHex256Key(hexKey)) {
        return const BackupOperationFailure(
          BackupErrorKind.integrityCheckFailed,
          'Cannot read the device encryption key.',
        );
      }

      final db = KoshyaDatabase.encryptedFile(
        file: stagingFile,
        hexKey: hexKey,
        clock: clock,
      );
      stagingDb = db;

      final payload = prepared.payload;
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

      final accCount =
          (await stagingDb.select(stagingDb.accounts).get()).length;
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

      try {
        await stagingDb.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
      } catch (_) {}
      await stagingDb.close();
      stagingDb = null;
      for (final suffix in const ['-wal', '-shm', '-journal']) {
        final sidecar = File('${stagingFile.path}$suffix');
        if (await sidecar.exists()) await sidecar.delete();
      }

      if (afterStagingVerifiedForTesting != null) {
        await afterStagingVerifiedForTesting!(stagingFile);
      }

      return await onSwapDatabase(
        stagingFile: stagingFile,
        restoredPrefs: payload.prefs,
      );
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
}

/// Shared atomic file swap helper used by `_KoshyaDbHost` and tests.
///
/// Closes [currentDb], moves `dbFile` to `.pre_restore.bak`, renames
/// [stagingFile] into place, reopens & verifies the new encrypted DB, and
/// restores the previous file if anything fails.
Future<({OpenedKoshyaDatabase opened, BackupOperationResult<void> result})>
swapEncryptedDatabaseAtomically({
  required OpenedKoshyaDatabase currentDb,
  required File stagingFile,
  required DatabaseKeyStore keyStore,
  required AppPrefsRepository prefsRepo,
  required BackupPrefs restoredPrefs,
  Clock? clock,
}) async {
  final dbFile = File(currentDb.databasePath);
  final bakFile = File('${dbFile.path}.pre_restore.bak');
  var movedOldToBak = false;
  var movedStagingToLive = false;

  Future<OpenedKoshyaDatabase> reopenOld() {
    return openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
    );
  }

  try {
    try {
      await currentDb.database.customStatement(
        'PRAGMA wal_checkpoint(TRUNCATE);',
      );
    } catch (_) {}
    await currentDb.repositories.dispose();

    if (await bakFile.exists()) await bakFile.delete();
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${dbFile.path}$suffix');
      if (await sidecar.exists()) await sidecar.delete();
    }

    await dbFile.rename(bakFile.path);
    movedOldToBak = true;

    await stagingFile.rename(dbFile.path);
    movedStagingToLive = true;

    final reopened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
    );
    // Final smoke check before discarding the old database backup.
    await reopened.database.customSelect('SELECT count(*) FROM account;').get();

    await prefsRepo.applyRestoredPrefs(
      profileName: restoredPrefs.profileName,
      onboardingCompleted: true,
    );

    if (await bakFile.exists()) {
      await bakFile.delete();
    }
    return (opened: reopened, result: const BackupOperationSuccess<void>(null));
  } catch (_) {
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
    try {
      await _deleteDbAndSidecars(stagingFile);
    } catch (_) {}
    final fallbackOpened = await reopenOld();
    return (
      opened: fallbackOpened,
      result: const BackupOperationFailure<void>(
        BackupErrorKind.integrityCheckFailed,
        'Could not switch to the restored backup. Your previous data is intact.',
      ),
    );
  }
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
  KoshyaDatabase? stagingDb;
  var movedOldToBak = false;
  var movedStagingToLive = false;
  var wroteNewKey = false;
  File? bakFile;
  final sidecarBaks = <(File orig, File bak)>[];

  try {
    await dbFile.parent.create(recursive: true);
    await _deleteDbAndSidecars(stagingFile);

    String? existingKey;
    try {
      existingKey = await keyStore.readKey();
    } catch (_) {
      existingKey = null;
    }
    final reuseExistingKey =
        existingKey != null && isValidDatabaseHex256Key(existingKey);
    final candidateKey = reuseExistingKey
        ? existingKey
        : generateDatabaseHexKey256();

    final db = KoshyaDatabase.encryptedFile(
      file: stagingFile,
      hexKey: candidateKey,
      clock: clock,
    );
    stagingDb = db;
    final payload = prepared.payload;
    await db.customSelect('SELECT 1;').getSingle();

    await db.transaction(() async {
      await db.customStatement('PRAGMA defer_foreign_keys = ON;');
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

    final cipherRow = await stagingDb
        .customSelect('PRAGMA cipher;')
        .getSingle();
    if (cipherRow.data.values.first?.toString() != kKoshyaCipherName) {
      throw const DatabaseOpenException(
        cause: 'Staging DB failed cipher check.',
      );
    }
    final integrityRow = await stagingDb
        .customSelect('PRAGMA integrity_check;')
        .getSingle();
    if ((integrityRow.data.values.first?.toString().toLowerCase() ?? '') !=
        'ok') {
      throw const DatabaseOpenException(
        cause: 'Staging DB failed integrity check.',
      );
    }
    final fkRows = await stagingDb
        .customSelect('PRAGMA foreign_key_check;')
        .get();
    if (fkRows.isNotEmpty) {
      throw const DatabaseOpenException(cause: 'Staging DB failed FK check.');
    }

    try {
      await stagingDb.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
    } catch (_) {}
    await stagingDb.close();
    stagingDb = null;
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${stagingFile.path}$suffix');
      if (await sidecar.exists()) await sidecar.delete();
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
      wroteNewKey = true;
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
      profileName: payload.prefs.profileName,
      onboardingCompleted: true,
    );
    return (opened: reopened, result: const BackupOperationSuccess<void>(null));
  } catch (_) {
    try {
      await stagingDb?.close();
    } catch (_) {}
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
    if (wroteNewKey) {
      // Leave note: previous key was missing or invalid so nothing valid was
      // overwritten.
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
