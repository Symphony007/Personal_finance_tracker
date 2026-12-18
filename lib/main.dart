import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

List<KoshyaDevTool> _buildDebugTools() {
  return [
    KoshyaDevTool(
      label: 'Design system gallery',
      routeSegment: 'gallery',
      builder: (_) => const DesignSystemGalleryScreen(),
    ),
    KoshyaDevTool(
      label: 'Database check',
      routeSegment: 'db-check',
      builder: (_) => const DatabaseCheckScreen(),
    ),
  ];
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: KColors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: KColors.transparent,
      systemNavigationBarDividerColor: KColors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  runApp(
    ProviderScope(
      child: KoshyaApp(devTools: kDebugMode ? _buildDebugTools() : const []),
    ),
  );
}
