import 'package:koshya/data/repositories/transaction_filters.dart';
import 'package:koshya/domain/models/models.dart';

/// Contract for atomic transaction persistence, querying, soft delete, and voiding.
///
/// Intentionally exposes no hard-delete method (HLD D15).
abstract class TransactionRepository {
  /// Atomically validates [draft], reuses or creates [newCategory] by
  /// normalized `nameKey`, saves the transaction, and updates keyword hints.
  ///
  /// When [rejectedCategoryId] (or [TransactionDraft.rejectedCategoryId]) is
  /// supplied, token hints for that rejected category are decremented by 1
  /// (removed at zero) inside the same atomic transaction.
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  });

  Stream<List<Transaction>> watchTransactions([
    TransactionQueryFilter filter = const TransactionQueryFilter(),
  ]);

  Stream<List<Transaction>> watchRecent({int limit = 10});

  /// Watches a newest-first, filtered, paged Activity snapshot up to [limit]
  /// active (non-deleted) rows plus whether additional matching rows exist.
  Stream<ActivityPage> watchActivity(ActivityQuery query, {required int limit});

  Future<Transaction?> getById(String id, {bool includeDeleted = false});

  Future<TransactionActionResult> softDelete(String id);

  Future<TransactionActionResult> undoDelete(String id);

  Future<TransactionActionResult> markVoided(String id);

  Future<TransactionActionResult> unmarkVoided(String id);
}
