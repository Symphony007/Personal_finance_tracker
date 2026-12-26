import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_app_lock.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/features/about/privacy_screen.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_settings_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

import 'test_helpers.dart';

class _MutableClock implements Clock {
  _MutableClock(this._utc);

  DateTime _utc;

  void advance(Duration d) {
    _utc = _utc.add(d);
  }

  void rewind(Duration d) {
    _utc = _utc.subtract(d);
  }

  @override
  DateTime nowUtc() => _utc;

  @override
  LocalDate today() => LocalDate.fromDateTime(_utc);
}

Uint8List _envelopeWithKdf({
  required int memKib,
  required int iters,
  required int par,
}) {
  final headerJson = utf8.encode(
    jsonEncode({
      'format_version': kCurrentBackupFormatVersion,
      'kdf': 'argon2id',
      'kdf_memory_kib': memKib,
      'kdf_iterations': iters,
      'kdf_parallelism': par,
      'salt_b64': base64Encode(List<int>.filled(16, 1)),
      'cipher': 'aes-256-gcm',
      'nonce_b64': base64Encode(List<int>.filled(12, 2)),
    }),
  );
  final lenBytes = ByteData(4)..setUint32(0, headerJson.length, Endian.big);
  return Uint8List.fromList([
    ...kBackupMagicBytes,
    ...lenBytes.buffer.asUint8List(),
    ...headerJson,
    ...List<int>.filled(32, 3),
  ]);
}

void main() {
  group('SEC-3: clock rollback / forward jumps do not defeat app lock', () {
    test('shouldLockAfterBackground locks when wall clock moves backwards', () {
      final t0 = DateTime.utc(2026, 12, 25, 12, 0);
      expect(
        shouldLockAfterBackground(
          lockEnabled: true,
          backgroundedAtUtc: t0,
          resumedAtUtc: t0.subtract(const Duration(minutes: 5)),
        ),
        isTrue,
      );
    });

    test('AppLockController uses monotonic elapsed time so wall clock jump cannot bypass lock or cooldown', () async {
      final wall = _MutableClock(DateTime.utc(2026, 12, 25, 12, 0));
      final store = InMemoryAppLockStore();
      var monoMs = 1000;
      final c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(wall),
          monotonicClockProvider.overrideWithValue(() => monoMs),
          appLockStoreProvider.overrideWithValue(store),
          initialAppLockSnapshotProvider.overrideWithValue(
            const AppLockStartupSnapshot(),
          ),
        ],
      );
      addTearDown(c.dispose);
      final ctrl = c.read(appLockControllerProvider.notifier)
        ..configureCryptoForTesting(runInIsolate: false);
      await ctrl.enableLock(pin: '135790', biometricEnabled: false);

      // Background 10s monotonic while wall clock rewinds 5 min -> stays unlocked.
      ctrl.onAppBackgrounded();
      monoMs += 10000;
      wall.rewind(const Duration(minutes: 5));
      ctrl.onAppResumed();
      expect(c.read(appLockControllerProvider).isLocked, isFalse);

      // Background 30s monotonic while wall clock jumps back -> still locks.
      ctrl.onAppBackgrounded();
      monoMs += 30000;
      wall.rewind(const Duration(hours: 1));
      ctrl.onAppResumed();
      expect(c.read(appLockControllerProvider).isLocked, isTrue);

      // Trigger 30s cooldown with 4 wrong PINs.
      for (var i = 0; i < 4; i++) {
        await ctrl.verifyPin('000000', unlockOnSuccess: true);
      }
      expect(ctrl.currentCooldownSeconds(), 30);

      // Moving wall clock forward 10 min does NOT bypass in-session cooldown.
      wall.advance(const Duration(minutes: 10));
      expect(ctrl.currentCooldownSeconds(), 30);
    });
  });

  group('SEC-4: tighter Argon2id header caps', () {
    test(
      'rejects excessive untrusted header KDF params (256 MiB / 20 iters)',
      () {
        final hugeMem = _envelopeWithKdf(memKib: 262144, iters: 2, par: 1);
        expect(
          parseBackupEnvelope(hugeMem),
          isA<
            BackupOperationFailure<
              ({BackupHeader header, Uint8List aad, Uint8List body})
            >
          >(),
        );
        final hugeIters = _envelopeWithKdf(memKib: 19456, iters: 20, par: 1);
        expect(
          parseBackupEnvelope(hugeIters),
          isA<
            BackupOperationFailure<
              ({BackupHeader header, Uint8List aad, Uint8List body})
            >
          >(),
        );
        // Koshya's default parameters remain accepted.
        final valid = _envelopeWithKdf(
          memKib: kDefaultArgon2MemoryKib,
          iters: kDefaultArgon2Iterations,
          par: kDefaultArgon2Parallelism,
        );
        expect(
          parseBackupEnvelope(valid),
          isA<
            BackupOperationSuccess<
              ({BackupHeader header, Uint8List aad, Uint8List body})
            >
          >(),
        );
      },
    );
  });

  group('SEC-6: runWithLockSuspended expires after max timeout', () {
    test('locks when resumed after suspension exceeds max duration', () async {
      final store = InMemoryAppLockStore();
      var monoMs = 1000;
      final c = ProviderContainer(
        overrides: [
          monotonicClockProvider.overrideWithValue(() => monoMs),
          appLockStoreProvider.overrideWithValue(store),
          initialAppLockSnapshotProvider.overrideWithValue(
            const AppLockStartupSnapshot(),
          ),
        ],
      );
      addTearDown(c.dispose);
      final ctrl = c.read(appLockControllerProvider.notifier)
        ..configureCryptoForTesting(runInIsolate: false);
      await ctrl.enableLock(pin: '135790', biometricEnabled: false);

      await ctrl.runWithLockSuspended(() async {
        ctrl.onAppBackgrounded();
        monoMs += const Duration(minutes: 6).inMilliseconds;
        ctrl.onAppResumed();
      });
      expect(c.read(appLockControllerProvider).isLocked, isTrue);
    });
  });

  group('SEC-7 & SEC-8: PrivacyScreen and AppLockSettingsScreen accuracy', () {
    testWidgets(
      'PrivacyScreen discloses SharedPreferences wrapping, resetOnError=false, and biometric Class 2 note',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            ],
            child: const MaterialApp(home: Scaffold(body: PrivacyScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('SharedPreferences'), findsNWidgets(2));
        expect(find.textContaining('off by default'), findsWidgets);
        expect(find.textContaining('Class 2'), findsOneWidget);
      },
    );

    testWidgets(
      'AppLockSettingsScreen describes weak/Class 2 biometric limitation',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final store = InMemoryAppLockStore();
        final cfg = await hashAppLockPin(
          pin: '135790',
          biometricEnabled: true,
          memoryKib: 128,
          iterations: 1,
          runInIsolate: false,
        );
        await store.saveConfig(cfg);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              appLockStoreProvider.overrideWithValue(store),
              biometricAuthClientProvider.overrideWithValue(
                FakeBiometricAuthClient(supported: true),
              ),
              initialAppLockSnapshotProvider.overrideWithValue(
                AppLockStartupSnapshot(config: cfg, biometricAvailable: true),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: AppLockSettingsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Class 2'), findsOneWidget);
      },
    );
  });

  group('SEC-10: security hardening checks', () {
    test('configureEncryptedSqlite rejects non-allowlisted cipher names', () {
      final raw = sq.sqlite3.openInMemory();
      addTearDown(raw.close);
      expect(
        () => configureEncryptedSqlite(
          raw,
          generateDatabaseHexKey256(),
          cipher: "chacha20'; DROP TABLE x; --",
        ),
        throwsA(isA<DatabaseOpenException>()),
      );
    });

    test('recoverInterruptedRestoreIfNeeded cleans orphaned .pre_restore.bak when live db exists', () async {
      final dir = Directory.systemTemp.createTempSync('koshya_sec10_bak_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final dbFile = File(p.join(dir.path, 'koshya.sqlite'));
      final bakFile = File('${dbFile.path}.pre_restore.bak');
      await dbFile.writeAsBytes([1, 2, 3]);
      await bakFile.writeAsBytes([4, 5, 6]);

      await recoverInterruptedRestoreIfNeeded(dbFile);
      expect(await dbFile.exists(), isTrue);
      expect(await bakFile.exists(), isFalse);
    });

    testWidgets(
      'KTextField disables IME personalized learning when obscureText is true',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: KTextField(label: 'Passphrase', obscureText: true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final tf = tester.widget<TextField>(find.byType(TextField));
        expect(tf.enableIMEPersonalizedLearning, isFalse);
      },
    );

    testWidgets(
      'KoshyaApp wraps offstage content in ExcludeFocus when locked',
      (tester) async {
        final cfg = await hashAppLockPin(
          pin: '135790',
          biometricEnabled: false,
          memoryKib: 128,
          iterations: 1,
          runInIsolate: false,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              initialAppLockSnapshotProvider.overrideWithValue(
                AppLockStartupSnapshot(config: cfg),
              ),
            ],
            child: const KoshyaApp(),
          ),
        );
        await tester.pump();
        expect(find.byType(ExcludeFocus), findsWidgets);
        final ef = tester.widget<ExcludeFocus>(
          find
              .ancestor(
                of: find.byType(Offstage),
                matching: find.byType(ExcludeFocus),
              )
              .first,
        );
        expect(ef.excluding, isTrue);
      },
    );

    test('backup validator accepts missing appearance field and avoids colon key collision', () {
      final bytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'format_version': kCurrentBackupFormatVersion,
            'app_schema_version': kCurrentBackupSchemaVersion,
            'exported_at': '2026-12-25T10:00:00.000Z',
            'prefs': {'profile_name': 'Owner', 'onboarding_completed': true},
            'accounts': const [],
            'categories': [
              {
                'id': 'c1',
                'kind': 'expense',
                'name': 'Food',
                'name_key': 'food',
                'icon_key': null,
                'created_at': '2026-12-01T10:00:00.000Z',
                'archived_at': null,
              },
              {
                'id': '1:c1',
                'kind': 'expense',
                'name': 'Travel',
                'name_key': 'travel',
                'icon_key': null,
                'created_at': '2026-12-01T10:00:00.000Z',
                'archived_at': null,
              },
            ],
            'transactions': const [],
            'keyword_hints': [
              {'token': 'a:1', 'category_id': 'c1', 'hits': 1},
              {'token': 'a', 'category_id': '1:c1', 'hits': 1},
            ],
            'pending_detections': const [],
          }),
        ),
      );
      expect(
        parseAndValidateBackupPayload(bytes),
        isA<
          BackupOperationSuccess<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );
    });
  });

  group(
    'REL-3: FileAppPrefsRepository preserves corrupt prefs before overwriting',
    () {
      test(
        'backs up corrupt koshya_prefs.json before writing new values',
        () async {
          final dir = Directory.systemTemp.createTempSync('koshya_rel3_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final prefsFile = File(
            p.join(dir.path, FileAppPrefsRepository.fileName),
          );
          await prefsFile.writeAsString('{broken-json');

          final repo = FileAppPrefsRepository(
            directoryProvider: () async => dir,
          );
          await repo.saveProfileName('Deep');

          final backups = dir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.contains('.corrupt.'))
              .toList();
          expect(backups, hasLength(1));
          expect(await backups.first.readAsString(), '{broken-json');
          expect((await repo.load()).profileName, 'Deep');
        },
      );
    },
  );

  group('REL-4: createPreMigrationSafetyCopy enforces retention limit', () {
    test('keeps only maxCopiesToKeep newest safety copies', () async {
      final dir = Directory.systemTemp.createTempSync('koshya_rel4_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final dbFile = File(p.join(dir.path, 'koshya.sqlite'));
      await dbFile.writeAsBytes([1, 2, 3, 4]);

      for (var i = 0; i < 5; i++) {
        await createPreMigrationSafetyCopy(
          dbFile: dbFile,
          fromVersion: 1,
          clock: FixedClock(
            utcNow: DateTime.utc(2026, 12, 25, 10, i),
            today: LocalDate(2026, 12, 25),
          ),
        );
      }

      final copies = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('.v1.bak.'))
          .toList();
      expect(copies.length, lessThanOrEqualTo(3));
    });
  });

  group('SEC-POST-1: backup payload section-count and string-length caps', () {
    Map<String, Object?> basePayload() => {
      'format_version': 1,
      'app_schema_version': 1,
      'exported_at': '2026-12-26T10:00:00.000Z',
      'prefs': {
        'appearance': 'dark',
        'profile_name': 'Aarav',
        'onboarding_completed': true,
      },
      'accounts': [
        {
          'id': 'a1',
          'name': 'Cash',
          'kind': 'cash',
          'opening_paise': 0,
          'archived_at': null,
        },
      ],
      'categories': [
        {
          'id': 'c1',
          'kind': 'expense',
          'name': 'Food',
          'name_key': 'food',
          'icon_key': 'food_dining',
          'created_at': '2026-12-26T10:00:00.000Z',
          'archived_at': null,
        },
      ],
      'transactions': const [],
      'keyword_hints': const [],
      'pending_detections': const [],
    };

    test(
      'rejects oversized profile_name, icon_key, counterparty, and reference',
      () {
        final longStr = 'x' * (kMaxBackupStringLength + 1);

        final badProfile = basePayload();
        (badProfile['prefs']! as Map<String, Object?>)['profile_name'] =
            longStr;
        expect(
          parseAndValidateBackupPayload(
            Uint8List.fromList(utf8.encode(jsonEncode(badProfile))),
          ),
          isA<
            BackupOperationFailure<
              ({BackupPayload payload, BackupSummary summary})
            >
          >(),
        );

        final badIcon = basePayload();
        ((badIcon['categories']! as List).first
                as Map<String, Object?>)['icon_key'] =
            longStr;
        expect(
          parseAndValidateBackupPayload(
            Uint8List.fromList(utf8.encode(jsonEncode(badIcon))),
          ),
          isA<
            BackupOperationFailure<
              ({BackupPayload payload, BackupSummary summary})
            >
          >(),
        );

        final badCounterparty = basePayload();
        badCounterparty['pending_detections'] = [
          {
            'id': 'p1',
            'amount_paise': 100,
            'direction': 'debit',
            'occurred_on': '2026-12-26',
            'counterparty': longStr,
            'reference': 'ref',
            'state': 'pending',
          },
        ];
        expect(
          parseAndValidateBackupPayload(
            Uint8List.fromList(utf8.encode(jsonEncode(badCounterparty))),
          ),
          isA<
            BackupOperationFailure<
              ({BackupPayload payload, BackupSummary summary})
            >
          >(),
        );

        final badReference = basePayload();
        badReference['pending_detections'] = [
          {
            'id': 'p1',
            'amount_paise': 100,
            'direction': 'debit',
            'occurred_on': '2026-12-26',
            'counterparty': 'Shop',
            'reference': longStr,
            'state': 'pending',
          },
        ];
        expect(
          parseAndValidateBackupPayload(
            Uint8List.fromList(utf8.encode(jsonEncode(badReference))),
          ),
          isA<
            BackupOperationFailure<
              ({BackupPayload payload, BackupSummary summary})
            >
          >(),
        );
      },
    );

    test('rejects more than kMaxBackupRecordsPerSection keyword_hints or pending_detections while accepting v1.0.0/v1.0.1 payloads', () {
      // Valid v1.0.1 payload still accepted.
      expect(
        parseAndValidateBackupPayload(
          Uint8List.fromList(utf8.encode(jsonEncode(basePayload()))),
        ),
        isA<
          BackupOperationSuccess<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );

      final tooManyHints = basePayload();
      tooManyHints['keyword_hints'] = List.filled(
        kMaxBackupRecordsPerSection + 1,
        {'token': 'a', 'category_id': 'c1', 'hits': 1},
      );
      final hintsRes = parseAndValidateBackupPayload(
        Uint8List.fromList(utf8.encode(jsonEncode(tooManyHints))),
      );
      expect(
        hintsRes,
        isA<
          BackupOperationFailure<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );
      expect(
        (hintsRes as BackupOperationFailure).message,
        contains('too many keyword hints'),
      );

      final tooManyPending = basePayload();
      tooManyPending['pending_detections'] = List.filled(
        kMaxBackupRecordsPerSection + 1,
        const <String, Object?>{},
      );
      final pendingRes = parseAndValidateBackupPayload(
        Uint8List.fromList(utf8.encode(jsonEncode(tooManyPending))),
      );
      expect(
        pendingRes,
        isA<
          BackupOperationFailure<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );
      expect(
        (pendingRes as BackupOperationFailure).message,
        contains('too many pending detections'),
      );
    });
  });
}
