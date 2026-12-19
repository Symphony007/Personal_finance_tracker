import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Debug-only screen (`More -> Effects`) to toggle costly visual effects live
/// while inspecting Flutter's performance overlay on device.
class EffectsDebugScreen extends ConsumerWidget {
  const EffectsDebugScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final configured = ref.watch(kEffectsProvider);
    final controller = ref.read(kEffectsProvider.notifier);
    final media = MediaQuery.of(context);
    final effective = configured.resolve(
      highContrast: media.highContrast,
      disableAnimations: media.disableAnimations,
    );

    String status(bool raw, bool eff, String fallbackReason) {
      if (raw && !eff) return 'OFF (fallback: $fallbackReason)';
      return eff ? 'ON' : 'OFF';
    }

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(title: const Text('Effects')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KSpace.xl),
          children: [
            KCard(
              padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      title: Text(
                        'Frosted glass',
                        style: KText.rowTitle.copyWith(color: p.ink),
                      ),
                      subtitle: Text(
                        'KGlass BackdropFilter on tab bar, Add button, and sheets.',
                        style: KText.secondary.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                      value: configured.glass,
                      onChanged: controller.setGlass,
                    ),
                    const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
                    SwitchListTile(
                      title: Text(
                        'Ambient glow & live dot',
                        style: KText.rowTitle.copyWith(color: p.ink),
                      ),
                      subtitle: Text(
                        'App-wide radial glow layer behind glass surfaces.',
                        style: KText.secondary.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                      value: configured.ambient,
                      onChanged: controller.setAmbient,
                    ),
                    const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
                    SwitchListTile(
                      title: Text(
                        'Ambient glow drift',
                        style: KText.rowTitle.copyWith(color: p.ink),
                      ),
                      subtitle: Text(
                        '14 s vertical float loop (pauses on scroll and sheets). '
                        'Static glow stays when off.',
                        style: KText.secondary.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                      value: configured.ambientDrift,
                      onChanged: configured.ambient
                          ? controller.setAmbientDrift
                          : null,
                    ),
                    const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
                    SwitchListTile(
                      title: Text(
                        'Home hero count-up',
                        style: KText.rowTitle.copyWith(color: p.ink),
                      ),
                      subtitle: Text(
                        'Integer-paise count-up on Home totals only (<= 900 ms).',
                        style: KText.secondary.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                      value: configured.countUp,
                      onChanged: controller.setCountUp,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: KSpace.lg),
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current state',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.sm),
                  Text(
                    'glass: ${status(configured.glass, effective.glass, 'highContrast')}',
                    style: KText.body.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'ambient: ${status(configured.ambient, effective.ambient, 'reduceMotion')}',
                    style: KText.body.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'ambientDrift: ${status(configured.ambientDrift, effective.ambientDrift, 'ambient/reduceMotion')}',
                    style: KText.body.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'countUp: ${status(configured.countUp, effective.countUp, 'reduceMotion')}',
                    style: KText.body.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.sm),
                  Text(
                    'OS highContrast: ${media.highContrast ? 'ON' : 'OFF'} · '
                    'disableAnimations: ${media.disableAnimations ? 'ON' : 'OFF'}',
                    style: KText.secondary.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KSpace.lg),
            KButton(
              label: 'Reset defaults',
              variant: KButtonVariant.secondary,
              fullWidth: true,
              onPressed: controller.resetAll,
            ),
          ],
        ),
      ),
    );
  }
}
