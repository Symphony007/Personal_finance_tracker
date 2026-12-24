import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_keyword_hint_repository.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/transaction_filters.dart';
import 'package:koshya/data/repositories/transaction_repository.dart';
import 'package:koshya/data/repositories/transaction_search.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

/// Drift-backed transactional implementation of [TransactionRepository].
///
/// Intentionally exposes no hard-delete method (HLD D15).
class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final KoshyaDatabase _db;

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) async {
    final effectiveRejectedId = rejectedCategoryId ?? draft.rejectedCategoryId;
    return _db.transaction(() async {
      final accountRow = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(draft.accountId))).getSingleOrNull();

      final toAccountRow = draft.toAccountId == null
          ? null
          : await (_db.select(
              _db.accounts,
            )..where((t) => t.id.equals(draft.toAccountId!))).getSingleOrNull();

      final existingCatRow = draft.categoryId == null
          ? null
          : await (_db.select(
              _db.categories,
            )..where((t) => t.id.equals(draft.categoryId!))).getSingleOrNull();

      final refundTargetRow = draft.refundOfId == null
          ? null
          : await (_db.select(
              _db.transactions,
            )..where((t) => t.id.equals(draft.refundOfId!))).getSingleOrNull();

      final existingRefundTotal = draft.refundOfId == null
          ? Money.zero
          : await _sumConfirmedRefundsFor(
              draft.refundOfId!,
              excludeTransactionId: draft.id,
            );
      final existingExpenseRefundsTotal =
          (draft.id != null && draft.type == TransactionType.expense)
          ? await _sumConfirmedRefundsFor(draft.id!)
          : Money.zero;

      final errors = TransactionValidator.validateForSave(
        draft: draft,
        newCategoryName: newCategory?.name,
        account: accountRow == null ? null : accountFromRow(accountRow),
        toAccount: toAccountRow == null ? null : accountFromRow(toAccountRow),
        category: existingCatRow == null
            ? null
            : categoryFromRow(existingCatRow),
        refundTarget: refundTargetRow == null
            ? null
            : transactionFromRow(refundTargetRow),
        existingConfirmedRefundsTotal: existingRefundTotal,
        existingExpenseRefundsTotal: existingExpenseRefundsTotal,
      );

      if (errors.isNotEmpty) {
        return SaveTransactionFailure(
          errors,
          message: describeTransactionValidationError(errors.first),
        );
      }

      final now = _db.clock.nowUtc();
      final nowIso = now.toIso8601String();

      Category? resolvedCategory = existingCatRow == null
          ? null
          : categoryFromRow(existingCatRow);

      if (newCategory != null) {
        final requiredKind = requiredCategoryKindFor(draft.type)!;
        final trimmedName = newCategory.name.trim();
        final nameKey = normalizeCategoryNameKey(trimmedName);

        final existingByKey =
            await (_db.select(_db.categories)..where(
                  (t) =>
                      t.kind.equals(requiredKind.name) &
                      t.nameKey.equals(nameKey),
                ))
                .getSingleOrNull();

        if (existingByKey != null) {
          if (existingByKey.archivedAt != null) {
            await (_db.update(_db.categories)
                  ..where((t) => t.id.equals(existingByKey.id)))
                .write(const CategoriesCompanion(archivedAt: Value(null)));
            resolvedCategory = categoryFromRow(existingByKey)
                .copyWith(archivedAt: () => null);
          } else {
            resolvedCategory = categoryFromRow(existingByKey);
          }
        } else {
          final created = Category(
            id: _db.idGenerator.nextId(),
            kind: requiredKind,
            name: trimmedName,
            nameKey: nameKey,
            iconKey: newCategory.iconKey,
            createdAt: now,
          );
          await _db
              .into(_db.categories)
              .insert(
                CategoriesCompanion.insert(
                  id: created.id,
                  kind: created.kind.name,
                  name: created.name,
                  nameKey: created.nameKey,
                  iconKey: Value(created.iconKey),
                  createdAt: nowIso,
                ),
              );
          resolvedCategory = created;
        }
      }

      final existingTxRow = draft.id == null
          ? null
          : await (_db.select(
              _db.transactions,
            )..where((t) => t.id.equals(draft.id!))).getSingleOrNull();

      final txId = existingTxRow?.id ?? draft.id ?? _db.idGenerator.nextId();
      final createdAt = existingTxRow == null
          ? now
          : DateTime.parse(existingTxRow.createdAt).toUtc();
      final deletedAt = existingTxRow?.deletedAt == null
          ? null
          : DateTime.parse(existingTxRow!.deletedAt!).toUtc();
      final trimmedNote = draft.note.trim();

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
        note: trimmedNote,
        source: draft.source,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );

      final companion = TransactionsCompanion.insert(
        id: savedTx.id,
        type: savedTx.type.name,
        status: savedTx.status.name,
        amountPaise: savedTx.amount.paise,
        occurredOn: savedTx.occurredOn.toIsoString(),
        occurredTime: Value(savedTx.occurredTime?.toIsoString()),
        accountId: savedTx.accountId,
        toAccountId: Value(savedTx.toAccountId),
        categoryId: Value(savedTx.categoryId),
        refundOfId: Value(savedTx.refundOfId),
        note: Value(savedTx.note),
        source: savedTx.source.name,
        createdAt: savedTx.createdAt.toIso8601String(),
        updatedAt: savedTx.updatedAt.toIso8601String(),
        deletedAt: Value(savedTx.deletedAt?.toIso8601String()),
      );

      await _db.into(_db.transactions).insertOnConflictUpdate(companion);

      if (existingTxRow == null) {
        if (resolvedCategory != null || effectiveRejectedId != null) {
          final tokens = extractHintTokens(savedTx.note);
          if (tokens.isNotEmpty) {
            await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
              _db,
              categoryId: resolvedCategory?.id,
              tokens: tokens,
              rejectedCategoryId: effectiveRejectedId,
            );
          }
        }
      } else {
        final oldCategoryId = existingTxRow.categoryId;
        final categoryChanged = oldCategoryId != resolvedCategory?.id;
        if (categoryChanged) {
          if (oldCategoryId != null) {
            final oldTokens = extractHintTokens(existingTxRow.note);
            if (oldTokens.isNotEmpty) {
              await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
                _db,
                tokens: oldTokens,
                rejectedCategoryId: oldCategoryId,
              );
            }
          }
          if (resolvedCategory != null) {
            final newTokens = extractHintTokens(savedTx.note);
            if (newTokens.isNotEmpty) {
              await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
                _db,
                categoryId: resolvedCategory.id,
                tokens: newTokens,
              );
            }
          }
        } else if (effectiveRejectedId != null &&
            effectiveRejectedId != resolvedCategory?.id) {
          final tokens = extractHintTokens(savedTx.note);
          if (tokens.isNotEmpty) {
            await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
              _db,
              tokens: tokens,
              rejectedCategoryId: effectiveRejectedId,
            );
          }
        }
      }

      _db.beforeCommitHookForTesting?.call();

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
    final query = _buildFilteredQuery(filter);
    return query.watch().map(
      (rows) => List.unmodifiable(rows.map(transactionFromRow)),
    );
  }

  @override
  Stream<List<Transaction>> watchRecent({int limit = 10}) {
    final query = _buildFilteredQuery(const TransactionQueryFilter())
      ..limit(limit);
    return query.watch().map(
      (rows) => List.unmodifiable(rows.map(transactionFromRow)),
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
    final stmt = _db.select(_db.transactions);
    stmt.where((t) {
      Expression<bool> pred = t.deletedAt.isNull();
      if (query.confirmedOnly) {
        pred = pred & t.status.equals(TransactionStatus.confirmed.name);
      }
      if (query.maxAmountPaiseExclusive != null) {
        pred =
            pred &
            t.amountPaise.isSmallerThanValue(query.maxAmountPaiseExclusive!);
      }

      switch (query.kind) {
        case ActivityKindFilter.all:
          break;
        case ActivityKindFilter.spent:
          if (query.includeLinkedRefunds) {
            pred =
                pred &
                (t.type.equals(TransactionType.expense.name) |
                    t.type.equals(TransactionType.refund.name));
          } else {
            pred = pred & t.type.equals(TransactionType.expense.name);
          }
        case ActivityKindFilter.received:
          pred = pred & t.type.equals(TransactionType.income.name);
        case ActivityKindFilter.transfer:
          pred = pred & t.type.equals(TransactionType.transfer.name);
      }
      if (query.dateRange != null) {
        pred =
            pred &
            t.occurredOn.isBetweenValues(
              query.dateRange!.start.toIsoString(),
              query.dateRange!.end.toIsoString(),
            );
      }
      final resolveRefundCat =
          query.includeLinkedRefunds && query.kind == ActivityKindFilter.spent;
      switch (query.categoryFilter) {
        case AllCategoriesFilter():
          break;
        case NeedsCategoryFilter():
          if (resolveRefundCat) {
            final orig = _db.alias(_db.transactions, 'orig_tx_needs');
            final linkedCategorized = existsQuery(
              _db.selectOnly(orig)
                ..addColumns([orig.id])
                ..where(
                  orig.id.equalsExp(t.refundOfId) & orig.categoryId.isNotNull(),
                ),
            );
            pred =
                pred &
                t.categoryId.isNull() &
                (t.type.equals(TransactionType.refund.name).not() |
                    linkedCategorized.not());
          } else {
            pred = pred & t.categoryId.isNull();
          }
        case SpecificCategoryFilter(:final categoryId):
          if (resolveRefundCat) {
            final orig = _db.alias(_db.transactions, 'orig_tx_cat');
            final linkedMatchesCategory = existsQuery(
              _db.selectOnly(orig)
                ..addColumns([orig.id])
                ..where(
                  orig.id.equalsExp(t.refundOfId) &
                      orig.categoryId.equals(categoryId),
                ),
            );
            pred =
                pred &
                (t.categoryId.equals(categoryId) |
                    (t.type.equals(TransactionType.refund.name) &
                        t.categoryId.isNull() &
                        linkedMatchesCategory));
          } else {
            pred = pred & t.categoryId.equals(categoryId);
          }
      }

      final normalizedQuery = normalizeActivitySearchQuery(query.searchText);
      if (normalizedQuery.isNotEmpty) {
        final pattern = _likePattern(normalizedQuery);
        final noteMatch = t.note.lower().like(pattern, escapeChar: r'\');
        final categoryNameMatch = existsQuery(
          _db.selectOnly(_db.categories)
            ..addColumns([_db.categories.id])
            ..where(
              _db.categories.id.equalsExp(t.categoryId) &
                  _db.categories.name.lower().like(pattern, escapeChar: r'\'),
            ),
        );
        var searchPred = noteMatch | categoryNameMatch;

        final amountToken = extractAmountSearchToken(normalizedQuery);
        if (amountToken != null) {
          final amountPattern = _likePattern(amountToken);
          final amountMatch = const CustomExpression<String>(
            "CASE WHEN transactions.amount_paise % 100 = 0 "
            "THEN CAST(transactions.amount_paise / 100 AS TEXT) "
            "ELSE CAST(transactions.amount_paise / 100 AS TEXT) || '.' || "
            "substr('00' || (transactions.amount_paise % 100), -2) END",
          ).like(amountPattern, escapeChar: r'\');
          searchPred = searchPred | amountMatch;
        }
        pred = pred & searchPred;
      }

      return pred;
    });

    stmt.orderBy([
      (t) => OrderingTerm.desc(t.occurredOn),
      (t) => OrderingTerm(
        expression: t.occurredTime,
        mode: OrderingMode.desc,
        nulls: NullsOrder.last,
      ),
      (t) => OrderingTerm.desc(t.createdAt),
      (t) => OrderingTerm.desc(t.id),
    ]);
    stmt.limit(limit + 1);

    return stmt.watch().map((rows) {
      final hasMore = rows.length > limit;
      final pageRows = hasMore ? rows.take(limit) : rows;
      return ActivityPage(
        items: pageRows.map(transactionFromRow).toList(growable: false),
        hasMore: hasMore,
      );
    });
  }

  static String _likePattern(String raw) {
    final escaped = raw
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    return '%$escaped%';
  }

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _buildFilteredQuery(
    TransactionQueryFilter filter,
  ) {
    final query = _db.select(_db.transactions);
    query.where((t) {
      Expression<bool> pred = const Constant(true);

      if (!filter.includeDeleted) {
        pred = pred & t.deletedAt.isNull();
      }
      if (filter.month != null) {
        final month = filter.month!;
        final start = LocalDate(month.year, month.month, 1).toIsoString();
        final end = LocalDate(
          month.year,
          month.month,
          LocalDate.daysInMonth(month.year, month.month),
        ).toIsoString();
        pred = pred & t.occurredOn.isBetweenValues(start, end);
      }
      if (filter.type != null) {
        pred = pred & t.type.equals(filter.type!.name);
      }
      switch (filter.categoryFilter) {
        case AllCategoriesFilter():
          break;
        case NeedsCategoryFilter():
          pred = pred & t.categoryId.isNull();
        case SpecificCategoryFilter(:final categoryId):
          pred = pred & t.categoryId.equals(categoryId);
      }

      final search = filter.searchQuery?.trim().toLowerCase() ?? '';
      if (search.isNotEmpty) {
        final escaped = search
            .replaceAll(r'\', r'\\')
            .replaceAll('%', r'\%')
            .replaceAll('_', r'\_');
        final pattern = '%$escaped%';
        final noteMatch = t.note.lower().like(pattern, escapeChar: r'\');
        final categoryNameMatch = existsQuery(
          _db.selectOnly(_db.categories)
            ..addColumns([_db.categories.id])
            ..where(
              _db.categories.id.equalsExp(t.categoryId) &
                  _db.categories.name.lower().like(pattern, escapeChar: r'\'),
            ),
        );
        pred = pred & (noteMatch | categoryNameMatch);
      }

      return pred;
    });

    query.orderBy([
      (t) => OrderingTerm.desc(t.occurredOn),
      (t) => OrderingTerm.desc(t.occurredTime),
      (t) => OrderingTerm.desc(t.createdAt),
      (t) => OrderingTerm.desc(t.id),
    ]);
    return query;
  }

  @override
  Future<Transaction?> getById(String id, {bool includeDeleted = false}) async {
    final query = _db.select(_db.transactions)
      ..where((t) {
        final byId = t.id.equals(id);
        return includeDeleted ? byId : (byId & t.deletedAt.isNull());
      });
    final row = await query.getSingleOrNull();
    return row == null ? null : transactionFromRow(row);
  }

  @override
  Future<TransactionActionResult> softDelete(String id) async {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return _notFound();
      final tx = transactionFromRow(row);
      if (tx.isDeleted) return TransactionActionSuccess(tx);
      if (tx.type == TransactionType.expense &&
          await _hasActiveRefundsFor(tx.id)) {
        const err =
            TransactionValidationError.cannotDeleteExpenseWithActiveRefunds;
        return TransactionActionFailure([
          err,
        ], message: describeTransactionValidationError(err));
      }

      final now = _db.clock.nowUtc();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          updatedAt: Value(now.toIso8601String()),
          deletedAt: Value(now.toIso8601String()),
        ),
      );
      return TransactionActionSuccess(
        tx.copyWith(updatedAt: now, deletedAt: () => now),
      );
    });
  }

  @override
  Future<TransactionActionResult> undoDelete(String id) async {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.transactions,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null) return _notFound();
      final tx = transactionFromRow(row);
      if (!tx.isDeleted) return TransactionActionSuccess(tx);

      if (tx.type == TransactionType.refund && tx.isConfirmed) {
        final limitError = await _checkRefundStillAllowed(tx);
        if (limitError != null) {
          return TransactionActionFailure([
            limitError,
          ], message: describeTransactionValidationError(limitError));
        }
      }

      final now = _db.clock.nowUtc();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          updatedAt: Value(now.toIso8601String()),
          deletedAt: const Value(null),
        ),
      );
      return TransactionActionSuccess(
        tx.copyWith(updatedAt: now, deletedAt: () => null),
      );
    });
  }

  @override
  Future<TransactionActionResult> markVoided(String id) async {
    return _db.transaction(() async {
      final row =
          await (_db.select(_db.transactions)
                ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
              .getSingleOrNull();
      if (row == null) return _notFound();
      final tx = transactionFromRow(row);
      if (tx.isVoided) return TransactionActionSuccess(tx);
      if (tx.type == TransactionType.expense &&
          await _hasActiveRefundsFor(tx.id)) {
        const err =
            TransactionValidationError.cannotVoidExpenseWithActiveRefunds;
        return TransactionActionFailure([
          err,
        ], message: describeTransactionValidationError(err));
      }

      final now = _db.clock.nowUtc();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          status: Value(TransactionStatus.voided.name),
          updatedAt: Value(now.toIso8601String()),
        ),
      );
      if (tx.categoryId != null) {
        final tokens = extractHintTokens(tx.note);
        if (tokens.isNotEmpty) {
          await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
            _db,
            tokens: tokens,
            rejectedCategoryId: tx.categoryId,
          );
        }
      }
      return TransactionActionSuccess(
        tx.copyWith(status: TransactionStatus.voided, updatedAt: now),
      );
    });
  }

  @override
  Future<TransactionActionResult> unmarkVoided(String id) async {
    return _db.transaction(() async {
      final row =
          await (_db.select(_db.transactions)
                ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
              .getSingleOrNull();
      if (row == null) return _notFound();
      final tx = transactionFromRow(row);
      if (tx.isConfirmed) return TransactionActionSuccess(tx);

      if (tx.type == TransactionType.refund) {
        final limitError = await _checkRefundStillAllowed(tx);
        if (limitError != null) {
          return TransactionActionFailure([
            limitError,
          ], message: describeTransactionValidationError(limitError));
        }
      }

      final now = _db.clock.nowUtc();
      await (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          status: Value(TransactionStatus.confirmed.name),
          updatedAt: Value(now.toIso8601String()),
        ),
      );
      if (tx.categoryId != null) {
        final tokens = extractHintTokens(tx.note);
        if (tokens.isNotEmpty) {
          await DriftKeywordHintRepository.applyHintUpdatesInTransaction(
            _db,
            categoryId: tx.categoryId,
            tokens: tokens,
          );
        }
      }
      return TransactionActionSuccess(
        tx.copyWith(status: TransactionStatus.confirmed, updatedAt: now),
      );
    });
  }

  Future<TransactionValidationError?> _checkRefundStillAllowed(
    Transaction refund,
  ) async {
    final targetId = refund.refundOfId;
    if (targetId == null) {
      return TransactionValidationError.refundRequiresExpenseReference;
    }
    final targetRow = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(targetId))).getSingleOrNull();
    if (targetRow == null) {
      return TransactionValidationError.refundTargetNotFound;
    }
    final target = transactionFromRow(targetRow);
    if (target.type != TransactionType.expense ||
        target.isDeleted ||
        target.isVoided) {
      return TransactionValidationError.refundTargetMustBeConfirmedExpense;
    }
    if (refund.occurredOn < target.occurredOn) {
      return TransactionValidationError.refundDateBeforeExpense;
    }
    final existingTotal = await _sumConfirmedRefundsFor(
      targetId,
      excludeTransactionId: refund.id,
    );
    if (existingTotal + refund.amount > target.amount) {
      return TransactionValidationError.refundSumExceedsOriginalExpense;
    }
    return null;
  }

  Future<bool> _hasActiveRefundsFor(String expenseId) async {
    final rows =
        await (_db.select(_db.transactions)
              ..where(
                (t) =>
                    t.type.equals(TransactionType.refund.name) &
                    t.refundOfId.equals(expenseId) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .get();
    return rows.isNotEmpty;
  }

  Future<Money> _sumConfirmedRefundsFor(
    String expenseId, {
    String? excludeTransactionId,
  }) async {
    final row = await _db
        .customSelect(
          '''
          SELECT COALESCE(SUM(amount_paise), 0) AS total_paise
          FROM transactions
          WHERE type = 'refund'
            AND status = 'confirmed'
            AND deleted_at IS NULL
            AND refund_of_id = ?
            AND id != ?
          ''',
          variables: [
            Variable.withString(expenseId),
            Variable.withString(excludeTransactionId ?? ''),
          ],
          readsFrom: {_db.transactions},
        )
        .getSingle();
    return Money.fromPaise(row.read<int>('total_paise'));
  }

  static TransactionActionFailure _notFound() => const TransactionActionFailure(
    [TransactionValidationError.transactionNotFound],
    message: 'Transaction not found.',
  );
}
