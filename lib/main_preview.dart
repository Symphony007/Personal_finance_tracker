import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/dev/shared/effects_debug_screen.dart';
import 'package:koshya/dev/shared/showpiece_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Preview data preset toggle for `main_preview.dart`.
enum DemoState { freshInstall, livedIn, figmaReference, heavy }

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KoshyaPreviewApp());
}

/// Preview entry widget using in-memory repositories and [DemoState] toggle.
class KoshyaPreviewApp extends StatefulWidget {
  const KoshyaPreviewApp({super.key});

  @override
  State<KoshyaPreviewApp> createState() => _KoshyaPreviewAppState();
}

class _KoshyaPreviewAppState extends State<KoshyaPreviewApp> {
  DemoState _demoState = DemoState.freshInstall;
  KoshyaRepositories? _freshRepos;
  KoshyaRepositories? _livedInRepos;
  KoshyaRepositories? _figmaRepos;
  KoshyaRepositories? _heavyRepos;
  bool _buildingHeavy = false;
  bool _buildingFigma = false;

  @override
  void initState() {
    super.initState();
    unawaited(_initPresets());
  }

  Future<void> _initPresets() async {
    final fresh = await buildFreshInstallRepositories();
    final livedIn = await buildLivedInRepositories();
    if (!mounted) {
      await fresh.dispose();
      await livedIn.dispose();
      return;
    }
    setState(() {
      _freshRepos = fresh;
      _livedInRepos = livedIn;
    });
  }

  Future<void> _selectDemoState(DemoState next) async {
    setState(() => _demoState = next);
    if (next == DemoState.figmaReference &&
        _figmaRepos == null &&
        !_buildingFigma) {
      _buildingFigma = true;
      final figma = await buildFigmaReferenceRepositories();
      _buildingFigma = false;
      if (!mounted) {
        await figma.dispose();
        return;
      }
      setState(() => _figmaRepos = figma);
    }
    if (next == DemoState.heavy && _heavyRepos == null && !_buildingHeavy) {
      _buildingHeavy = true;
      final heavy = await buildHeavyRepositories();
      _buildingHeavy = false;
      if (!mounted) {
        await heavy.dispose();
        return;
      }
      setState(() => _heavyRepos = heavy);
    }
  }

  @override
  void dispose() {
    final fresh = _freshRepos;
    final livedIn = _livedInRepos;
    final figma = _figmaRepos;
    final heavy = _heavyRepos;
    _freshRepos = null;
    _livedInRepos = null;
    _figmaRepos = null;
    _heavyRepos = null;
    if (fresh != null) unawaited(fresh.dispose());
    if (livedIn != null) unawaited(livedIn.dispose());
    if (figma != null) unawaited(figma.dispose());
    if (heavy != null) unawaited(heavy.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeRepos = switch (_demoState) {
      DemoState.freshInstall => _freshRepos,
      DemoState.livedIn => _livedInRepos,
      DemoState.figmaReference => _figmaRepos,
      DemoState.heavy => _heavyRepos,
    };

    if (activeRepos == null) {
      return MaterialApp(
        title: 'Koshya Preview',
        debugShowCheckedModeBanner: false,
        theme: KoshyaTheme.dark,
        home: Scaffold(
          backgroundColor: KColors.dark.canvas,
          body: const Center(
            child: KSkeletonBox(
              width: KSize.scrollBottomPad,
              height: KSize.button,
            ),
          ),
        ),
      );
    }

    return ProviderScope(
      key: ValueKey(_demoState),
      overrides: [
        accountRepositoryProvider.overrideWithValue(activeRepos.accounts),
        categoryRepositoryProvider.overrideWithValue(activeRepos.categories),
        transactionRepositoryProvider.overrideWithValue(
          activeRepos.transactions,
        ),
        keywordHintRepositoryProvider.overrideWithValue(
          activeRepos.keywordHints,
        ),
        if (_demoState == DemoState.figmaReference) ...[
          initialProfileNameProvider.overrideWithValue('Aarav'),
          initialPendingReviewItemsProvider.overrideWithValue(
            kFigmaReferenceReviewItems,
          ),
          referenceMonthSeriesProvider.overrideWithValue(
            buildFigmaReferenceMonthSeries(),
          ),
        ],
      ],
      child: _KoshyaPreviewShell(
        demoState: _demoState,
        onDemoStateChanged: (next) => unawaited(_selectDemoState(next)),
      ),
    );
  }
}

class _KoshyaPreviewShell extends ConsumerStatefulWidget {
  const _KoshyaPreviewShell({
    required this.demoState,
    required this.onDemoStateChanged,
  });

  final DemoState demoState;
  final ValueChanged<DemoState> onDemoStateChanged;

  @override
  ConsumerState<_KoshyaPreviewShell> createState() =>
      _KoshyaPreviewShellState();
}

class _KoshyaPreviewShellState extends ConsumerState<_KoshyaPreviewShell> {
  static const double _frameWidth = 393;
  static const double _frameHeight = 852;
  static const double _desktopFrameBreakpoint = 520;
  static const EdgeInsets _emulatedInsets = EdgeInsets.only(
    top: 59,
    bottom: 34,
  );

  final KPopupRouteTracker _popupTracker = KPopupRouteTracker();

  @override
  void dispose() {
    _popupTracker.dispose();
    super.dispose();
  }

  DemoState get demoState => widget.demoState;
  ValueChanged<DemoState> get onDemoStateChanged => widget.onDemoStateChanged;

  List<KoshyaDevTool> _previewDevTools() {
    if (!kDebugMode) return const [];
    return [
      KoshyaDevTool(
        label: 'Design system gallery',
        routeSegment: 'gallery',
        builder: (_) => const DesignSystemGalleryScreen(),
      ),
      KoshyaDevTool(
        label: 'Effects',
        routeSegment: 'effects',
        builder: (_) => const EffectsDebugScreen(),
      ),
      KoshyaDevTool(
        label: 'Showpiece',
        routeSegment: 'showpiece',
        builder: (_) => const ShowpieceScreen(),
      ),
    ];
  }

  Widget _buildPresetControls(BuildContext context, WidgetRef ref) {
    final txCount = ref.watch(transactionsStreamProvider).value?.length ?? 0;
    final catCount = ref.watch(categoriesStreamProvider).value?.length ?? 0;
    final accCount = ref.watch(accountsStreamProvider).value?.length ?? 0;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _frameWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KSegmentedControl<DemoState>(
            options: const [
              KSegmentOption(
                value: DemoState.freshInstall,
                label: 'Fresh install',
              ),
              KSegmentOption(value: DemoState.livedIn, label: 'Lived-in'),
              KSegmentOption(
                value: DemoState.figmaReference,
                label: 'Figma reference',
              ),
              KSegmentOption(value: DemoState.heavy, label: 'Heavy (5,000)'),
            ],
            selectedValue: demoState,
            onChanged: onDemoStateChanged,
          ),
          const SizedBox(height: KSpace.xs),
          Text(
            'Preview store: $txCount transactions · $catCount categories · $accCount accounts',
            style: KText.caption.copyWith(color: context.kColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCompactPhonePresetBar(BuildContext context, WidgetRef ref) {
    final txCount = ref.watch(transactionsStreamProvider).value?.length ?? 0;
    final catCount = ref.watch(categoriesStreamProvider).value?.length ?? 0;
    final accCount = ref.watch(accountsStreamProvider).value?.length ?? 0;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      spacing: KSpace.sm,
      runSpacing: KSpace.xs,
      children: [
        Wrap(
          spacing: KSpace.xs,
          runSpacing: KSpace.xs,
          children: [
            KChip(
              label: 'Fresh install',
              variant: demoState == DemoState.freshInstall
                  ? KChipVariant.selected
                  : KChipVariant.standard,
              onPressed: () => onDemoStateChanged(DemoState.freshInstall),
            ),
            KChip(
              label: 'Lived-in',
              variant: demoState == DemoState.livedIn
                  ? KChipVariant.selected
                  : KChipVariant.standard,
              onPressed: () => onDemoStateChanged(DemoState.livedIn),
            ),
            KChip(
              label: 'Figma reference',
              variant: demoState == DemoState.figmaReference
                  ? KChipVariant.selected
                  : KChipVariant.standard,
              onPressed: () => onDemoStateChanged(DemoState.figmaReference),
            ),
            KChip(
              label: 'Heavy (5,000)',
              variant: demoState == DemoState.heavy
                  ? KChipVariant.selected
                  : KChipVariant.standard,
              onPressed: () => onDemoStateChanged(DemoState.heavy),
            ),
          ],
        ),
        Text(
          '$txCount tx · $catCount cat · $accCount acc',
          style: KText.caption.copyWith(color: context.kColors.textSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final usePhoneFrame = kIsWeb || screenWidth >= _desktopFrameBreakpoint;

    return MaterialApp(
      title: 'Koshya Preview',
      debugShowCheckedModeBanner: false,
      theme: KoshyaTheme.dark,
      navigatorObservers: [
        KPopupRouteObserver(_popupTracker.count, tracker: _popupTracker),
      ],
      home: usePhoneFrame
          ? Scaffold(
              backgroundColor: KColors.dark.canvas,
              resizeToAvoidBottomInset: false,
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(KSpace.lg),
                  child: Column(
                    children: [
                      _buildPresetControls(context, ref),
                      const SizedBox(height: KSpace.lg),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: Container(
                              width: _frameWidth,
                              height: _frameHeight,
                              decoration: BoxDecoration(
                                color: KColors.dark.canvas,
                                borderRadius: BorderRadius.circular(
                                  KRadius.sheet,
                                ),
                                border: Border.all(
                                  color: KColors.dark.borderStrong,
                                  width: KStroke.hairline,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: KoshyaApp(
                                devTools: _previewDevTools(),
                                popupRouteTracker: _popupTracker,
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
            )
          : Scaffold(
              backgroundColor: KColors.dark.canvas,
              // Let inner screens manage keyboard insets once (no double shrink).
              resizeToAvoidBottomInset: false,
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        KSpace.md,
                        KSpace.xs,
                        KSpace.md,
                        KSpace.xs,
                      ),
                      child: _buildCompactPhonePresetBar(context, ref),
                    ),
                  ),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: KoshyaApp(
                        devTools: _previewDevTools(),
                        popupRouteTracker: _popupTracker,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
