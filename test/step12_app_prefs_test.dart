import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

void main() {
  test('FileAppPrefsRepository persists profile name, onboarding flag, appearance, and handles missing/corrupt JSON', () async {
    final tempDir = Directory.systemTemp.createTempSync('koshya_app_prefs_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final repo = FileAppPrefsRepository(directoryProvider: () async => tempDir);
    final appearanceAdapter = AppearanceFromAppPrefsRepository(repo);

    // Missing file -> safe defaults.
    final initial = await repo.load();
    expect(initial.appearance, KAppearanceMode.dark);
    expect(initial.profileName, '');
    expect(initial.onboardingCompleted, isFalse);

    // Save appearance + profile + onboarding; verify all coexist cleanly.
    await appearanceAdapter.save(KAppearanceMode.light);
    await repo.markOnboardingCompleted(profileName: '  Deep  ');
    final saved = await repo.load();
    expect(saved.appearance, KAppearanceMode.light);
    expect(saved.profileName, 'Deep');
    expect(saved.onboardingCompleted, isTrue);

    // Unknown keys preserved across writes.
    final file = File(p.join(tempDir.path, FileAppPrefsRepository.fileName));
    await file.writeAsString(
      '{"appearance":"dark","profile_name":"Aarav","onboarding_completed":true,"extra":99}',
    );
    await repo.saveProfileName('Meera');
    final rawAfter = await file.readAsString();
    expect(rawAfter, contains('"extra":99'));
    expect((await repo.load()).profileName, 'Meera');
    expect((await repo.load()).onboardingCompleted, isTrue);

    // Corrupted JSON or bad types -> safe defaults, never throws.
    await file.writeAsString('{broken');
    final corrupt = await repo.load();
    expect(corrupt.appearance, KAppearanceMode.dark);
    expect(corrupt.profileName, '');
    expect(corrupt.onboardingCompleted, isFalse);

    await file.writeAsString(
      '{"appearance":42,"profile_name":false,"onboarding_completed":"yes"}',
    );
    final badTypes = await repo.load();
    expect(badTypes.appearance, KAppearanceMode.dark);
    expect(badTypes.profileName, '');
    expect(badTypes.onboardingCompleted, isFalse);

    // Concurrent writes are queued and must not overwrite one another.
    await Future.wait([
      appearanceAdapter.save(KAppearanceMode.light),
      repo.saveProfileName('Ananya'),
      repo.markOnboardingCompleted(),
    ]);
    final concurrent = await repo.load();
    expect(concurrent.appearance, KAppearanceMode.light);
    expect(concurrent.profileName, 'Ananya');
    expect(concurrent.onboardingCompleted, isTrue);
  });

  test('resolveInitialAppPrefs skips onboarding only for existing installs with transactions', () async {
    final existingRepo = InMemoryAppPrefsRepository(
      initial: const AppPrefs(profileName: 'Deep', onboardingCompleted: false),
    );
    final resolvedExisting = await resolveInitialAppPrefs(
      loadedPrefs: await existingRepo.load(),
      prefsRepo: existingRepo,
      hasExistingTransactions: () async => true,
    );
    expect(resolvedExisting.onboardingCompleted, isTrue);
    expect(resolvedExisting.profileName, 'Deep');
    expect((await existingRepo.load()).onboardingCompleted, isTrue);

    final freshRepo = InMemoryAppPrefsRepository(
      initial: const AppPrefs(onboardingCompleted: false),
    );
    final resolvedFresh = await resolveInitialAppPrefs(
      loadedPrefs: await freshRepo.load(),
      prefsRepo: freshRepo,
      hasExistingTransactions: () async => false,
    );
    expect(resolvedFresh.onboardingCompleted, isFalse);
    expect((await freshRepo.load()).onboardingCompleted, isFalse);
  });

  testWidgets(
    'More screen lets the user set or edit their profile name and persists it',
    (tester) async {
      final prefsRepo = InMemoryAppPrefsRepository(
        initial: const AppPrefs(profileName: '', onboardingCompleted: true),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
            appearanceRepositoryProvider.overrideWithValue(
              InMemoryAppearanceRepository(),
            ),
            initialOnboardingCompletedProvider.overrideWithValue(true),
            initialProfileNameProvider.overrideWithValue(''),
          ],
          child: const MaterialApp(home: Scaffold(body: MoreScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('You'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Set your name'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Kiran');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Kiran'), findsOneWidget);
      expect((await prefsRepo.load()).profileName, 'Kiran');
    },
  );

  testWidgets(
    'First launch shows onboarding -> profile saves name & flag; returning launch opens Home directly',
    (tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);
      final prefsRepo = InMemoryAppPrefsRepository(
        initial: const AppPrefs(onboardingCompleted: false),
      );

      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
            appearanceRepositoryProvider.overrideWithValue(
              InMemoryAppearanceRepository(),
            ),
            initialOnboardingCompletedProvider.overrideWithValue(false),
            initialProfileNameProvider.overrideWithValue(''),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(initialLocation: '/onboarding'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Record in seconds'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Make it yours'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Riya');
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.text('Riya'), findsOneWidget);
      final persisted = await prefsRepo.load();
      expect(persisted.profileName, 'Riya');
      expect(persisted.onboardingCompleted, isTrue);

      // Simulate returning launch using loaded prefs -> opens Home straight away.
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
            appearanceRepositoryProvider.overrideWithValue(
              InMemoryAppearanceRepository(),
            ),
            initialOnboardingCompletedProvider.overrideWithValue(
              persisted.onboardingCompleted,
            ),
            initialProfileNameProvider.overrideWithValue(persisted.profileName),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Record in seconds'), findsNothing);
      expect(find.text('Riya'), findsOneWidget);
    },
  );
}
