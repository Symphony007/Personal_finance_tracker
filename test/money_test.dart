import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/domain/money.dart';

void main() {
  group('Domain hygiene', () {
    test(
      'lib/domain/money.dart is pure Dart with no Flutter imports or double',
      () {
        final source = File('lib/domain/money.dart').readAsStringSync();
        expect(source.contains('package:flutter'), isFalse);
        expect(source.contains('package:material_ui'), isFalse);
        expect(source.contains('dart:ui'), isFalse);
        expect(RegExp(r'\bdouble\b').hasMatch(source), isFalse);
        expect(source.contains('.toDouble('), isFalse);
      },
    );
  });

  group('Construction & equality', () {
    test('zero, fromPaise, and fromRupees', () {
      expect(Money.zero.paise, 0);
      expect(const Money.fromPaise(45050).paise, 45050);
      expect(Money.fromRupees(450), const Money.fromPaise(45000));
      expect(Money.fromRupees(450, 50), const Money.fromPaise(45050));
      expect(Money.fromRupees(0, 5), const Money.fromPaise(5));
      expect(Money.fromRupees(-10, 50), const Money.fromPaise(-1050));
      expect(Money.fromRupees(-10, 0), const Money.fromPaise(-1000));
    });

    test('fromRupees rejects invalid paise component', () {
      expect(() => Money.fromRupees(10, -1), throwsRangeError);
      expect(() => Money.fromRupees(10, 100), throwsRangeError);
    });
  });

  group('Formatting (Indian grouping, paise rules, no rounding, signs)', () {
    test('Indian grouping across magnitudes with rupee sign', () {
      expect(Money.zero.format(), '₹0');
      expect(Money.fromRupees(5).format(), '₹5');
      expect(Money.fromRupees(999).format(), '₹999');
      expect(Money.fromRupees(1000).format(), '₹1,000');
      expect(Money.fromRupees(12345).format(), '₹12,345');
      expect(Money.fromRupees(100000).format(), '₹1,00,000');
      expect(Money.fromRupees(124350, 50).format(), '₹1,24,350.50');
      expect(Money.fromRupees(12345678, 90).format(), '₹1,23,45,678.90');
      expect(Money.maxParseable.format(), '₹99,99,99,999.99');
    });

    test('paise shown only when non-zero and never rounded away', () {
      expect(Money.fromRupees(450, 0).format(), '₹450');
      expect(Money.fromRupees(450, 1).format(), '₹450.01');
      expect(Money.fromRupees(450, 5).format(), '₹450.05');
      expect(Money.fromRupees(450, 50).format(), '₹450.50');
      expect(Money.fromRupees(450, 99).format(), '₹450.99');
      expect(const Money.fromPaise(99).format(), '₹0.99');
      expect(const Money.fromPaise(1).format(), '₹0.01');
    });

    test('without rupee symbol', () {
      expect(
        Money.fromRupees(124350, 50).format(includeRupeeSymbol: false),
        '1,24,350.50',
      );
      expect(Money.fromRupees(450).format(includeRupeeSymbol: false), '450');
    });

    test('sign handling uses true minus U+2212 and + only in formatSigned', () {
      const positive = Money.fromPaise(45050);
      const negative = Money.fromPaise(-45050);

      // format(): no + for positive/zero; true minus for negative
      expect(positive.format(), '₹450.50');
      expect(Money.zero.format(), '₹0');
      expect(negative.format(), '\u2212₹450.50');
      expect(negative.format().contains('-'), isFalse);

      // formatSigned(): + for positive, U+2212 for negative, no sign for zero
      expect(positive.formatSigned(), '+₹450.50');
      expect(negative.formatSigned(), '\u2212₹450.50');
      expect(negative.formatSigned().contains('-'), isFalse);
      expect(Money.zero.formatSigned(), '₹0');
      expect(negative.formatSigned(includeRupeeSymbol: false), '\u2212450.50');
      expect(positive.formatSigned(includeRupeeSymbol: false), '+450.50');
    });
  });

  group('Parsing user input', () {
    test('accepts valid formats', () {
      const cases = <(String, int)>[
        ('0', 0),
        ('0.0', 0),
        ('0.00', 0),
        ('0.', 0),
        ('.0', 0),
        ('.5', 50),
        ('.50', 50),
        ('.05', 5),
        ('450', 45000),
        ('450.', 45000),
        ('450.5', 45050),
        ('450.50', 45050),
        ('₹450', 45000),
        ('  ₹ 1,24,350.50  ', 12435050),
        ('1,000', 100000),
        ('1,23,45,678.90', 1234567890),
        ('99,99,99,999.99', 99999999999),
        ('₹999999999.99', 99999999999),
        ('00045.5', 4550),
      ];

      for (final (raw, expectedPaise) in cases) {
        final result = Money.parse(raw);
        expect(
          result,
          MoneyParseSuccess(Money.fromPaise(expectedPaise)),
          reason: 'Expected "$raw" to parse as $expectedPaise paise',
        );
      }
    });

    test('rejects invalid inputs with typed errors and never throws', () {
      const cases = <(String, MoneyParseError)>[
        ('', MoneyParseError.empty),
        ('   ', MoneyParseError.empty),
        ('₹', MoneyParseError.empty),
        ('₹   ', MoneyParseError.empty),
        ('-450', MoneyParseError.negativeNotAllowed),
        ('−450', MoneyParseError.negativeNotAllowed),
        ('₹-450', MoneyParseError.negativeNotAllowed),
        ('-₹450', MoneyParseError.negativeNotAllowed),
        ('450.123', MoneyParseError.tooManyDecimals),
        ('.123', MoneyParseError.tooManyDecimals),
        ('0.001', MoneyParseError.tooManyDecimals),
        ('abc', MoneyParseError.invalidFormat),
        ('45a', MoneyParseError.invalidFormat),
        ('+450', MoneyParseError.invalidFormat),
        ('12.34.56', MoneyParseError.invalidFormat),
        ('.', MoneyParseError.invalidFormat),
        ('4 50', MoneyParseError.invalidFormat),
        (',100', MoneyParseError.invalidFormat),
        ('100,', MoneyParseError.invalidFormat),
        ('1,,000', MoneyParseError.invalidFormat),
        ('1.2,3', MoneyParseError.invalidFormat),
        ('1000000000', MoneyParseError.exceedsMax),
        ('99,99,99,999.999', MoneyParseError.tooManyDecimals),
        ('1,00,00,00,000.00', MoneyParseError.exceedsMax),
      ];

      for (final (raw, expectedError) in cases) {
        final result = Money.parse(raw);
        expect(result.isSuccess, isFalse, reason: 'Should reject "$raw"');
        expect(
          (result as MoneyParseFailure).reason,
          expectedError,
          reason: 'Wrong failure reason for "$raw"',
        );
      }
    });
  });

  group('Arithmetic & overflow detection', () {
    test('add, subtract, negate, abs, compare, flags, and sum', () {
      final a = Money.fromRupees(120, 50);
      final b = Money.fromRupees(30, 75);

      expect(a.add(b), Money.fromRupees(151, 25));
      expect(a + b, Money.fromRupees(151, 25));
      expect(a.subtract(b), Money.fromRupees(89, 75));
      expect(b - a, const Money.fromPaise(-8975));

      expect(b.subtract(a).isNegative, isTrue);
      expect(b.subtract(a).abs(), const Money.fromPaise(8975));
      expect(a.negate(), const Money.fromPaise(-12050));
      expect((-a), const Money.fromPaise(-12050));
      expect(Money.zero.isZero, isTrue);
      expect(Money.zero.isNegative, isFalse);
      expect(Money.zero.negate(), Money.zero);

      expect(a > b, isTrue);
      expect(b < a, isTrue);
      expect(a.compareTo(b), greaterThan(0));
      expect(
        Money.sum([a, b, const Money.fromPaise(-125)]),
        Money.fromRupees(150),
      );
      expect(Money.sum(const []), Money.zero);
    });

    test('detects signed 64-bit integer overflow and underflow cleanly', () {
      const maxInt = 0x7FFFFFFFFFFFFFFF;
      const minInt = -0x8000000000000000;
      const maxMoney = Money.fromPaise(maxInt);
      const minMoney = Money.fromPaise(minInt);
      const onePaisa = Money.fromPaise(1);

      expect(
        () => maxMoney.add(onePaisa),
        throwsA(isA<MoneyOverflowException>()),
      );
      expect(
        () => minMoney.subtract(onePaisa),
        throwsA(isA<MoneyOverflowException>()),
      );
      expect(
        () => minMoney.add(const Money.fromPaise(-1)),
        throwsA(isA<MoneyOverflowException>()),
      );
      expect(
        () => onePaisa.subtract(minMoney),
        throwsA(isA<MoneyOverflowException>()),
      );
      expect(() => minMoney.negate(), throwsA(isA<MoneyOverflowException>()));
      expect(() => minMoney.abs(), throwsA(isA<MoneyOverflowException>()));
      expect(
        () => Money.sum([maxMoney, onePaisa]),
        throwsA(isA<MoneyOverflowException>()),
      );
      expect(
        () => Money.fromRupees(maxInt ~/ 100 + 1),
        throwsA(isA<MoneyOverflowException>()),
      );
      // Edge case that does NOT overflow: (-1) - minInt == maxInt
      expect(const Money.fromPaise(-1).subtract(minMoney), maxMoney);
    });
  });

  group('AmountKeypad editing helper', () {
    test('handles digits, zero replacement, single dot, max 2 decimals, backspace, and cap', () {
      String typeAll(List<AmountKeypadKey> keys, [String start = '']) {
        var s = start;
        for (final key in keys) {
          s = AmountKeypad.applyKey(s, key);
        }
        return s;
      }

      // Lone 0 followed by 0 stays "0"; followed by 7 becomes "7".
      expect(
        typeAll([
          AmountKeypadKey.digit(0),
          AmountKeypadKey.digit(0),
          AmountKeypadKey.digit(7),
        ]),
        '7',
      );

      // Leading decimal point inserts "0." and caps decimals at 2.
      expect(
        typeAll([
          const AmountKeypadKey.decimalPoint(),
          AmountKeypadKey.digit(5),
          AmountKeypadKey.digit(2),
          AmountKeypadKey.digit(9), // ignored (>2 decimals)
          const AmountKeypadKey.decimalPoint(), // ignored (second dot)
        ]),
        '0.52',
      );

      // Backspace sequence edits cleanly.
      expect(
        typeAll(const [
          AmountKeypadKey.backspace(),
          AmountKeypadKey.backspace(),
          AmountKeypadKey.backspace(),
        ], '45.50'),
        '45',
      );
      expect(AmountKeypad.applyKey('', const AmountKeypadKey.backspace()), '');

      // Integer digit cap (9 digits) and decimal append after 9 integer digits.
      var buffer = '';
      for (var i = 0; i < 11; i++) {
        buffer = AmountKeypad.applyDigit(buffer, 9);
      }
      expect(buffer, '999999999');
      buffer = AmountKeypad.applyDecimalPoint(buffer);
      buffer = AmountKeypad.applyDigit(buffer, 9);
      buffer = AmountKeypad.applyDigit(buffer, 9);
      buffer = AmountKeypad.applyDigit(buffer, 9);
      expect(buffer, '999999999.99');
      expect(buffer.length, Money.maxKeypadLength);
      expect(Money.parse(buffer), const MoneyParseSuccess(Money.maxParseable));
    });

    test('formatLive preserves partial decimals with Indian grouping', () {
      expect(AmountKeypad.formatLive(''), '');
      expect(AmountKeypad.formatLive('', includeRupeeSymbol: true), '₹0');
      expect(AmountKeypad.formatLive('0'), '0');
      expect(AmountKeypad.formatLive('0', includeRupeeSymbol: true), '₹0');
      expect(AmountKeypad.formatLive('0.'), '0.');
      expect(AmountKeypad.formatLive('0.', includeRupeeSymbol: true), '₹0.');
      expect(AmountKeypad.formatLive('.5'), '0.5');
      expect(AmountKeypad.formatLive('.5', includeRupeeSymbol: true), '₹0.5');
      expect(AmountKeypad.formatLive('1234.'), '1,234.');
      expect(
        AmountKeypad.formatLive('1234.', includeRupeeSymbol: true),
        '₹1,234.',
      );
      expect(AmountKeypad.formatLive('1234.5'), '1,234.5');
      expect(
        AmountKeypad.formatLive('1234.5', includeRupeeSymbol: true),
        '₹1,234.5',
      );
      expect(AmountKeypad.formatLive('124350.50'), '1,24,350.50');
      expect(
        AmountKeypad.formatLive('124350.50', includeRupeeSymbol: true),
        '₹1,24,350.50',
      );

      // Simulate typing 1,24,350.50 live through AmountKeypad.applyKey.
      var typed = '';
      for (final key in [
        AmountKeypadKey.digit(1),
        AmountKeypadKey.digit(2),
        AmountKeypadKey.digit(4),
        AmountKeypadKey.digit(3),
        AmountKeypadKey.digit(5),
        AmountKeypadKey.digit(0),
        const AmountKeypadKey.decimalPoint(),
        AmountKeypadKey.digit(5),
        AmountKeypadKey.digit(0),
      ]) {
        typed = AmountKeypad.applyKey(typed, key);
      }
      expect(
        AmountKeypad.formatLive(typed, includeRupeeSymbol: true),
        '₹1,24,350.50',
      );
    });
  });

  group('Property round-trip', () {
    test(
      'parse(format(x)) == x for 1,000 random valid non-negative amounts',
      () {
        final rng = Random(20261218);
        for (var i = 0; i < 1000; i++) {
          // Generate values across all magnitudes up to maxParsePaise.
          final paise = i == 0
              ? 0
              : i == 1
              ? Money.maxParsePaise
              : (rng.nextInt(100000000) * 1000 + rng.nextInt(1000)) %
                    (Money.maxParsePaise + 1);
          final original = Money.fromPaise(paise);

          final parsedWithSymbol = Money.parse(original.format());
          final parsedWithoutSymbol = Money.parse(
            original.format(includeRupeeSymbol: false),
          );
          expect(parsedWithSymbol, MoneyParseSuccess(original));
          expect(parsedWithoutSymbol, MoneyParseSuccess(original));
        }
      },
    );
  });
}
