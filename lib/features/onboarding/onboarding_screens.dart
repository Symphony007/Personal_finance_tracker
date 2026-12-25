import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Brand splash ported from `Splash` in `figma_src/screens.tsx` lines 25–33.
///
/// Only opened explicitly (e.g. from preview or Replay); cold start stays
/// instant directly onto Home. Tap skips immediately.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _advanceTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: KMotion.showpiece);
    _advanceTimer = Timer(KMotion.splashAutoAdvance, _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else if (!_controller.isAnimating && _controller.value == 0.0) {
      _controller.forward(from: 0.0);
    }
  }

  void _finish() {
    if (!mounted) return;
    _advanceTimer?.cancel();
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      context.go('/onboarding');
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _rise(double start, double end, Widget child) {
    final anim = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: KMotion.apple),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, inner) => Opacity(
        opacity: anim.value,
        child: Transform.translate(
          offset: Offset(0, 14.0 * (1.0 - anim.value)),
          child: inner,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Scaffold(
      backgroundColor: p.canvas,
      body: KAmbientGlow(
        paused: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _finish,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _rise(
                  0.0,
                  0.55,
                  const KLogoMark(size: KGlassMetrics.splashLogoSize),
                ),
                const SizedBox(height: KSpace.xxl + KSpace.xs),
                _rise(
                  0.27,
                  0.80,
                  Text(
                    'Koshya',
                    style: KText.splashWordmark.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                _rise(
                  0.50,
                  1.0,
                  Text(
                    'Your money, quietly in order.',
                    style: KText.body.copyWith(color: p.textSecondary),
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

/// 3-slide Onboarding ported from `Onboarding` in `figma_src/screens.tsx`
/// lines 36–74.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<({String title, String body})> _slides = [
    (
      title: 'Record in seconds',
      body: 'Amount, a note, and a category you choose.',
    ),
    (
      title: 'Spent and received, never mixed',
      body: 'Money out, money in and your own transfers stay clearly apart.',
    ),
    (
      title: 'Private by design',
      body: 'No account, no cloud. Everything stays on this phone.',
    ),
  ];

  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _done() {
    if (widget.onDone != null) {
      widget.onDone!();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  void _next() {
    if (_index < _slides.length - 1) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      _pageController.animateToPage(
        _index + 1,
        duration: reduceMotion ? KMotion.reduceMotion : KMotion.onboardingSlide,
        curve: reduceMotion ? Curves.linear : KMotion.apple,
      );
    } else {
      _done();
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
    final bottomPad = math.max(
      KGlassMetrics.bottomHomePad,
      media.viewPadding.bottom + KSpace.md,
    );
    final reduceMotion = media.disableAnimations;

    return Scaffold(
      backgroundColor: p.canvas,
      body: KAmbientGlow(
        paused: true,
        child: Padding(
          padding: EdgeInsets.only(top: topPad, bottom: bottomPad),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
                child: SizedBox(
                  height: KSize.touchMin,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Semantics(
                          button: true,
                          label: 'Restore backup',
                          excludeSemantics: true,
                          child: KInteractiveSurface(
                            onTap: () => unawaited(
                              showRestoreBackupFlow(
                                context,
                                ref,
                                fromOnboarding: true,
                              ),
                            ),
                            minWidth: KSize.touchMin,
                            minHeight: KSize.touchMin,
                            borderRadius: BorderRadius.circular(KRadius.pill),
                            builder: (context, state) => Center(
                              widthFactor: 1.0,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: KSpace.sm,
                                ),
                                child: Text(
                                  'Restore backup',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KText.body.copyWith(
                                    color: state.pressed
                                        ? p.ink
                                        : p.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: KSpace.sm),
                      Semantics(
                        button: true,
                        label: 'Skip',
                        excludeSemantics: true,
                        child: KInteractiveSurface(
                          onTap: _done,
                          minWidth: KSize.touchMin,
                          minHeight: KSize.touchMin,
                          borderRadius: BorderRadius.circular(KRadius.pill),
                          builder: (context, state) => Center(
                            widthFactor: 1.0,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: KSpace.sm,
                              ),
                              child: Text(
                                'Skip',
                                style: KText.body.copyWith(
                                  color: state.pressed
                                      ? p.ink
                                      : p.textSecondary,
                                  fontWeight: FontWeight.w500,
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
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, k) {
                    final active = k == _index;
                    final animDur = reduceMotion
                        ? KMotion.reduceMotion
                        : KMotion.onboardingSlide;
                    return LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.xl,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: KSpace.lg,
                                ),
                                child: Center(
                                  child: AnimatedOpacity(
                                    opacity: active ? 1.0 : 0.0,
                                    duration: animDur,
                                    curve: KMotion.apple,
                                    child: AnimatedScale(
                                      scale: active || reduceMotion
                                          ? 1.0
                                          : 0.90,
                                      duration: animDur,
                                      curve: KMotion.apple,
                                      child: _OnboardingLayers(variant: k),
                                    ),
                                  ),
                                ),
                              ),
                              AnimatedOpacity(
                                opacity: active ? 1.0 : 0.0,
                                duration: animDur,
                                curve: KMotion.apple,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _slides[k].title,
                                      style: KText.onboardingTitle.copyWith(
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: KSpace.md),
                                    Text(
                                      _slides[k].body,
                                      style: KText.input.copyWith(
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KSpace.xl,
                  KSpace.xxl,
                  KSpace.xl,
                  0,
                ),
                child: Row(
                  children: [
                    Row(
                      children: [
                        for (var k = 0; k < _slides.length; k++) ...[
                          if (k > 0) const SizedBox(width: KSpace.sm),
                          AnimatedContainer(
                            duration: reduceMotion
                                ? KMotion.reduceMotion
                                : KMotion.onboardingDot,
                            curve: KMotion.apple,
                            height: KSpace.sm,
                            width: k == _index ? KSpace.xxl : KSpace.sm,
                            decoration: BoxDecoration(
                              color: k == _index ? p.ink : p.silver,
                              borderRadius: BorderRadius.circular(KRadius.pill),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 120),
                      child: KButton(
                        label: _index < _slides.length - 1
                            ? 'Next'
                            : 'Continue',
                        onPressed: _next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingLayers extends StatelessWidget {
  const _OnboardingLayers({required this.variant});

  final int variant;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    const radius = BorderRadius.all(Radius.circular(28));
    if (variant == 0) {
      return SizedBox(
        width: KGlassMetrics.onboardingGraphicWidth,
        height: KGlassMetrics.onboardingGraphicHeight,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 60,
              width: 200,
              height: 150,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.silver.withValues(alpha: 0.50),
                  borderRadius: radius,
                ),
              ),
            ),
            Positioned(
              left: 28,
              top: 34,
              width: 200,
              height: 150,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.silver,
                  borderRadius: radius,
                ),
              ),
            ),
            Positioned(
              left: 56,
              top: 8,
              width: 200,
              height: 150,
              child: DecoratedBox(
                decoration: BoxDecoration(color: p.ink, borderRadius: radius),
              ),
            ),
            Positioned(
              left: 84,
              top: 44,
              width: 96,
              height: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.onInk.withValues(alpha: 0.90),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 84,
              top: 68,
              width: 56,
              height: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.onInk.withValues(alpha: 0.40),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (variant == 1) {
      return SizedBox(
        width: KGlassMetrics.onboardingGraphicWidth,
        height: KGlassMetrics.onboardingGraphicHeight,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 10,
              width: 220,
              height: 96,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: radius,
                  border: Border.all(color: p.hairline, width: KStroke.thin),
                ),
              ),
            ),
            Positioned(
              left: 20,
              top: 48,
              width: 112,
              height: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.ink,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 56,
              top: 48,
              width: 40,
              height: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.received,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 40,
              top: 118,
              width: 220,
              height: 96,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.silver,
                  borderRadius: radius,
                ),
              ),
            ),
            Positioned(
              left: 60,
              top: 156,
              width: 112,
              height: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.onInk.withValues(alpha: 0.80),
                  borderRadius: const BorderRadius.all(
                    Radius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: KGlassMetrics.onboardingGraphicWidth,
      height: KGlassMetrics.onboardingGraphicHeight,
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 0,
            width: 220,
            height: 210,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.silver.withValues(alpha: 0.40),
                borderRadius: radius,
              ),
            ),
          ),
          Positioned(
            left: 44,
            top: 24,
            width: 172,
            height: 162,
            child: DecoratedBox(
              decoration: BoxDecoration(color: p.silver, borderRadius: radius),
            ),
          ),
          Positioned(
            left: 68,
            top: 48,
            width: 124,
            height: 114,
            child: DecoratedBox(
              decoration: BoxDecoration(color: p.ink, borderRadius: radius),
            ),
          ),
          Positioned(
            left: 110,
            top: 84,
            width: KSize.iconCircle,
            height: KSize.iconCircle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.onInk.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Center(child: KIcon('lock', size: 22, color: p.onInk)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Profile setup screen ported from `Profile` in `figma_src/screens.tsx`
/// lines 77–95.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.onDone});

  final VoidCallback? onDone;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameController;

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

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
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
                        child: KAvatar(
                          name: _nameController.text.isEmpty
                              ? 'K'
                              : _nameController.text,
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
                  KButton(
                    label: 'Get started',
                    fullWidth: true,
                    onPressed: _finish,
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
