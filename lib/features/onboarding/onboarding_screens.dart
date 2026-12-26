import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// First-launch name entry screen (`/profile`).
///
/// Reached straight after the cold-start intro video on first launch (the old
/// swipeable onboarding slides were removed). Shows no K logo, lets the user
/// enter a display name and tap **Get started**, or tap the secondary
/// **Restore from backup** button to restore an encrypted `.koshya` file via
/// the shared restore flow.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameController;
  bool _enteringSample = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: ref.read(profileNameProvider),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final name = _nameController.text.trim();
    await ref.read(profileNameProvider.notifier).completeOnboarding(name);
    if (!mounted) return;
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      ref.read(selectedTabProvider.notifier).select(KoshyaTab.home);
      context.go(KoshyaTab.home.routePath);
    }
  }

  Future<void> _restoreFromBackup() async {
    final restored = await showRestoreBackupFlow(
      context,
      ref,
      fromOnboarding: true,
    );
    if (!restored || !mounted) return;

    // In the real app, `_swapDatabase` rebuilds `ProviderScope` at `/home` with
    // restored prefs (disposing this widget). This branch handles in-memory /
    // test backup services that apply restore without rebuilding the host.
    final refreshed = await ref.read(appPrefsRepositoryProvider).load();
    if (!mounted) return;
    if (refreshed.onboardingCompleted || refreshed.profileName.isNotEmpty) {
      ref
          .read(profileNameProvider.notifier)
          .syncFromStorage(refreshed.profileName);
    }
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      ref.read(selectedTabProvider.notifier).select(KoshyaTab.home);
      context.go(KoshyaTab.home.routePath);
    }
  }

  Future<void> _exploreWithSampleData() async {
    final actions = ref.read(sampleModeActionsProvider);
    if (actions == null || _enteringSample) return;
    setState(() => _enteringSample = true);
    try {
      await actions.enter();
    } finally {
      if (mounted) setState(() => _enteringSample = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final canExploreSample =
        !ref.watch(initialOnboardingCompletedProvider) &&
        !ref.watch(isSampleModeProvider) &&
        ref.watch(sampleModeActionsProvider) != null;
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad = math.max(
      KGlassMetrics.bottomHomePad,
      media.viewPadding.bottom + KSpace.md,
    );

    return Scaffold(
      backgroundColor: p.canvas,
      body: KAmbientGlow(
        paused: true,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              KSpace.xl,
              topPad,
              KSpace.xl,
              bottomPad + media.viewInsets.bottom,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(
                  0.0,
                  constraints.maxHeight -
                      topPad -
                      bottomPad -
                      media.viewInsets.bottom,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: KSpace.xxl),
                      Text(
                        'Make it yours',
                        style: KText.onboardingTitle.copyWith(color: p.ink),
                      ),
                      const SizedBox(height: KSpace.sm),
                      Text(
                        'Just a name. You can change it any time.',
                        style: KText.input.copyWith(color: p.textSecondary),
                      ),
                      const SizedBox(height: KSpace.xxxl),
                      Center(
                        child: KGlassAvatar(
                          name: _nameController.text,
                          size: KGlassMetrics.avatarProfile,
                        ),
                      ),
                      const SizedBox(height: KSpace.xxxl),
                      KTextField(
                        label: 'Your name',
                        hintText: 'e.g. Aarav',
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _finish(),
                      ),
                      const SizedBox(height: KSpace.lg),
                      Row(
                        children: [
                          KIcon(
                            'lock',
                            size: KSpace.lg,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: KSpace.sm),
                          Expanded(
                            child: Text(
                              'You can add a PIN or fingerprint lock later in More → App lock.',
                              style: KText.secondary.copyWith(
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: KSpace.lg),
                      Row(
                        children: [
                          KIcon(
                            'shield',
                            size: KSpace.lg,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: KSpace.sm),
                          Expanded(
                            child: Text(
                              'No account needed. Your data stays on this phone.',
                              style: KText.secondary.copyWith(
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: KSpace.xl),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KButton(
                        label: 'Get started',
                        fullWidth: true,
                        onPressed: _finish,
                      ),
                      const SizedBox(height: KSpace.md),
                      KButton(
                        label: 'Restore from backup',
                        variant: KButtonVariant.secondary,
                        fullWidth: true,
                        onPressed: () => unawaited(_restoreFromBackup()),
                      ),
                      if (canExploreSample) ...[
                        const SizedBox(height: KSpace.sm),
                        KButton(
                          label: _enteringSample
                              ? 'Loading sample data…'
                              : 'Explore with sample data',
                          variant: KButtonVariant.ghost,
                          fullWidth: true,
                          onPressed: _enteringSample
                              ? null
                              : () => unawaited(_exploreWithSampleData()),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
