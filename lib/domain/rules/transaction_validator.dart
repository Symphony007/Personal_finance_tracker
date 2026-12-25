import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Typed validation errors for transaction creation, editing, and restoration.
enum TransactionValidationError {
  amountMustBePositive,
  transferRequiresDifferentDestinationAccount,
  transferCannotHaveCategory,
  nonTransferCannotHaveDestinationAccount,
  refundRequiresExpenseReference,
  nonRefundCannotHaveRefundReference,
  accountNotFound,
  toAccountNotFound,
  categoryNotFound,
  categoryKindMismatch,
  newCategoryNameEmpty,
  cannotSelectAndCreateCategory,
  refundTargetNotFound,
  refundTargetMustBeConfirmedExpense,
  refundDateBeforeExpense,
  refundSumExceedsOriginalExpense,
  cannotDeleteExpenseWithActiveRefunds,
  cannotVoidExpenseWithActiveRefunds,
  cannotChangeExpenseTypeWithActiveRefunds,
  expenseDateAfterRefund,
  cannotRefundSelf,
  cannotEditDeletedTransaction,
  expenseAmountBelowRefundedTotal,
  transactionNotFound,
}

/// Human-readable message for a [TransactionValidationError].
String describeTransactionValidationError(TransactionValidationError error) {
  return switch (error) {
    TransactionValidationError.amountMustBePositive =>
      'Amount must be greater than zero.',
    TransactionValidationError.transferRequiresDifferentDestinationAccount =>
      'Choose a different destination account for a transfer.',
    TransactionValidationError.transferCannotHaveCategory =>
      'Transfers cannot have a category.',
    TransactionValidationError.nonTransferCannotHaveDestinationAccount =>
      'Only transfers can have a destination account.',
    TransactionValidationError.refundRequiresExpenseReference =>
      'A refund must link to an expense.',
    TransactionValidationError.nonRefundCannotHaveRefundReference =>
      'Only refunds can link to an expense.',
    TransactionValidationError.accountNotFound => 'Source account not found.',
    TransactionValidationError.toAccountNotFound =>
      'Destination account not found.',
    TransactionValidationError.categoryNotFound => 'Category not found.',
    TransactionValidationError.categoryKindMismatch =>
      'Category kind does not match this transaction type.',
    TransactionValidationError.newCategoryNameEmpty => 'Enter a category name.',
    TransactionValidationError.cannotSelectAndCreateCategory =>
      'Choose an existing category or enter a new one, not both.',
    TransactionValidationError.refundTargetNotFound =>
      'Original expense for this refund was not found.',
    TransactionValidationError.refundTargetMustBeConfirmedExpense =>
      'Refunds can only link to an active confirmed expense.',
    TransactionValidationError.refundDateBeforeExpense =>
      'Refund date cannot be before the original expense date.',
    TransactionValidationError.refundSumExceedsOriginalExpense =>
      'Total refunds cannot exceed the original expense amount.',
    TransactionValidationError.cannotDeleteExpenseWithActiveRefunds =>
      'Remove or delete its refunds before deleting this expense.',
    TransactionValidationError.cannotVoidExpenseWithActiveRefunds =>
      'Remove or delete its refunds before marking this expense as failed.',
    TransactionValidationError.cannotChangeExpenseTypeWithActiveRefunds =>
      'Remove or delete its refunds before changing this expense type.',
    TransactionValidationError.expenseDateAfterRefund =>
      'Expense date cannot be after any of its refunds.',
    TransactionValidationError.cannotRefundSelf =>
      'A refund cannot reference itself.',
    TransactionValidationError.cannotEditDeletedTransaction =>
      'Deleted transactions cannot be edited. Undo delete first.',
    TransactionValidationError.expenseAmountBelowRefundedTotal =>
      'Amount cannot be lower than the refunded total.',
    TransactionValidationError.transactionNotFound => 'Transaction not found.',
  };
}

/// Returns the category kind permitted for [type], or `null` when categories
/// are disallowed (`transfer`).
CategoryKind? requiredCategoryKindFor(TransactionType type) {
  return switch (type) {
    TransactionType.expense => CategoryKind.expense,
    TransactionType.refund => CategoryKind.expense,
    TransactionType.income => CategoryKind.income,
    TransactionType.transfer => null,
  };
}

/// Validates pure draft structure and (when provided by a repository) entity
/// references, category kinds, and refund limits.
abstract final class TransactionValidator {
  /// Validates invariants that do not depend on repository lookups.
  static List<TransactionValidationError> validateDraftShape(
    TransactionDraft draft, {
    String? newCategoryName,
  }) {
    final errors = <TransactionValidationError>[];

    if (draft.amount.paise <= 0) {
      errors.add(TransactionValidationError.amountMustBePositive);
    }

    if (draft.categoryId != null && newCategoryName != null) {
      errors.add(TransactionValidationError.cannotSelectAndCreateCategory);
    }

    if (newCategoryName != null &&
        normalizeCategoryNameKey(newCategoryName).isEmpty) {
      errors.add(TransactionValidationError.newCategoryNameEmpty);
    }

    switch (draft.type) {
      case TransactionType.transfer:
        if (draft.toAccountId == null ||
            draft.toAccountId!.trim().isEmpty ||
            draft.toAccountId == draft.accountId) {
          errors.add(
            TransactionValidationError
                .transferRequiresDifferentDestinationAccount,
          );
        }
        if (draft.categoryId != null || newCategoryName != null) {
          errors.add(TransactionValidationError.transferCannotHaveCategory);
        }
        if (draft.refundOfId != null) {
          errors.add(
            TransactionValidationError.nonRefundCannotHaveRefundReference,
          );
        }
      case TransactionType.refund:
        if (draft.toAccountId != null) {
          errors.add(
            TransactionValidationError.nonTransferCannotHaveDestinationAccount,
          );
        }
        if (draft.refundOfId == null || draft.refundOfId!.trim().isEmpty) {
          errors.add(TransactionValidationError.refundRequiresExpenseReference);
        }
      case TransactionType.expense:
      case TransactionType.income:
        if (draft.toAccountId != null) {
          errors.add(
            TransactionValidationError.nonTransferCannotHaveDestinationAccount,
          );
        }
        if (draft.refundOfId != null) {
          errors.add(
            TransactionValidationError.nonRefundCannotHaveRefundReference,
          );
        }
    }

    return List.unmodifiable(errors);
  }

  /// Validates full transactional invariants including resolved accounts,
  /// category kind compatibility, and refund-sum ceiling.
  static List<TransactionValidationError> validateForSave({
    required TransactionDraft draft,
    String? newCategoryName,
    required Account? account,
    Account? toAccount,
    Category? category,
    Transaction? refundTarget,
    Transaction? existingTransaction,
    bool hasActiveRefunds = false,
    LocalDate? earliestActiveRefundDate,
    Money existingConfirmedRefundsTotal = Money.zero,
    Money existingExpenseRefundsTotal = Money.zero,
  }) {
    final errors = <TransactionValidationError>[
      ...validateDraftShape(draft, newCategoryName: newCategoryName),
    ];

    if (existingTransaction != null && existingTransaction.isDeleted) {
      errors.add(TransactionValidationError.cannotEditDeletedTransaction);
    }

    if (draft.type == TransactionType.refund &&
        draft.id != null &&
        draft.refundOfId == draft.id) {
      errors.add(TransactionValidationError.cannotRefundSelf);
    }

    if (existingTransaction != null &&
        existingTransaction.type == TransactionType.expense &&
        hasActiveRefunds) {
      if (draft.type != TransactionType.expense) {
        errors.add(
          TransactionValidationError.cannotChangeExpenseTypeWithActiveRefunds,
        );
      }
      if (draft.status == TransactionStatus.voided) {
        errors.add(
          TransactionValidationError.cannotVoidExpenseWithActiveRefunds,
        );
      }
      if (earliestActiveRefundDate != null &&
          draft.occurredOn > earliestActiveRefundDate) {
        errors.add(TransactionValidationError.expenseDateAfterRefund);
      }
    }

    if (account == null) {
      errors.add(TransactionValidationError.accountNotFound);
    }

    if (draft.type == TransactionType.transfer &&
        draft.toAccountId != null &&
        draft.toAccountId != draft.accountId &&
        toAccount == null) {
      errors.add(TransactionValidationError.toAccountNotFound);
    }

    if (draft.categoryId != null) {
      if (category == null) {
        errors.add(TransactionValidationError.categoryNotFound);
      } else {
        final requiredKind = requiredCategoryKindFor(draft.type);
        if (requiredKind != null && category.kind != requiredKind) {
          errors.add(TransactionValidationError.categoryKindMismatch);
        }
      }
    }

    if (draft.type == TransactionType.expense &&
        draft.amount.paise > 0 &&
        draft.amount < existingExpenseRefundsTotal) {
      errors.add(TransactionValidationError.expenseAmountBelowRefundedTotal);
    }

    if (draft.type == TransactionType.refund && draft.refundOfId != null) {
      if (refundTarget == null) {
        errors.add(TransactionValidationError.refundTargetNotFound);
      } else if (refundTarget.type != TransactionType.expense ||
          refundTarget.isDeleted ||
          refundTarget.isVoided) {
        errors.add(
          TransactionValidationError.refundTargetMustBeConfirmedExpense,
        );
      } else {
        if (draft.occurredOn < refundTarget.occurredOn) {
          errors.add(TransactionValidationError.refundDateBeforeExpense);
        }
        if (draft.status == TransactionStatus.confirmed &&
            draft.amount.paise > 0) {
          final nextRefundTotal = existingConfirmedRefundsTotal + draft.amount;
          if (nextRefundTotal > refundTarget.amount) {
            errors.add(
              TransactionValidationError.refundSumExceedsOriginalExpense,
            );
          }
        }
      }
    }

    return List.unmodifiable(errors.toSet());
  }
}
