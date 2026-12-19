import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Debug-only helper that deletes `koshya_debug.sqlite` (refusing any other
/// file name) and recreates an empty encrypted debug database.
Future<void> deleteDebugDatabaseFiles(File dbFile) async {
  if (p.basename(dbFile.path) != kDebugDatabaseFileName) {
    throw StateError(
      'Refused: Reset debug database only allows $kDebugDatabaseFileName.',
    );
  }
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final target = File('${dbFile.path}$suffix');
    if (await target.exists()) {
      await target.delete();
    }
  }
}

/// Debug-only helper that inserts [count] synthetic expense rows in a single
/// transaction, strictly refusing unless the file is `koshya_debug.sqlite`.
Future<int> insertBulkTestRows({
  required KoshyaDatabase db,
  required String databasePath,
  required Account account,
  int count = 20000,
}) async {
  if (p.basename(databasePath) != kDebugDatabaseFileName) {
    throw StateError(
      'Refused: Bulk test rows only allowed on $kDebugDatabaseFileName.',
    );
  }

  final stopwatch = Stopwatch()..start();
  final now = db.clock.nowUtc();
  final nowIso = now.toIso8601String();
  final today = db.clock.today();

  await db.transaction(() async {
    const chunkSize = 2000;
    for (var offset = 0; offset < count; offset += chunkSize) {
      final end = (offset + chunkSize < count) ? offset + chunkSize : count;
      await db.batch((b) {
        final rows = <TransactionsCompanion>[];
        for (var i = offset; i < end; i++) {
          final dayOffset = i % 90;
          final date = today.addDays(-dayOffset).toIsoString();
          rows.add(
            TransactionsCompanion.insert(
              id: db.idGenerator.nextId(),
              type: TransactionType.expense.name,
              status: TransactionStatus.confirmed.name,
              amountPaise: ((i % 500) + 10) * 100,
              occurredOn: date,
              occurredTime: Value(
                '${(8 + (i % 12)).toString().padLeft(2, '0')}:'
                '${(i % 60).toString().padLeft(2, '0')}',
              ),
              accountId: account.id,
              note: Value('Bulk row #${i + 1}'),
              source: TransactionSource.manual.name,
              createdAt: nowIso,
              updatedAt: nowIso,
            ),
          );
        }
        b.insertAll(db.transactions, rows);
      });
    }
  });

  stopwatch.stop();
  return stopwatch.elapsedMilliseconds;
}

/// Development-only screen for verifying encrypted Drift database behaviour on
/// a physical Android device (`kDebugMode` only).
class DatabaseCheckScreen extends ConsumerStatefulWidget {
  const DatabaseCheckScreen({
    super.key,
    required this.database,
    required this.onResetDebugDatabase,
  });

  final KoshyaDatabase database;
  final Future<void> Function() onResetDebugDatabase;

  @override
  ConsumerState<DatabaseCheckScreen> createState() =>
      _DatabaseCheckScreenState();
}

class _DatabaseCheckScreenState extends ConsumerState<DatabaseCheckScreen> {
  bool _busy = false;
  int _sampleCounter = 0;
  String? _statusMessage;
  int? _lastWatchRecentMs;
  late Stream<int> _txCountStream;
  late Stream<List<Transaction>> _recentStream;

  @override
  void initState() {
    super.initState();
    _bindStreams();
  }

  @override
  void didUpdateWidget(covariant DatabaseCheckScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.database != widget.database) {
      _bindStreams();
    }
  }

  void _bindStreams() {
    _txCountStream = widget.database
        .customSelect(
          'SELECT COUNT(*) AS c FROM transactions WHERE deleted_at IS NULL',
          readsFrom: {widget.database.transactions},
        )
        .watchSingle()
        .map((row) => row.read<int>('c'));
    _recentStream = ref
        .read(transactionRepositoryProvider)
        .watchRecent(limit: 20);
  }

  Future<void> _addSampleExpense() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusMessage = null;
    });

    try {
      final accounts = await ref
          .read(accountRepositoryProvider)
          .ensureDefaults();
      final upi = accounts.firstWhere(
        (a) => a.kind == AccountKind.upi,
        orElse: () => accounts.first,
      );
      _sampleCounter++;
      const samples = [
        (note: 'Masala chai & snack', category: 'Coffee & Chai', paise: 4500),
        (note: 'Metro card topup', category: 'Transport', paise: 15000),
        (note: 'Daily vegetables', category: 'Groceries', paise: 24500),
        (note: 'Lunch thali', category: 'Food & Dining', paise: 18000),
      ];
      final sample = samples[(_sampleCounter - 1) % samples.length];
      final clock = ref.read(clockProvider);
      final nowLocal = DateTime.now();

      final result = await ref
          .read(transactionRepositoryProvider)
          .saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromPaise(sample.paise),
              occurredOn: clock.today(),
              occurredTime: LocalTime(nowLocal.hour, nowLocal.minute),
              accountId: upi.id,
              note: '${sample.note} #$_sampleCounter',
            ),
            newCategory: NewCategoryInput(name: sample.category),
          );

      final sw = Stopwatch()..start();
      await ref
          .read(transactionRepositoryProvider)
          .watchRecent(limit: 20)
          .first;
      sw.stop();

      if (!mounted) return;
      setState(() {
        _busy = false;
        _lastWatchRecentMs = sw.elapsedMilliseconds;
        _statusMessage = switch (result) {
          SaveTransactionSuccess(:final transaction) =>
            'Saved ${transaction.amount.format()} via TransactionRepository.',
          SaveTransactionFailure(:final message) => message,
        };
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Failed to add sample expense: $e';
      });
    }
  }

  Future<void> _confirmAndAddBulkRows() async {
    if (_busy) return;
    final info = ref.read(databaseStatusProvider);
    final dbPath = info?.databasePath ?? '';
    if (p.basename(dbPath) != kDebugDatabaseFileName) {
      setState(() {
        _statusMessage =
            'Refused: bulk insert only allowed on $kDebugDatabaseFileName.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add 20,000 test rows?'),
        content: const Text(
          'This inserts 20,000 synthetic transactions into koshya_debug.sqlite '
          'to test query performance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Insert 20,000'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Inserting 20,000 rows…';
    });

    try {
      final accounts = await ref
          .read(accountRepositoryProvider)
          .ensureDefaults();
      final elapsedMs = await insertBulkTestRows(
        db: widget.database,
        databasePath: dbPath,
        account: accounts.first,
      );

      final sw = Stopwatch()..start();
      await ref
          .read(transactionRepositoryProvider)
          .watchRecent(limit: 20)
          .first;
      sw.stop();

      if (!mounted) return;
      setState(() {
        _busy = false;
        _lastWatchRecentMs = sw.elapsedMilliseconds;
        _statusMessage =
            'Inserted 20,000 rows in $elapsedMs ms · '
            'watchRecent(20) in ${sw.elapsedMilliseconds} ms';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Bulk insert refused/failed: $e';
      });
    }
  }

  Future<void> _confirmAndResetDebugDb() async {
    if (_busy) return;
    final info = ref.read(databaseStatusProvider);
    final dbPath = info?.databasePath ?? '';
    if (p.basename(dbPath) != kDebugDatabaseFileName) {
      setState(() {
        _statusMessage =
            'Refused: reset only allowed on $kDebugDatabaseFileName.';
      });
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset debug database?'),
        content: const Text(
          'This deletes koshya_debug.sqlite and recreates a clean encrypted '
          'debug database with default accounts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = 'Resetting debug database…';
    });

    try {
      await widget.onResetDebugDatabase();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sampleCounter = 0;
        _lastWatchRecentMs = null;
        _statusMessage = 'Recreated clean encrypted $kDebugDatabaseFileName.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Reset failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.kColors;
    final status = ref.watch(databaseStatusProvider);
    final accounts = ref.watch(accountsStreamProvider).value ?? const [];
    final categories = ref.watch(categoriesStreamProvider).value ?? const [];
    final fileName = status == null
        ? 'unknown'
        : p.basename(status.databasePath);

    return Scaffold(
      appBar: AppBar(title: const Text('Database check')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KSpace.xl),
          children: [
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Encrypted Drift database', style: KText.sectionTitle),
                  const SizedBox(height: KSpace.sm),
                  Text(
                    'Open time: ${status?.openElapsedMs ?? 0} ms',
                    style: KText.rowAmount,
                  ),
                  if (_lastWatchRecentMs != null) ...[
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'watchRecent(20): $_lastWatchRecentMs ms',
                      style: KText.secondary.copyWith(color: pal.ink),
                    ),
                  ],
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'Cipher: ${status?.activeCipher ?? kKoshyaCipherName}',
                    style: KText.secondary.copyWith(
                      color: pal.textSecondary,
                    ),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'File: $fileName',
                    style: KText.secondary.copyWith(
                      color: pal.textSecondary,
                    ),
                  ),
                  const SizedBox(height: KSpace.xs),
                  StreamBuilder<int>(
                    stream: _txCountStream,
                    builder: (context, snapshot) {
                      final txCount = snapshot.data ?? 0;
                      return Text(
                        'Counts: $txCount transactions · '
                        '${categories.length} categories · '
                        '${accounts.length} accounts',
                        style: KText.secondary.copyWith(
                          color: pal.textSecondary,
                        ),
                      );
                    },
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: KSpace.sm),
                    Text(
                      _statusMessage!,
                      style: KText.secondary.copyWith(color: pal.ink),
                    ),
                  ],
                  const SizedBox(height: KSpace.md),
                  Wrap(
                    spacing: KSpace.sm,
                    runSpacing: KSpace.sm,
                    children: [
                      KButton(
                        label: 'Add sample expense',
                        variant: KButtonVariant.primary,
                        leadingIcon: const Icon(LucideIcons300.plus),
                        onPressed: _busy ? null : _addSampleExpense,
                      ),
                      KButton(
                        label: 'Add 20,000 test rows',
                        variant: KButtonVariant.secondary,
                        onPressed: _busy ? null : _confirmAndAddBulkRows,
                      ),
                      KButton(
                        label: 'Reset debug database',
                        variant: KButtonVariant.destructive,
                        onPressed: _busy ? null : _confirmAndResetDebugDb,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: KSpace.lg),
            Text('Latest transactions (watchRecent 20)', style: KText.rowTitle),
            const SizedBox(height: KSpace.sm),
            StreamBuilder<List<Transaction>>(
              stream: _recentStream,
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const KCard(
                    child: KEmptyState(
                      icon: Icon(LucideIcons300.database),
                      title: 'No transactions yet',
                      message: 'Tap Add sample expense to persist through TransactionRepository.',
                    ),
                  );
                }
                return KCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        KListRow(
                          title: items[i].note.isEmpty
                              ? items[i].type.name
                              : items[i].note,
                          subtitle:
                              '${items[i].occurredOn.toIsoString()} · ${items[i].type.name}',
                          trailingAmount: items[i].amount.format(),
                          amountTone:
                              items[i].type == TransactionType.refund ||
                                  items[i].type == TransactionType.income
                              ? KAmountTone.received
                              : KAmountTone.spent,
                          showDivider: i < items.length - 1,
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
