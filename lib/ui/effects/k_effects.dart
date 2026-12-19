import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Immutable visual-effects configuration with release defaults all ON.
///
/// Individual costly effects can be toggled at runtime (debug-only
/// `More -> Effects`) and also honour automatic OS accessibility fallbacks:
/// - `highContrast` forces [glass] off (solid fallback).
/// - `disableAnimations` (reduce motion) forces [ambient], [ambientDrift], and
///   [countUp] off.
/// - Turning off only [ambientDrift] keeps the static ambient glow visible.
class KEffectsConfig {
  const KEffectsConfig({
    this.glass = true,
    this.ambient = true,
    this.ambientDrift = true,
    this.countUp = true,
  });

  final bool glass;
  final bool ambient;
  final bool ambientDrift;
  final bool countUp;

  /// Resolves effective runtime states after applying mandatory OS fallbacks.
  KEffectsConfig resolve({
    required bool highContrast,
    required bool disableAnimations,
  }) {
    final effectiveAmbient = ambient && !disableAnimations;
    return KEffectsConfig(
      glass: glass && !highContrast,
      ambient: effectiveAmbient,
      ambientDrift: effectiveAmbient && ambientDrift,
      countUp: countUp && !disableAnimations,
    );
  }

  KEffectsConfig copyWith({
    bool? glass,
    bool? ambient,
    bool? ambientDrift,
    bool? countUp,
  }) {
    return KEffectsConfig(
      glass: glass ?? this.glass,
      ambient: ambient ?? this.ambient,
      ambientDrift: ambientDrift ?? this.ambientDrift,
      countUp: countUp ?? this.countUp,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KEffectsConfig &&
          other.glass == glass &&
          other.ambient == ambient &&
          other.ambientDrift == ambientDrift &&
          other.countUp == countUp);

  @override
  int get hashCode => Object.hash(glass, ambient, ambientDrift, countUp);
}

/// Inherited bridge so pure UI-kit widgets (like `KGlass` and `KAmbientGlow`)
/// can read live [KEffectsConfig] without importing Riverpod.
class KEffectsScope extends InheritedWidget {
  const KEffectsScope({super.key, required this.config, required super.child});

  final KEffectsConfig config;

  static KEffectsConfig of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<KEffectsScope>();
    return scope?.config ?? const KEffectsConfig();
  }

  static KEffectsConfig effectiveOf(BuildContext context) {
    final configured = of(context);
    final media = MediaQuery.maybeOf(context);
    return configured.resolve(
      highContrast: media?.highContrast ?? false,
      disableAnimations: media?.disableAnimations ?? false,
    );
  }

  @override
  bool updateShouldNotify(KEffectsScope oldWidget) =>
      oldWidget.config != config;
}

/// Riverpod controller powering the live `More -> Effects` debug toggles.
class KEffectsController extends Notifier<KEffectsConfig> {
  @override
  KEffectsConfig build() => const KEffectsConfig();

  void setGlass(bool value) => state = state.copyWith(glass: value);

  void setAmbient(bool value) => state = state.copyWith(ambient: value);

  void setAmbientDrift(bool value) =>
      state = state.copyWith(ambientDrift: value);

  void setCountUp(bool value) => state = state.copyWith(countUp: value);

  void resetAll() => state = const KEffectsConfig();
}

final kEffectsProvider = NotifierProvider<KEffectsController, KEffectsConfig>(
  KEffectsController.new,
);
