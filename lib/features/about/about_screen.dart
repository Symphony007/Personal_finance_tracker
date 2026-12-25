import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/app_licenses.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/about/app_info_client.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// About screen (`More -> About Koshya`) displaying real OS-reported version
/// and build metadata, the origin of the name Koshya, and open-source licences
/// including the bundled Geist font.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  void _openLicenses(BuildContext context, AppVersionInfo? info) {
    registerKoshyaLicenses();
    showLicensePage(
      context: context,
      applicationName: 'Koshya',
      applicationVersion: info?.displayLabel,
      applicationLegalese: 'Private, offline-first personal finance.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final versionAsync = ref.watch(appVersionInfoProvider);
    final info = versionAsync.asData?.value;
    final versionText = versionAsync.isLoading
        ? 'Checking version…'
        : (info?.displayLabel ?? 'Version unavailable');

    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'About', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.xxxl),
          Center(
            child: Column(
              children: [
                const KLogoMark(
                  size: KSize.txRowMin,
                  animate: false,
                  semanticLabel: '',
                ),
                const SizedBox(height: KSpace.lg),
                Text(
                  'Koshya',
                  style: KText.display.copyWith(color: p.ink),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: KSpace.xs),
                Text(
                  versionText,
                  style: KText.secondary.copyWith(color: p.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: KSpace.xxl),
          Text(
            'From the Sanskrit word Kosha — a treasury or sheath that keeps what matters safe.',
            style: KText.body.copyWith(color: p.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: KSpace.sm),
          Text(
            'Built for one phone per person. Local, offline, no accounts, no ads, and zero cost to run.',
            style: KText.secondary.copyWith(color: p.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: KSpace.xxxl),
          KGlassControlSurface(
            borderRadius: BorderRadius.circular(KRadius.card),
            padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AboutActionRow(
                  iconName: 'book',
                  label: 'Open-source licences',
                  subtitle: 'Packages and bundled Geist font',
                  onTap: () => _openLicenses(context, info),
                ),
                Divider(
                  height: KStroke.thin,
                  thickness: KStroke.thin,
                  color: p.hairline,
                ),
                _AboutActionRow(
                  iconName: 'shield',
                  label: 'Privacy & honest limits',
                  subtitle:
                      'Storage, permissions, backups, and app lock limits',
                  onTap: () => context.push('/more/privacy'),
                ),
                Divider(
                  height: KStroke.thin,
                  thickness: KStroke.thin,
                  color: p.hairline,
                ),
                _AboutActionRow(
                  iconName: 'check',
                  label: 'Database health',
                  subtitle: 'Read-only integrity check of local data',
                  onTap: () => context.push('/more/database-health'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutActionRow extends StatelessWidget {
  const _AboutActionRow({
    required this.iconName,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final String iconName;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Semantics(
      button: true,
      label: '$label, $subtitle',
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.input,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) => Container(
          constraints: const BoxConstraints(minHeight: KSize.input),
          padding: const EdgeInsets.symmetric(vertical: KSpace.md),
          decoration: BoxDecoration(
            color: state.pressed ? p.liftPressed : KColors.transparent,
            borderRadius: BorderRadius.circular(KRadius.input),
            border: state.focused
                ? Border.all(color: p.ink, width: KStroke.focus)
                : null,
          ),
          child: Row(
            children: [
              KIcon(iconName, size: KSpace.xl, color: p.textSecondary),
              const SizedBox(width: KSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: KText.input.copyWith(color: p.ink)),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      subtitle,
                      style: KText.secondary.copyWith(color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KSpace.sm),
              KIcon(
                'right',
                size: KGlassMetrics.searchIconSize,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
