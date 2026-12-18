import 'package:koshya/domain/models/local_date.dart';

/// Abstraction over wall-clock timestamps (UTC) and local calendar dates.
abstract interface class Clock {
  DateTime nowUtc();

  LocalDate today();
}

/// Real device clock backed by [DateTime.now].
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  LocalDate today() => LocalDate.fromDateTime(DateTime.now());
}

/// Deterministic clock for tests and seeded demo presets.
class FixedClock implements Clock {
  FixedClock({required DateTime utcNow, LocalDate? today})
    : _utcNow = utcNow.isUtc ? utcNow : utcNow.toUtc(),
      _today = today ?? LocalDate.fromDateTime(utcNow.toLocal());

  final DateTime _utcNow;
  final LocalDate _today;

  @override
  DateTime nowUtc() => _utcNow;

  @override
  LocalDate today() => _today;
}
