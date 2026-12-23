import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for Koshya configured with dark-only theming, edge-to-edge
/// light-icon system bars, and router.
class KoshyaApp extends ConsumerStatefulWidget {
  const KoshyaApp({
    super.key,
    this.builder,
    this.devTools = const [],
    this.initialLocation,
  });

  /// Optional wrapper around the router navigator (for example, to inject
  /// emulated safe-area insets inside a desktop preview frame).
  final TransitionBuilder? builder;

  /// Debug-only screens registered by the active entry point.
  final List<KoshyaDevTool> devTools;

  /// Optional initial route (e.g. `/onboarding` on first launch before `runApp`).
  final String? initialLocation;

  @override
  ConsumerState<KoshyaApp> createState() => _KoshyaAppState();
}

class _KoshyaAppState extends ConsumerState<KoshyaApp> {
  late final GoRouter _router = createKoshyaRouter(
    devTools: widget.devTools,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effects = ref.watch(kEffectsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: KColors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: KColors.transparent,
        systemNavigationBarDividerColor: KColors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: MaterialApp.router(
        title: 'Koshya',
        debugShowCheckedModeBanner: false,
        theme: KoshyaTheme.dark,
        darkTheme: KoshyaTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
        builder: (appContext, child) {
          final wrapped =
              widget.builder?.call(appContext, child) ??
              child ??
              const SizedBox.shrink();
          return KEffectsScope(config: effects, child: wrapped);
        },
      ),
    );
  }
}
