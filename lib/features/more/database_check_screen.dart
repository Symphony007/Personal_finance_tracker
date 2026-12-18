import 'dart:async';

import 'package:koshya/data/db_spike/spike_database.dart';
import 'package:koshya/data/db_spike/spike_database_service.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Development-only screen for verifying Phase 1 Step 5a encrypted Drift
/// persistence on a real Android device.
///
/// Reachable only in debug builds (`kDebugMode`) from More.
class DatabaseCheckScreen extends StatefulWidget {
  const DatabaseCheckScreen({super.key, this.opener});

  /// Optional custom opener for widget tests.
  final Future<SpikeOpenResult> Function()? opener;

  @override
  State<DatabaseCheckScreen> createState() => _DatabaseCheckScreenState();
}

class _DatabaseCheckScreenState extends State<DatabaseCheckScreen> {
  SpikeDatabase? _db;
  SpikeOpenResult? _openResult;
  List<SpikeItem> _rows = const [];
  bool _loading = true;
  bool _busy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_openDatabase());
  }

  @override
  void dispose() {
    final db = _db;
    _db = null;
    if (db != null) {
      unawaited(db.close());
    }
    super.dispose();
  }

  Future<void> _openDatabase() async {
    final oldDb = _db;
    _db = null;
    if (oldDb != null) {
      try {
        await oldDb.close();
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }

    try {
      final result =
          await (widget.opener ?? openDefaultEncryptedSpikeDatabase)();
      final entries = await result.database.readAllEntries();
      if (!mounted) {
        await result.database.close();
        return;
      }
      setState(() {
        _db = result.database;
        _openResult = result;
        _rows = entries;
        _loading = false;
        _errorMessage = null;
      });
    } on SpikeDatabaseOpenException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Cannot open your data';
      });
    }
  }

  Future<void> _addRow() async {
    final db = _db;
    if (db == null || _busy) return;
    setState(() => _busy = true);
    try {
      final now = DateTime.now().toIso8601String();
      final nextNumber = _rows.length + 1;
      await db.addEntry('Spike item #$nextNumber', now);
      final entries = await db.readAllEntries();
      if (!mounted) return;
      setState(() {
        _rows = entries;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMessage = 'Cannot open your data';
      });
    }
  }

  Future<void> _readRows() async {
    final db = _db;
    if (db == null || _busy) return;
    setState(() => _busy = true);
    try {
      final entries = await db.readAllEntries();
      if (!mounted) return;
      setState(() {
        _rows = entries;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errorMessage = 'Cannot open your data';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final openResult = _openResult;
    final hasDb = _db != null && _errorMessage == null;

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
                  Text(
                    _loading
                        ? 'Opening encrypted database…'
                        : (_errorMessage ?? 'Encrypted database ready'),
                    style: KText.sectionTitle.copyWith(
                      color: _errorMessage != null
                          ? KColors.destructive
                          : KColors.ink,
                    ),
                  ),
                  const SizedBox(height: KSpace.sm),
                  if (openResult != null) ...[
                    Text(
                      'Open time: ${openResult.openElapsedMs} ms',
                      style: KText.rowAmount,
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'Cipher: ${openResult.activeCipher}',
                      style: KText.secondary.copyWith(
                        color: KColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'Key: ${openResult.keyFormatDescription}',
                      style: KText.secondary.copyWith(
                        color: KColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'Rows: ${_rows.length}',
                      style: KText.secondary.copyWith(
                        color: KColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'File: ${openResult.databasePath}',
                      style: KText.caption.copyWith(
                        color: KColors.textSecondary,
                      ),
                    ),
                  ] else if (!_loading && _errorMessage != null) ...[
                    Text(
                      'Existing data was left untouched.',
                      style: KText.secondary.copyWith(
                        color: KColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: KSpace.md),
                  Wrap(
                    spacing: KSpace.sm,
                    runSpacing: KSpace.sm,
                    children: [
                      KButton(
                        label: 'Add row',
                        variant: KButtonVariant.primary,
                        leadingIcon: const Icon(LucideIcons300.plus),
                        onPressed: hasDb && !_busy ? _addRow : null,
                      ),
                      KButton(
                        label: 'Read rows',
                        variant: KButtonVariant.secondary,
                        leadingIcon: const Icon(LucideIcons300.refreshCw),
                        onPressed: hasDb && !_busy ? _readRows : null,
                      ),
                      KButton(
                        label: 'Reopen DB',
                        variant: KButtonVariant.ghost,
                        onPressed: !_loading && !_busy ? _openDatabase : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: KSpace.lg),
            if (_rows.isEmpty && !_loading && _errorMessage == null)
              const KCard(
                child: KEmptyState(
                  icon: Icon(LucideIcons300.database),
                  title: 'No rows yet',
                  message: 'Tap Add row to write an encrypted record.',
                ),
              )
            else if (_rows.isNotEmpty)
              KCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < _rows.length; i++)
                      KListRow(
                        title: '#${_rows[i].id} · ${_rows[i].textContent}',
                        subtitle: _rows[i].createdAt,
                        showDivider: i < _rows.length - 1,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
