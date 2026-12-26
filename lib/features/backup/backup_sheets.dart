import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Formats a UTC backup timestamp as a short local date (e.g. `23 Dec 2026`).
String formatBackupDate(DateTime utcTimestamp) {
  final local = utcTimestamp.toLocal();
  final date = LocalDate.fromDateTime(local);
  return '${date.day} ${monthShortName(date.month)} ${date.year}';
}

/// Formats an elapsed duration in seconds with 1 decimal (e.g. `0.8s`).
String _formatElapsedSeconds(int elapsedMs) {
  final tenths = (elapsedMs + 50) ~/ 100;
  return '${tenths ~/ 10}.${tenths % 10}s';
}

/// Runs the full encrypted export flow:
/// passphrase confirmation → Argon2id + AES-256-GCM off UI thread → OS save
/// dialog (`Koshya-YYYY-MM-DD.koshya`, zero unencrypted temp file).
Future<void> showExportBackupFlow(BuildContext context, WidgetRef ref) async {
  if (ref.read(isSampleModeProvider)) {
    KToast.show(context, message: kSampleModeDisabledMessage);
    return;
  }
  final backupService = ref.read(backupServiceProvider);
  final filePicker = ref.read(backupFilePickerProvider);

  final artifact = await showKoshyaSheet<ExportBackupArtifact>(
    context,
    builder: (_) => _ExportBackupSheet(backupService: backupService),
  );
  if (artifact == null || !context.mounted) return;

  final bool saved;
  try {
    saved = await ref
        .read(appLockControllerProvider.notifier)
        .runWithLockSuspended(
          () => filePicker.saveEncryptedFile(
            fileName: artifact.fileName,
            bytes: artifact.bytes,
          ),
        );
  } catch (_) {
    if (!context.mounted) return;
    KToast.show(context, message: 'Could not save backup file.');
    return;
  }

  if (!context.mounted) return;
  if (!saved) {
    return;
  }

  await ref
      .read(lastBackupAtProvider.notifier)
      .recordSuccess(artifact.exportedAt);
  if (!context.mounted) return;
  KToast.show(
    context,
    message: 'Backup saved (${_formatElapsedSeconds(artifact.elapsedMs)})',
  );
}

/// Runs the full encrypted restore flow:
/// pick `.koshya` file → passphrase + full validation → summary & replace
/// confirmation → staging encrypted DB + integrity checks + atomic swap.
Future<bool> showRestoreBackupFlow(
  BuildContext context,
  WidgetRef ref, {
  bool fromOnboarding = false,
}) async {
  if (ref.read(isSampleModeProvider)) {
    KToast.show(context, message: kSampleModeDisabledMessage);
    return false;
  }
  final backupService = ref.read(backupServiceProvider);
  final filePicker = ref.read(backupFilePickerProvider);

  final Uint8List? pickedBytes;
  try {
    pickedBytes = await ref
        .read(appLockControllerProvider.notifier)
        .runWithLockSuspended(filePicker.pickEncryptedFile);
  } catch (_) {
    if (context.mounted) {
      KToast.show(context, message: 'Could not open backup file.');
    }
    return false;
  }
  if (pickedBytes == null || !context.mounted) return false;
  final bytes = pickedBytes;

  // Fail fast on non-backup or newer-version files before prompting passphrase.
  final envCheck = parseBackupEnvelope(bytes);
  if (envCheck case BackupOperationFailure(:final message)) {
    KToast.show(context, message: message);
    return false;
  }

  final prepared = await showKoshyaSheet<PreparedRestore>(
    context,
    builder: (_) =>
        _RestorePassphraseSheet(fileBytes: bytes, backupService: backupService),
  );
  if (prepared == null || !context.mounted) return false;

  final applied = await showKoshyaSheet<BackupOperationResult<void>>(
    context,
    builder: (_) => _RestoreConfirmSheet(
      summary: prepared.summary,
      elapsedMs: prepared.elapsedMs,
      fromOnboarding: fromOnboarding,
      onConfirm: () => backupService.applyRestore(prepared),
    ),
  );
  if (applied == null || !context.mounted) return false;
  if (applied is BackupOperationFailure<void>) {
    KToast.show(context, message: applied.message);
    return false;
  }
  KToast.show(context, message: 'Backup restored');
  return true;
}

class _ExportBackupSheet extends StatefulWidget {
  const _ExportBackupSheet({required this.backupService});

  final BackupService backupService;

  @override
  State<_ExportBackupSheet> createState() => _ExportBackupSheetState();
}

class _ExportBackupSheetState extends State<_ExportBackupSheet> {
  final TextEditingController _firstController = TextEditingController();
  final TextEditingController _secondController = TextEditingController();
  String? _errorMessage;
  bool _busy = false;

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final p1 = _firstController.text;
    final p2 = _secondController.text;
    if (p1.length < kMinBackupPassphraseLength) {
      setState(() {
        _errorMessage = 'Passphrase must be at least 8 characters.';
      });
      return;
    }
    if (p1 != p2) {
      setState(() {
        _errorMessage = 'Passphrases do not match.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _busy = true;
    });
    final res = await widget.backupService.createEncryptedBackup(
      passphrase: p1,
    );
    if (!mounted) return;
    switch (res) {
      case BackupOperationSuccess<ExportBackupArtifact>(:final value):
        Navigator.of(context).pop(value);
      case BackupOperationFailure<ExportBackupArtifact>(:final message):
        setState(() {
          _busy = false;
          _errorMessage = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsetsBottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Export encrypted backup',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: KStroke.thin),
                      child: KIcon(
                        'shield',
                        size: KSpace.lg,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(width: KSpace.sm),
                    Expanded(
                      child: Text(
                        'If you lose this passphrase, your backup cannot be recovered. It is never stored on this phone.',
                        style: KText.secondary.copyWith(color: p.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.lg),
                KTextField(
                  label: 'Passphrase',
                  hintText: 'At least 8 characters',
                  controller: _firstController,
                  enabled: !_busy,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Confirm passphrase',
                  hintText: 'Enter passphrase again',
                  controller: _secondController,
                  enabled: !_busy,
                  obscureText: true,
                  errorText: _errorMessage,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: _busy ? 'Encrypting...' : 'Export backup',
                  fullWidth: true,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestorePassphraseSheet extends StatefulWidget {
  const _RestorePassphraseSheet({
    required this.fileBytes,
    required this.backupService,
  });

  final Uint8List fileBytes;
  final BackupService backupService;

  @override
  State<_RestorePassphraseSheet> createState() =>
      _RestorePassphraseSheetState();
}

class _RestorePassphraseSheetState extends State<_RestorePassphraseSheet> {
  final TextEditingController _controller = TextEditingController();
  String? _errorMessage;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final passphrase = _controller.text;
    if (passphrase.isEmpty) {
      setState(() => _errorMessage = 'Enter your backup passphrase.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _busy = true;
    });
    final res = await widget.backupService.prepareRestore(
      fileBytes: widget.fileBytes,
      passphrase: passphrase,
    );
    if (!mounted) return;
    switch (res) {
      case BackupOperationSuccess<PreparedRestore>(:final value):
        Navigator.of(context).pop(value);
      case BackupOperationFailure<PreparedRestore>(:final message):
        setState(() {
          _busy = false;
          _errorMessage = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsetsBottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Unlock backup',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.sm),
                Text(
                  'Enter the passphrase used when this backup was created.',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.lg),
                KTextField(
                  label: 'Passphrase',
                  hintText: 'Backup passphrase',
                  controller: _controller,
                  enabled: !_busy,
                  obscureText: true,
                  errorText: _errorMessage,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: _busy ? 'Verifying...' : 'Verify backup',
                  fullWidth: true,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestoreConfirmSheet extends StatefulWidget {
  const _RestoreConfirmSheet({
    required this.summary,
    required this.elapsedMs,
    required this.fromOnboarding,
    required this.onConfirm,
  });

  final BackupSummary summary;
  final int elapsedMs;
  final bool fromOnboarding;
  final Future<BackupOperationResult<void>> Function() onConfirm;

  @override
  State<_RestoreConfirmSheet> createState() => _RestoreConfirmSheetState();
}

class _RestoreConfirmSheetState extends State<_RestoreConfirmSheet> {
  bool _busy = false;

  String _dateRangeText() {
    final start = widget.summary.earliestDate;
    final end = widget.summary.latestDate;
    if (start == null || end == null) return 'No transactions';
    String fmt(LocalDate d) => '${d.day} ${monthShortName(d.month)} ${d.year}';
    return start == end ? fmt(start) : '${fmt(start)} \u2013 ${fmt(end)}';
  }

  Future<void> _apply() async {
    if (_busy) return;
    setState(() => _busy = true);
    BackupOperationResult<void> result;
    try {
      result = await widget.onConfirm();
    } catch (error) {
      result = BackupOperationFailure<void>(
        BackupErrorKind.ioFailed,
        describeStorageWriteError(
          error,
          fallback: 'Restore failed. Your existing data was left untouched.',
        ),
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final summary = widget.summary;
    final elapsedMs = widget.elapsedMs;
    final fromOnboarding = widget.fromOnboarding;
    return PopScope(
      canPop: !_busy,
      child: KSheet(
        onClose: () {
          if (!_busy) Navigator.of(context).pop(null);
        },
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              KSpace.xl,
              KSpace.xs,
              KSpace.xl,
              KSpace.xxl,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Restore this backup?',
                      style: KText.sectionTitle.copyWith(color: p.ink),
                    ),
                  ),
                  const SizedBox(height: KSpace.sm),
                  Text(
                    fromOnboarding
                        ? 'This will load all records from the backup onto this phone.'
                        : 'Restoring replaces all current data on this phone. Your existing records will be overwritten once you confirm.',
                    style: KText.body.copyWith(
                      color: fromOnboarding ? p.textSecondary : p.destructive,
                    ),
                  ),
                  const SizedBox(height: KSpace.lg),
                  _SummaryRow(
                    label: 'Accounts',
                    value: '${summary.accountCount}',
                  ),
                  _SummaryRow(
                    label: 'Categories',
                    value: '${summary.categoryCount}',
                  ),
                  _SummaryRow(
                    label: 'Transactions',
                    value:
                        '${summary.transactionCount} (${summary.activeTransactionCount} active, ${summary.deletedTransactionCount} deleted, ${summary.voidedTransactionCount} voided)',
                  ),
                  _SummaryRow(label: 'Date range', value: _dateRangeText()),
                  _SummaryRow(
                    label: 'Backup date',
                    value:
                        '${formatBackupDate(summary.exportedAt)} (${_formatElapsedSeconds(elapsedMs)})',
                    showDivider: false,
                  ),
                  const SizedBox(height: KSpace.xl),
                  Row(
                    children: [
                      Expanded(
                        child: KButton(
                          label: 'Cancel',
                          variant: KButtonVariant.secondary,
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(null),
                        ),
                      ),
                      const SizedBox(width: KSpace.md),
                      Expanded(
                        child: KButton(
                          label: _busy
                              ? 'Restoring...'
                              : (fromOnboarding
                                    ? 'Restore'
                                    : 'Replace & restore'),
                          variant: fromOnboarding
                              ? KButtonVariant.primary
                              : KButtonVariant.destructive,
                          onPressed: _busy ? null : _apply,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(color: p.hairline, width: KStroke.thin),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KText.secondary.copyWith(color: p.textSecondary)),
          const SizedBox(width: KSpace.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: KText.secondary.copyWith(
                color: p.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
