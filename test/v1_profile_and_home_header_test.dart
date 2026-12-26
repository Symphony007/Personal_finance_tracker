import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _StubFilePicker implements BackupFilePicker {
  _StubFilePicker(this.bytes);

  final Uint8List? bytes;

  @override
  Future<Uint8List?> pickEncryptedFile() async => bytes;

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async => false;
}

class _StubBackupService implements BackupService {
  _StubBackupService({
    required this.prefsRepo,
    required this.restoredName,
    this.prepareError,
  });

  final AppPrefsRepository prefsRepo;
  final String restoredName;
  final String? prepareError;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async => const BackupOperationFailure(BackupErrorKind.ioFailed, 'unused');

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    if (prepareError != null) {
      return BackupOperationFailure(
        BackupErrorKind.authenticationFailed,
        prepareError!,
      );
    }
    final payload = BackupPayload(
      formatVersion: kCurrentBackupFormatVersion,
      appSchemaVersion: 1,
      exportedAt: DateTime.utc(2026, 12, 20),
      accounts: const [],
      categories: const [],
      transactions: const [],
      keywordHints: const [],
      pendingDetections: const [],
      prefs: BackupPrefs(profileName: restoredName, onboardingCompleted: true),
    );
    return BackupOperationSuccess(
      PreparedRestore(
        payload: payload,
        summary: BackupSummary(
          formatVersion: kCurrentBackupFormatVersion,
          exportedAt: DateTime.utc(2026, 12, 20),
          accountCount: 2,
          categoryCount: 0,
          transactionCount: 0,
          activeTransactionCount: 0,
          deletedTransactionCount: 0,
          voidedTransactionCount: 0,
          keywordHintCount: 0,
          pendingDetectionCount: 0,
          earliestDate: null,
          latestDate: null,
        ),
        elapsedMs: 100,
      ),
      elapsedMs: 100,
    );
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    await prefsRepo.markOnboardingCompleted(
      profileName: prepared.payload.prefs.profileName,
    );
    return const BackupOperationSuccess<void>(null, elapsedMs: 50);
  }
}

Uint8List _validEnvelopeBytes() {
  final headerJson = utf8.encode(
    jsonEncode({
      'format_version': kCurrentBackupFormatVersion,
      'kdf': 'argon2id',
      'kdf_memory_kib': 128,
      'kdf_iterations': 1,
      'kdf_parallelism': 1,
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
  testWidgets(
    'ProfileScreen has no K logo and Restore from backup succeeds, cancels, and fails cleanly',
    (tester) async {
      final prefsRepo = InMemoryAppPrefsRepository();
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      Future<void> pumpProfile({
        required BackupFilePicker picker,
        required BackupService service,
      }) async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
              initialOnboardingCompletedProvider.overrideWithValue(false),
              initialProfileNameProvider.overrideWithValue(''),
              backupFilePickerProvider.overrideWithValue(picker),
              backupServiceProvider.overrideWithValue(service),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const KoshyaApp(initialLocation: '/profile'),
          ),
        );
        await tester.pumpAndSettle();
      }

      // 1. Empty entry screen: no K logo, no "K" fallback, Restore below Get started.
      await pumpProfile(
        picker: _StubFilePicker(null),
        service: _StubBackupService(
          prefsRepo: prefsRepo,
          restoredName: 'Ananya',
        ),
      );
      expect(find.byType(KLogoMark), findsNothing);
      expect(find.text('K'), findsNothing);
      final getStartedTop = tester.getTopLeft(find.text('Get started')).dy;
      final restoreTop = tester.getTopLeft(find.text('Restore from backup')).dy;
      expect(restoreTop, greaterThan(getStartedTop));

      // 2. Cancel: stays on ProfileScreen with typed text intact.
      await tester.enterText(find.byType(TextField), 'Draft Name');
      await tester.pump();
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Draft Name'), findsOneWidget);

      // 3. Failure (invalid file bytes): shows toast, stays on ProfileScreen unchanged.
      await pumpProfile(
        picker: _StubFilePicker(Uint8List.fromList([0, 1, 2, 3])),
        service: _StubBackupService(
          prefsRepo: prefsRepo,
          restoredName: 'Ananya',
        ),
      );
      await tester.enterText(find.byType(TextField), 'Keep Me');
      await tester.pump();
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Keep Me'), findsOneWidget);
      KToast.dismissImmediately();

      // 4. Failure (wrong passphrase): shows error, stays on ProfileScreen unchanged.
      await pumpProfile(
        picker: _StubFilePicker(_validEnvelopeBytes()),
        service: _StubBackupService(
          prefsRepo: prefsRepo,
          restoredName: 'Ananya',
          prepareError: 'Wrong passphrase or damaged backup.',
        ),
      );
      await tester.enterText(find.byType(TextField), 'Still Here');
      await tester.pump();
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'wrong-pass');
      await tester.tap(find.text('Verify backup'));
      await tester.pumpAndSettle();
      expect(find.text('Wrong passphrase or damaged backup.'), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel('Drag handle, swipe down or tap to close'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Still Here'), findsOneWidget);

      // 5. Success: passphrase -> confirm -> Home with restored name "Ananya".
      await pumpProfile(
        picker: _StubFilePicker(_validEnvelopeBytes()),
        service: _StubBackupService(
          prefsRepo: prefsRepo,
          restoredName: 'Ananya',
        ),
      );
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'correct-horse');
      await tester.tap(find.text('Verify backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(find.text('Ananya'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      KToast.dismissImmediately();
    },
  );

  testWidgets(
    'Home header puts tappable circular glass avatar on left, edits name, and wraps long names at 200%',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefsRepo = InMemoryAppPrefsRepository();
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2.0),
          ),
          child: ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(
                FixedClock(
                  utcNow: DateTime.utc(2026, 12, 26, 9, 0),
                  today: LocalDate(2026, 12, 26),
                ),
              ),
              appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialProfileNameProvider.overrideWithValue(
                'Deepmalya Bhattacharjee',
              ),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const KoshyaApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Circular glass avatar sits to the LEFT of the greeting & name.
      final avatarFinder = find.byType(KGlassAvatar);
      expect(avatarFinder, findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('K'), findsNothing);
      expect(find.byType(KLogoMark), findsNothing);
      final avatarCenter = tester.getCenter(avatarFinder);
      final nameCenter = tester.getCenter(find.text('Deepmalya Bhattacharjee'));
      expect(avatarCenter.dx, lessThan(nameCenter.dx));

      // Tapping avatar opens name editing and updates Home immediately.
      await tester.tap(avatarFinder);
      await tester.pumpAndSettle();
      expect(find.text('Your name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Riya');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('R'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
