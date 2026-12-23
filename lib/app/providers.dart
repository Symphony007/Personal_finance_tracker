import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/data/assets/vocabulary_loader.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/memory/in_memory_backup_service.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/reporting/account_balances.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/domain/suggester/suggester.dart';

/// Wall-clock provider (overridable in tests and demo presets).
final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// UUID v4 generator provider (overridable in tests and demo presets).
final idGeneratorProvider = Provider<IdGenerator>(
  (ref) => RandomUuidGenerator(),
);

/// Account repository provider.
///
/// Overridden in the preview entry point with in-memory data. Kept as an
/// explicit placeholder in `lib/main.dart` until Drift wiring in Step 7b.
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => throw UnimplementedError(
    'AccountRepository is not wired yet; Drift implementation arrives in Step 7b.',
  ),
);

/// Category repository provider (placeholder until Step 7b).
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => throw UnimplementedError(
    'CategoryRepository is not wired yet; Drift implementation arrives in Step 7b.',
  ),
);

/// Transaction repository provider (placeholder until Step 7b).
final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => throw UnimplementedError(
    'TransactionRepository is not wired yet; Drift implementation arrives in Step 7b.',
  ),
);

/// Keyword-hint repository provider (placeholder until Step 7b).
final keywordHintRepositoryProvider = Provider<KeywordHintRepository>(
  (ref) => throw UnimplementedError(
    'KeywordHintRepository is not wired yet; Drift implementation arrives in Step 7b.',
  ),
);

/// Lightweight metadata about the currently opened database (contains no keys).
class DatabaseStatusInfo {
  const DatabaseStatusInfo({
    required this.openElapsedMs,
    required this.activeCipher,
    required this.databasePath,
  });

  final int openElapsedMs;
  final String activeCipher;
  final String databasePath;
}

/// Optional metadata exposed to debug-only diagnostics (`lib/dev/`).
final databaseStatusProvider = Provider<DatabaseStatusInfo?>((ref) => null);

/// Reactive stream of active accounts.
final accountsStreamProvider = StreamProvider<List<Account>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAccounts();
});

/// Reactive stream of all accounts (active and archived) for management UI.
final allAccountsStreamProvider = StreamProvider<List<Account>>((ref) {
  return ref
      .watch(accountRepositoryProvider)
      .watchAccounts(includeArchived: true);
});

/// Reactive stream of ALL transactions including soft-deleted and voided rows.
/// Used by `accountsOverviewProvider` so accounts whose only records are
/// soft-deleted or voided never offer unsafe deletion.
final allTransactionsIncludingDeletedProvider =
    StreamProvider<List<Transaction>>((ref) {
      return ref
          .watch(transactionRepositoryProvider)
          .watchTransactions(
            const TransactionQueryFilter(includeDeleted: true),
          );
    });

/// Computed account balances (integer paise only) via pure-Dart domain helper.
/// Balances exclude soft-deleted and voided rows, while `transactionCount`
/// includes all rows referencing an account to guard deletion accurately.
final accountsOverviewProvider = Provider<AccountsOverview>((ref) {
  final accounts =
      ref.watch(allAccountsStreamProvider).asData?.value ?? const <Account>[];
  final allTransactions =
      ref.watch(allTransactionsIncludingDeletedProvider).asData?.value ??
      ref.watch(transactionsStreamProvider).asData?.value ??
      const <Transaction>[];
  return computeAccountBalances(
    accounts: accounts,
    transactions: allTransactions,
  );
});

/// Active (non-deleted) refunds linked to [expenseId], newest first.
final linkedRefundsProvider = Provider.family<List<Transaction>, String>((
  ref,
  expenseId,
) {
  final txs =
      ref.watch(transactionsStreamProvider).asData?.value ??
      const <Transaction>[];
  return txs
      .where(
        (t) => t.type == TransactionType.refund && t.refundOfId == expenseId,
      )
      .toList(growable: false);
});

/// Reactive stream of non-archived categories.
final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchCategories();
});

/// Reactive usage-ordered non-archived categories for a given [CategoryKind].
final categoryUsageStreamProvider =
    StreamProvider.family<List<CategoryUsage>, CategoryKind>((ref, kind) {
      return ref
          .watch(categoryRepositoryProvider)
          .watchUsage(kind: kind, includeArchived: false);
    });

/// Reactive stream of active (non-deleted) transactions.
final transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(transactionRepositoryProvider).watchTransactions();
});

/// Reactive lookup for a single active (non-deleted) transaction by [id].
///
/// Uses [TransactionRepository.watchTransactions] so edits, soft deletes, and
/// Undo restores update the detail screen immediately without flashing
/// "Transaction not found" while loading.
final transactionByIdProvider = StreamProvider.family<Transaction?, String>((
  ref,
  id,
) {
  return ref.watch(transactionRepositoryProvider).watchTransactions().map((
    list,
  ) {
    for (final tx in list) {
      if (tx.id == id) return tx;
    }
    return null;
  });
});

/// Reactive stream of the most recent active transactions up to `limit`.
final recentTransactionsProvider =
    StreamProvider.family<List<Transaction>, int>((ref, limit) {
      return ref.watch(transactionRepositoryProvider).watchRecent(limit: limit);
    });

/// Built-in starter vocabulary loaded once from `assets/data/vocabulary.json`.
final vocabularyProvider = FutureProvider<Vocabulary>((ref) {
  return loadVocabularyFromAsset(rootBundle.loadString);
});

/// Configured pluggable category suggester (currently keyword-based).
final categorySuggesterProvider = FutureProvider<CategorySuggester>((
  ref,
) async {
  final vocabulary = await ref.watch(vocabularyProvider.future);
  return KeywordCategorySuggester(vocabulary);
});

/// Pre-loaded appearance preference (read before `runApp` to prevent flash).
final initialAppearanceProvider = Provider<KAppearanceMode>(
  (ref) => KAppearanceMode.dark,
);

/// Appearance persistence repository (overridden with file storage in `main.dart`).
final appearanceRepositoryProvider = Provider<AppearanceRepository>(
  (ref) => InMemoryAppearanceRepository(),
);

/// Riverpod controller holding the active [KAppearanceMode] (default Dark).
class AppearanceController extends Notifier<KAppearanceMode> {
  @override
  KAppearanceMode build() => ref.watch(initialAppearanceProvider);

  Future<void> setMode(KAppearanceMode mode) async {
    if (state == mode) return;
    state = mode;
    await ref.read(appearanceRepositoryProvider).save(mode);
  }
}

final appearanceControllerProvider =
    NotifierProvider<AppearanceController, KAppearanceMode>(
      AppearanceController.new,
    );

/// Pre-loaded onboarding completion flag (read before `runApp`).
final initialOnboardingCompletedProvider = Provider<bool>((ref) => true);

/// Local preferences repository (persists appearance, profile name, and
/// onboarding completion to `koshya_prefs.json` in `main.dart`).
final appPrefsRepositoryProvider = Provider<AppPrefsRepository>(
  (ref) => InMemoryAppPrefsRepository(),
);

/// Profile display name persisted via [appPrefsRepositoryProvider].
/// Empty on fresh real app -> "there" on Home, "You" on More.
class ProfileNameController extends Notifier<String> {
  @override
  String build() => ref.watch(initialProfileNameProvider);

  Future<void> setName(String value) async {
    final trimmed = value.trim();
    state = trimmed;
    await ref.read(appPrefsRepositoryProvider).saveProfileName(trimmed);
  }

  Future<void> completeOnboarding(String value) async {
    final trimmed = value.trim();
    state = trimmed;
    await ref
        .read(appPrefsRepositoryProvider)
        .markOnboardingCompleted(profileName: trimmed);
  }
}

final initialProfileNameProvider = Provider<String>((ref) => '');

final profileNameProvider = NotifierProvider<ProfileNameController, String>(
  ProfileNameController.new,
);

/// Pre-loaded timestamp of the last successful encrypted backup.
final initialLastBackupAtProvider = Provider<DateTime?>((ref) => null);

class LastBackupAtController extends Notifier<DateTime?> {
  @override
  DateTime? build() => ref.watch(initialLastBackupAtProvider);

  Future<void> recordSuccess(DateTime timestampUtc) async {
    final utc = timestampUtc.toUtc();
    state = utc;
    await ref.read(appPrefsRepositoryProvider).saveLastBackupAt(utc);
  }
}

final lastBackupAtProvider =
    NotifierProvider<LastBackupAtController, DateTime?>(
      LastBackupAtController.new,
    );

/// Encrypted backup service provider (overridden with Drift in `main.dart`).
final backupServiceProvider = Provider<BackupService>(
  (ref) => const InMemoryBackupService(),
);

/// OS document picker wrapper (overridden with `file_picker` in `main.dart`).
final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => InMemoryBackupFilePicker(),
);

/// Preview-only pending item model used by the Review inbox screen until
/// Phase 6 detection lands. Real app starts with an empty list (never seeded).
class ReviewPreviewItem {
  const ReviewPreviewItem({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.sourceLabel,
    required this.suggestedCategory,
  });

  final int id;
  final String title;
  final int amountPaise;
  final String sourceLabel;
  final String suggestedCategory;
}

final initialPendingReviewItemsProvider = Provider<List<ReviewPreviewItem>>(
  (ref) => const [],
);

class PendingReviewController extends Notifier<List<ReviewPreviewItem>> {
  @override
  List<ReviewPreviewItem> build() => List<ReviewPreviewItem>.from(
    ref.watch(initialPendingReviewItemsProvider),
  );

  void dismiss(int id) {
    state = [
      for (final item in state)
        if (item.id != id) item,
    ];
  }
}

final pendingReviewItemsProvider =
    NotifierProvider<PendingReviewController, List<ReviewPreviewItem>>(
      PendingReviewController.new,
    );

/// Shared selected month state between Home and Insights tabs.
class SelectedMonthController extends Notifier<YearMonth> {
  @override
  YearMonth build() =>
      YearMonth.fromLocalDate(ref.watch(clockProvider).today());

  void setMonth(YearMonth month) => state = month;
}

final selectedMonthProvider =
    NotifierProvider<SelectedMonthController, YearMonth>(
      SelectedMonthController.new,
    );

/// Optional preview override for TSX reference Home/Insights chart parity.
/// `null` in the real app (always computes live from repository transactions).
class ReferenceMonthSeries {
  const ReferenceMonthSeries({
    required this.month,
    required this.dailySpentPaise,
    required this.dailyReceivedPaise,
    required this.activeDay,
  });

  final YearMonth month;
  final List<int> dailySpentPaise;
  final List<int> dailyReceivedPaise;
  final int activeDay;
}

final referenceMonthSeriesProvider = Provider<List<ReferenceMonthSeries>?>(
  (ref) => null,
);

/// Memoized single-pass Insights snapshot derived from active transactions,
/// [selectedMonthProvider], and [clockProvider]. Avoids re-scanning thousands
/// of rows when tapping daily bars or switching Spent / Received.
final insightsSnapshotProvider = Provider<InsightsSnapshot>((ref) {
  final today = ref.watch(clockProvider).today();
  final selectedMonth = ref.watch(selectedMonthProvider);
  final txs =
      ref.watch(transactionsStreamProvider).asData?.value ??
      const <Transaction>[];
  final refSeries = ref.watch(referenceMonthSeriesProvider);
  final extraMonths = refSeries == null
      ? const <YearMonth>[]
      : [for (final s in refSeries) s.month];
  return buildInsightsSnapshot(
    transactions: txs,
    selectedMonth: selectedMonth,
    today: today,
    extraMonths: extraMonths,
  );
});
