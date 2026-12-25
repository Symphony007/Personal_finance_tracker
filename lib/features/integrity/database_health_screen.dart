import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_health_checker.dart';
import 'package:koshya/data/repositories/database_health_repository.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Overridden in `lib/main.dart` with `DriftDatabaseHealthChecker`.
/// Defaults to `InMemoryDatabaseHealthChecker` so preview & tests never import
/// Drift or SQLite.
final databaseHealthCheckerProvider = Provider<DatabaseHealthChecker>((ref) {
  return InMemoryDatabaseHealthChecker(
    accounts: ref.watch(accountRepositoryProvider),
    categories: ref.watch(categoryRepositoryProvider),
    transactions: ref.watch(transactionRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
});

/// Read-only Database health screen (`More -> Privacy & data -> Database health`).
///
/// Never repairs or deletes records automatically.
class DatabaseHealthScreen extends ConsumerStatefulWidget {
  const DatabaseHealthScreen({super.key});

  @override
  ConsumerState<DatabaseHealthScreen> createState() =>
      _DatabaseHealthScreenState();
}

class _DatabaseHealthScreenState extends ConsumerState<DatabaseHealthScreen> {
  DatabaseHealthReport? _report;
  String? _error;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_runCheck());
    });
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  Future<void> _runCheck() async {
    if (_running) return;
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(databaseHealthCheckerProvider)
          .runReadOnlyCheck();
      if (!mounted) return;
      setState(() {
        _report = report;
        _running = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = 'Could not finish the health check. Nothing was changed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final report = _report;
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'Database health', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.sm),
          Text(
            'This check is read-only. Koshya never repairs or deletes records automatically.',
            style: KText.body.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xxl),
          if (_running && report == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: KSpace.xl),
              child: Text(
                'Checking your data…',
                style: KText.input.copyWith(color: p.textSecondary),
              ),
            )
          else if (_error != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KIcon('x', size: KSpace.xl, color: p.destructive),
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Text(
                    _error!,
                    style: KText.body.copyWith(color: p.destructive),
                  ),
                ),
              ],
            )
          else if (report != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                KIcon(
                  report.isHealthy ? 'check' : 'x',
                  size: KSpace.xl,
                  color: report.isHealthy ? p.received : p.destructive,
                ),
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      report.isHealthy
                          ? 'All checks passed'
                          : '${report.issueCount} issue${report.issueCount == 1 ? '' : 's'} found',
                      style: KText.sectionTitle.copyWith(color: p.ink),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'Checked ${report.accountCount} accounts, '
              '${report.categoryCount} categories, and '
              '${report.transactionCount} transactions.',
              style: KText.secondary.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: KSpace.xl),
            KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.card),
              padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < report.checks.length; i++) ...[
                    _HealthCheckRow(item: report.checks[i]),
                    if (i < report.checks.length - 1)
                      Divider(
                        height: KStroke.thin,
                        thickness: KStroke.thin,
                        color: p.hairline,
                      ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: KSpace.xxl),
          KButton(
            label: _running ? 'Checking…' : 'Run check again',
            variant: KButtonVariant.secondary,
            fullWidth: true,
            onPressed: _running ? null : () => unawaited(_runCheck()),
          ),
        ],
      ),
    );
  }
}

class _HealthCheckRow extends StatelessWidget {
  const _HealthCheckRow({required this.item});

  final HealthCheckItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final (iconName, iconColor, statusWord) = switch (item.status) {
      HealthCheckStatus.ok => ('check', p.received, 'OK'),
      HealthCheckStatus.issue => ('x', p.destructive, 'Issue'),
      HealthCheckStatus.skipped => ('more', p.textSecondary, 'Skipped'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: KStroke.thin),
            child: KIcon(iconName, size: KSpace.lg, color: iconColor),
          ),
          const SizedBox(width: KSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: KSpace.sm,
                  runSpacing: KSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(item.name, style: KText.input.copyWith(color: p.ink)),
                    Text(
                      statusWord,
                      style: KText.caption.copyWith(color: iconColor),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.xs),
                Text(
                  item.summary,
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                for (final detail in item.details) ...[
                  const SizedBox(height: KSpace.xs),
                  Text(
                    '· $detail',
                    style: KText.caption.copyWith(color: p.destructive),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
