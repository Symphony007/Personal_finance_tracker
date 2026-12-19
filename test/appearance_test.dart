import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/local/file_appearance_repository.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'test_helpers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'InMemoryAppearanceRepository defaults to Dark and persists changes',
    () async {
      final repo = InMemoryAppearanceRepository();
      expect(await repo.load(), KAppearanceMode.dark);
      await repo.save(KAppearanceMode.light);
      expect(await repo.load(), KAppearanceMode.light);
      await repo.save(KAppearanceMode.system);
      expect(await repo.load(), KAppearanceMode.system);
    },
  );

  test('FileAppearanceRepository persists JSON, handles corruption, and preserves unknown keys', () async {
    final tempDir = Directory.systemTemp.createTempSync('koshya_prefs_test_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final repo = FileAppearanceRepository(
      directoryProvider: () async => tempDir,
    );
    expect(await repo.load(), KAppearanceMode.dark);

    await repo.save(KAppearanceMode.light);
    expect(await repo.load(), KAppearanceMode.light);

    final prefsFile = File(
      p.join(tempDir.path, FileAppearanceRepository.fileName),
    );
    expect(prefsFile.existsSync(), isTrue);
    await prefsFile.writeAsString('{"appearance":"light","other":42}');
    await repo.save(KAppearanceMode.system);
    final savedText = await prefsFile.readAsString();
    expect(savedText, contains('"other":42'));
    expect(await repo.load(), KAppearanceMode.system);

    await prefsFile.writeAsString('{broken-json');
    expect(await repo.load(), KAppearanceMode.dark);
    await repo.save(KAppearanceMode.light);
    expect(await repo.load(), KAppearanceMode.light);
  });

  testWidgets(
    'More Appearance picker switches theme live and persists to repo',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);
      await repos.accounts.ensureDefaults();
      final appearanceRepo = InMemoryAppearanceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appearanceRepositoryProvider.overrideWithValue(appearanceRepo),
            initialAppearanceProvider.overrideWithValue(KAppearanceMode.dark),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Default theme is Dark.
      final materialAppDark = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialAppDark.themeMode, ThemeMode.dark);

      // Navigate to More -> Appearance -> Light.
      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('More'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      final materialAppLight = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialAppLight.themeMode, ThemeMode.light);
      expect(await appearanceRepo.load(), KAppearanceMode.light);

      // Switch to System.
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();

      final materialAppSystem = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialAppSystem.themeMode, ThemeMode.system);
      expect(await appearanceRepo.load(), KAppearanceMode.system);
      expect(
        KPalette.of(tester.element(find.text('More').first)),
        isA<KPalette>(),
      );
    },
  );
}
