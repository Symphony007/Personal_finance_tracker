import 'package:koshya/ui/effects/k_effects.dart';

/// Test-only [KEffectsController] that keeps frosted glass, static ambient glow,
/// and count-up ON while pausing the infinite 14 s drift loop so widget tests
/// using `tester.pumpAndSettle()` terminate cleanly.
class StaticAmbientEffectsController extends KEffectsController {
  @override
  KEffectsConfig build() => const KEffectsConfig(ambientDrift: false);
}
