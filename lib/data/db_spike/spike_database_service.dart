import 'package:koshya/data/db_spike/spike_database.dart';

export 'spike_database_opener_stub.dart'
    if (dart.library.io) 'spike_database_opener_io.dart';

/// Explicit SQLite3 Multiple Ciphers scheme used by Koshya.
///
/// `chacha20` is SQLite3 Multiple Ciphers' authenticated ChaCha20-Poly1305
/// cipher and supports raw 256-bit binary keys without slow KDF rounds.
const String kSpikeCipherName = 'chacha20';

/// Error surfaced whenever an existing encrypted database cannot be unlocked
/// (missing/unreadable key, wrong key, or non-cipher SQLite binary).
class SpikeDatabaseOpenException implements Exception {
  const SpikeDatabaseOpenException({
    this.message = 'Cannot open your data',
    this.cause,
  });

  final String message;
  final Object? cause;

  @override
  String toString() => 'SpikeDatabaseOpenException($message)';
}

/// Handle and telemetry for an opened spike database (contains no key material).
class SpikeOpenResult {
  const SpikeOpenResult({
    required this.database,
    required this.openElapsedMs,
    required this.defaultCipherDetected,
    required this.activeCipher,
    required this.keyFormatDescription,
    required this.databasePath,
  });

  final SpikeDatabase database;
  final int openElapsedMs;
  final String defaultCipherDetected;
  final String activeCipher;
  final String keyFormatDescription;
  final String databasePath;
}
