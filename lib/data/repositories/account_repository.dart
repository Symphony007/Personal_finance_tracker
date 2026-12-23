import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Typed validation errors returned by account management operations.
enum AccountErrorKind {
  emptyName,
  duplicateName,
  notFound,
  cannotArchiveLastActive,
  cannotDeleteWithRecords,
}

/// Result returned by account create/update/archive/delete methods.
sealed class AccountActionResult {
  const AccountActionResult();

  bool get isSuccess => this is AccountActionSuccess;
}

final class AccountActionSuccess extends AccountActionResult {
  const AccountActionSuccess(this.account);

  final Account? account;
}

final class AccountActionFailure extends AccountActionResult {
  const AccountActionFailure(this.kind, this.message);

  final AccountErrorKind kind;
  final String message;
}

/// Contract for reading, bootstrapping, and managing accounts (Cash & UPI).
abstract class AccountRepository {
  Stream<List<Account>> watchAccounts({bool includeArchived = false});

  Future<Account?> getById(String id);

  /// Idempotently ensures default "Cash" and "UPI" accounts exist (HLD D11).
  Future<List<Account>> ensureDefaults();

  /// Creates a new active account of kind `cash` or `upi`.
  Future<AccountActionResult> createAccount({
    required String name,
    required AccountKind kind,
    required Money openingBalance,
  });

  /// Renames an account and/or updates its opening balance (kind stays fixed).
  Future<AccountActionResult> updateAccount({
    required String id,
    required String name,
    required Money openingBalance,
  });

  /// Archives an account while keeping all history. Refuses to archive the last
  /// remaining active account.
  Future<AccountActionResult> archiveAccount(String id);

  /// Restores an archived account back to active status.
  Future<AccountActionResult> unarchiveAccount(String id);

  /// Deletes an account ONLY when zero transaction rows reference it (as source
  /// or destination, including soft-deleted and voided rows) and at least one
  /// active account would remain.
  Future<AccountActionResult> deleteAccountIfUnused(String id);
}
