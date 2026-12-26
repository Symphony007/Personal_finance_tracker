import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/ui/effects/k_effects.dart';

void main() {
  test(
    'KEffectsConfig defaults ON and honours highContrast & disableAnimations',
    () {
      const defaults = KEffectsConfig();
      expect(defaults.glass, isTrue);
      expect(defaults.ambient, isTrue);
      expect(defaults.countUp, isTrue);

      final fallback = defaults.resolve(
        highContrast: true,
        disableAnimations: true,
      );
      expect(fallback.glass, isFalse);
      expect(fallback.ambient, isFalse);
      expect(fallback.countUp, isFalse);

      final highContrastOnly = defaults.resolve(
        highContrast: true,
        disableAnimations: false,
      );
      expect(highContrastOnly.glass, isFalse);
      expect(highContrastOnly.ambient, isTrue);
      expect(highContrastOnly.countUp, isTrue);
    },
  );
}
