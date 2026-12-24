import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/app_licenses.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/features/about/app_info_client.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  test(
    'bundled Geist and Instrument Serif OFL licences register cleanly',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      resetKoshyaLicensesGuardForTesting();
      registerKoshyaLicenses();

      final entries = await LicenseRegistry.licenses.toList();
      final packages = entries.expand((e) => e.packages).toSet();
      expect(packages, contains('Geist'));
      expect(packages, contains('Instrument Serif'));

      final geistText = entries
          .firstWhere((e) => e.packages.contains('Geist'))
          .paragraphs
          .map((p) => p.text)
          .join('\n');
      final serifText = entries
          .firstWhere((e) => e.packages.contains('Instrument Serif'))
          .paragraphs
          .map((p) => p.text)
          .join('\n');
      expect(geistText, contains('SIL OPEN FONT LICENSE'));
      expect(serifText, contains('SIL OPEN FONT LICENSE'));
    },
  );

  testWidgets('More opens Privacy and About with real version and licences', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repos = await createInMemoryRepositories();
    addTearDown(repos.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          appInfoClientProvider.overrideWithValue(
            const FixedAppInfoClient(
              AppVersionInfo(version: '1.2.3', buildNumber: '42'),
            ),
          ),
          accountRepositoryProvider.overrideWithValue(repos.accounts),
          categoryRepositoryProvider.overrideWithValue(repos.categories),
          transactionRepositoryProvider.overrideWithValue(repos.transactions),
          keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
        ],
        child: const KoshyaApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();

    // Open Privacy from More (scroll clear of the floating tab bar).
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy & honest limits'));
    await tester.pumpAndSettle();
    expect(find.text('Stays on this phone'), findsOneWidget);
    expect(find.textContaining('SQLite3 Multiple Ciphers'), findsOneWidget);
    expect(find.textContaining('USE_BIOMETRIC'), findsOneWidget);
    expect(find.textContaining('cannot be recovered'), findsOneWidget);
    expect(find.textContaining('rooted or compromised'), findsOneWidget);
    expect(find.textContaining('permanently removes'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();

    // Open About from More (scroll clear of the floating tab bar).
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About Koshya'));
    await tester.pumpAndSettle();
    expect(find.text('Koshya'), findsOneWidget);
    expect(find.text('Version 1.2.3 · Build 42'), findsOneWidget);
    expect(find.textContaining('Kosha'), findsOneWidget);

    // Open-source licences opens Flutter's LicensePage.
    await tester.tap(find.text('Open-source licences'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets(
    'Privacy and About render cleanly at 200% text scale and onboarding has no Coming soon toggle',
    (WidgetTester tester) async {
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
              appInfoClientProvider.overrideWithValue(
                const NoopAppInfoClient(),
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
            child: const KoshyaApp(initialLocation: '/more/privacy'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Stays on this phone'), findsOneWidget);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2.0),
          ),
          child: ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              appInfoClientProvider.overrideWithValue(
                const NoopAppInfoClient(),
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
            child: const KoshyaApp(initialLocation: '/more/about'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Version unavailable in preview'), findsOneWidget);

      // Onboarding profile screen must no longer show "Coming soon".
      tester.view.physicalSize = const Size(393, 852);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(393, 852),
            textScaler: TextScaler.linear(1.0),
          ),
          child: ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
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
      expect(find.textContaining('Coming soon'), findsNothing);
      expect(find.textContaining('More → App lock'), findsOneWidget);
    },
  );
}
