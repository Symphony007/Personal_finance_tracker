import 'dart:math' as math;

import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Development-only gallery displaying every Koshya design token.
///
/// Supports toggling between 100% and 200% text scaling (with `hero` capped at
/// 130% per design guideline T4) and inspecting motion tokens.
class DesignSystemGalleryScreen extends StatefulWidget {
  const DesignSystemGalleryScreen({super.key});

  @override
  State<DesignSystemGalleryScreen> createState() =>
      _DesignSystemGalleryScreenState();
}

class _DesignSystemGalleryScreenState extends State<DesignSystemGalleryScreen> {
  double _textScale = 1.0;
  bool _motionExpanded = false;
  String _segment = 'spent';
  String _motionCheckSegment = 'spent';
  bool _motionCheckButtonEnabled = true;
  KChipVariant _motionCheckChipVariant = KChipVariant.standard;
  bool _simulateReduceMotion = false;
  bool _altAmount = false;
  String _lastAction = 'Tap any control to test press and semantics';

  @override
  Widget build(BuildContext context) {
    final activeScaler = TextScaler.linear(_textScale);
    final heroScaler = TextScaler.linear(
      math.min(_textScale, KText.heroMaxScale),
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final motionDuration = reduceMotion
        ? KMotion.reduceMotion
        : (_motionExpanded ? KMotion.baseIn : KMotion.baseOut);
    final motionCurve = reduceMotion
        ? Curves.linear
        : (_motionExpanded ? KMotion.enter : KMotion.exit);

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Design system')),
      body: SafeArea(
        bottom: keyboardInset == 0,
        child: Column(
          children: [
            _ScaleControlBar(
              textScale: _textScale,
              onSelectScale: (value) => setState(() => _textScale = value),
            ),
            const Divider(),
            Expanded(
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: activeScaler),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    KSpace.xl,
                    KSpace.lg,
                    KSpace.xl,
                    KSpace.xxxl + keyboardInset,
                  ),
                  children: [
                    _SectionHeader(
                      title: 'Colour tokens',
                      subtitle: 'Quiet paper and silver role palette',
                    ),
                    const SizedBox(height: KSpace.md),
                    const _ColourSection(),
                    const SizedBox(height: KSpace.xxxl),
                    _SectionHeader(
                      title: 'Typography',
                      subtitle: 'Geist (hero capped at 130%)',
                    ),
                    const SizedBox(height: KSpace.md),
                    _TypographySection(heroScaler: heroScaler),
                    const SizedBox(height: KSpace.xxxl),
                    _SectionHeader(
                      title: 'Spacing & sizes',
                      subtitle: 'Closed 4 pt grid (KSpace & KSize)',
                    ),
                    const SizedBox(height: KSpace.md),
                    const _SpacingAndSizeSection(),
                    const SizedBox(height: KSpace.xxxl),
                    _SectionHeader(
                      title: 'Radius tokens',
                      subtitle: 'Concentric surface corners (KRadius)',
                    ),
                    const SizedBox(height: KSpace.md),
                    const _RadiusSection(),
                    const SizedBox(height: KSpace.xxxl),
                    _SectionHeader(
                      title: 'Motion tokens',
                      subtitle: 'Max 300 ms; exit 60–75% of entry; transform & opacity only',
                    ),
                    const SizedBox(height: KSpace.md),
                    _MotionSection(
                      expanded: _motionExpanded,
                      reduceMotion: reduceMotion,
                      duration: motionDuration,
                      curve: motionCurve,
                      onToggle: () =>
                          setState(() => _motionExpanded = !_motionExpanded),
                    ),
                    const SizedBox(height: KSpace.xxxl),
                    const _SectionHeader(
                      title: 'UI kit — buttons & chips',
                      subtitle: 'All states, 48 dp touch targets, >= 8 dp gaps',
                    ),
                    const SizedBox(height: KSpace.md),
                    _ButtonsAndChipsSection(
                      lastAction: _lastAction,
                      onAction: (msg) => setState(() => _lastAction = msg),
                    ),
                    const SizedBox(height: KSpace.xxxl),
                    const _SectionHeader(
                      title: 'UI kit — segmented control, cards & rows',
                      subtitle:
                          'Merged row semantics, amount alignment, empty state',
                    ),
                    const SizedBox(height: KSpace.md),
                    _ContainersAndRowsSection(
                      segment: _segment,
                      onSegmentChanged: (v) => setState(() {
                        _segment = v;
                        _lastAction = 'Segment: $v';
                      }),
                      onAction: (msg) => setState(() => _lastAction = msg),
                    ),
                    const SizedBox(height: KSpace.xxxl),
                    const _SectionHeader(
                      title: 'Motion check',
                      subtitle: 'Isolated interactions, haptics, and reduce-motion check',
                    ),
                    const SizedBox(height: KSpace.md),
                    MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: activeScaler,
                        disableAnimations:
                            reduceMotion || _simulateReduceMotion,
                      ),
                      child: _MotionCheckSection(
                        buttonEnabled: _motionCheckButtonEnabled,
                        chipVariant: _motionCheckChipVariant,
                        segment: _motionCheckSegment,
                        simulateReduceMotion: _simulateReduceMotion,
                        onToggleButtonEnabled: () => setState(
                          () => _motionCheckButtonEnabled =
                              !_motionCheckButtonEnabled,
                        ),
                        onCycleChip: () => setState(() {
                          _motionCheckChipVariant =
                              switch (_motionCheckChipVariant) {
                                KChipVariant.standard => KChipVariant.selected,
                                KChipVariant.selected => KChipVariant.suggested,
                                KChipVariant.suggested => KChipVariant.standard,
                              };
                        }),
                        onSegmentChanged: (v) =>
                            setState(() => _motionCheckSegment = v),
                        onToggleReduceMotion: () => setState(
                          () => _simulateReduceMotion = !_simulateReduceMotion,
                        ),
                      ),
                    ),
                    const SizedBox(height: KSpace.xxxl),
                    const _SectionHeader(
                      title: 'UI kit — inputs, amounts, toast & skeleton',
                      subtitle: 'Blur/submit validation, tabular amounts, overlay toast, static skeletons',
                    ),
                    const SizedBox(height: KSpace.md),
                    _Step3bSection(
                      altAmount: _altAmount,
                      onToggleAmount: () =>
                          setState(() => _altAmount = !_altAmount),
                      onAction: (msg) => setState(() => _lastAction = msg),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaleControlBar extends StatelessWidget {
  const _ScaleControlBar({
    required this.textScale,
    required this.onSelectScale,
  });

  final double textScale;
  final ValueChanged<double> onSelectScale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: KSpace.xl,
        vertical: KSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Text scale',
              style: KText.rowTitle.copyWith(color: context.kColors.ink),
            ),
          ),
          _ScalePill(
            label: '100%',
            selected: textScale == 1.0,
            onTap: () => onSelectScale(1.0),
          ),
          const SizedBox(width: KSpace.sm),
          _ScalePill(
            label: '200%',
            selected: textScale == 2.0,
            onTap: () => onSelectScale(2.0),
          ),
        ],
      ),
    );
  }
}

class _ScalePill extends StatelessWidget {
  const _ScalePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Set text scale to $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KRadius.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: KSize.touchMin,
            minHeight: KSize.touchMin,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.lg,
              vertical: KSpace.md,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? context.kColors.ink
                  : context.kColors.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: KText.secondary.copyWith(
                color: selected ? context.kColors.onInk : context.kColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: KText.sectionTitle.copyWith(color: context.kColors.ink),
        ),
        const SizedBox(height: KSpace.xs),
        Text(
          subtitle,
          style: KText.secondary.copyWith(color: context.kColors.textSecondary),
        ),
      ],
    );
  }
}

class _TokenCard extends StatelessWidget {
  const _TokenCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(KSpace.lg),
      decoration: BoxDecoration(
        color: context.kColors.surface,
        borderRadius: BorderRadius.circular(KRadius.card),
        border: Border.all(
          color: context.kColors.hairline,
          width: KStroke.hairline,
        ),
      ),
      child: child,
    );
  }
}

class _ColourSection extends StatelessWidget {
  const _ColourSection();

  String _hex(Color c) {
    final argb = c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
    return c.a >= 0.999 ? '#${argb.substring(2)}' : '#$argb';
  }

  List<({String name, Color color, String hex, String role})> _items(
    KPalette p,
  ) => [
    (
      name: 'canvas',
      color: p.canvas,
      hex: _hex(p.canvas),
      role: 'Screen background',
    ),
    (
      name: 'canvasSticky',
      color: p.canvasSticky,
      hex: _hex(p.canvasSticky),
      role: 'Sticky Activity date headers',
    ),
    (
      name: 'surface',
      color: p.surface,
      hex: _hex(p.surface),
      role: 'Cards, list groups, sheet fallback',
    ),
    (
      name: 'surfaceFloating',
      color: p.surfaceFloating,
      hex: _hex(p.surfaceFloating),
      role: 'Floating chrome solid fallback',
    ),
    (
      name: 'surfaceMuted',
      color: p.surfaceMuted,
      hex: _hex(p.surfaceMuted),
      role: 'Inputs, unselected chips, tracks',
    ),
    (
      name: 'silver',
      color: p.silver,
      hex: _hex(p.silver),
      role: 'Bars, dividers, disabled fills',
    ),
    (
      name: 'borderStrong',
      color: p.borderStrong,
      hex: _hex(p.borderStrong),
      role: 'Control boundaries (>= 3:1)',
    ),
    (
      name: 'hairline',
      color: p.hairline,
      hex: _hex(p.hairline),
      role: '1 px borders and separators',
    ),
    (
      name: 'ink',
      color: p.ink,
      hex: _hex(p.ink),
      role: 'Primary text, primary buttons',
    ),
    (
      name: 'onInk',
      color: p.onInk,
      hex: _hex(p.onInk),
      role: 'Text and icons on ink',
    ),
    (
      name: 'textSecondary',
      color: p.textSecondary,
      hex: _hex(p.textSecondary),
      role: 'Secondary text, inactive icons',
    ),
    (
      name: 'received',
      color: p.received,
      hex: _hex(p.received),
      role: 'Money received and refunds only',
    ),
    (
      name: 'destructive',
      color: p.destructive,
      hex: _hex(p.destructive),
      role: 'Delete actions only',
    ),
    (
      name: 'scrim',
      color: p.scrim,
      hex: _hex(p.scrim),
      role: 'Backdrop behind sheets',
    ),
    (
      name: 'shadow',
      color: p.shadow,
      hex: _hex(p.shadow),
      role: 'Floating bar and sheet shadow',
    ),
    (
      name: 'thumb',
      color: p.thumb,
      hex: _hex(p.thumb),
      role: 'Segmented control thumb',
    ),
    (
      name: 'navBead',
      color: p.navBead,
      hex: _hex(p.navBead),
      role: 'Active tab bar bead',
    ),
    (
      name: 'glassFillTop',
      color: p.glassFillTop,
      hex: _hex(p.glassFillTop),
      role: 'Glass chrome top stop',
    ),
    (
      name: 'glassFillBottom',
      color: p.glassFillBottom,
      hex: _hex(p.glassFillBottom),
      role: 'Glass chrome bottom stop',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final items = _items(p);
    return _TokenCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: KSpace.md),
              const Divider(),
              const SizedBox(height: KSpace.md),
            ],
            Row(
              children: [
                Container(
                  width: KSize.iconCircle,
                  height: KSize.iconCircle,
                  decoration: BoxDecoration(
                    color: items[i].color,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    border: Border.all(
                      color: context.kColors.borderStrong,
                      width: KStroke.hairline,
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].name,
                        style: KText.rowTitle.copyWith(
                          color: context.kColors.ink,
                        ),
                      ),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        '${items[i].hex} · ${items[i].role}',
                        style: KText.secondary.copyWith(
                          color: context.kColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TypographySection extends StatelessWidget {
  const _TypographySection({required this.heroScaler});

  final TextScaler heroScaler;

  static const _styles =
      <({String name, TextStyle style, String sample, bool isHero})>[
        (
          name: 'hero (48 / 56, max 130%)',
          style: KText.hero,
          sample: '₹1,24,350.50',
          isHero: true,
        ),
        (
          name: 'displayHero (56, max 130%)',
          style: KText.displayHero,
          sample: '₹18,750.50',
          isHero: true,
        ),
        (
          name: 'display (40 / 44)',
          style: KText.display,
          sample: 'Quietly in order',
          isHero: false,
        ),
        (
          name: 'monthTitle (30 / 33)',
          style: KText.monthTitle,
          sample: 'November',
          isHero: false,
        ),
        (
          name: 'title (34 / 40)',
          style: KText.title,
          sample: 'Activity',
          isHero: false,
        ),
        (
          name: 'sectionTitle (20 / 26)',
          style: KText.sectionTitle,
          sample: 'By category',
          isHero: false,
        ),
        (
          name: 'rowTitle (16 / 22)',
          style: KText.rowTitle,
          sample: 'Dinner with friends',
          isHero: false,
        ),
        (
          name: 'rowAmount (16 / 22, tabular)',
          style: KText.rowAmount,
          sample: '−₹450',
          isHero: false,
        ),
        (
          name: 'body (15 / 22)',
          style: KText.body,
          sample: 'Categories appear as you add expenses.',
          isHero: false,
        ),
        (
          name: 'secondary (13 / 18)',
          style: KText.secondary,
          sample: 'Food & Dining · UPI · Today',
          isHero: false,
        ),
        (
          name: 'caption (12 / 16)',
          style: KText.caption,
          sample: 'Spent in November',
          isHero: false,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _styles.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: KSpace.lg),
              const Divider(),
              const SizedBox(height: KSpace.lg),
            ],
            Text(
              _styles[i].name,
              style: KText.caption.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.xs),
            if (_styles[i].isHero)
              MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: heroScaler),
                child: Text(
                  _styles[i].sample,
                  style: _styles[i].style.copyWith(color: context.kColors.ink),
                ),
              )
            else
              Text(
                _styles[i].sample,
                style: _styles[i].style.copyWith(color: context.kColors.ink),
              ),
          ],
        ],
      ),
    );
  }
}

class _SpacingAndSizeSection extends StatelessWidget {
  const _SpacingAndSizeSection();

  static const _spacingItems = <({String name, double value})>[
    (name: 'xs', value: KSpace.xs),
    (name: 'sm', value: KSpace.sm),
    (name: 'md', value: KSpace.md),
    (name: 'lg', value: KSpace.lg),
    (name: 'xl', value: KSpace.xl),
    (name: 'xxl', value: KSpace.xxl),
    (name: 'xxxl', value: KSpace.xxxl),
    (name: 'huge', value: KSpace.huge),
  ];

  static const _sizeItems = <({String name, double value})>[
    (name: 'handleHeight', value: KSize.handleHeight),
    (name: 'barTrack', value: KSize.barTrack),
    (name: 'tabBarOffset', value: KSize.tabBarOffset),
    (name: 'fadeHeight', value: KSize.fadeHeight),
    (name: 'iconCircle / handleWidth', value: KSize.iconCircle),
    (name: 'touchMin', value: KSize.touchMin),
    (name: 'button / keypadKey', value: KSize.button),
    (name: 'input', value: KSize.input),
    (name: 'listRowMin / tabBar', value: KSize.listRowMin),
    (name: 'scrollBottomPad', value: KSize.scrollBottomPad),
  ];

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'KSpace',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.md),
          for (final item in _spacingItems) ...[
            Row(
              children: [
                SizedBox(
                  width: KSize.scrollBottomPad,
                  child: Text(
                    '${item.name} (${item.value.toInt()})',
                    style: KText.secondary.copyWith(
                      color: context.kColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Container(
                  width: item.value,
                  height: KSize.barTrack,
                  decoration: BoxDecoration(
                    color: context.kColors.ink,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.sm),
          ],
          const Divider(),
          const SizedBox(height: KSpace.md),
          Text(
            'KSize',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.md),
          for (final item in _sizeItems) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: KText.body.copyWith(color: context.kColors.ink),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Text(
                  '${item.value.toInt()} dp',
                  style: KText.rowAmount.copyWith(
                    color: context.kColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.sm),
          ],
        ],
      ),
    );
  }
}

class _RadiusSection extends StatelessWidget {
  const _RadiusSection();

  static const _items = <({String name, double radius})>[
    (name: 'input (16)', radius: KRadius.input),
    (name: 'card (24)', radius: KRadius.card),
    (name: 'sheet (32)', radius: KRadius.sheet),
    (name: 'pill (999)', radius: KRadius.pill),
  ];

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Wrap(
        spacing: KSpace.lg,
        runSpacing: KSpace.lg,
        children: [
          for (final item in _items)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: KSize.listRowMin,
                  height: KSize.listRowMin,
                  decoration: BoxDecoration(
                    color: context.kColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(item.radius),
                    border: Border.all(
                      color: context.kColors.borderStrong,
                      width: KStroke.hairline,
                    ),
                  ),
                ),
                const SizedBox(height: KSpace.sm),
                Text(
                  item.name,
                  style: KText.caption.copyWith(
                    color: context.kColors.textSecondary,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MotionSection extends StatelessWidget {
  const _MotionSection({
    required this.expanded,
    required this.reduceMotion,
    required this.duration,
    required this.curve,
    required this.onToggle,
  });

  final bool expanded;
  final bool reduceMotion;
  final Duration duration;
  final Curve curve;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final pair in KMotion.pairs) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    pair.name,
                    style: KText.rowTitle.copyWith(color: context.kColors.ink),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Flexible(
                  child: Text(
                    '${pair.enter.inMilliseconds} ms in / ${pair.exit.inMilliseconds} ms out',
                    textAlign: TextAlign.end,
                    style: KText.secondary.copyWith(
                      color: context.kColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.sm),
          ],
          const Divider(),
          const SizedBox(height: KSpace.md),
          Text(
            'reduceMotion: ${KMotion.reduceMotion.inMilliseconds} ms fade · '
            'system reduce motion: ${reduceMotion ? 'on' : 'off'}',
            style: KText.secondary.copyWith(
              color: context.kColors.textSecondary,
            ),
          ),
          const SizedBox(height: KSpace.lg),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onToggle,
                  child: Text(expanded ? 'Reset sample' : 'Animate sample'),
                ),
              ),
              const SizedBox(width: KSpace.lg),
              AnimatedOpacity(
                opacity: expanded ? 1.0 : 0.45,
                duration: duration,
                curve: curve,
                child: AnimatedScale(
                  scale: reduceMotion ? 1.0 : (expanded ? 1.0 : 0.96),
                  duration: duration,
                  curve: curve,
                  child: Container(
                    width: KSize.touchMin,
                    height: KSize.touchMin,
                    decoration: BoxDecoration(
                      color: context.kColors.ink,
                      borderRadius: BorderRadius.circular(KRadius.input),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ButtonsAndChipsSection extends StatelessWidget {
  const _ButtonsAndChipsSection({
    required this.lastAction,
    required this.onAction,
  });

  final String lastAction;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lastAction,
            style: KText.secondary.copyWith(
              color: context.kColors.textSecondary,
            ),
          ),
          const SizedBox(height: KSpace.lg),
          Text(
            'Buttons',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          Wrap(
            spacing: KSpace.sm,
            runSpacing: KSpace.sm,
            children: [
              KButton(
                label: 'Primary',
                onPressed: () => onAction('Pressed Primary button'),
              ),
              KButton(
                label: 'With icon',
                leadingIcon: const KIcon('plus', size: KSpace.xl),
                onPressed: () => onAction('Pressed With icon button'),
              ),
              KButton(
                label: 'Secondary',
                variant: KButtonVariant.secondary,
                onPressed: () => onAction('Pressed Secondary button'),
              ),
              KButton(
                label: 'Ghost',
                variant: KButtonVariant.ghost,
                onPressed: () => onAction('Pressed Ghost button'),
              ),
              KButton(
                label: 'Destructive',
                variant: KButtonVariant.destructive,
                onPressed: () => onAction('Pressed Destructive button'),
              ),
              const KButton(
                label: 'Disabled',
                onPressed: null,
                disabledReason: 'Enter an amount first',
              ),
            ],
          ),
          const SizedBox(height: KSpace.xl),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            'Chips',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          Wrap(
            spacing: KSpace.sm,
            runSpacing: KSpace.sm,
            children: [
              KChip(
                label: 'Food & Dining',
                onPressed: () => onAction('Tapped standard chip'),
              ),
              KChip(
                label: 'Transport',
                variant: KChipVariant.selected,
                onPressed: () => onAction('Tapped selected chip'),
              ),
              KChip(
                label: 'Coffee',
                variant: KChipVariant.suggested,
                onPressed: () => onAction('Tapped suggested chip'),
              ),
              const KChip(
                label: 'Archived',
                onPressed: null,
                disabledReason: 'Archived category',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContainersAndRowsSection extends StatelessWidget {
  const _ContainersAndRowsSection({
    required this.segment,
    required this.onSegmentChanged,
    required this.onAction,
  });

  final String segment;
  final ValueChanged<String> onSegmentChanged;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Segmented control',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.sm),
              KSegmentedControl<String>(
                options: const [
                  KSegmentOption(value: 'spent', label: 'Spent'),
                  KSegmentOption(value: 'received', label: 'Received'),
                  KSegmentOption(value: 'transfer', label: 'Transfer'),
                ],
                selectedValue: segment,
                onChanged: onSegmentChanged,
              ),
              const SizedBox(height: KSpace.md),
              const KSegmentedControl<String>(
                options: [
                  KSegmentOption(value: 'spent', label: 'Spent'),
                  KSegmentOption(value: 'received', label: 'Received'),
                ],
                selectedValue: 'spent',
                onChanged: null,
                disabledReason: 'Locked while editing',
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              KListRow(
                title: 'Dinner with friends',
                subtitle: 'Food & Dining · UPI',
                trailingAmount: '−₹450',
                showDivider: true,
                onTap: () => onAction('Opened Dinner row'),
              ),
              KListRow(
                title: 'Cab fare refund',
                subtitle: 'Transport · UPI',
                trailingAmount: '+₹180',
                trailingBadge: 'Refund',
                amountTone: KAmountTone.received,
                showDivider: true,
                onTap: () => onAction('Opened Refund row'),
              ),
              const KListRow(
                title: 'To Cash wallet',
                subtitle: 'UPI → Cash',
                trailingAmount: '₹2,000',
                amountTone: KAmountTone.transfer,
                leadingIcon: KIcon('swap', size: KSpace.xl),
                enabled: false,
                disabledReason: 'Transfers locked in preview',
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          onTap: () => onAction('Tapped interactive KCard'),
          semanticLabel: 'Interactive summary card',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Interactive KCard',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.xs),
              Text(
                'Tap to test press scale and focus ring',
                style: KText.secondary.copyWith(
                  color: context.kColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          child: KEmptyState(
            title: 'No transactions yet',
            message: 'Your first record will appear here.',
            actionLabel: 'Add expense',
            onAction: () => onAction('Tapped EmptyState action'),
          ),
        ),
      ],
    );
  }
}

class _MotionCheckSection extends StatelessWidget {
  const _MotionCheckSection({
    required this.buttonEnabled,
    required this.chipVariant,
    required this.segment,
    required this.simulateReduceMotion,
    required this.onToggleButtonEnabled,
    required this.onCycleChip,
    required this.onSegmentChanged,
    required this.onToggleReduceMotion,
  });

  final bool buttonEnabled;
  final KChipVariant chipVariant;
  final String segment;
  final bool simulateReduceMotion;
  final VoidCallback onToggleButtonEnabled;
  final VoidCallback onCycleChip;
  final ValueChanged<String> onSegmentChanged;
  final VoidCallback onToggleReduceMotion;

  @override
  Widget build(BuildContext context) {
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KChip(
            label: simulateReduceMotion
                ? 'Reduce motion: ON'
                : 'Simulate reduce motion',
            variant: simulateReduceMotion
                ? KChipVariant.selected
                : KChipVariant.standard,
            onPressed: onToggleReduceMotion,
          ),
          const SizedBox(height: KSpace.lg),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            '1. Segmented pill slide & haptic',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          KSegmentedControl<String>(
            options: const [
              KSegmentOption(value: 'spent', label: 'Spent'),
              KSegmentOption(value: 'received', label: 'Received'),
              KSegmentOption(value: 'transfer', label: 'Transfer'),
            ],
            selectedValue: segment,
            onChanged: onSegmentChanged,
          ),
          const SizedBox(height: KSpace.lg),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            '2. Chip cycle (standard → selected → suggested)',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          KChip(label: 'Coffee', variant: chipVariant, onPressed: onCycleChip),
          const SizedBox(height: KSpace.lg),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            '3. Button touch-down tone & enable/disable cross-fade',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          Wrap(
            spacing: KSpace.sm,
            runSpacing: KSpace.sm,
            children: [
              KButton(
                label: 'Hold or tap me',
                onPressed: buttonEnabled ? () {} : null,
                disabledReason: 'Disabled via toggle',
              ),
              KButton(
                label: buttonEnabled ? 'Disable button' : 'Enable button',
                variant: KButtonVariant.secondary,
                onPressed: onToggleButtonEnabled,
              ),
            ],
          ),
          const SizedBox(height: KSpace.lg),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            '4. Row & card fill tint (no ripple)',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          KCard(
            padding: EdgeInsets.zero,
            onTap: () {},
            semanticLabel: 'Motion check card',
            child: KListRow(
              title: 'Hold row to check tint',
              subtitle: 'Fades in on touch-down, out on release',
              trailingAmount: '−₹120',
              onTap: () {},
            ),
          ),
          const SizedBox(height: KSpace.lg),
          const Divider(),
          const SizedBox(height: KSpace.lg),
          Text(
            '5. Width & scale layout check (320 / 360 / 393 dp)',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          for (final preset in _SegmentedViewportPreset.values) ...[
            Text(
              preset.label,
              style: KText.caption.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: preset.width,
                  child: KSegmentedControl<String>(
                    options: const [
                      KSegmentOption(value: 'spent', label: 'Spent'),
                      KSegmentOption(value: 'received', label: 'Received'),
                      KSegmentOption(value: 'transfer', label: 'Transfer'),
                    ],
                    selectedValue: segment,
                    onChanged: onSegmentChanged,
                  ),
                ),
              ),
            ),
            const SizedBox(height: KSpace.md),
          ],
        ],
      ),
    );
  }
}

enum _SegmentedViewportPreset {
  narrow320(320, '320 dp inner track'),
  compact360(360, '360 dp inner track'),
  phone393(393, '393 dp inner track');

  const _SegmentedViewportPreset(this.width, this.label);

  final double width;
  final String label;
}

class _Step3bSection extends StatelessWidget {
  const _Step3bSection({
    required this.altAmount,
    required this.onToggleAmount,
    required this.onAction,
  });

  final bool altAmount;
  final VoidCallback onToggleAmount;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Text fields',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.md),
              KTextField(
                label: 'Description',
                hintText: 'Dinner with friends',
                helperText: 'Validates when you leave the field or submit',
                validator: (value) => value.trim().length < 3
                    ? 'Enter at least 3 characters'
                    : null,
              ),
              const SizedBox(height: KSpace.lg),
              const KTextField(
                label: 'Numeric amount (later)',
                hintText: '0.00',
                numeric: true,
                errorText: 'Amount must be greater than zero',
              ),
              const SizedBox(height: KSpace.lg),
              const KTextField(
                label: 'Account',
                hintText: 'UPI',
                enabled: false,
                disabledReason: 'Account cannot be changed on a refund',
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount text (cross-fade <= 150 ms, hero capped 130%)',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.md),
              KAmountText(
                amount: altAmount ? '₹84,920' : '₹1,24,350.50',
                style: KAmountStyle.hero,
                textAlign: TextAlign.left,
              ),
              const SizedBox(height: KSpace.md),
              Wrap(
                spacing: KSpace.lg,
                runSpacing: KSpace.sm,
                children: [
                  KAmountText(amount: altAmount ? '−₹1,250' : '−₹450'),
                  const KAmountText(
                    amount: '+₹65,000',
                    tone: KAmountTone.received,
                  ),
                  const KAmountText(
                    amount: '₹2,000',
                    tone: KAmountTone.transfer,
                  ),
                ],
              ),
              const SizedBox(height: KSpace.md),
              KButton(
                label: 'Cross-fade amount',
                variant: KButtonVariant.secondary,
                onPressed: onToggleAmount,
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Toast',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.md),
              KToastBanner(
                message: 'Transaction deleted',
                undoLabel: 'Undo',
                onUndo: () => onAction('Tapped inline Undo'),
              ),
              const SizedBox(height: KSpace.md),
              Wrap(
                spacing: KSpace.sm,
                runSpacing: KSpace.sm,
                children: [
                  KButton(
                    label: 'Show 4s toast',
                    variant: KButtonVariant.secondary,
                    onPressed: () => KToast.show(context, message: 'Saved'),
                  ),
                  KButton(
                    label: 'Show 6s undo toast',
                    onPressed: () => KToast.show(
                      context,
                      message: 'Transaction deleted',
                      undoLabel: 'Undo',
                      onUndo: () => onAction('Restored from toast'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        const KCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [KSkeletonRow(showDivider: true), KSkeletonRow()],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount keypad',
                style: KText.rowTitle.copyWith(color: context.kColors.ink),
              ),
              const SizedBox(height: KSpace.md),
              KAmountKeypad(
                onKeyPressed: (key) => onAction(switch (key) {
                  AmountDigitKey(:final digit) => 'Keypad pressed $digit',
                  AmountDecimalKey() => 'Keypad pressed decimal point',
                  AmountBackspaceKey() => 'Keypad pressed delete',
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
