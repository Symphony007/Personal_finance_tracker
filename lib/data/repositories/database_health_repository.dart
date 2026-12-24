import 'package:koshya/domain/integrity/database_health.dart';

/// Read-only database health check contract so `main_preview.dart` and tests
/// run without importing SQLite / Drift.
abstract interface class DatabaseHealthChecker {
  Future<DatabaseHealthReport> runReadOnlyCheck();
}
