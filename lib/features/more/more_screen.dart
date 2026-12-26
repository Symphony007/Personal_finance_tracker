import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/features/more/edit_profile_name_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Flat editorial More screen ported from `More` in `figma_src/screens.tsx`
/// lines 296–322.
///
/// Intentional differences recorded in `PORT_MAP.md`:
/// - Footer omits hard-coded version: `"Koshya · Private, local-first"`.
///   Real OS-reported version and build number live inside `About Koshya`.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _openEditProfileName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) => showEditProfileNameSheet(context, ref, currentName);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final profileName = ref.watch(profileNameProvider).trim();
    final activeAccountCount = ref
        .watch(accountsOverviewProvider)
        .active
        .length;
    final accountsSubtitle = activeAccountCount == 0
        ? 'Cash & UPI'
        : '$activeAccountCount active';
    final lastBackupAt = ref.watch(lastBackupAtProvider);
    final isSampleMode = ref.watch(isSampleModeProvider);
    final sampleActions = ref.watch(sampleModeActionsProvider);
    final appLockEnabled =
        !isSampleMode && ref.watch(appLockControllerProvider).isEnabled;
    final lastBackupLabel = isSampleMode
        ? 'Unavailable'
        : (lastBackupAt == null
              ? 'No backup yet'
              : 'Last: ${formatBackupDate(lastBackupAt)}');
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomInset = media.viewPadding.bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        KSpace.xl,
        topPad,
        KSpace.xl,
        KGlassMetrics.scrollBottomPadTsx + bottomInset,
      ),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: KSize.input),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text('More', style: KText.title.copyWith(color: p.ink)),
            ),
          ),
        ),
        const SizedBox(height: KSpace.sm),
        KStaggerItem(
          index: 0,
          child: Semantics(
            button: true,
            label: profileName.isEmpty
                ? 'Set your name'
                : '$profileName, edit name',
            excludeSemantics: true,
            child: KInteractiveSurface(
              onTap: () =>
                  unawaited(_openEditProfileName(context, ref, profileName)),
              minWidth: KSize.touchMin,
              minHeight: KSize.input,
              borderRadius: BorderRadius.circular(KRadius.card),
              builder: (context, state) => KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                pressed: state.pressed,
                focused: state.focused,
                padding: const EdgeInsets.all(KSpace.lg),
                child: Row(
                  children: [
                    KAvatar(
                      name: profileName.isEmpty ? 'You' : profileName,
                      size: KGlassMetrics.avatarMore,
                    ),
                    const SizedBox(width: KSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profileName.isEmpty ? 'You' : profileName,
                            style: KText.emptyTitle.copyWith(
                              color: p.ink,
                              height: KText.input.height,
                            ),
                          ),
                          Text(
                            'Stored only on this phone',
                            style: KText.secondary.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: KSpace.sm),
                    KIcon(
                      'pencil',
                      size: KGlassMetrics.searchIconSize,
                      color: p.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Text(
                  'Manage',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (kDebugMode)
                      _MoreRow(
                        iconName: 'inbox',
                        label: 'Review inbox',
                        showChevron: true,
                        showDivider: true,
                        onTap: () => context.push('/home/review'),
                      ),
                    _MoreRow(
                      iconName: 'tag',
                      label: 'Categories',
                      showChevron: true,
                      showDivider: true,
                      onTap: () => context.push('/more/categories'),
                    ),
                    _MoreRow(
                      iconName: 'bank',
                      label: 'Accounts',
                      trailingText: accountsSubtitle,
                      showChevron: true,
                      onTap: () => context.push('/more/accounts'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Privacy & data',
                      style: KText.dateHeader.copyWith(color: p.textSecondary),
                    ),
                    if (isSampleMode) ...[
                      const SizedBox(height: KSpace.xs),
                      Text(
                        kSampleModeDisabledMessage,
                        style: KText.caption.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MoreRow(
                      iconName: 'lock',
                      label: 'App lock',
                      trailingText: isSampleMode
                          ? 'Unavailable'
                          : (appLockEnabled ? 'On' : 'Off'),
                      showChevron: !isSampleMode,
                      showDivider: true,
                      onTap: isSampleMode
                          ? null
                          : () => context.push('/more/app-lock'),
                    ),
                    _MoreRow(
                      iconName: 'download',
                      label: 'Export my data',
                      trailingText: lastBackupLabel,
                      showChevron: !isSampleMode,
                      showDivider: true,
                      onTap: isSampleMode
                          ? null
                          : () => unawaited(showExportBackupFlow(context, ref)),
                    ),
                    _MoreRow(
                      iconName: 'shield',
                      label: 'Restore backup',
                      trailingText: isSampleMode ? 'Unavailable' : null,
                      showChevron: !isSampleMode,
                      onTap: isSampleMode
                          ? null
                          : () =>
                                unawaited(showRestoreBackupFlow(context, ref)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Text(
                  'About',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _MoreRow(
                      iconName: 'shield',
                      label: 'Privacy & honest limits',
                      showChevron: true,
                      showDivider: true,
                      onTap: () => context.push('/more/privacy'),
                    ),
                    _MoreRow(
                      iconName: 'book',
                      label: 'About Koshya',
                      showChevron: true,
                      onTap: () => context.push('/more/about'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (sampleActions != null) ...[
          const SizedBox(height: KSpace.xxl),
          KStaggerItem(
            index: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: KSpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sample data',
                        style: KText.dateHeader.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        isSampleMode
                            ? 'You are viewing sample data. Your own data stays untouched.'
                            : 'Explore with example entries. Your own data stays untouched.',
                        style: KText.caption.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                KGlassControlSurface(
                  borderRadius: BorderRadius.circular(KRadius.card),
                  padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                  child: _MoreRow(
                    iconName: isSampleMode ? 'left' : 'play',
                    label: isSampleMode ? 'Back to my data' : 'Try sample data',
                    showChevron: true,
                    onTap: isSampleMode
                        ? sampleActions.exit
                        : () => unawaited(sampleActions.enter()),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: KSpace.xxl),
        Text(
          'Koshya · Private, local-first',
          textAlign: TextAlign.center,
          style: KText.secondary.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.iconName,
    required this.label,
    this.trailingText,
    this.showChevron = false,
    this.showDivider = false,
    this.onTap,
  });

  final String iconName;
  final String label;
  final String? trailingText;
  final bool showChevron;
  final bool showDivider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final hasTap = onTap != null;
    final semanticLabel = trailingText == null
        ? label
        : '$label, $trailingText';

    Widget rowContent(Color bg, bool focused) {
      final stackTrailing =
          trailingText != null &&
          MediaQuery.textScalerOf(context).scale(1.0) > 1.3;
      return Container(
        constraints: const BoxConstraints(minHeight: KSize.input),
        padding: const EdgeInsets.symmetric(vertical: KSpace.md),
        decoration: BoxDecoration(
          color: bg,
          border: focused
              ? Border.all(color: p.ink, width: KStroke.focus)
              : null,
        ),
        child: Row(
          children: [
            KIcon(iconName, size: KSpace.xl, color: p.textSecondary),
            const SizedBox(width: KSpace.md),
            Expanded(
              child: stackTrailing
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: KText.input.copyWith(
                            color: hasTap ? p.ink : p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: KSpace.xs),
                        Text(
                          trailingText!,
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      label,
                      style: KText.input.copyWith(
                        color: hasTap ? p.ink : p.textSecondary,
                      ),
                    ),
            ),
            if (trailingText != null && !stackTrailing) ...[
              const SizedBox(width: KSpace.sm),
              Text(
                trailingText!,
                textAlign: TextAlign.right,
                style: KText.secondary.copyWith(color: p.textSecondary),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: KSpace.sm),
              KIcon(
                'right',
                size: KGlassMetrics.searchIconSize,
                color: p.textSecondary,
              ),
            ],
          ],
        ),
      );
    }

    final body = Semantics(
      button: hasTap,
      label: semanticLabel,
      excludeSemantics: true,
      child: hasTap
          ? KInteractiveSurface(
              onTap: onTap,
              minWidth: KSize.touchMin,
              minHeight: KSize.input,
              borderRadius: BorderRadius.circular(KRadius.input),
              builder: (context, state) => rowContent(
                state.pressed ? p.liftPressed : KColors.transparent,
                state.focused,
              ),
            )
          : rowContent(KColors.transparent, false),
    );

    if (!showDivider) return body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        body,
        Divider(
          height: KStroke.thin,
          thickness: KStroke.thin,
          color: p.hairline,
        ),
      ],
    );
  }
}
