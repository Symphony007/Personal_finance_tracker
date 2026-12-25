import 'dart:math' as math;

/// Pure Dart representation of Indian Rupee amounts stored as exact integer
/// paise (never floating point).
class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  /// Creates [Money] from integer [rupees] and optional [paise] (`0..99`).
  ///
  /// For negative [rupees], [paise] adds to the magnitude (for example,
  /// `Money.fromRupees(-10, 50)` is `−₹10.50`, i.e., `-1050` paise).
  factory Money.fromRupees(int rupees, [int paise = 0]) {
    RangeError.checkValueInInterval(paise, 0, 99, 'paise');
    final absRupees = rupees < 0 ? _negateInt(rupees) : rupees;
    if (absRupees > _maxInt ~/ 100) {
      throw const MoneyOverflowException('Rupee amount overflows Money range');
    }
    final rupeePaise = absRupees * 100;
    if (rupeePaise > _maxInt - paise) {
      throw const MoneyOverflowException('Rupee amount overflows Money range');
    }
    final magnitude = rupeePaise + paise;
    return Money.fromPaise(rupees < 0 ? -magnitude : magnitude);
  }

  static const Money zero = Money.fromPaise(0);

  /// Maximum amount accepted by [Money.parse]: ₹99,99,99,999.99.
  static const int maxParsePaise = 99999999999;

  /// Integer digit cap matching [maxParsePaise] (`999,999,999`).
  static const int maxIntegerDigits = 9;

  /// Maximum decimals allowed for INR paise.
  static const int maxDecimalDigits = 2;

  /// Maximum string length produced by [AmountKeypad] (`999999999.99`).
  static const int maxKeypadLength = maxIntegerDigits + 1 + maxDecimalDigits;

  static const Money maxParseable = Money.fromPaise(maxParsePaise);

  static const String rupeeSymbol = '\u20B9';
  static const String minusSign = '\u2212';
  static const String plusSign = '+';

  // Detect JS runtime (e.g. Chrome preview) vs 64-bit Dart VM without Flutter.
  static const bool _isJavaScript = identical(0, 0.0);
  static const int _maxInt = _isJavaScript
      ? 9007199254740991
      : 0x7FFFFFFFFFFFFFFF;
  static const int _minInt = _isJavaScript
      ? -9007199254740991
      : -0x8000000000000000;

  /// Exact signed amount in paise (`100` paise = `₹1`).
  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  /// Adds [other], throwing [MoneyOverflowException] on integer overflow.
  Money add(Money other) {
    final a = paise;
    final b = other.paise;
    if (b > 0 && a > _maxInt - b) {
      throw const MoneyOverflowException('Money addition overflow');
    }
    if (b < 0 && a < _minInt - b) {
      throw const MoneyOverflowException('Money addition underflow');
    }
    return Money.fromPaise(a + b);
  }

  /// Subtracts [other], throwing [MoneyOverflowException] on integer overflow.
  Money subtract(Money other) {
    final a = paise;
    final b = other.paise;
    if (b > 0 && a < _minInt + b) {
      throw const MoneyOverflowException('Money subtraction underflow');
    }
    if (b < 0 && a > _maxInt + b) {
      throw const MoneyOverflowException('Money subtraction overflow');
    }
    return Money.fromPaise(a - b);
  }

  /// Returns `-this`, throwing [MoneyOverflowException] if [paise] is
  /// minimum representable signed int.
  Money negate() => Money.fromPaise(_negateInt(paise));

  /// Returns the non-negative magnitude of this amount.
  Money abs() => isNegative ? negate() : this;

  Money operator +(Money other) => add(other);
  Money operator -(Money other) => subtract(other);
  Money operator -() => negate();

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Sums [amounts], throwing [MoneyOverflowException] if the running total
  /// overflows.
  static Money sum(Iterable<Money> amounts) {
    var total = Money.zero;
    for (final amount in amounts) {
      total = total.add(amount);
    }
    return total;
  }

  /// Parses user-entered rupee text into a [MoneyParseResult].
  ///
  /// Never throws for invalid user input. Rejects empty strings, negative
  /// numbers, non-numeric characters, >2 decimal digits, malformed commas, and
  /// amounts exceeding [maxParsePaise] (`₹99,99,99,999.99`).
  static MoneyParseResult parse(String input) {
    var s = input.trim();
    if (s.isEmpty) {
      return const MoneyParseFailure(
        MoneyParseError.empty,
        message: 'Enter an amount',
      );
    }

    if (s.startsWith(rupeeSymbol)) {
      s = s.substring(rupeeSymbol.length).trimLeft();
    }

    if (s.isEmpty) {
      return const MoneyParseFailure(
        MoneyParseError.empty,
        message: 'Enter an amount',
      );
    }

    if (s.startsWith('-') || s.startsWith(minusSign)) {
      return const MoneyParseFailure(
        MoneyParseError.negativeNotAllowed,
        message: 'Amount cannot be negative',
      );
    }

    if (s.contains(rupeeSymbol) || s.contains('-') || s.contains(minusSign)) {
      return const MoneyParseFailure(
        MoneyParseError.invalidFormat,
        message: 'Invalid amount format',
      );
    }

    final dotIndex = s.indexOf('.');
    if (dotIndex != -1 && s.indexOf('.', dotIndex + 1) != -1) {
      return const MoneyParseFailure(
        MoneyParseError.invalidFormat,
        message: 'Only one decimal point is allowed',
      );
    }

    final rawIntPart = dotIndex == -1 ? s : s.substring(0, dotIndex);
    final rawDecPart = dotIndex == -1 ? '' : s.substring(dotIndex + 1);

    if (rawIntPart.isEmpty && rawDecPart.isEmpty) {
      return const MoneyParseFailure(
        MoneyParseError.invalidFormat,
        message: 'Enter a valid number',
      );
    }

    if (rawDecPart.isNotEmpty && !_digitsOnly.hasMatch(rawDecPart)) {
      return const MoneyParseFailure(
        MoneyParseError.invalidFormat,
        message: 'Enter digits only',
      );
    }

    if (rawDecPart.length > maxDecimalDigits) {
      return const MoneyParseFailure(
        MoneyParseError.tooManyDecimals,
        message: 'At most 2 decimal places allowed',
      );
    }

    if (rawIntPart.isNotEmpty && !_intWithOptionalCommas.hasMatch(rawIntPart)) {
      return const MoneyParseFailure(
        MoneyParseError.invalidFormat,
        message: 'Invalid number formatting',
      );
    }

    final cleanInt = rawIntPart.replaceAll(',', '');
    final rupeesDigits = cleanInt.isEmpty ? '0' : cleanInt;

    // Strip leading zeros before checking magnitude so strings like "00010"
    // do not spuriously fail length checks.
    final normalizedInt = rupeesDigits.replaceFirst(RegExp(r'^0+'), '');
    final effectiveIntDigits = normalizedInt.isEmpty ? '0' : normalizedInt;

    if (effectiveIntDigits.length > maxIntegerDigits) {
      return const MoneyParseFailure(
        MoneyParseError.exceedsMax,
        message: 'Amount exceeds ₹99,99,99,999.99',
      );
    }

    final rupees = int.parse(effectiveIntDigits);
    final paisePart = rawDecPart.isEmpty
        ? 0
        : int.parse(rawDecPart.padRight(2, '0'));
    final totalPaise = rupees * 100 + paisePart;

    if (totalPaise > maxParsePaise) {
      return const MoneyParseFailure(
        MoneyParseError.exceedsMax,
        message: 'Amount exceeds ₹99,99,99,999.99',
      );
    }

    return MoneyParseSuccess(Money.fromPaise(totalPaise));
  }

  /// Formats this amount with Indian digit grouping (`1,24,350.50`).
  ///
  /// Paise are shown only when non-zero (`₹450`, `₹450.50`). Negative amounts
  /// use the true minus (`−`, `U+2212`); positive and zero amounts omit `+`.
  String format({bool includeRupeeSymbol = true}) {
    final prefix = isNegative ? minusSign : '';
    return '$prefix${_formatMagnitude(includeRupeeSymbol: includeRupeeSymbol)}';
  }

  /// Formats this amount with an explicit sign (`+` for positive, true minus
  /// `−` `U+2212` for negative, no sign for zero).
  String formatSigned({bool includeRupeeSymbol = true}) {
    final prefix = switch (paise) {
      > 0 => plusSign,
      < 0 => minusSign,
      _ => '',
    };
    return '$prefix${_formatMagnitude(includeRupeeSymbol: includeRupeeSymbol)}';
  }

  String _formatMagnitude({required bool includeRupeeSymbol}) {
    final div = _absDivMod100(paise);
    final groupedRupees = _formatIndianGrouping(div.rupees);
    final paiseSuffix = div.paise == 0
        ? ''
        : '.${div.paise.toString().padLeft(2, '0')}';
    final symbol = includeRupeeSymbol ? rupeeSymbol : '';
    return '$symbol$groupedRupees$paiseSuffix';
  }

  static ({String rupees, int paise}) _absDivMod100(int signedPaise) {
    if (signedPaise == _minInt) {
      // Avoid negating _minInt (-2^63) since its magnitude exceeds _maxInt.
      // Dart's `%` is Euclidean (0..99), so negative values invert non-zero remainders.
      final q = -(signedPaise ~/ 100);
      final rem = signedPaise % 100;
      final r = rem == 0 ? 0 : 100 - rem;
      return (rupees: q.toString(), paise: r);
    }
    final magnitude = signedPaise < 0 ? -signedPaise : signedPaise;
    return (rupees: (magnitude ~/ 100).toString(), paise: magnitude % 100);
  }

  static String _formatIndianGrouping(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.add(remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.add(remaining);
    }
    return '${groups.reversed.join(',')},$lastThree';
  }

  static int _negateInt(int value) {
    if (value == _minInt) {
      throw const MoneyOverflowException('Cannot negate minimum int value');
    }
    return -value;
  }

  static final RegExp _digitsOnly = RegExp(r'^\d+$');
  static final RegExp _intWithOptionalCommas = RegExp(
    r'^(?:\d+|\d{1,2}(?:,\d{2})*,\d{3}|\d{1,3}(?:,\d{3})+)$',
  );

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Money && other.paise == paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => format();
}

/// Thrown when [Money] arithmetic would overflow signed integer bounds.
class MoneyOverflowException implements Exception {
  const MoneyOverflowException(this.message);

  final String message;

  @override
  String toString() => 'MoneyOverflowException: $message';
}

/// Machine-readable reason why [Money.parse] rejected user input.
enum MoneyParseError {
  empty,
  invalidFormat,
  negativeNotAllowed,
  tooManyDecimals,
  exceedsMax,
}

/// Result returned by [Money.parse].
sealed class MoneyParseResult {
  const MoneyParseResult();

  bool get isSuccess => this is MoneyParseSuccess;
}

/// Successful parse containing a valid [Money] value.
final class MoneyParseSuccess extends MoneyParseResult {
  const MoneyParseSuccess(this.value);

  final Money value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MoneyParseSuccess && other.value == value);

  @override
  int get hashCode => value.hashCode;
}

/// Failed parse containing a typed [reason] and user-facing [message].
final class MoneyParseFailure extends MoneyParseResult {
  const MoneyParseFailure(this.reason, {required this.message});

  final MoneyParseError reason;
  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MoneyParseFailure &&
          other.reason == reason &&
          other.message == message);

  @override
  int get hashCode => Object.hash(reason, message);
}

/// Key press input for [AmountKeypad].
sealed class AmountKeypadKey {
  const AmountKeypadKey();

  factory AmountKeypadKey.digit(int digit) = AmountDigitKey;
  const factory AmountKeypadKey.decimalPoint() = AmountDecimalKey;
  const factory AmountKeypadKey.backspace() = AmountBackspaceKey;
}

final class AmountDigitKey extends AmountKeypadKey {
  AmountDigitKey(this.digit) {
    RangeError.checkValueInInterval(digit, 0, 9, 'digit');
  }

  final int digit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AmountDigitKey && other.digit == digit);

  @override
  int get hashCode => Object.hash(AmountDigitKey, digit);
}

final class AmountDecimalKey extends AmountKeypadKey {
  const AmountDecimalKey();

  @override
  bool operator ==(Object other) => other is AmountDecimalKey;

  @override
  int get hashCode => (AmountDecimalKey).hashCode;
}

final class AmountBackspaceKey extends AmountKeypadKey {
  const AmountBackspaceKey();

  @override
  bool operator ==(Object other) => other is AmountBackspaceKey;

  @override
  int get hashCode => (AmountBackspaceKey).hashCode;
}

/// Pure editing helper for Koshya's amount keypad.
abstract final class AmountKeypad {
  static final RegExp _validBufferPattern = RegExp(
    r'^(?:0|[1-9]\d{0,8})?(?:\.\d{0,2})?$',
  );

  /// Given the [current] typed string and a pressed [key], returns the next
  /// valid string obeying:
  /// - at most 9 integer digits and 2 decimal digits (`maxKeypadLength = 12`)
  /// - at most one decimal point (`""` + `.` -> `"0."`)
  /// - no leading zeros like `"007"` (a lone `"0"` followed by a digit becomes
  ///   that digit)
  static String applyKey(String current, AmountKeypadKey key) {
    return switch (key) {
      AmountBackspaceKey() => applyBackspace(current),
      AmountDecimalKey() => applyDecimalPoint(current),
      AmountDigitKey(:final digit) => applyDigit(current, digit),
    };
  }

  static String applyBackspace(String current) {
    if (current.isEmpty) return '';
    return current.substring(0, current.length - 1);
  }

  static String applyDecimalPoint(String current) {
    if (!_validBufferPattern.hasMatch(current)) return current;
    if (current.contains('.')) return current;
    if (current.length >= Money.maxKeypadLength) return current;
    return current.isEmpty ? '0.' : '$current.';
  }

  static String applyDigit(String current, int digit) {
    RangeError.checkValueInInterval(digit, 0, 9, 'digit');
    if (!_validBufferPattern.hasMatch(current)) return current;
    final ch = digit.toString();

    final dotIndex = current.indexOf('.');
    if (dotIndex != -1) {
      final decPart = current.substring(dotIndex + 1);
      if (decPart.length >= Money.maxDecimalDigits) return current;
      final next = '$current$ch';
      return next.length <= Money.maxKeypadLength ? next : current;
    }

    // Integer part only.
    if (current == '0') {
      return ch; // Lone "0" followed by digit becomes that digit (0->0 stays 0).
    }
    if (current.length >=
        math.min(Money.maxIntegerDigits, Money.maxKeypadLength)) {
      return current;
    }
    return '$current$ch';
  }

  /// Formats a partially typed [typed] keypad buffer using Indian digit
  /// grouping while preserving any trailing decimal point and fractional digits.
  ///
  /// Examples:
  /// - `""` with `includeRupeeSymbol: false` -> `""`
  /// - `""` with `includeRupeeSymbol: true` -> `"₹0"`
  /// - `"1234."` -> `"1,234."` (or `"₹1,234."`)
  /// - `"1234.5"` -> `"1,234.5"` (or `"₹1,234.5"`)
  static String formatLive(String typed, {bool includeRupeeSymbol = false}) {
    final prefix = includeRupeeSymbol ? Money.rupeeSymbol : '';
    if (typed.isEmpty) {
      return includeRupeeSymbol ? '${prefix}0' : '';
    }
    if (!_validBufferPattern.hasMatch(typed)) {
      return includeRupeeSymbol ? '$prefix$typed' : typed;
    }

    final dotIndex = typed.indexOf('.');
    if (dotIndex == -1) {
      return '$prefix${Money._formatIndianGrouping(typed)}';
    }

    final intPart = typed.substring(0, dotIndex);
    final decPart = typed.substring(dotIndex + 1);
    final groupedInt = intPart.isEmpty
        ? '0'
        : Money._formatIndianGrouping(intPart);
    return '$prefix$groupedInt.$decPart';
  }
}
