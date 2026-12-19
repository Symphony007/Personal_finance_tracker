import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Immutable visual-effects configuration with release defaults all ON.
///
/// Individual costly effects can be toggled at runtime (debug-only
/// `More -> Effects`) and also honour automatic OS accessibility fallbacks:
/// - `highContrast` forces [glass] off (solid fallback).
/// - `disableAnimations` (reduce motion) forces [ambient] and [countUp] off.
class KEffectsConfig {
  const KEffectsConfig({
    this.glass = true,
    this.ambient = true,
    this.countUp = true,
  });

  final bool glass;
  final bool ambient;
  final bool countUp;

  /// Resolves effective runtime states after applying mandatory OS fallbacks.
  KEffectsConfig resolve({
    required bool highContrast,
    required bool disableAnimations,
  }) {
    return KEffectsConfig(
      glass: glass && !highContrast,
      ambient: ambient && !disableAnimations,
      countUp: countUp && !disableAnimations,
    );
  }

  KEffectsConfig copyWith({bool? glass, bool? ambient, bool? countUp}) {
    return KEffectsConfig(
      glass: glass ?? this.glass,
      ambient: ambient ?? this.ambient,
      countUp: countUp ?? this.countUp,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KEffectsConfig &&
          other.glass == glass &&
          other.ambient == ambient &&
          other.countUp == countUp);

  @override
  int get hashCode => Object.hash(glass, ambient, countUp);
}

/// Inherited bridge so pure UI-kit widgets (like `KGlass`) can read live
/// [KEffectsConfig] without importing Riverpod or requiring a `ProviderScope`.
class KEffectsScope extends InheritedWidget {
  const KEffectsScope({super.key, required this.config, required super.child});

  final KEffectsConfig config;

  /// Returns the configured [KEffectsConfig], defaulting to all-ON when no
  /// [KEffectsScope] ancestor is mounted (e.g. isolated widget tests).
  static KEffectsConfig of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<KEffectsScope>();
    return scope?.config ?? const KEffectsConfig();
  }

  /// Returns the effective [KEffectsConfig] after applying OS `highContrast`
  /// and `disableAnimations` fallbacks.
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

  void setCountUp(bool value) => state = state.copyWith(countUp: value);

  void resetAll() => state = const KEffectsConfig();
}

final kEffectsProvider = NotifierProvider<KEffectsController, KEffectsConfig>(
  KEffectsController.new,
);
