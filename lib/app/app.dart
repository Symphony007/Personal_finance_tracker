import 'package:flutter/foundation.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for Koshya.
class KoshyaApp extends StatelessWidget {
  const KoshyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Koshya',
      debugShowCheckedModeBanner: false,
      theme: KoshyaTheme.light,
      home: const _RootShellPlaceholder(),
    );
  }
}

class _RootShellPlaceholder extends StatelessWidget {
  const _RootShellPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Koshya',
                  style: KText.serifDisplay.copyWith(color: KColors.ink),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: KSpace.xl),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DesignSystemGalleryScreen(),
                        ),
                      );
                    },
                    child: const Text('Design system gallery'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
