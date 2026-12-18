import 'package:koshya/data/memory/in_memory_account_repository.dart';
import 'package:koshya/data/memory/in_memory_category_repository.dart';
import 'package:koshya/data/memory/in_memory_keyword_hint_repository.dart';
import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/memory/in_memory_transaction_repository.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';

/// Builds a coordinated in-memory [KoshyaRepositories] set with [ensureDefaults]
/// already applied.
Future<KoshyaRepositories> createInMemoryRepositories({
  Clock? clock,
  IdGenerator? idGenerator,
  InMemoryDataStore? existingStore,
}) async {
  final store =
      existingStore ??
      InMemoryDataStore(clock: clock, idGenerator: idGenerator);
  final accounts = InMemoryAccountRepository(store);
  final categories = InMemoryCategoryRepository(store);
  final transactions = InMemoryTransactionRepository(store);
  final keywordHints = InMemoryKeywordHintRepository(store);
  await accounts.ensureDefaults();

  return KoshyaRepositories(
    accounts: accounts,
    categories: categories,
    transactions: transactions,
    keywordHints: keywordHints,
    dispose: store.dispose,
  );
}
