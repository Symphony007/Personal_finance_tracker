import 'dart:async';

import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';

/// Shared atomic reactive backing store for in-memory repositories.
class InMemoryDataStore {
  InMemoryDataStore({Clock? clock, IdGenerator? idGenerator})
    : clock = clock ?? const SystemClock(),
      idGenerator = idGenerator ?? RandomUuidGenerator();

  final Clock clock;
  final IdGenerator idGenerator;

  final Map<String, Account> accounts = {};
  final Map<String, Category> categories = {};
  final Map<String, Transaction> transactions = {};
  final Map<(String token, String categoryId), KeywordHint> keywordHints = {};

  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool _disposed = false;

  /// Test-only hook invoked right before committing an atomic operation so
  /// contract tests can verify full rollback on mid-transaction failure.
  void Function()? beforeCommitHookForTesting;

  Stream<T> watch<T>(T Function() compute) {
    return Stream<T>.multi((controller) {
      if (_disposed) {
        controller.close();
        return;
      }
      controller.add(compute());
      final sub = _changes.stream.listen((_) {
        if (!controller.isClosed) {
          controller.add(compute());
        }
      });
      controller.onCancel = sub.cancel;
    });
  }

  /// Runs [action] atomically over a full snapshot of the store, rolling back
  /// all collections if an unhandled exception occurs before commit.
  T runInTransaction<T>(T Function() action) {
    final accountBackup = Map<String, Account>.from(accounts);
    final categoryBackup = Map<String, Category>.from(categories);
    final txBackup = Map<String, Transaction>.from(transactions);
    final hintBackup = Map<(String, String), KeywordHint>.from(keywordHints);

    try {
      final result = action();
      beforeCommitHookForTesting?.call();
      if (!_disposed) {
        _changes.add(null);
      }
      return result;
    } catch (_) {
      accounts
        ..clear()
        ..addAll(accountBackup);
      categories
        ..clear()
        ..addAll(categoryBackup);
      transactions
        ..clear()
        ..addAll(txBackup);
      keywordHints
        ..clear()
        ..addAll(hintBackup);
      rethrow;
    }
  }

  void notifyChanged() {
    if (!_disposed) {
      _changes.add(null);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _changes.close();
  }
}
