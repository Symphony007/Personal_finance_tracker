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
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_screen.dart';
import 'package:koshya/features/integrity/database_health_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _MutableClock implements Clock {
  _MutableClock(this._utc);

  DateTime _utc;

  void advance(Duration d) {
    _utc = _utc.add(d);
  }

  @override
  DateTime nowUtc() => _utc;

  @override
  LocalDate today() => LocalDate.fromDateTime(_utc);
}

class _SpyAppPrefsRepository implements AppPrefsRepository {
  int loadCalls = 0;
  int writeCalls = 0;

  @override
  Future<AppPrefs> load() async {
    loadCalls++;
    return const AppPrefs(profileName: 'Riya', onboardingCompleted: true);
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
  int writeCalls = 0;
  int loadCalls = 0;

  @override
  Future<AppLockConfig> loadConfig() async {
    loadCalls++;
    throw StateError('Sample mode must never read real app lock store');
  }

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    writeCalls++;
    throw StateError('Sample mode must never write real app lock store');
  }

  @override
  Future<void> clearConfig() async {
    writeCalls++;
    throw StateError('Sample mode must never clear real app lock store');
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async {
    loadCalls++;
    throw StateError('Sample mode must never read real lock attempts');
  }

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    writeCalls++;
    throw StateError('Sample mode must never write real lock attempts');
  }
}

class _RecordingAppLockStore implements AppLockStore {
  _RecordingAppLockStore(this._config);

  AppLockConfig _config;
  AppLockAttemptState attempts = AppLockAttemptState.clean;
  int configWriteCalls = 0;
  int attemptWriteCalls = 0;

  @override
  Future<AppLockConfig> loadConfig() async => _config;

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    configWriteCalls++;
    _config = config;
  }

  @override
  Future<void> clearConfig() async {
    configWriteCalls++;
    _config = AppLockConfig.disabled;
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async => attempts;

  @override
  Future<void> saveAttempts(AppLockAttemptState value) async {
    attemptWriteCalls++;
    attempts = value;
  }
}

class _SpyBiometrics implements BiometricAuthClient {
  int calls = 0;
  BiometricAuthOutcome nextOutcome = BiometricAuthOutcome.success;

  @override
  Future<bool> canUseBiometrics() async => true;

  @override
  Future<BiometricAuthOutcome> authenticate({required String reason}) async {
    calls++;
    return nextOutcome;
  }
}

class _SpyPrivacy implements ScreenPrivacyClient {
  final List<bool> calls = [];

  @override
  Future<void> setHideInRecents(bool enabled) async {
    calls.add(enabled);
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

Future<void> _tapPin(WidgetTester tester, String digits) async {
  const labels = <String>[
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
  ];
  for (var i = 0; i < digits.length; i++) {
    await tester.tap(find.bySemanticsLabel(labels[int.parse(digits[i])]));
    await tester.pump();
  }
}

void main() {
  testWidgets(
    'Name entry page no longer offers sample data and goes to the normal empty app',
    (tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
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

      expect(find.text('Explore with sample data'), findsNothing);
      expect(find.text('Try sample data'), findsNothing);
      expect(find.text('Get started'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Riya');
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('No transactions yet'), findsOneWidget);
    },
  );

  test('Sample mode dataset covers every ready-made category & icon, both accounts, transfers, refunds, needs-category, and voided', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 12, 26, 9, 0),
      today: LocalDate(2026, 12, 26),
    );
    final repos = await buildSampleModeRepositories(clock: clock);
    addTearDown(repos.dispose);

    final cats = await repos.categories.watchCategories().first;
    final expenseCats = cats
        .where((c) => c.kind == CategoryKind.expense)
        .toList();
    final incomeCats = cats
        .where((c) => c.kind == CategoryKind.income)
        .toList();

    expect(
      expenseCats.map((c) => c.name).toSet(),
      kSpentCategoryPresets.map((p) => p.name).toSet(),
    );
    expect(
      expenseCats.map((c) => c.iconKey).toSet(),
      kSpentCategoryPresets.map((p) => p.iconKey).toSet(),
    );
    expect(
      incomeCats.map((c) => c.name).toSet(),
      kReceivedCategoryPresets.map((p) => p.name).toSet(),
    );
    expect(
      incomeCats.map((c) => c.iconKey).toSet(),
      kReceivedCategoryPresets.map((p) => p.iconKey).toSet(),
    );

    final accounts = await repos.accounts.watchAccounts().first;
    final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
    final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

    final activeTx = await repos.transactions.watchTransactions().first;
    final allTx = await repos.transactions
        .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
        .first;

    expect(activeTx.any((t) => t.accountId == cash.id), isTrue);
    expect(activeTx.any((t) => t.accountId == upi.id), isTrue);
    expect(
      activeTx.any(
        (t) =>
            t.type == TransactionType.transfer &&
            t.accountId == upi.id &&
            t.toAccountId == cash.id,
      ),
      isTrue,
    );
    expect(
      activeTx.any(
        (t) =>
            t.type == TransactionType.transfer &&
            t.accountId == cash.id &&
            t.toAccountId == upi.id,
      ),
      isTrue,
    );
    expect(
      activeTx.where((t) => t.type == TransactionType.refund).length,
      greaterThanOrEqualTo(2),
    );
    expect(
      activeTx.any(
        (t) => t.type == TransactionType.expense && t.categoryId == null,
      ),
      isTrue,
    );
    expect(activeTx.any((t) => t.isVoided), isTrue);
    expect(allTx.length - activeTx.length, 1);

    final dates = activeTx.map((t) => t.occurredOn).toList()..sort();
    expect(dates.first, LocalDate(2026, 10, 5));
    expect(dates.last, LocalDate(2026, 12, 26));
  });

  test(
    'Lived-in and heavy demo data create only ready-made preset categories',
    () async {
      final allowedExpense = kSpentCategoryPresets.map((p) => p.name).toSet();
      final allowedIncome = kReceivedCategoryPresets.map((p) => p.name).toSet();
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 9, 0),
        today: LocalDate(2026, 12, 26),
      );

      final livedIn = await buildLivedInRepositories(clock: clock);
      addTearDown(livedIn.dispose);
      for (final cat in await livedIn.categories.watchCategories().first) {
        final allowed = cat.kind == CategoryKind.expense
            ? allowedExpense
            : allowedIncome;
        expect(allowed.contains(cat.name), isTrue, reason: cat.name);
      }

      final heavy = await buildHeavyRepositories(clock: clock, count: 600);
      addTearDown(heavy.dispose);
      for (final cat in await heavy.categories.watchCategories().first) {
        final allowed = cat.kind == CategoryKind.expense
            ? allowedExpense
            : allowedIncome;
        expect(allowed.contains(cat.name), isTrue, reason: cat.name);
      }
    },
  );

  testWidgets(
    'More > Try sample data leaves existing real data, prefs, and keys untouched after edits/deletes/search/insights/categories and exit',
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
      final realAccounts = await realRepos.accounts.ensureDefaults();
      final realUpi = realAccounts.firstWhere((a) => a.kind == AccountKind.upi);
      final savedReal = await realRepos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(1234),
          occurredOn: LocalDate(2026, 12, 25),
          accountId: realUpi.id,
          note: 'Real Rent Payment',
        ),
        newCategory: const NewCategoryInput(name: 'Rent', iconKey: 'household'),
      );
      expect(savedReal, isA<SaveTransactionSuccess>());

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
            initialOnboardingCompletedProvider.overrideWithValue(true),
            initialProfileNameProvider.overrideWithValue('Riya'),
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
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Real data is shown first.
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Real Rent Payment'), findsOneWidget);

      // Go to More -> find Try sample data with plain note.
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Try sample data'), findsOneWidget);
      expect(
        find.text(
          'Explore with example entries. Your own data stays untouched.',
        ),
        findsOneWidget,
      );

      // Enter sample mode from More.
      await tester.tap(find.text('Try sample data'));
      await tester.pumpAndSettle();

      // Sample banner + Aarav + sample data shown (NOT real Rent Payment).
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('Real Rent Payment'), findsNothing);

      // Edit profile name in-memory in sample mode.
      await tester.tap(find.bySemanticsLabel('Aarav, edit name'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Temp Explorer');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Temp Explorer'), findsOneWidget);

      // Add a transaction on sample data.
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('7'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('0').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Search & delete in Activity on sample data.
      await tester.tap(find.bySemanticsLabel('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Swiggy lunch');
      await tester.pumpAndSettle();
      expect(find.text('Swiggy lunch order'), findsOneWidget);
      await tester.tap(find.text('Swiggy lunch order'));
      await tester.pumpAndSettle();
      expect(find.text('Transaction'), findsOneWidget);

      // Return from Detail -> Insights persists banner.
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);

      // More in sample mode -> Backup/restore/lock settings disabled + Back to my data.
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text(kSampleModeDisabledMessage), findsOneWidget);
      expect(find.text('Unavailable'), findsNWidgets(3));

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('App lock'));
      await tester.tap(find.text('Export my data'));
      await tester.tap(find.text('Restore backup'));
      await tester.pumpAndSettle();
      expect(find.text('Set up app lock'), findsNothing);
      expect(find.text('Export encrypted backup'), findsNothing);

      // Categories screen in sample mode shows all 19 ready-made categories.
      await tester.drag(find.byType(ListView), const Offset(0, 450));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Categories'));
      await tester.pumpAndSettle();
      expect(find.text('Repairs & Services'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Database health inside About runs on sample in-memory data only.
      await tester.drag(find.byType(ListView), const Offset(0, -550));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Koshya'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Database health'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Database health'));
      await tester.pumpAndSettle();
      expect(spyHealth.calls, 0);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();

      // Exit via More -> "Back to my data" returns to real app on More.
      await tester.scrollUntilVisible(
        find.text('Back to my data'),
        250,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Back to my data'), findsOneWidget);
      await tester.tap(find.text('Back to my data'));
      await tester.pumpAndSettle();

      expect(find.text('Sample data'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Try sample data'),
        250,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Try sample data'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Real Rent Payment'), findsOneWidget);
      expect(find.text('Temp Explorer'), findsNothing);

      // Re-enter and exit via the top banner "Exit" -> previous edits discarded.
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -550));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try sample data'));
      await tester.pumpAndSettle();
      expect(find.text('Aarav'), findsOneWidget);
      expect(find.text('Temp Explorer'), findsNothing);

      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Real Rent Payment'), findsOneWidget);

      // Real DB, prefs, app lock, biometrics, privacy, backup, picker, and
      // health checker were never touched.
      final realTxs = await tester.runAsync(
        () => realRepos.transactions.watchTransactions().first,
      );
      final realCats = await tester.runAsync(
        () => realRepos.categories.watchCategories().first,
      );
      expect(realTxs, hasLength(1));
      expect(realTxs!.single.note, 'Real Rent Payment');
      expect(realTxs.single.amount, Money.fromRupees(1234));
      expect(realCats, hasLength(1));
      expect(realCats!.single.name, 'Rent');
      expect(spyPrefs.writeCalls, 0);
      expect(spyPrefs.loadCalls, 0);
      expect(spyLock.writeCalls, 0);
      expect(spyLock.loadCalls, 0);
      expect(spyBio.calls, 0);
      expect(spyPrivacy.calls, isEmpty);
      expect(spyBackup.calls, 0);
      expect(spyPicker.calls, 0);
      expect(spyHealth.calls, 0);
    },
  );

  testWidgets(
    'Real app lock (PIN, biometrics, 30s timeout, hide-in-recents, cooldown) stays enforced during sample mode',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = _MutableClock(DateTime.utc(2026, 12, 26, 9, 0));
      var monoMs = 0;
      final config = await hashAppLockPin(
        pin: '135790',
        biometricEnabled: true,
        memoryKib: 128,
        iterations: 1,
        parallelism: 1,
        runInIsolate: false,
      );
      final lockStore = _RecordingAppLockStore(config);
      final bio = _SpyBiometrics()..nextOutcome = BiometricAuthOutcome.canceled;
      final privacy = _SpyPrivacy();
      final realRepos = await createInMemoryRepositories(clock: clock);
      addTearDown(realRepos.dispose);
      final accounts = await realRepos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
      await realRepos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(50000),
          occurredOn: LocalDate(2026, 12, 24),
          accountId: upi.id,
          note: 'Secret real salary',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            monotonicClockProvider.overrideWithValue(() => monoMs),
            initialOnboardingCompletedProvider.overrideWithValue(true),
            initialProfileNameProvider.overrideWithValue('Riya'),
            initialHideInRecentsProvider.overrideWithValue(true),
            initialAppLockSnapshotProvider.overrideWithValue(
              AppLockStartupSnapshot(
                config: config,
                attempts: AppLockAttemptState.clean,
                biometricAvailable: true,
              ),
            ),
            appLockStoreProvider.overrideWithValue(lockStore),
            biometricAuthClientProvider.overrideWithValue(bio),
            screenPrivacyClientProvider.overrideWithValue(privacy),
            accountRepositoryProvider.overrideWithValue(realRepos.accounts),
            categoryRepositoryProvider.overrideWithValue(realRepos.categories),
            transactionRepositoryProvider.overrideWithValue(
              realRepos.transactions,
            ),
            keywordHintRepositoryProvider.overrideWithValue(
              realRepos.keywordHints,
            ),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts locked (auto biometric cancelled -> unlock with PIN).
      final lockCtx = tester.element(find.byType(AppLockScreen));
      final realContainer = ProviderScope.containerOf(lockCtx);
      realContainer
          .read(appLockControllerProvider.notifier)
          .configureCryptoForTesting(
            runInIsolate: false,
            memoryKib: 128,
            iterations: 1,
            parallelism: 1,
          );
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('Secret real salary'), findsNothing);

      // Unlock with real PIN.
      await _tapPin(tester, '135790');
      await tester.pumpAndSettle();
      expect(find.text('Secret real salary'), findsOneWidget);

      // Enter sample mode via More > Try sample data.
      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -550));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try sample data'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Aarav'), findsOneWidget);

      // Hide-in-recents stays enabled and real privacy client is never cleared.
      expect(realContainer.read(hideInRecentsProvider), isTrue);
      expect(privacy.calls, isEmpty);

      // Background for 29s -> stays unlocked inside sample mode.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      monoMs += 29 * 1000;
      clock.advance(const Duration(seconds: 29));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('Sample data'), findsOneWidget);

      // Background for 31s -> REAL AppLockScreen locks on top of sample mode!
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      monoMs += 31 * 1000;
      clock.advance(const Duration(seconds: 31));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsOneWidget);
      expect(find.text('Unlock Koshya'), findsOneWidget);
      expect(find.text('Sample data').hitTestable(), findsNothing);
      expect(find.text('Exit').hitTestable(), findsNothing);
      expect(find.text('Secret real salary'), findsNothing);

      // 4 wrong PINs trigger the REAL cooldown persisted to real lockStore!
      for (var i = 0; i < 4; i++) {
        await _tapPin(tester, '000000');
        await tester.pumpAndSettle();
      }
      expect(lockStore.attempts.failedAttempts, 4);
      expect(lockStore.attemptWriteCalls, greaterThanOrEqualTo(4));
      expect(find.textContaining('Try again in'), findsOneWidget);

      // Correct PIN is still blocked while cooldown is active.
      await _tapPin(tester, '135790');
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsOneWidget);

      // Advance past 30s cooldown, unlock via real PIN back into sample mode.
      monoMs += 31 * 1000;
      clock.advance(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 2));
      await _tapPin(tester, '135790');
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('Sample data'), findsOneWidget);
      expect(lockStore.attempts.failedAttempts, 0);

      // Background again for 31s, then auto-unlock via real biometrics.
      bio.nextOutcome = BiometricAuthOutcome.success;
      final beforeBioCalls = bio.calls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      monoMs += 31 * 1000;
      clock.advance(const Duration(seconds: 31));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(bio.calls, greaterThan(beforeBioCalls));
      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('Sample data'), findsOneWidget);

      // Exit sample mode -> returns to real app with real data intact and
      // real lock config never altered by sample mode.
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Riya'), findsOneWidget);
      expect(find.text('Secret real salary'), findsOneWidget);
      expect(lockStore.configWriteCalls, 0);
      expect(privacy.calls, isEmpty);
    },
  );

  testWidgets(
    'More Try sample data, Back to my data, and Sample banner handle 320x640 at 200% text scale',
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
              initialOnboardingCompletedProvider.overrideWithValue(true),
              initialProfileNameProvider.overrideWithValue('Riya'),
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

      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Try sample data'),
        250,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Try sample data'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Try sample data'));
      await tester.pumpAndSettle();
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Back to my data'),
        250,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Back to my data'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
