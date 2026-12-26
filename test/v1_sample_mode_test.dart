import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/database_health_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/integrity/database_health_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _SpyAppPrefsRepository implements AppPrefsRepository {
  int loadCalls = 0;
  int writeCalls = 0;

  @override
  Future<AppPrefs> load() async {
    loadCalls++;
    return const AppPrefs();
  }

  @override
  Future<void> saveProfileName(String name) async {
    writeCalls++;
    throw StateError('Sample mode must never write real prefs');
  }

  @override
  Future<void> markOnboardingCompleted({String? profileName}) async {
    writeCalls++;
    throw StateError('Sample mode must never complete real onboarding');
  }

  @override
  Future<void> saveLastBackupAt(DateTime timestampUtc) async {
    writeCalls++;
    throw StateError('Sample mode must never write real backup timestamp');
  }

  @override
  Future<void> saveHideInRecents(bool enabled) async {
    writeCalls++;
    throw StateError('Sample mode must never write real privacy flag');
  }

  @override
  Future<void> applyRestoredPrefs({
    required String profileName,
    required bool onboardingCompleted,
  }) async {
    writeCalls++;
    throw StateError('Sample mode must never overwrite real prefs on restore');
  }
}

class _SpyAppLockStore implements AppLockStore {
  int calls = 0;

  @override
  Future<AppLockConfig> loadConfig() async {
    calls++;
    throw StateError('Sample mode must never read real app lock store');
  }

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    calls++;
    throw StateError('Sample mode must never write real app lock store');
  }

  @override
  Future<void> clearConfig() async {
    calls++;
    throw StateError('Sample mode must never clear real app lock store');
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async {
    calls++;
    throw StateError('Sample mode must never read real lock attempts');
  }

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    calls++;
    throw StateError('Sample mode must never write real lock attempts');
  }
}

class _SpyBiometrics implements BiometricAuthClient {
  int calls = 0;

  @override
  Future<bool> canUseBiometrics() async {
    calls++;
    throw StateError('Sample mode must never probe real biometrics');
  }

  @override
  Future<BiometricAuthOutcome> authenticate({required String reason}) async {
    calls++;
    throw StateError('Sample mode must never invoke real biometrics');
  }
}

class _SpyPrivacy implements ScreenPrivacyClient {
  int calls = 0;

  @override
  Future<void> setHideInRecents(bool enabled) async {
    calls++;
    throw StateError('Sample mode must never change real FLAG_SECURE');
  }
}

class _SpyBackupService implements BackupService {
  int calls = 0;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async {
    calls++;
    throw StateError('Sample mode must never export real backup');
  }

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    calls++;
    throw StateError('Sample mode must never prepare real restore');
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    calls++;
    throw StateError('Sample mode must never apply real restore');
  }
}

class _SpyFilePicker implements BackupFilePicker {
  int calls = 0;

  @override
  Future<Uint8List?> pickEncryptedFile() async {
    calls++;
    throw StateError('Sample mode must never open real file picker');
  }

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    calls++;
    throw StateError('Sample mode must never open real save picker');
  }
}

class _SpyHealthChecker implements DatabaseHealthChecker {
  int calls = 0;

  @override
  Future<DatabaseHealthReport> runReadOnlyCheck() async {
    calls++;
    throw StateError('Sample mode must never check real SQLite DB');
  }
}

void main() {
  testWidgets(
    'Explore with sample data appears only before a real profile exists',
    (tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      // Before real profile exists -> visible.
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            initialOnboardingCompletedProvider.overrideWithValue(false),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(initialLocation: '/profile'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore with sample data'), findsOneWidget);

      // Real profile already exists -> hidden.
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            initialOnboardingCompletedProvider.overrideWithValue(true),
            initialProfileNameProvider.overrideWithValue('Riya'),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(initialLocation: '/profile'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore with sample data'), findsNothing);
    },
  );

  testWidgets(
    'Sample mode keeps real storage/prefs/keys/lock untouched, supports normal edits, disables backup/restore/lock, and resets on exit',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 9, 0),
        today: LocalDate(2026, 12, 26),
      );
      final realRepos = await createInMemoryRepositories(clock: clock);
      addTearDown(realRepos.dispose);
      final spyPrefs = _SpyAppPrefsRepository();
      final spyLock = _SpyAppLockStore();
      final spyBio = _SpyBiometrics();
      final spyPrivacy = _SpyPrivacy();
      final spyBackup = _SpyBackupService();
      final spyPicker = _SpyFilePicker();
      final spyHealth = _SpyHealthChecker();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            initialOnboardingCompletedProvider.overrideWithValue(false),
            initialProfileNameProvider.overrideWithValue(''),
            appPrefsRepositoryProvider.overrideWithValue(spyPrefs),
            appLockStoreProvider.overrideWithValue(spyLock),
            biometricAuthClientProvider.overrideWithValue(spyBio),
            screenPrivacyClientProvider.overrideWithValue(spyPrivacy),
            backupServiceProvider.overrideWithValue(spyBackup),
            backupFilePickerProvider.overrideWithValue(spyPicker),
            databaseHealthCheckerProvider.overrideWithValue(spyHealth),
            accountRepositoryProvider.overrideWithValue(realRepos.accounts),
            categoryRepositoryProvider.overrideWithValue(realRepos.categories),
            transactionRepositoryProvider.overrideWithValue(
              realRepos.transactions,
            ),
            keywordHintRepositoryProvider.overrideWithValue(
              realRepos.keywordHints,
            ),
          ],
          child: const KoshyaApp(initialLocation: '/profile'),
        ),
      );
      await tester.pumpAndSettle();

      // Enter sample mode.
      await tester.ensureVisible(find.text('Explore with sample data'));
      await tester.tap(find.text('Explore with sample data'));
      await tester.pumpAndSettle();

      // Persistent "Sample data" banner + "Exit" button on Home with realistic entries.
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(find.text('No transactions yet'), findsNothing);
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('there'), findsNothing);
      expect(find.textContaining('Coffee & Chai'), findsNothing);
      expect(find.textContaining('Bills & Recharge'), findsNothing);
      expect(find.textContaining('Health & Care'), findsNothing);

      // Edit profile name in-memory inside sample mode (must not touch real prefs).
      await tester.tap(find.bySemanticsLabel('Aarav, edit name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Temp Explorer');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Temp Explorer'), findsOneWidget);

      // Add a new transaction on sample data via the Add button (normal feature works).
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('7'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('0').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Switch to Activity -> banner persists, sample transfer/refund/expense exist.
      await tester.tap(find.bySemanticsLabel('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(find.textContaining('₹750'), findsAtLeastNWidgets(1));

      // Switch to Insights -> banner persists.
      await tester.tap(find.bySemanticsLabel('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);

      // Background & resume inside sample mode -> never touches real lock/biometrics.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // More -> backup, restore, and app lock are disabled with explanation.
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text(kSampleModeDisabledMessage), findsOneWidget);
      expect(find.text('Unavailable'), findsNWidgets(3));

      // Scroll Privacy & data rows clear of the floating tab bar before tapping.
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('App lock'));
      await tester.tap(find.text('Export my data'));
      await tester.tap(find.text('Restore backup'));
      await tester.pumpAndSettle();
      expect(find.text('Privacy & data'), findsOneWidget);
      expect(find.text('Set up app lock'), findsNothing);
      expect(find.text('Export encrypted backup'), findsNothing);

      // Database health inside About runs on sample in-memory data, never real SQLite.
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Koshya'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Database health'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Database health'));
      await tester.pumpAndSettle();
      expect(find.text('Database health'), findsOneWidget);
      expect(spyHealth.calls, 0);

      // Exit returns to name entry page.
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Sample data'), findsNothing);
      expect(find.text('Explore with sample data'), findsOneWidget);

      // Re-entering sample mode discards previous temporary edits ("Temp Explorer").
      await tester.ensureVisible(find.text('Explore with sample data'));
      await tester.tap(find.text('Explore with sample data'));
      await tester.pumpAndSettle();
      expect(find.text('Temp Explorer'), findsNothing);
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();

      // Verify real storage, preferences, keys, app lock, biometrics, backup,
      // picker, and health checker were NEVER touched.
      // Read outside fakeAsync so Stream.multi cancellation does not stall.
      final realTxs = await tester.runAsync(
        () => realRepos.transactions.watchTransactions().first,
      );
      final realCats = await tester.runAsync(
        () => realRepos.categories.watchCategories().first,
      );
      expect(realTxs, isEmpty);
      expect(realCats, isEmpty);
      expect(spyPrefs.writeCalls, 0);
      expect(spyPrefs.loadCalls, 0);
      expect(spyLock.calls, 0);
      expect(spyBio.calls, 0);
      expect(spyPrivacy.calls, 0);
      expect(spyBackup.calls, 0);
      expect(spyPicker.calls, 0);
      expect(spyHealth.calls, 0);
    },
  );

  testWidgets(
    'ProfileScreen Explore option and Sample data banner handle 320x640 at 200% text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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
              initialOnboardingCompletedProvider.overrideWithValue(false),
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
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Explore with sample data'));
      await tester.tap(find.text('Explore with sample data'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('Sample data (lived-in and heavy) creates only ready-made preset categories', () async {
    final allowedExpense = kSpentCategoryPresets.map((p) => p.name).toSet();
    final allowedIncome = kReceivedCategoryPresets.map((p) => p.name).toSet();
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 12, 26, 9, 0),
      today: LocalDate(2026, 12, 26),
    );

    final livedIn = await buildLivedInRepositories(clock: clock);
    addTearDown(livedIn.dispose);
    final livedInCats = await livedIn.categories.watchCategories().first;
    expect(livedInCats, isNotEmpty);
    for (final cat in livedInCats) {
      final allowed = cat.kind == CategoryKind.expense
          ? allowedExpense
          : allowedIncome;
      expect(
        allowed.contains(cat.name),
        isTrue,
        reason: 'Unexpected non-preset category in lived-in demo: ${cat.name}',
      );
    }

    final heavy = await buildHeavyRepositories(clock: clock, count: 600);
    addTearDown(heavy.dispose);
    final heavyCats = await heavy.categories.watchCategories().first;
    expect(heavyCats, isNotEmpty);
    for (final cat in heavyCats) {
      final allowed = cat.kind == CategoryKind.expense
          ? allowedExpense
          : allowedIncome;
      expect(
        allowed.contains(cat.name),
        isTrue,
        reason: 'Unexpected non-preset category in heavy demo: ${cat.name}',
      );
    }
  });

  test(
    'Sample data (lived-in and heavy) creates only ready-made preset categories',
    () async {
      final allowedExpense = kSpentCategoryPresets.map((p) => p.name).toSet();
      final allowedIncome = kReceivedCategoryPresets.map((p) => p.name).toSet();
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 9, 0),
        today: LocalDate(2026, 12, 26),
      );

      final livedIn = await buildLivedInRepositories(clock: clock);
      addTearDown(livedIn.dispose);
      final livedInCats = await livedIn.categories.watchCategories().first;
      expect(livedInCats, isNotEmpty);
      for (final cat in livedInCats) {
        final allowed = cat.kind == CategoryKind.expense
            ? allowedExpense
            : allowedIncome;
        expect(
          allowed.contains(cat.name),
          isTrue,
          reason: 'Unexpected non-preset category in lived-in demo: ${cat.name}',
        );
      }

      final heavy = await buildHeavyRepositories(clock: clock, count: 600);
      addTearDown(heavy.dispose);
      final heavyCats = await heavy.categories.watchCategories().first;
      expect(heavyCats, isNotEmpty);
      for (final cat in heavyCats) {
        final allowed = cat.kind == CategoryKind.expense
            ? allowedExpense
            : allowedIncome;
        expect(
          allowed.contains(cat.name),
          isTrue,
          reason: 'Unexpected non-preset category in heavy demo: ${cat.name}',
        );
      }
    },
  );
}
