import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/dev/db_spike/spike_database_service.dart';
import 'package:koshya/dev/db_spike/spike_key_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class _InMemoryKeyStore implements SpikeKeyStore {
  String? storedKey;
  int writeCalls = 0;

  @override
  Future<String?> readKey() async => storedKey;

  @override
  Future<void> writeKey(String hexKey) async {
    writeCalls++;
    storedKey = hexKey;
  }
}

class _ThrowingKeyStore implements SpikeKeyStore {
  int writeCalls = 0;

  @override
  Future<String?> readKey() async {
    throw StateError('Simulated Keystore decryption failure');
  }

  @override
  Future<void> writeKey(String hexKey) async {
    writeCalls++;
  }
}

/// Simulates plain upstream SQLite where `PRAGMA cipher;` returns empty rows.
class _FakePlainSqliteDatabase implements Database {
  @override
  ResultSet select(String sql, [List<Object?> parameters = const []]) {
    if (sql.trim().toUpperCase().startsWith('PRAGMA CIPHER')) {
      return ResultSet(const [], null, const []);
    }
    return ResultSet(const [], null, const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Step 5a encrypted DB spike (real sqlite3mc on Windows)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('koshya_spike_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('creates encrypted DB with Random.secure 256-bit raw hex key, persists rows, and fails Proof A checks without key', () async {
      // Check compiled sqlite3mc default cipher directly.
      final probe = sqlite3.openInMemory();
      final probeRows = probe.select('PRAGMA cipher;');
      expect(probeRows, isNotEmpty);
      final compiledDefaultCipher = probeRows.first.values.first.toString();
      probe.close();
      // ignore: avoid_print
      print(
        'Windows sqlite3mc compiled default cipher: $compiledDefaultCipher',
      );

      final dbFile = File(p.join(tempDir.path, 'encrypted_spike.sqlite'));
      final keyStore = _InMemoryKeyStore();

      final firstOpen = await openEncryptedSpikeDatabaseAtFile(
        dbFile: dbFile,
        keyStore: keyStore,
      );
      expect(firstOpen.activeCipher, kSpikeCipherName);
      expect(keyStore.writeCalls, 1);
      expect(keyStore.storedKey, isNotNull);
      expect(isValidHex256Key(keyStore.storedKey!), isTrue);

      await firstOpen.database.addEntry(
        'First encrypted row',
        '2026-12-18T12:00:00Z',
      );
      await firstOpen.database.close();

      // Proof A.1: First 16 bytes on disk must NOT be "SQLite format 3\0".
      final bytes = dbFile.readAsBytesSync();
      expect(bytes.length, greaterThan(16));
      final first16 = bytes.sublist(0, 16);
      final sqliteMagic = utf8.encode('SQLite format 3\x00');
      expect(first16, isNot(equals(sqliteMagic)));
      // ignore: avoid_print
      print(
        'Encrypted header first 16 bytes (hex): '
        '${first16.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}',
      );

      // Proof A.2: Opening the file without a key fails.
      final unkeyed = sqlite3.open(dbFile.path);
      try {
        expect(
          () => unkeyed.select('SELECT * FROM sqlite_master;'),
          throwsA(isA<SqliteException>()),
        );
      } finally {
        unkeyed.close();
      }

      // Reopen with same stored key -> row survives restart.
      final reopened = await openEncryptedSpikeDatabaseAtFile(
        dbFile: dbFile,
        keyStore: keyStore,
      );
      try {
        expect(keyStore.writeCalls, 1);
        final rows = await reopened.database.readAllEntries();
        expect(rows, hasLength(1));
        expect(rows.single.textContent, 'First encrypted row');
      } finally {
        await reopened.database.close();
      }
    });

    test('Proof B: missing or unreadable key leaves existing DB file untouched and surfaces "Cannot open your data"', () async {
      final dbFile = File(p.join(tempDir.path, 'existing_data.sqlite'));
      final originalKeyStore = _InMemoryKeyStore();

      final created = await openEncryptedSpikeDatabaseAtFile(
        dbFile: dbFile,
        keyStore: originalKeyStore,
      );
      await created.database.addEntry(
        'Precious record',
        '2026-12-18T12:05:00Z',
      );
      await created.database.close();

      final originalBytes = dbFile.readAsBytesSync();

      // Case 1: Key is missing (null) while DB file exists.
      final missingKeyStore = _InMemoryKeyStore();
      await expectLater(
        () => openEncryptedSpikeDatabaseAtFile(
          dbFile: dbFile,
          keyStore: missingKeyStore,
        ),
        throwsA(
          isA<SpikeDatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(missingKeyStore.writeCalls, 0);
      expect(dbFile.existsSync(), isTrue);
      expect(dbFile.readAsBytesSync(), equals(originalBytes));

      // Case 2: Keystore throws (unreadable Keystore) while DB file exists.
      final throwingKeyStore = _ThrowingKeyStore();
      await expectLater(
        () => openEncryptedSpikeDatabaseAtFile(
          dbFile: dbFile,
          keyStore: throwingKeyStore,
        ),
        throwsA(
          isA<SpikeDatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(throwingKeyStore.writeCalls, 0);
      expect(dbFile.readAsBytesSync(), equals(originalBytes));

      // Case 3: Wrong key while DB file exists.
      final wrongKeyStore = _InMemoryKeyStore()
        ..storedKey = generateRandomHexKey256(random: Random(42));
      await expectLater(
        () => openEncryptedSpikeDatabaseAtFile(
          dbFile: dbFile,
          keyStore: wrongKeyStore,
        ),
        throwsA(
          isA<SpikeDatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(dbFile.readAsBytesSync(), equals(originalBytes));

      // Confirm original key still unlocks untouched data.
      final recovered = await openEncryptedSpikeDatabaseAtFile(
        dbFile: dbFile,
        keyStore: originalKeyStore,
      );
      try {
        final rows = await recovered.database.readAllEntries();
        expect(rows, hasLength(1));
        expect(rows.single.textContent, 'Precious record');
      } finally {
        await recovered.database.close();
      }
    });

    test('hard cipher check throws SpikeDatabaseOpenException on plain SQLite without cipher support', () {
      final fakePlainDb = _FakePlainSqliteDatabase();
      final validKey = generateRandomHexKey256();
      expect(
        () => configureEncryptedSqlite(fakePlainDb, validKey),
        throwsA(
          isA<SpikeDatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
    });

    testWidgets(
      'DatabaseCheckScreen adds/reads rows with real sqlite3mc and surfaces error safely',
      (tester) async {
        final dbFile = File(p.join(tempDir.path, 'widget_spike.sqlite'));
        final keyStore = _InMemoryKeyStore();

        Future<void> pumpUntilReady(String expectedText) async {
          for (var i = 0; i < 40; i++) {
            await tester.pump();
            if (find.text(expectedText).evaluate().isNotEmpty) {
              return;
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
          }
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: KoshyaTheme.light,
            home: DatabaseCheckScreen(
              opener: () => openEncryptedSpikeDatabaseAtFile(
                dbFile: dbFile,
                keyStore: keyStore,
              ),
            ),
          ),
        );

        await pumpUntilReady('Encrypted database ready');
        await tester.pumpAndSettle();

        expect(find.text('Encrypted database ready'), findsOneWidget);
        expect(find.textContaining('Open time:'), findsOneWidget);
        expect(find.text('No rows yet'), findsOneWidget);

        await tester.tap(find.text('Add row'));
        for (var i = 0; i < 40; i++) {
          await tester.pump();
          if (find.textContaining('Spike item #1').evaluate().isNotEmpty) {
            break;
          }
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
        }
        await tester.pumpAndSettle();

        expect(find.textContaining('Spike item #1'), findsOneWidget);

        // Unmount screen cleanly (closes DB).
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );

        // Verify error UI when key is missing for existing file.
        final missingKeyStore = _InMemoryKeyStore();
        await tester.pumpWidget(
          MaterialApp(
            theme: KoshyaTheme.light,
            home: DatabaseCheckScreen(
              opener: () => openEncryptedSpikeDatabaseAtFile(
                dbFile: dbFile,
                keyStore: missingKeyStore,
              ),
            ),
          ),
        );
        await pumpUntilReady('Cannot open your data');
        await tester.pumpAndSettle();

        expect(find.text('Cannot open your data'), findsOneWidget);
        expect(find.text('Existing data was left untouched.'), findsOneWidget);
      },
    );

    test('Database check route/button are kDebugMode-guarded and deprecated/legacy packages stay absent', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('sqlcipher_flutter_libs'), isFalse);
      expect(pubspec.contains('drift_flutter'), isFalse);
      expect(pubspec.contains('source: sqlite3mc'), isTrue);

      final mainSource = File('lib/main.dart').readAsStringSync();
      final previewSource = File('lib/main_preview.dart').readAsStringSync();
      final routerSource = File('lib/app/router.dart').readAsStringSync();
      final moreSource = File('lib/features/more/more_screen.dart')
          .readAsStringSync();
      expect(mainSource.contains('kDebugMode'), isTrue);
      expect(mainSource.contains('Database check'), isTrue);
      expect(mainSource.contains('db-check'), isTrue);
      expect(routerSource.contains('if (kDebugMode)'), isTrue);
      expect(moreSource.contains('if (kDebugMode'), isTrue);
      expect(previewSource.contains('package:koshya/dev/'), isFalse);
      expect(previewSource.contains('DatabaseCheckScreen'), isFalse);
      expect(kDebugMode, isTrue);
    });
  });
}
