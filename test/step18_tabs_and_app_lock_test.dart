import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_app_lock.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_screen.dart';
import 'package:koshya/ui/components/components.dart';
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

class _RecordingPrivacyClient implements ScreenPrivacyClient {
  final List<bool> calls = [];

  @override
  Future<void> setHideInRecents(bool enabled) async {
    calls.add(enabled);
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
    final label = labels[int.parse(digits[i])];
    await tester.tap(find.bySemanticsLabel(label));
    await tester.pump();
  }
}

void main() {
  group('Part B: swipeable tabs, preserved state, and gesture priority', () {
    testWidgets(
      'swipe left/right switches tabs, preserves Activity search, and sparkline drag stays on Home',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 10, 0),
          today: LocalDate(2026, 12, 24),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(450),
            occurredOn: LocalDate(2026, 12, 10),
            accountId: upi.id,
            note: 'Coffee run',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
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
        );
        await tester.pumpAndSettle();

        final shellCtx = tester.element(find.byType(KFloatingTabBar));
        final container = ProviderScope.containerOf(shellCtx);
        expect(container.read(selectedTabProvider), KoshyaTab.home);

        // Dragging horizontally on KSparkline must scrub, NOT switch tabs.
        final spark = find.byType(KSparkline);
        await tester.drag(spark, const Offset(-200, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.home);

        // Swipe left across the page body -> Activity.
        final pager = find.byKey(const ValueKey<String>('k_tab_pager'));
        await tester.drag(pager, const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.activity);

        // Type search text on Activity.
        final searchField = find.byType(TextField);
        await tester.enterText(searchField, 'Coffee');
        await tester.pumpAndSettle();

        // Swipe left to Insights, then back right to Activity -> search preserved!
        await tester.drag(pager, const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.insights);

        // Drag from header region (above KDailyBars scrubber) to swipe back right -> Activity.
        await tester.drag(find.text('Insights').first, const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.activity);
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller?.text,
          'Coffee',
        );

        // Open Add sheet -> swiping underneath is disabled.
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await tester.drag(pager, const Offset(-300, 0), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.activity);

        // Close Add sheet, then swipe across ALL 4 tabs forwards & backwards.
        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        await tester.drag(pager, const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.insights);

        await tester.drag(find.text('Insights').first, const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.more);

        // Swipe back More -> Insights -> Activity -> Home.
        await tester.drag(pager, const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.insights);

        await tester.drag(find.text('Insights').first, const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.activity);

        await tester.drag(pager, const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), KoshyaTab.home);

        // Mid-animation swipe takeover: tap More, interrupt immediately with a
        // rightward drag toward Insights/Activity, verify it does not drop.
        await tester.tap(find.bySemanticsLabel('More'));
        await tester.pump(const Duration(milliseconds: 80));
        await tester.drag(pager, const Offset(320, 0));
        await tester.pumpAndSettle();
        expect(container.read(selectedTabProvider), isNot(KoshyaTab.more));
      },
    );

    testWidgets(
      'Home transfer pill uses self_transfer icon and Needs category row uses needs_category icon',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 10, 0),
          today: LocalDate(2026, 12, 24),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(120),
            occurredOn: LocalDate(2026, 12, 24),
            accountId: upi.id,
            note: 'Mystery spend',
          ),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 23),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'ATM cash',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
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
        );
        await tester.pumpAndSettle();

        final icons = tester
            .widgetList<KIcon>(find.byType(KIcon))
            .map((w) => w.name)
            .toList();
        expect(icons, contains('self_transfer'));
        expect(icons, contains('needs_category'));
      },
    );
  });

  group('Part C: app lock policy & Argon2id hashing', () {
    test(
      'PIN validation, increasing cooldown schedule, and 30s background rule',
      () {
        expect(isValidSixDigitPin('123456'), isTrue);
        expect(isValidSixDigitPin('12345'), isFalse);
        expect(isValidSixDigitPin('1234567'), isFalse);
        expect(isValidSixDigitPin('12a456'), isFalse);

        expect(computeCooldownSecondsForFailures(1), 0);
        expect(computeCooldownSecondsForFailures(3), 0);
        expect(computeCooldownSecondsForFailures(4), 30);
        expect(computeCooldownSecondsForFailures(5), 60);
        expect(computeCooldownSecondsForFailures(6), 300);
        expect(computeCooldownSecondsForFailures(7), 900);
        expect(computeCooldownSecondsForFailures(8), 1800);
        expect(computeCooldownSecondsForFailures(20), 1800);

        final base = DateTime.utc(2026, 12, 24, 10, 0, 0);
        expect(
          shouldLockAfterBackground(
            lockEnabled: false,
            backgroundedAtUtc: base,
            resumedAtUtc: base.add(const Duration(minutes: 5)),
          ),
          isFalse,
        );
        expect(
          shouldLockAfterBackground(
            lockEnabled: true,
            backgroundedAtUtc: base,
            resumedAtUtc: base.add(const Duration(seconds: 29)),
          ),
          isFalse,
        );
        expect(
          shouldLockAfterBackground(
            lockEnabled: true,
            backgroundedAtUtc: base,
            resumedAtUtc: base.add(const Duration(seconds: 30)),
          ),
          isTrue,
        );
      },
    );

    test(
      'salted Argon2id hash never contains raw PIN and uses distinct salts',
      () async {
        final c1 = await hashAppLockPin(
          pin: '482913',
          biometricEnabled: false,
          memoryKib: 128,
          iterations: 1,
          runInIsolate: false,
        );
        final c2 = await hashAppLockPin(
          pin: '482913',
          biometricEnabled: false,
          memoryKib: 128,
          iterations: 1,
          runInIsolate: false,
        );
        expect(c1.saltBase64, isNot(c2.saltBase64));
        expect(c1.hashBase64, isNot(c2.hashBase64));
        expect(c1.hashBase64, isNot(contains('482913')));
        expect(
          await verifyAppLockPin(
            pin: '482913',
            config: c1,
            runInIsolate: false,
          ),
          isTrue,
        );
        expect(
          await verifyAppLockPin(
            pin: '000000',
            config: c1,
            runInIsolate: false,
          ),
          isFalse,
        );
      },
    );

    test('persistent delays survive restart, suspended overlays never lock, and backups omit PIN', () async {
      final clock = _MutableClock(DateTime.utc(2026, 12, 24, 12, 0));
      final store = InMemoryAppLockStore();
      final bio = FakeBiometricAuthClient(
        supported: true,
        outcome: BiometricAuthOutcome.success,
      );

      ProviderContainer makeContainer(AppLockStartupSnapshot snap) {
        final c = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            monotonicClockProvider.overrideWithValue(
              () => clock.nowUtc().millisecondsSinceEpoch,
            ),
            appLockStoreProvider.overrideWithValue(store),
            biometricAuthClientProvider.overrideWithValue(bio),
            initialAppLockSnapshotProvider.overrideWithValue(snap),
          ],
        );
        c
            .read(appLockControllerProvider.notifier)
            .configureCryptoForTesting(runInIsolate: false);
        return c;
      }

      final c1 = makeContainer(const AppLockStartupSnapshot());
      addTearDown(c1.dispose);
      await c1
          .read(appLockControllerProvider.notifier)
          .enableLock(pin: '135790', biometricEnabled: true);
      expect(c1.read(appLockControllerProvider).isEnabled, isTrue);

      // Background 29s -> stays unlocked.
      c1.read(appLockControllerProvider.notifier).onAppBackgrounded();
      clock.advance(const Duration(seconds: 29));
      c1.read(appLockControllerProvider.notifier).onAppResumed();
      expect(c1.read(appLockControllerProvider).isLocked, isFalse);

      // Background 60s during file picker (suspended) -> stays unlocked!
      await c1.read(appLockControllerProvider.notifier).runWithLockSuspended(
        () async {
          c1.read(appLockControllerProvider.notifier).onAppBackgrounded();
          clock.advance(const Duration(seconds: 60));
          c1.read(appLockControllerProvider.notifier).onAppResumed();
        },
      );
      expect(c1.read(appLockControllerProvider).isLocked, isFalse);

      // Real background 30s -> locks!
      clock.advance(const Duration(seconds: 5));
      c1.read(appLockControllerProvider.notifier).onAppBackgrounded();
      clock.advance(const Duration(seconds: 30));
      c1.read(appLockControllerProvider.notifier).onAppResumed();
      expect(c1.read(appLockControllerProvider).isLocked, isTrue);

      // 4 wrong PINs trigger persisted 30s cooldown.
      for (var i = 0; i < 4; i++) {
        await c1
            .read(appLockControllerProvider.notifier)
            .verifyPin('999999', unlockOnSuccess: true);
      }
      expect(
        c1.read(appLockControllerProvider.notifier).currentCooldownSeconds(),
        30,
      );

      // Simulate cold app restart reading the same store.
      final restartedSnap = AppLockStartupSnapshot(
        config: await store.loadConfig(),
        attempts: await store.loadAttempts(),
        biometricAvailable: true,
      );
      final c2 = makeContainer(restartedSnap);
      addTearDown(c2.dispose);
      expect(c2.read(appLockControllerProvider).isLocked, isTrue);
      expect(
        c2.read(appLockControllerProvider.notifier).currentCooldownSeconds(),
        30,
      );

      // Even right PIN fails during cooldown; after 30s it unlocks.
      final blocked = await c2
          .read(appLockControllerProvider.notifier)
          .verifyPin('135790', unlockOnSuccess: true);
      expect(blocked, isA<PinCheckFailure>());
      clock.advance(const Duration(seconds: 31));
      final ok = await c2
          .read(appLockControllerProvider.notifier)
          .verifyPin('135790', unlockOnSuccess: true);
      expect(ok, isA<PinCheckSuccess>());
      expect(c2.read(appLockControllerProvider).isLocked, isFalse);

      // Changing or disabling requires current PIN.
      final badDisable = await c2
          .read(appLockControllerProvider.notifier)
          .disableLock(currentPin: '111111');
      expect(badDisable, isA<PinCheckFailure>());
      expect(c2.read(appLockControllerProvider).isEnabled, isTrue);

      final goodDisable = await c2
          .read(appLockControllerProvider.notifier)
          .disableLock(currentPin: '135790');
      expect(goodDisable, isA<PinCheckSuccess>());
      expect(c2.read(appLockControllerProvider).isEnabled, isFalse);

      // Backup payload never contains PIN/hash/salt/hide_in_recents.
      final payloadJson = utf8.decode(
        encodeBackupPayload(
          BackupPayload(
            formatVersion: kCurrentBackupFormatVersion,
            appSchemaVersion: kCurrentBackupSchemaVersion,
            exportedAt: clock.nowUtc(),
            prefs: const BackupPrefs(
              profileName: 'Deep',
              onboardingCompleted: true,
            ),
            accounts: const [],
            categories: const [],
            transactions: const [],
            keywordHints: const [],
            pendingDetections: const [],
          ),
        ),
      );
      expect(payloadJson, isNot(contains('hash_b64')));
      expect(payloadJson, isNot(contains('salt_b64')));
      expect(payloadJson, isNot(contains('pin')));
      expect(payloadJson, isNot(contains('hide_in_recents')));
    });
  });

  group('Part C: app lock UI, no financial flash, and Hide in recent apps', () {
    testWidgets(
      'locked cold start hides financial data until right PIN is entered',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final cfg = await tester.runAsync(
          () => hashAppLockPin(
            pin: '246810',
            biometricEnabled: false,
            memoryKib: 128,
            iterations: 1,
            runInIsolate: false,
          ),
        );
        final store = InMemoryAppLockStore(initialConfig: cfg!);
        final repos = await createInMemoryRepositories();
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(999),
            occurredOn: LocalDate(2026, 12, 24),
            accountId: accounts.first.id,
            note: 'Secret purchase',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              appLockStoreProvider.overrideWithValue(store),
              initialAppLockSnapshotProvider.overrideWithValue(
                AppLockStartupSnapshot(config: cfg),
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
        );
        await tester.pumpAndSettle();

        final lockCtx = tester.element(find.byType(AppLockScreen));
        ProviderScope.containerOf(lockCtx)
            .read(appLockControllerProvider.notifier)
            .configureCryptoForTesting(runInIsolate: false);

        // Lock screen visible; financial data is Offstage (not painted/hit-testable).
        expect(find.text('Unlock Koshya'), findsOneWidget);
        expect(find.text('Secret purchase', skipOffstage: true), findsNothing);

        // Wrong PIN shows icon + error text (not colour alone).
        await _tapPin(tester, '111111');
        await tester.pumpAndSettle();
        expect(find.textContaining('Incorrect PIN'), findsOneWidget);
        expect(find.text('Unlock Koshya'), findsOneWidget);

        // Correct PIN unlocks cleanly and reveals Home with the record.
        await _tapPin(tester, '246810');
        await tester.pumpAndSettle();
        expect(find.text('Unlock Koshya'), findsNothing);
        expect(find.text('Secret purchase'), findsOneWidget);
      },
    );

    testWidgets(
      'More -> App lock shows pre-enable warning, Export backup first, and Hide in recent apps toggle',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories();
        addTearDown(repos.dispose);
        final prefsRepo = InMemoryAppPrefsRepository();
        final privacyClient = _RecordingPrivacyClient();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
              screenPrivacyClientProvider.overrideWithValue(privacyClient),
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
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('More'));
        await tester.pumpAndSettle();
        expect(find.text('Off'), findsOneWidget);
        await tester.tap(find.text('App lock'));
        await tester.pumpAndSettle();

        // Hide in recent apps defaults off and explains screenshot blocking.
        expect(find.text('Hide in recent apps'), findsOneWidget);
        expect(find.textContaining('Also blocks screenshots.'), findsOneWidget);
        await tester.tap(find.byType(KToggle));
        await tester.pumpAndSettle();
        expect(privacyClient.calls, [true]);

        // Set up app lock displays forgotten-PIN warning + Export backup first.
        await tester.tap(find.text('Set up app lock'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('clear app data and restore an encrypted backup'),
          findsOneWidget,
        );
        expect(find.text('Export backup first'), findsOneWidget);
      },
    );
  });
}
