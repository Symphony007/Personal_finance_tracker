import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/pin_pad.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// App lock & screen privacy settings screen (`More -> Privacy & data -> App lock`).
class AppLockSettingsScreen extends ConsumerStatefulWidget {
  const AppLockSettingsScreen({super.key});

  @override
  ConsumerState<AppLockSettingsScreen> createState() =>
      _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends ConsumerState<AppLockSettingsScreen> {
  @override
  void initState() {
    super.initState();
    if (!ref.read(isSampleModeProvider)) {
      unawaited(
        ref
            .read(appLockControllerProvider.notifier)
            .refreshBiometricAvailability(),
      );
    }
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  Future<void> _startEnableFlow() async {
    final choice = await showKoshyaSheet<_WarningChoice>(
      context,
      builder: (_) => const _AppLockWarningSheet(),
    );
    if (!mounted || choice == null) return;
    if (choice == _WarningChoice.exportBackup) {
      await showExportBackupFlow(context, ref);
      return;
    }

    final newPin = await _promptNewPinTwice();
    if (!mounted || newPin == null) return;

    await ref
        .read(appLockControllerProvider.notifier)
        .refreshBiometricAvailability();
    if (!mounted) return;
    final canUseBio = ref.read(appLockControllerProvider).biometricAvailable;
    var enableBio = false;
    if (canUseBio) {
      final wantBio = await showKoshyaSheet<bool>(
        context,
        builder: (_) => const _EnableBiometricPromptSheet(),
      );
      if (wantBio == true && mounted) {
        final outcome = await ref
            .read(appLockControllerProvider.notifier)
            .runWithLockSuspended(
              () => ref
                  .read(biometricAuthClientProvider)
                  .authenticate(reason: 'Confirm fingerprint or face unlock'),
            );
        enableBio = outcome == BiometricAuthOutcome.success;
      }
    }

    try {
      await ref
          .read(appLockControllerProvider.notifier)
          .enableLock(pin: newPin, biometricEnabled: enableBio);
    } catch (error) {
      if (!mounted) return;
      KToast.show(
        context,
        message: describeStorageWriteError(
          error,
          fallback: 'Could not enable app lock. Please try again.',
        ),
      );
      return;
    }
    if (!mounted) return;
    KToast.show(
      context,
      message: enableBio
          ? 'App lock on (PIN and biometrics)'
          : 'App lock on (PIN)',
    );
  }

  Future<String?> _promptNewPinTwice() async {
    final first = await showKoshyaSheet<String>(
      context,
      builder: (_) => const _PinInputSheet(
        title: 'Set 6-digit PIN',
        subtitle: 'Choose a PIN you will remember.',
      ),
    );
    if (!mounted || first == null) return null;

    final confirmed = await showKoshyaSheet<String>(
      context,
      builder: (_) => _PinInputSheet(
        title: 'Confirm PIN',
        subtitle: 'Enter the same 6-digit PIN again.',
        expectedMatch: first,
      ),
    );
    return confirmed;
  }

  Future<String?> _verifyCurrentPin(String title, String subtitle) async {
    return showKoshyaSheet<String>(
      context,
      builder: (_) => _VerifyCurrentPinSheet(title: title, subtitle: subtitle),
    );
  }

  Future<void> _changePin() async {
    final currentPin = await _verifyCurrentPin(
      'Enter current PIN',
      'Verify your current PIN before choosing a new one.',
    );
    if (!mounted || currentPin == null) return;
    final newPin = await _promptNewPinTwice();
    if (!mounted || newPin == null) return;
    final PinCheckResult res;
    try {
      res = await ref
          .read(appLockControllerProvider.notifier)
          .changePin(currentPin: currentPin, newPin: newPin);
    } catch (error) {
      if (!mounted) return;
      KToast.show(
        context,
        message: describeStorageWriteError(
          error,
          fallback: 'Could not update PIN. Your previous PIN is unchanged.',
        ),
      );
      return;
    }
    if (!mounted) return;
    if (res is PinCheckFailure) {
      KToast.show(context, message: res.message);
      return;
    }
    KToast.show(context, message: 'PIN updated');
  }

  Future<void> _disableLock() async {
    final currentPin = await _verifyCurrentPin(
      'Turn off app lock',
      'Enter your current PIN to disable app lock.',
    );
    if (!mounted || currentPin == null) return;
    final PinCheckResult res;
    try {
      res = await ref
          .read(appLockControllerProvider.notifier)
          .disableLock(currentPin: currentPin);
    } catch (error) {
      if (!mounted) return;
      KToast.show(
        context,
        message: describeStorageWriteError(
          error,
          fallback: 'Could not turn off app lock. Please try again.',
        ),
      );
      return;
    }
    if (!mounted) return;
    if (res is PinCheckFailure) {
      KToast.show(context, message: res.message);
      return;
    }
    KToast.show(context, message: 'App lock turned off');
  }

  Future<void> _toggleBiometric(bool next) async {
    final BiometricAuthOutcome outcome;
    try {
      outcome = await ref
          .read(appLockControllerProvider.notifier)
          .setBiometricEnabled(next);
    } catch (error) {
      if (!mounted) return;
      KToast.show(
        context,
        message: describeStorageWriteError(
          error,
          fallback: 'Could not update biometric unlock. Please try again.',
        ),
      );
      return;
    }
    if (!mounted) return;
    if (outcome == BiometricAuthOutcome.success) {
      KToast.show(
        context,
        message: next ? 'Biometric unlock on' : 'Biometric unlock off',
      );
    } else if (outcome == BiometricAuthOutcome.unavailable) {
      KToast.show(context, message: 'No biometrics enrolled on this phone.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    if (ref.watch(isSampleModeProvider)) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KBackBar(title: 'App lock', onBack: () => _goBack(context)),
            const SizedBox(height: KSpace.xxxl),
            const KEmptyState(
              icon: KIcon('lock', size: KSpace.xxl),
              title: 'Disabled in sample mode',
              message: kSampleModeDisabledMessage,
            ),
          ],
        ),
      );
    }

    final lockState = ref.watch(appLockControllerProvider);
    final hideInRecents = ref.watch(hideInRecentsProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'App lock', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.xl),
          Text(
            lockState.isEnabled
                ? 'Koshya locks on cold start and after 30 seconds in the background.'
                : 'Off by default. Protect your local records with a 6-digit PIN and optional fingerprint or face unlock.',
            style: KText.body.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xl),
          if (!lockState.isEnabled)
            KButton(
              label: 'Set up app lock',
              variant: KButtonVariant.primary,
              leadingIcon: const KIcon('lock', size: KSpace.lg),
              fullWidth: true,
              onPressed: () => unawaited(_startEnableFlow()),
            )
          else ...[
            KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.card),
              padding: const EdgeInsets.symmetric(
                horizontal: KSpace.lg,
                vertical: KSpace.xs,
              ),
              child: _SettingsRow(
                iconName: 'shield',
                title: 'Fingerprint / face unlock',
                subtitle: lockState.biometricAvailable
                    ? 'Uses Android\'s biometric prompt (including Class 2 / weak face or fingerprint where offered) to unlock the screen. Your PIN stays protected with Argon2id.'
                    : 'Set up biometrics in Android Settings to use this.',
                trailing: KToggle(
                  value: lockState.isBiometricEnabled,
                  semanticLabel: 'Fingerprint or face unlock',
                  onChanged:
                      (!lockState.isBiometricEnabled &&
                          !lockState.biometricAvailable)
                      ? null
                      : (val) => unawaited(_toggleBiometric(val)),
                ),
              ),
            ),
            const SizedBox(height: KSpace.lg),
            KButton(
              label: 'Change PIN',
              variant: KButtonVariant.secondary,
              leadingIcon: const KIcon('pencil', size: KSpace.lg),
              fullWidth: true,
              onPressed: () => unawaited(_changePin()),
            ),
            const SizedBox(height: KSpace.sm),
            KButton(
              label: 'Turn off app lock',
              variant: KButtonVariant.destructive,
              fullWidth: true,
              onPressed: () => unawaited(_disableLock()),
            ),
          ],
          const SizedBox(height: KSpace.xxl),
          KGlassControlSurface(
            borderRadius: BorderRadius.circular(KRadius.card),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.lg,
              vertical: KSpace.xs,
            ),
            child: _SettingsRow(
              iconName: 'lock',
              title: 'Hide in recent apps',
              subtitle: 'Hides Koshya\'s preview in the app switcher. Also blocks screenshots.',
              trailing: KToggle(
                value: hideInRecents,
                semanticLabel: 'Hide in recent apps',
                onChanged: (val) => unawaited(
                  ref.read(hideInRecentsProvider.notifier).setEnabled(val),
                ),
              ),
            ),
          ),
          const SizedBox(height: KSpace.xxl),
          Text(
            'Your PIN is stored only as a salted Argon2id hash in Android Keystore. It is never included in backups, and restoring a backup keeps the lock set on this phone.',
            style: KText.caption.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.iconName,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final String iconName;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
          child: Row(
            children: [
              KIcon(iconName, size: KSpace.xl, color: p.textSecondary),
              const SizedBox(width: KSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: KText.input.copyWith(color: p.ink)),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      subtitle,
                      style: KText.secondary.copyWith(color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: KSpace.sm),
              trailing,
            ],
          ),
        ),
      ],
    );
  }
}

enum _WarningChoice { exportBackup, continueSetup }

class _AppLockWarningSheet extends StatelessWidget {
  const _AppLockWarningSheet();

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Before turning on app lock',
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.md),
              Text(
                'If you forget your PIN and biometrics fail, the only way back into Koshya is to clear app data and restore an encrypted backup. Koshya never erases your data after wrong attempts.',
                style: KText.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: KSpace.xl),
              KButton(
                label: 'Continue to set PIN',
                variant: KButtonVariant.primary,
                fullWidth: true,
                onPressed: () =>
                    Navigator.of(context).pop(_WarningChoice.continueSetup),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Export backup first',
                variant: KButtonVariant.secondary,
                leadingIcon: const KIcon('download', size: KSpace.lg),
                fullWidth: true,
                onPressed: () =>
                    Navigator.of(context).pop(_WarningChoice.exportBackup),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Cancel',
                variant: KButtonVariant.ghost,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnableBiometricPromptSheet extends StatelessWidget {
  const _EnableBiometricPromptSheet();

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(false),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Enable fingerprint / face?',
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              Text(
                'Unlock faster with your phone\'s biometrics. Your PIN always stays available as fallback.',
                style: KText.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: KSpace.xl),
              KButton(
                label: 'Enable biometrics',
                variant: KButtonVariant.primary,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Skip for now',
                variant: KButtonVariant.secondary,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinInputSheet extends StatefulWidget {
  const _PinInputSheet({
    required this.title,
    required this.subtitle,
    this.expectedMatch,
  });

  final String title;
  final String subtitle;
  final String? expectedMatch;

  @override
  State<_PinInputSheet> createState() => _PinInputSheetState();
}

class _PinInputSheetState extends State<_PinInputSheet> {
  String _digits = '';
  String? _error;

  void _onDigit(String d) {
    if (_digits.length >= kAppLockPinLength) return;
    final next = '$_digits$d';
    setState(() {
      _digits = next;
      _error = null;
    });
    if (next.length == kAppLockPinLength) {
      if (widget.expectedMatch != null && next != widget.expectedMatch) {
        setState(() {
          _digits = '';
          _error = 'PINs do not match. Try again.';
        });
        return;
      }
      Navigator.of(context).pop(next);
    }
  }

  void _onBackspace() {
    if (_digits.isEmpty) return;
    setState(() {
      _digits = _digits.substring(0, _digits.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: KText.sectionTitle.copyWith(color: p.ink),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: KSpace.xs),
              Text(
                widget.subtitle,
                style: KText.secondary.copyWith(color: p.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: KSpace.xl),
              KPinEntryPanel(
                digits: _digits,
                errorText: _error,
                onDigit: _onDigit,
                onBackspace: _onBackspace,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerifyCurrentPinSheet extends ConsumerStatefulWidget {
  const _VerifyCurrentPinSheet({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  ConsumerState<_VerifyCurrentPinSheet> createState() =>
      _VerifyCurrentPinSheetState();
}

class _VerifyCurrentPinSheetState
    extends ConsumerState<_VerifyCurrentPinSheet> {
  String _digits = '';
  String? _error;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    final secs = ref
        .read(appLockControllerProvider.notifier)
        .currentCooldownSeconds();
    if (secs > 0) {
      _startCooldownTimer(secs);
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldownTimer(int seconds) {
    _cooldownTimer?.cancel();
    setState(() {
      _cooldownSeconds = seconds;
      _error =
          'Too many wrong attempts. Try again in ${formatCooldownRemaining(seconds)}.';
    });
    _cooldownTimer = Timer.periodic(KMotion.appLockCooldownTick, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = ref
          .read(appLockControllerProvider.notifier)
          .currentCooldownSeconds();
      if (left <= 0) {
        timer.cancel();
        setState(() {
          _cooldownSeconds = 0;
          _error = null;
        });
      } else {
        setState(() {
          _cooldownSeconds = left;
          _error =
              'Too many wrong attempts. Try again in ${formatCooldownRemaining(left)}.';
        });
      }
    });
  }

  Future<void> _onDigit(String d) async {
    if (_digits.length >= kAppLockPinLength || _cooldownSeconds > 0) return;
    final next = '$_digits$d';
    setState(() {
      _digits = next;
      _error = null;
    });
    if (next.length == kAppLockPinLength) {
      final res = await ref
          .read(appLockControllerProvider.notifier)
          .verifyPin(next);
      if (!mounted) return;
      if (res is PinCheckSuccess) {
        Navigator.of(context).pop(next);
        return;
      }
      final fail = res as PinCheckFailure;
      setState(() => _digits = '');
      if (fail.cooldownSeconds > 0) {
        _startCooldownTimer(fail.cooldownSeconds);
      } else {
        setState(() => _error = fail.message);
      }
    }
  }

  void _onBackspace() {
    if (_digits.isEmpty) return;
    setState(() {
      _digits = _digits.substring(0, _digits.length - 1);
      if (_cooldownSeconds <= 0) _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final busy = ref.watch(appLockControllerProvider).isVerifying;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: KText.sectionTitle.copyWith(color: p.ink),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: KSpace.xs),
              Text(
                widget.subtitle,
                style: KText.secondary.copyWith(color: p.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: KSpace.xl),
              KPinEntryPanel(
                digits: _digits,
                errorText: _error,
                disabled: _cooldownSeconds > 0,
                busy: busy,
                onDigit: (d) => unawaited(_onDigit(d)),
                onBackspace: _onBackspace,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
