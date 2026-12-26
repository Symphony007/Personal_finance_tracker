import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/intro/intro_video_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _FakeIntroVideoPlayer implements IntroVideoPlayer {
  _FakeIntroVideoPlayer({this.initError});

  final Object? initError;
  final Duration videoDuration = const Duration(seconds: 3);
  final Size videoSize = const Size(576, 1024);

  final List<VoidCallback> _listeners = [];
  bool _initialized = false;
  bool _hasError = false;
  bool _completed = false;
  Duration _position = Duration.zero;
  double? setVolumeCalledWith;
  int playCount = 0;
  int pauseCount = 0;
  int disposeCount = 0;

  void emitProgress(Duration pos) {
    _position = pos;
    if (pos >= videoDuration) {
      _completed = true;
    }
    for (final l in List<VoidCallback>.from(_listeners)) {
      l();
    }
  }

  void emitError() {
    _hasError = true;
    for (final l in List<VoidCallback>.from(_listeners)) {
      l();
    }
  }

  @override
  bool get isInitialized => _initialized;

  @override
  bool get hasError => _hasError;

  @override
  bool get isCompleted => _completed;

  @override
  Duration get duration => videoDuration;

  @override
  Duration get position => _position;

  @override
  Size get size => videoSize;

  @override
  Future<void> initialize() async {
    if (initError != null) {
      throw initError!;
    }
    _initialized = true;
  }

  @override
  Future<void> setVolume(double volume) async {
    setVolumeCalledWith = volume;
  }

  @override
  Future<void> play() async {
    playCount++;
  }

  @override
  Future<void> pause() async {
    pauseCount++;
  }

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  @override
  Widget buildView() => const ColoredBox(
    key: ValueKey('fake_intro_video'),
    color: Color(0xFF111111),
  );

  @override
  Future<void> dispose() async {
    disposeCount++;
    _listeners.clear();
  }
}

class _FakeAppLockStore implements AppLockStore {
  _FakeAppLockStore(this.config);

  final AppLockConfig config;

  @override
  Future<AppLockConfig> loadConfig() async => config;

  @override
  Future<void> saveConfig(AppLockConfig config) async {}

  @override
  Future<AppLockAttemptState> loadAttempts() async => AppLockAttemptState.clean;

  @override
  Future<void> saveAttempts(AppLockAttemptState state) async {}

  @override
  Future<void> clearConfig() async {}
}

class _FakeBiometrics implements BiometricAuthClient {
  _FakeBiometrics({this.available = false});

  final bool available;
  int authenticateCalls = 0;

  @override
  Future<bool> canUseBiometrics() async => available;

  @override
  Future<BiometricAuthOutcome> authenticate({required String reason}) async {
    authenticateCalls++;
    return BiometricAuthOutcome.canceled;
  }
}

class _FakePrivacy implements ScreenPrivacyClient {
  @override
  Future<void> setHideInRecents(bool enabled) async {}
}

void main() {
  test('intro asset exists and launch_background drawables are pure black', () {
    final videoFile = File(kIntroVideoAssetPath);
    expect(videoFile.existsSync(), isTrue);
    expect(videoFile.lengthSync(), greaterThan(0));

    final launch = File(
      'android/app/src/main/res/drawable/launch_background.xml',
    ).readAsStringSync();
    final launchV21 = File(
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    ).readAsStringSync();
    expect(launch.contains('@android:color/black'), isTrue);
    expect(launchV21.contains('@android:color/black'), isTrue);
  });

  testWidgets(
    'plays muted in portrait without stretching and fades into Home on completion',
    (tester) async {
      final player = _FakeIntroVideoPlayer();
      var finishedCalls = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: KoshyaApp(
            playIntroOnStart: true,
            introVideoPlayerFactory: () => player,
            onIntroFinished: () => finishedCalls++,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(player.setVolumeCalledWith, 0.0);
      expect(player.playCount, 1);
      expect(find.byKey(const ValueKey('fake_intro_video')), findsOneWidget);

      final fittedBox = tester.widget<FittedBox>(
        find.ancestor(
          of: find.byKey(const ValueKey('fake_intro_video')),
          matching: find.byType(FittedBox),
        ),
      );
      expect(fittedBox.fit, BoxFit.cover);

      // Complete playback -> fades out over KMotion.introFade (250 ms).
      player.emitProgress(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(KMotion.introFade);
      await tester.pumpAndSettle();

      expect(finishedCalls, 1);
      expect(player.disposeCount, 1);
      expect(find.byType(IntroVideoOverlay), findsNothing);
      expect(find.text('No transactions yet'), findsOneWidget);
    },
  );

  testWidgets('tap to skip fades out immediately and disposes player', (
    tester,
  ) async {
    final player = _FakeIntroVideoPlayer();
    var finishedCalls = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
        ],
        child: KoshyaApp(
          playIntroOnStart: true,
          introVideoPlayerFactory: () => player,
          onIntroFinished: () => finishedCalls++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Intro video. Tap to skip.'));
    await tester.pump();
    await tester.pump(KMotion.introFade);
    await tester.pumpAndSettle();

    expect(finishedCalls, 1);
    expect(player.pauseCount, greaterThanOrEqualTo(1));
    expect(player.disposeCount, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);
  });

  testWidgets('reduce-motion skips video playback completely', (tester) async {
    var factoryCalls = 0;
    var finishedCalls = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: KoshyaApp(
            playIntroOnStart: true,
            introVideoPlayerFactory: () {
              factoryCalls++;
              return _FakeIntroVideoPlayer();
            },
            onIntroFinished: () => finishedCalls++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(factoryCalls, 0);
    expect(finishedCalls, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);
    expect(find.text('No transactions yet'), findsOneWidget);
  });

  testWidgets('initialization error continues cleanly into app', (
    tester,
  ) async {
    final player = _FakeIntroVideoPlayer(initError: StateError('bad codec'));
    var finishedCalls = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
        ],
        child: KoshyaApp(
          playIntroOnStart: true,
          introVideoPlayerFactory: () => player,
          onIntroFinished: () => finishedCalls++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(KMotion.introFade);
    await tester.pumpAndSettle();

    expect(finishedCalls, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);
    expect(find.text('No transactions yet'), findsOneWidget);
  });

  testWidgets('stalled playback times out cleanly into app', (tester) async {
    final player = _FakeIntroVideoPlayer();
    var finishedCalls = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
        ],
        child: KoshyaApp(
          playIntroOnStart: true,
          introVideoPlayerFactory: () => player,
          onIntroFinished: () => finishedCalls++,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // Advance past introStallTimeout without emitting any position progress.
    await tester.pump(
      KMotion.introStallTimeout + const Duration(milliseconds: 50),
    );
    await tester.pump(KMotion.introFade);
    await tester.pumpAndSettle();

    expect(finishedCalls, 1);
    expect(player.disposeCount, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);
  });

  testWidgets('returning from background never replays intro', (tester) async {
    var factoryCalls = 0;
    final player = _FakeIntroVideoPlayer();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
        ],
        child: KoshyaApp(
          playIntroOnStart: true,
          introVideoPlayerFactory: () {
            factoryCalls++;
            return player;
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    player.emitProgress(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(KMotion.introFade);
    await tester.pumpAndSettle();

    expect(factoryCalls, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);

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

    expect(factoryCalls, 1);
    expect(find.byType(IntroVideoOverlay), findsNothing);
  });

  testWidgets(
    'fades straight into name entry page on first launch with no K logo',
    (tester) async {
      final player = _FakeIntroVideoPlayer();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: KoshyaApp(
            initialLocation: '/profile',
            playIntroOnStart: true,
            introVideoPlayerFactory: () => player,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      player.emitProgress(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(KMotion.introFade);
      await tester.pumpAndSettle();

      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.text('Record in seconds'), findsNothing);
      expect(find.text('K'), findsNothing);
      expect(find.byType(KLogoMark), findsNothing);
    },
  );

  testWidgets(
    'app lock hides all financial data before PIN during and after intro',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 8, 0),
        today: LocalDate(2026, 12, 26),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(9876),
          occurredOn: LocalDate(2026, 12, 26),
          accountId: accounts.first.id,
          note: 'Top secret salary expense',
        ),
      );

      final player = _FakeIntroVideoPlayer();
      const lockConfig = AppLockConfig(
        enabled: true,
        hashBase64: 'dummy-hash',
        saltBase64: 'dummy-salt',
        biometricEnabled: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            appPrefsRepositoryProvider.overrideWithValue(
              InMemoryAppPrefsRepository(),
            ),
            appLockStoreProvider.overrideWithValue(
              _FakeAppLockStore(lockConfig),
            ),
            biometricAuthClientProvider.overrideWithValue(_FakeBiometrics()),
            screenPrivacyClientProvider.overrideWithValue(_FakePrivacy()),
            initialAppLockSnapshotProvider.overrideWithValue(
              const AppLockStartupSnapshot(
                config: lockConfig,
                attempts: AppLockAttemptState.clean,
                biometricAvailable: false,
              ),
            ),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: KoshyaApp(
            playIntroOnStart: true,
            introVideoPlayerFactory: () => player,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // Financial text must NOT be hit-testable/visible while intro plays.
      expect(find.text('Top secret salary expense'), findsNothing);
      expect(find.text('₹9,876'), findsNothing);

      // Complete intro -> lands on PIN lock screen, never flashing Home data.
      player.emitProgress(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(KMotion.introFade);
      await tester.pumpAndSettle();

      expect(find.text('Unlock Koshya'), findsOneWidget);
      expect(find.text('Top secret salary expense'), findsNothing);
      expect(find.text('₹9,876'), findsNothing);
    },
  );

  test('kIntroVideoAssetPath matches pubspec declaration', () {
    expect(kDebugMode, isTrue);
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('- $kIntroVideoAssetPath'), isTrue);
  });

  testWidgets(
    'BUG-4: biometric prompt waits until intro finishes and no data shows before unlock',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 8, 0),
        today: LocalDate(2026, 12, 26),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(4321),
          occurredOn: LocalDate(2026, 12, 26),
          accountId: accounts.first.id,
          note: 'Hidden until unlock',
        ),
      );

      final player = _FakeIntroVideoPlayer();
      final biometrics = _FakeBiometrics(available: true);
      const lockConfig = AppLockConfig(
        enabled: true,
        hashBase64: 'dummy-hash',
        saltBase64: 'dummy-salt',
        biometricEnabled: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            appPrefsRepositoryProvider.overrideWithValue(
              InMemoryAppPrefsRepository(),
            ),
            appLockStoreProvider.overrideWithValue(
              _FakeAppLockStore(lockConfig),
            ),
            biometricAuthClientProvider.overrideWithValue(biometrics),
            screenPrivacyClientProvider.overrideWithValue(_FakePrivacy()),
            initialAppLockSnapshotProvider.overrideWithValue(
              const AppLockStartupSnapshot(
                config: lockConfig,
                attempts: AppLockAttemptState.clean,
                biometricAvailable: true,
              ),
            ),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: KoshyaApp(
            playIntroOnStart: true,
            introVideoPlayerFactory: () => player,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      // While intro is still playing: no biometric prompt and no app data.
      expect(biometrics.authenticateCalls, 0);
      expect(find.text('Hidden until unlock'), findsNothing);
      expect(find.text('₹4,321'), findsNothing);

      // Once intro finishes: prompt fires exactly once, app data still hidden.
      player.emitProgress(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(KMotion.introFade);
      await tester.pumpAndSettle();

      expect(find.text('Unlock Koshya'), findsOneWidget);
      expect(find.text('Hidden until unlock'), findsNothing);
      expect(find.text('₹4,321'), findsNothing);
      expect(biometrics.authenticateCalls, 1);
    },
  );
}
