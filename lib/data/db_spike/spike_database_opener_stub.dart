import 'dart:math';

import 'package:koshya/data/db_spike/spike_database_service.dart';
import 'package:koshya/data/db_spike/spike_key_store.dart';

/// Web/preview stub: native SQLite files are unavailable in the Chrome preview.
Future<SpikeOpenResult> openDefaultEncryptedSpikeDatabase({
  SpikeKeyStore? keyStore,
  Random? random,
}) {
  throw const SpikeDatabaseOpenException(
    message: 'Encrypted SQLite check runs on Android/native builds only.',
  );
}
