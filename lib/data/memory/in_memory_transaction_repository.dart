import 'package:koshya/data/memory/in_memory_keyword_hint_repository.dart';
import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/transaction_filters.dart';
import 'package:koshya/data/repositories/transaction_repository.dart';
import 'package:koshya/data/repositories/transaction_search.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

/// In-memory implementation of [TransactionRepository] enforcing the exact same
/// transactional invariants as the Drift repository.
class InMemoryTransactionRepository implements TransactionRepository {
  InMemoryTransactionRepository(this._store);

  final InMemoryDataStore _store;

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) async {
    final effectiveRejectedId = rejectedCategoryId ?? draft.rejectedCategoryId;
    return _store.runInTransaction(() {
      final account = _store.accounts[draft.accountId];
      final toAccount = draft.toAccountId != null
          ? _store.accounts[draft.toAccountId!]
          : null;
      final existingCategory = draft.categoryId != null
          ? _store.categories[draft.categoryId!]
          : null;
      final refundTarget = draft.refundOfId != null
          ? _store.transactions[draft.refundOfId!]
          : null;

      final existingRefundTotal = draft.refundOfId != null
          ? _sumConfirmedRefundsFor(
              draft.refundOfId!,
              excludeTransactionId: draft.id,
            )
          : Money.zero;
      final existingExpenseRefundsTotal =
          (draft.id != null && draft.type == TransactionType.expense)
          ? _sumConfirmedRefundsFor(draft.id!)
          : Money.zero;

      final errors = TransactionValidator.validateForSave(
        draft: draft,
        newCategoryName: newCategory?.name,
        account: account,
        toAccount: toAccount,
        category: existingCategory,
        refundTarget: refundTarget,
        existingConfirmedRefundsTotal: existingRefundTotal,
        existingExpenseRefundsTotal: existingExpenseRefundsTotal,
      );

      if (errors.isNotEmpty) {
        return SaveTransactionFailure(
          errors,
          message: describeTransactionValidationError(errors.first),
        );
      }

      final now = _store.clock.nowUtc();

      // Resolve or create category strictly inside the same atomic unit.
      Category? resolvedCategory = existingCategory;
      if (newCategory != null) {
        final requiredKind = requiredCategoryKindFor(draft.type)!;
        final trimmedName = newCategory.name.trim();
        final nameKey = normalizeCategoryNameKey(trimmedName);

        final existingByKey = _findCategoryByKey(requiredKind, nameKey);
        if (existingByKey != null) {
          if (existingByKey.isArchived) {
            final restored = existingByKey.copyWith(archivedAt: () => null);
            _store.categories[restored.id] = restored;
            resolvedCategory = restored;
          } else {
            resolvedCategory = existingByKey;
          }
        } else {
          final created = Category(
            id: _store.idGenerator.nextId(),
            kind: requiredKind,
            name: trimmedName,
            nameKey: nameKey,
            iconKey: newCategory.iconKey,
            createdAt: now,
          );
          _store.categories[created.id] = created;
          resolvedCategory = created;
        }
      }

      final existingTx = draft.id != null
          ? _store.transactions[draft.id!]
          : null;
      final txId = existingTx?.id ?? draft.id ?? _store.idGenerator.nextId();

      final savedTx = Transaction(
        id: txId,
        type: draft.type,
        status: draft.status,
        amount: draft.amount,
        occurredOn: draft.occurredOn,
        occurredTime: draft.occurredTime,
        accountId: draft.accountId,
        toAccountId: draft.toAccountId,
        categoryId: resolvedCategory?.id,
        refundOfId: draft.refundOfId,
        note: draft.note.trim(),
        source: draft.source,
        createdAt: existingTx?.createdAt ?? now,
        updatedAt: now,
        deletedAt: existingTx?.deletedAt,
      );

      _store.transactions[savedTx.id] = savedTx;

      if (existingTx == null) {
        if (resolvedCategory != null || effectiveRejectedId != null) {
          final tokens = extractHintTokens(savedTx.note);
          if (tokens.isNotEmpty) {
            InMemoryKeywordHintRepository.applyHintUpdates(
              _store.keywordHints,
              categoryId: resolvedCategory?.id,
              tokens: tokens,
              rejectedCategoryId: effectiveRejectedId,
            );
          }
        }
      } else {
        final categoryChanged = existingTx.categoryId != resolvedCategory?.id;
        if (categoryChanged) {
          if (existingTx.categoryId != null) {
            final oldTokens = extractHintTokens(existingTx.note);
            if (oldTokens.isNotEmpty) {
              InMemoryKeywordHintRepository.applyHintUpdates(
                _store.keywordHints,
                tokens: oldTokens,
                rejectedCategoryId: existingTx.categoryId,
              );
            }
          }
          if (resolvedCategory != null) {
            final newTokens = extractHintTokens(savedTx.note);
            if (newTokens.isNotEmpty) {
              InMemoryKeywordHintRepository.applyHintUpdates(
                _store.keywordHints,
                categoryId: resolvedCategory.id,
                tokens: newTokens,
              );
            }
          }
        } else if (effectiveRejectedId != null &&
            effectiveRejectedId != resolvedCategory?.id) {
          final tokens = extractHintTokens(savedTx.note);
          if (tokens.isNotEmpty) {
            InMemoryKeywordHintRepository.applyHintUpdates(
              _store.keywordHints,
              tokens: tokens,
              rejectedCategoryId: effectiveRejectedId,
            );
          }
        }
      }

      return SaveTransactionSuccess(
        transaction: savedTx,
        resolvedCategory: resolvedCategory,
      );
    });
  }

  @override
  Stream<List<Transaction>> watchTransactions([
    TransactionQueryFilter filter = const TransactionQueryFilter(),
  ]) {
    return _store.watch(() {
      final query = filter.searchQuery?.trim().toLowerCase() ?? '';
      final list = _store.transactions.values.where((tx) {
        if (!filter.includeDeleted && tx.isDeleted) return false;
        if (filter.month != null && tx.occurredOn.yearMonth != filter.month) {
          return false;
        }
        if (filter.type != null && tx.type != filter.type) return false;
        switch (filter.categoryFilter) {
          case AllCategoriesFilter():
            break;
          case NeedsCategoryFilter():
            if (tx.categoryId != null) return false;
          case SpecificCategoryFilter(:final categoryId):
            if (tx.categoryId != categoryId) return false;
        }
        if (query.isNotEmpty) {
          final noteMatch = tx.note.toLowerCase().contains(query);
          final catName = tx.categoryId != null
              ? _store.categories[tx.categoryId!]?.name.toLowerCase() ?? ''
              : '';
          if (!noteMatch && !catName.contains(query)) return false;
        }
        return true;
      }).toList()..sort(_compareTransactionsNewestFirst);
      return List.unmodifiable(list);
    });
  }

  @override
  Stream<List<Transaction>> watchRecent({int limit = 10}) {
    return watchTransactions().map(
      (list) => List.unmodifiable(list.take(limit)),
    );
  }

  @override
  Stream<ActivityPage> watchActivity(
    ActivityQuery query, {
    required int limit,
  }) {
    if (limit < 1) {
      throw RangeError.range(limit, 1, null, 'limit');
    }
    return _store.watch(() {
      final normalizedQuery = normalizeActivitySearchQuery(query.searchText);
      final amountToken = extractAmountSearchToken(normalizedQuery);
      final matching = _store.transactions.values.where((tx) {
        if (tx.isDeleted) return false;
        if (query.confirmedOnly && !tx.isConfirmed) return false;
        if (query.maxAmountPaiseExclusive != null &&
            tx.amount.paise >= query.maxAmountPaiseExclusive!) {
          return false;
        }
        switch (query.kind) {
          case ActivityKindFilter.all:
            break;
          case ActivityKindFilter.spent:
            if (query.includeLinkedRefunds) {
              if (tx.type != TransactionType.expense &&
                  tx.type != TransactionType.refund) {
                return false;
              }
            } else if (tx.type != TransactionType.expense) {
              return false;
            }
          case ActivityKindFilter.received:
            if (tx.type != TransactionType.income) return false;
          case ActivityKindFilter.transfer:
            if (tx.type != TransactionType.transfer) return false;
        }
        if (query.dateRange != null &&
            !query.dateRange!.contains(tx.occurredOn)) {
          return false;
        }
        final resolvedCategoryId =
            (query.includeLinkedRefunds &&
                tx.type == TransactionType.refund &&
                tx.categoryId == null &&
                tx.refundOfId != null)
            ? _store.transactions[tx.refundOfId!]?.categoryId
            : tx.categoryId;
        switch (query.categoryFilter) {
          case AllCategoriesFilter():
            break;
          case NeedsCategoryFilter():
            if (resolvedCategoryId != null) return false;
          case SpecificCategoryFilter(:final categoryId):
            if (resolvedCategoryId != categoryId) return false;
        }
        if (normalizedQuery.isNotEmpty) {
          final catName = resolvedCategoryId != null
              ? _store.categories[resolvedCategoryId]?.name
              : null;
          if (!matchesActivitySearch(
            tx: tx,
            categoryName: catName,
            normalizedQuery: normalizedQuery,
            amountToken: amountToken,
          )) {
            return false;
          }
        }
        return true;
      }).toList()..sort(_compareTransactionsNewestFirst);

      final hasMore = matching.length > limit;
      return ActivityPage(
        items: hasMore ? matching.sublist(0, limit) : matching,
        hasMore: hasMore,
      );
    });
  }

  @override
  Future<Transaction?> getById(String id, {bool includeDeleted = false}) async {
    final tx = _store.transactions[id];
    if (tx == null) return null;
    if (!includeDeleted && tx.isDeleted) return null;
    return tx;
  }

  @override
  Future<TransactionActionResult> softDelete(String id) async {
    return _store.runInTransaction(() {
      final tx = _store.transactions[id];
      if (tx == null) {
        return _notFound();
      }
      if (tx.isDeleted) {
        return TransactionActionSuccess(tx);
      }
      if (tx.type == TransactionType.expense && _hasActiveRefundsFor(tx.id)) {
        const err =
            TransactionValidationError.cannotDeleteExpenseWithActiveRefunds;
        return TransactionActionFailure([
          err,
        ], message: describeTransactionValidationError(err));
      }
      final now = _store.clock.nowUtc();
      final updated = tx.copyWith(updatedAt: now, deletedAt: () => now);
      _store.transactions[id] = updated;
      return TransactionActionSuccess(updated);
    });
  }

  @override
  Future<TransactionActionResult> undoDelete(String id) async {
    return _store.runInTransaction(() {
      final tx = _store.transactions[id];
      if (tx == null) {
        return _notFound();
      }
      if (!tx.isDeleted) {
        return TransactionActionSuccess(tx);
      }

      if (tx.type == TransactionType.refund && tx.isConfirmed) {
        final limitError = _checkRefundStillAllowed(tx);
        if (limitError != null) {
          return TransactionActionFailure([
            limitError,
          ], message: describeTransactionValidationError(limitError));
        }
      }

      final updated = tx.copyWith(
        updatedAt: _store.clock.nowUtc(),
        deletedAt: () => null,
      );
      _store.transactions[id] = updated;
      return TransactionActionSuccess(updated);
    });
  }

  @override
  Future<TransactionActionResult> markVoided(String id) async {
    return _store.runInTransaction(() {
      final tx = _store.transactions[id];
      if (tx == null || tx.isDeleted) {
        return _notFound();
      }
      if (tx.isVoided) {
        return TransactionActionSuccess(tx);
      }
      if (tx.type == TransactionType.expense && _hasActiveRefundsFor(tx.id)) {
        const err =
            TransactionValidationError.cannotVoidExpenseWithActiveRefunds;
        return TransactionActionFailure([
          err,
        ], message: describeTransactionValidationError(err));
      }
      final updated = tx.copyWith(
        status: TransactionStatus.voided,
        updatedAt: _store.clock.nowUtc(),
      );
      _store.transactions[id] = updated;
      if (tx.categoryId != null) {
        final tokens = extractHintTokens(tx.note);
        if (tokens.isNotEmpty) {
          InMemoryKeywordHintRepository.applyHintUpdates(
            _store.keywordHints,
            tokens: tokens,
            rejectedCategoryId: tx.categoryId,
          );
        }
      }
      return TransactionActionSuccess(updated);
    });
  }

  @override
  Future<TransactionActionResult> unmarkVoided(String id) async {
    return _store.runInTransaction(() {
      final tx = _store.transactions[id];
      if (tx == null || tx.isDeleted) {
        return _notFound();
      }
      if (tx.isConfirmed) {
        return TransactionActionSuccess(tx);
      }

      if (tx.type == TransactionType.refund) {
        final limitError = _checkRefundStillAllowed(tx);
        if (limitError != null) {
          return TransactionActionFailure([
            limitError,
          ], message: describeTransactionValidationError(limitError));
        }
      }

      final updated = tx.copyWith(
        status: TransactionStatus.confirmed,
        updatedAt: _store.clock.nowUtc(),
      );
      _store.transactions[id] = updated;
      if (tx.categoryId != null) {
        final tokens = extractHintTokens(tx.note);
        if (tokens.isNotEmpty) {
          InMemoryKeywordHintRepository.applyHintUpdates(
            _store.keywordHints,
            categoryId: tx.categoryId,
            tokens: tokens,
          );
        }
      }
      return TransactionActionSuccess(updated);
    });
  }

  TransactionValidationError? _checkRefundStillAllowed(Transaction refund) {
    final targetId = refund.refundOfId;
    if (targetId == null) {
      return TransactionValidationError.refundRequiresExpenseReference;
    }
    final target = _store.transactions[targetId];
    if (target == null) {
      return TransactionValidationError.refundTargetNotFound;
    }
    if (target.type != TransactionType.expense ||
        target.isDeleted ||
        target.isVoided) {
      return TransactionValidationError.refundTargetMustBeConfirmedExpense;
    }
    if (refund.occurredOn < target.occurredOn) {
      return TransactionValidationError.refundDateBeforeExpense;
    }
    final existingTotal = _sumConfirmedRefundsFor(
      targetId,
      excludeTransactionId: refund.id,
    );
    if (existingTotal + refund.amount > target.amount) {
      return TransactionValidationError.refundSumExceedsOriginalExpense;
    }
    return null;
  }

  Category? _findCategoryByKey(CategoryKind kind, String nameKey) {
    for (final cat in _store.categories.values) {
      if (cat.kind == kind && cat.nameKey == nameKey) {
        return cat;
      }
    }
    return null;
  }

  bool _hasActiveRefundsFor(String expenseId) {
    return _store.transactions.values.any(
      (tx) =>
          !tx.isDeleted &&
          tx.type == TransactionType.refund &&
          tx.refundOfId == expenseId,
    );
  }

  Money _sumConfirmedRefundsFor(
    String expenseId, {
    String? excludeTransactionId,
  }) {
    var total = Money.zero;
    for (final tx in _store.transactions.values) {
      if (tx.id == excludeTransactionId) continue;
      if (tx.isDeleted || !tx.isConfirmed) continue;
      if (tx.type == TransactionType.refund && tx.refundOfId == expenseId) {
        total = total + tx.amount;
      }
    }
    return total;
  }

  static int _compareTransactionsNewestFirst(Transaction a, Transaction b) {
    final dateCmp = b.occurredOn.compareTo(a.occurredOn);
    if (dateCmp != 0) return dateCmp;

    final aTime = a.occurredTime;
    final bTime = b.occurredTime;
    if (aTime != null && bTime != null) {
      final timeCmp = bTime.compareTo(aTime);
      if (timeCmp != 0) return timeCmp;
    } else if (aTime != null) {
      return -1;
    } else if (bTime != null) {
      return 1;
    }

    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;
    return b.id.compareTo(a.id);
  }

  static TransactionActionFailure _notFound() => const TransactionActionFailure(
    [TransactionValidationError.transactionNotFound],
    message: 'Transaction not found.',
  );
}
