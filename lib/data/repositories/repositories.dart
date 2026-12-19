import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/data/repositories/keyword_hint_repository.dart';
import 'package:koshya/data/repositories/transaction_repository.dart';

export 'account_repository.dart';
export 'category_repository.dart';
export 'keyword_hint_repository.dart';
export 'transaction_filters.dart';
export 'transaction_repository.dart';
export 'transaction_search.dart';

/// Coordinated set of repositories sharing the same backing store.
class KoshyaRepositories {
  const KoshyaRepositories({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.keywordHints,
    required this.dispose,
  });

  final AccountRepository accounts;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final KeywordHintRepository keywordHints;
  final Future<void> Function() dispose;
}
