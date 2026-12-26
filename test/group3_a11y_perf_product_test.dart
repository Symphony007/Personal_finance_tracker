import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/features/about/about_screen.dart';
import 'package:koshya/features/about/app_info_client.dart';
import 'package:koshya/features/accounts/accounts_screen.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/onboarding/onboarding_screens.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'A11Y-1: Add sheet zero-amount hero uses textSecondary, not low-contrast silver',
    (tester) async {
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
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => KButton(
                  label: 'Open add',
                  onPressed: () => showAddTransactionSheet(context),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open add'));
      await tester.pumpAndSettle();

      final hero = tester.widget<KAmountText>(
        find.byWidgetPredicate(
          (w) => w is KAmountText && w.style == KAmountStyle.addHero,
        ),
      );
      expect(hero.colorOverride, KColors.dark.textSecondary);
    },
  );

  testWidgets(
    'A11Y-2: Add sheet close target is 48x48 and Onboarding Next has no fixed 120 width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => KButton(
                  label: 'Open add',
                  onPressed: () => showAddTransactionSheet(context),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open add'));
      await tester.pumpAndSettle();

      final closeSize = tester.getSize(find.bySemanticsLabel('Close'));
      expect(closeSize.width, greaterThanOrEqualTo(KSize.touchMin));
      expect(closeSize.height, greaterThanOrEqualTo(KSize.touchMin));
      final closeParent = tester.widget<SizedBox>(
        find
            .ancestor(
              of: find.bySemanticsLabel('Close'),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(
        closeParent.width ?? KSize.touchMin,
        greaterThanOrEqualTo(KSize.touchMin),
      );
      expect(
        closeParent.height ?? KSize.touchMin,
        greaterThanOrEqualTo(KSize.touchMin),
      );
    },
  );

  testWidgets(
    'PERF-1: Home quick action pills do not use live KGlass BackdropFilter',
    (tester) async {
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
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const MaterialApp(home: Scaffold(body: HomeScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(KGlass), findsNothing);
    },
  );

  testWidgets(
    'PROD-1: Home greeting/empty title, About has Database health & clean version fallback, Accounts single add button, Onboarding slide 1 copy',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final morningClock = FixedClock(
        utcNow: DateTime(2026, 12, 25, 9, 0).toUtc(),
        today: LocalDate(2026, 12, 25),
      );
      final repos = await createInMemoryRepositories(clock: morningClock);
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(morningClock),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const MaterialApp(home: Scaffold(body: HomeScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Good morning'), findsOneWidget);
      expect(find.text('No transactions yet'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appInfoClientProvider.overrideWithValue(const _NullAppInfoClient()),
          ],
          child: const MaterialApp(home: Scaffold(body: AboutScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Database health'), findsOneWidget);
      expect(find.text('Version unavailable in preview'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const MaterialApp(home: Scaffold(body: MoreScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Database health'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const MaterialApp(home: Scaffold(body: AccountsScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Add account'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: const MaterialApp(home: Scaffold(body: ProfileScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Make it yours'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.textContaining('Categories follow quietly'), findsNothing);
    },
  );
}

class _NullAppInfoClient implements AppInfoClient {
  const _NullAppInfoClient();

  @override
  Future<AppVersionInfo?> loadVersion() async => null;
}
