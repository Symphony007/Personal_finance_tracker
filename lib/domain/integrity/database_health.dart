/// Outcome of one read-only database health check.
enum HealthCheckStatus { ok, issue, skipped }

/// Single human-readable health check entry shown on the Database health screen.
class HealthCheckItem {
  const HealthCheckItem({
    required this.name,
    required this.status,
    required this.summary,
    this.details = const [],
  });

  final String name;
  final HealthCheckStatus status;
  final String summary;
  final List<String> details;
}

/// Complete read-only database health check snapshot (never modifies records).
class DatabaseHealthReport {
  const DatabaseHealthReport({
    required this.checkedAtUtc,
    required this.checks,
    required this.accountCount,
    required this.categoryCount,
    required this.transactionCount,
    this.activeCipher,
  });

  final DateTime checkedAtUtc;
  final List<HealthCheckItem> checks;
  final int accountCount;
  final int categoryCount;
  final int transactionCount;
  final String? activeCipher;

  int get issueCount =>
      checks.where((c) => c.status == HealthCheckStatus.issue).length;

  bool get isHealthy => issueCount == 0;
}
