import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Preview data preset toggle for `main_preview.dart`.
///
/// Placeholder for Phase 1 Step 6 (repositories and demo data do not exist yet;
/// switching between [freshInstall] and [livedIn] currently updates only the
/// preview switch UI).
enum DemoState { freshInstall, livedIn }

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const ProviderScope(child: _KoshyaPreviewApp()));
}

class _KoshyaPreviewApp extends StatefulWidget {
  const _KoshyaPreviewApp();

  @override
  State<_KoshyaPreviewApp> createState() => _KoshyaPreviewAppState();
}

class _KoshyaPreviewAppState extends State<_KoshyaPreviewApp> {
  static const double _frameWidth = 393;
  static const double _frameHeight = 852;
  static const EdgeInsets _emulatedInsets = EdgeInsets.only(
    top: 59,
    bottom: 34,
  );

  DemoState _demoState = DemoState.freshInstall;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Koshya Preview',
      debugShowCheckedModeBanner: false,
      theme: KoshyaTheme.light,
      home: Scaffold(
        backgroundColor: KColors.canvas,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(KSpace.lg),
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _frameWidth),
                  child: KSegmentedControl<DemoState>(
                    options: const [
                      KSegmentOption(
                        value: DemoState.freshInstall,
                        label: 'Fresh install',
                      ),
                      KSegmentOption(
                        value: DemoState.livedIn,
                        label: 'Lived-in',
                      ),
                    ],
                    selectedValue: _demoState,
                    onChanged: (next) => setState(() => _demoState = next),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Container(
                        width: _frameWidth,
                        height: _frameHeight,
                        decoration: BoxDecoration(
                          color: KColors.canvas,
                          borderRadius: BorderRadius.circular(KRadius.sheet),
                          border: Border.all(
                            color: KColors.borderStrong,
                            width: KStroke.hairline,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: KoshyaApp(
                          builder: (appContext, child) => MediaQuery(
                            data: MediaQuery.of(appContext).copyWith(
                              size: const Size(_frameWidth, _frameHeight),
                              padding: _emulatedInsets,
                              viewPadding: _emulatedInsets,
                            ),
                            child: child ?? const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
