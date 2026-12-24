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
    test('all KText styles use Geist only, amounts use tabular figures, and tight tracking is on large sizes only', () {
      const tabular = FontFeature.tabularFigures();
      for (final style in KText.values) {
        expect(style.fontFamily, 'Geist');
        expect(style.fontFamilyFallback, isNull);
        expect(style.fontSize, greaterThanOrEqualTo(12));
        if (style.letterSpacing != null && style.letterSpacing! < 0) {
          expect(
            style.fontSize,
            greaterThanOrEqualTo(28),
            reason:
                'Tight negative letter spacing is only allowed on large sizes (>= 28): $style',
          );
        }
      }

      const semiBoldDisplayStyles = [
        KText.hero,
        KText.addHero,
        KText.displayHero,
        KText.splashWordmark,
        KText.onboardingTitle,
        KText.greetingName,
        KText.display,
        KText.monthTitle,
        KText.detailAmount,
      ];
      for (final style in semiBoldDisplayStyles) {
        expect(style.fontWeight, FontWeight.w600);
      }

      const amountStyles = [
        KText.hero,
        KText.addHero,
        KText.displayHero,
        KText.titleAmount,
        KText.rowAmount,
        KText.keypadKey,
        KText.homeStat,
        KText.detailAmount,
        KText.tooltip,
      ];
      for (final style in amountStyles) {
        expect(
          style.fontFeatures,
          contains(tabular),
          reason: 'Amount style missing tabular figures: $style',
        );
      }
      expect(KText.heroMaxScale, 1.3);
    });

    test('minimum text size is 12', () {
      for (final style in KText.values) {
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
