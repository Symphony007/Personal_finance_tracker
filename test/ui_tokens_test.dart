import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/ui/tokens/tokens.dart';

void main() {
  group('Spacing and size tokens', () {
    test('every spacing token is on the closed 4 pt grid', () {
      expect(KSpace.values, [4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 32.0, 48.0]);
      for (final value in KSpace.values) {
        expect(value, greaterThan(0));
        expect(value % 4, 0, reason: 'Spacing $value must be a multiple of 4');
      }
    });

    test('every size token is a positive multiple of 4', () {
      for (final value in KSize.values) {
        expect(value, greaterThan(0));
        expect(value % 4, 0, reason: 'Size $value must be a multiple of 4');
      }
      expect(KSize.touchMin, greaterThanOrEqualTo(48));
    });
  });

  group('Motion tokens', () {
    test(
      'no duration exceeds the showpiece ceiling and micro stays <= 300 ms',
      () {
        for (final duration in KMotion.durations) {
          expect(duration, greaterThan(Duration.zero));
          expect(
            duration.inMilliseconds,
            lessThanOrEqualTo(KMotion.showpieceCeiling.inMilliseconds),
            reason: '$duration exceeds 900 ms showpiece ceiling (M1)',
          );
        }
        expect(
          KMotion.fastIn.inMilliseconds,
          lessThanOrEqualTo(KMotion.microCeiling.inMilliseconds),
        );
        expect(
          KMotion.baseIn.inMilliseconds,
          lessThanOrEqualTo(KMotion.microCeiling.inMilliseconds),
        );
        expect(KMotion.reduceMotion.inMilliseconds, lessThanOrEqualTo(100));
      },
    );

    test(
      'every KMotion pair satisfies its tier ceiling and 60% to 75% exit rule',
      () {
        for (final pair in KMotion.pairs) {
          expect(
            pair.enter.inMilliseconds,
            lessThanOrEqualTo(pair.ceiling.inMilliseconds),
            reason:
                '${pair.name}: enter (${pair.enter.inMilliseconds}ms) exceeds '
                'tier ceiling (${pair.ceiling.inMilliseconds}ms)',
          );
          final ratio = pair.exit.inMilliseconds / pair.enter.inMilliseconds;
          expect(
            ratio,
            inInclusiveRange(0.60, 0.75),
            reason:
                '${pair.name}: exit (${pair.exit.inMilliseconds}ms) / '
                'enter (${pair.enter.inMilliseconds}ms) = $ratio',
          );
        }
      },
    );
  });

  group('Typography tokens', () {
    test(
      'serif styles declare Geist fallback and tabular figures on amounts',
      () {
        expect(KText.serifDisplay.fontFamily, 'InstrumentSerif');
        expect(KText.serifDisplay.fontFamilyFallback, contains('Geist'));
        expect(KText.serifMonth.fontFamily, 'InstrumentSerif');
        expect(KText.serifMonth.fontFamilyFallback, contains('Geist'));

        expect(
          KText.hero.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(
          KText.rowAmount.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(KText.heroMaxScale, 1.3);
      },
    );

    test('minimum text size is 12', () {
      const styles = [
        KText.hero,
        KText.serifDisplay,
        KText.serifMonth,
        KText.title,
        KText.sectionTitle,
        KText.rowTitle,
        KText.rowAmount,
        KText.body,
        KText.secondary,
        KText.caption,
        KText.keypadKey,
      ];
      for (final style in styles) {
        expect(style.fontSize, greaterThanOrEqualTo(12));
      }
    });
  });

  group('Code hygiene outside lib/ui/tokens/', () {
    test('no raw Color(, Colors., Duration( or literal fontSize outside tokens', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final tokensPrefix =
          'lib${Platform.pathSeparator}ui${Platform.pathSeparator}tokens${Platform.pathSeparator}';
      final rawColorPattern = RegExp(r'\bColor\s*\(');
      final materialColorsPattern = RegExp(r'\bColors\.');
      final durationPattern = RegExp(r'\bDuration\s*\(');
      final fontSizePattern = RegExp(r'\bfontSize\s*:\s*\d');

      final violations = <String>[];

      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final normalized = entity.path.replaceAll('/', Platform.pathSeparator);
        if (normalized.contains(tokensPrefix)) continue;

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (rawColorPattern.hasMatch(line)) {
            violations.add('${entity.path}:${i + 1}: raw Color(...)');
          }
          if (materialColorsPattern.hasMatch(line)) {
            violations.add('${entity.path}:${i + 1}: raw Colors.*');
          }
          if (durationPattern.hasMatch(line)) {
            violations.add('${entity.path}:${i + 1}: raw Duration(...)');
          }
          if (fontSizePattern.hasMatch(line)) {
            violations.add('${entity.path}:${i + 1}: literal fontSize');
          }
        }
      }

      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  });
}
