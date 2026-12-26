import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/pin_pad.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Full-screen app lock gate rendered in place of financial screens whenever
/// Koshya is locked (cold start or after 30 s in the background).
///
/// Never renders financial content behind it and never offers auto-erase.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key, this.autoPromptBiometric = true});

  final bool autoPromptBiometric;

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _digits = '';
  String? _error;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  bool _triedAutoBiometric = false;

  @override
  void initState() {
    super.initState();
    _syncCooldownFromController();
    if (widget.autoPromptBiometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.autoPromptBiometric) return;
        _maybePromptBiometricOnce();
      });
    }
  }

  @override
  void didUpdateWidget(covariant AppLockScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.autoPromptBiometric && widget.autoPromptBiometric) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.autoPromptBiometric) return;
        _maybePromptBiometricOnce();
      });
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _syncCooldownFromController() {
    final secs = ref
        .read(appLockControllerProvider.notifier)
        .currentCooldownSeconds();
    if (secs > 0) {
      _startCooldownTimer(secs);
    }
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

  Future<void> _maybePromptBiometricOnce() async {
    if (_triedAutoBiometric) return;
    _triedAutoBiometric = true;
    final state = ref.read(appLockControllerProvider);
    if (!state.isBiometricEnabled || !state.biometricAvailable) return;
    await _runBiometric();
  }

  Future<void> _runBiometric() async {
    final outcome = await ref
        .read(appLockControllerProvider.notifier)
        .unlockWithBiometrics();
    if (!mounted) return;
    if (outcome == BiometricAuthOutcome.unavailable) {
      setState(
        () => _error = 'Biometric unlock is unavailable. Enter your PIN.',
      );
    } else if (outcome == BiometricAuthOutcome.failed) {
      setState(() => _error = 'Biometric check failed. Enter your PIN.');
    }
  }

  Future<void> _onDigit(String d) async {
    if (_digits.length >= kAppLockPinLength || _cooldownSeconds > 0) return;
    final next = '$_digits$d';
    setState(() {
      _digits = next;
      _error = null;
    });
    if (next.length == kAppLockPinLength) {
      final result = await ref
          .read(appLockControllerProvider.notifier)
          .verifyPin(next, unlockOnSuccess: true);
      if (!mounted) return;
      if (result is PinCheckFailure) {
        setState(() => _digits = '');
        if (result.cooldownSeconds > 0) {
          _startCooldownTimer(result.cooldownSeconds);
        } else {
          setState(() => _error = result.message);
        }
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
    final lockState = ref.watch(appLockControllerProvider);
    final media = MediaQuery.of(context);
    final topPad = math.max(KGlassMetrics.screenTopPad, media.padding.top);
    final bottomPad = math.max(
      KGlassMetrics.bottomHomePad,
      media.viewPadding.bottom + KSpace.lg,
    );
    final canUseBio =
        lockState.isBiometricEnabled && lockState.biometricAvailable;

    return Scaffold(
      backgroundColor: p.canvas,
      body: KAmbientGlow(
        paused: true,
        child: SafeArea(
          top: false,
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              KSpace.xl,
              topPad,
              KSpace.xl,
              bottomPad,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: media.size.height - topPad - bottomPad,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      const SizedBox(height: KSpace.xxl),
                      const KLogoMark(size: KSize.addFab),
                      const SizedBox(height: KSpace.xl),
                      Semantics(
                        header: true,
                        child: Text(
                          'Unlock Koshya',
                          style: KText.title.copyWith(color: p.ink),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        'Enter your 6-digit PIN to continue.',
                        style: KText.body.copyWith(color: p.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: KSpace.xl),
                    child: KPinEntryPanel(
                      digits: _digits,
                      errorText: _error,
                      disabled: _cooldownSeconds > 0,
                      busy: lockState.isVerifying,
                      showBiometricButton: canUseBio,
                      onBiometricPressed: canUseBio
                          ? () => unawaited(_runBiometric())
                          : null,
                      onDigit: (d) => unawaited(_onDigit(d)),
                      onBackspace: _onBackspace,
                    ),
                  ),
                  Text(
                    'Forgot your PIN? Clear app data and restore your encrypted backup.',
                    textAlign: TextAlign.center,
                    style: KText.caption.copyWith(color: p.textSecondary),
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
