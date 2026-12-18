import 'package:material_ui/material_ui.dart';

/// Descriptor for a debug-only screen registered by an app entry point.
///
/// Keeping registration at entry points (`lib/main.dart` and the preview entry)
/// guarantees that `router.dart`, screens, and the preview entry never pull in
/// `lib/dev/` or native database/storage dependencies unless explicitly attached.
class KoshyaDevTool {
  const KoshyaDevTool({
    required this.label,
    required this.routeSegment,
    required this.builder,
  });

  final String label;
  final String routeSegment;
  final WidgetBuilder builder;
}
