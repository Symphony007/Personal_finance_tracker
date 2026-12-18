import 'package:koshya/domain/models/models.dart';

/// Contract for reading and bootstrapping accounts (Cash and UPI by default).
abstract class AccountRepository {
  Stream<List<Account>> watchAccounts({bool includeArchived = false});

  Future<Account?> getById(String id);

  /// Idempotently ensures default "Cash" and "UPI" accounts exist (HLD D11).
  Future<List<Account>> ensureDefaults();
}
