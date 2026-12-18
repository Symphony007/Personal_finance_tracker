import 'dart:math';

/// Generates unique string identifiers for domain records.
abstract interface class IdGenerator {
  String nextId();
}

/// Generates RFC 4122 version 4 UUIDs using [Random.secure] by default.
class RandomUuidGenerator implements IdGenerator {
  RandomUuidGenerator({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  @override
  String nextId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    // Version 4 (0100xxxx)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    // Variant RFC 4122 (10xxxxxx)
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int start, int end) {
      final buffer = StringBuffer();
      for (var i = start; i < end; i++) {
        buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
      }
      return buffer.toString();
    }

    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }
}

/// Sequential deterministic ID generator for unit and contract tests.
class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator({this.prefix = 'id'});

  final String prefix;
  int _counter = 0;

  @override
  String nextId() {
    _counter++;
    return '$prefix-$_counter';
  }
}
