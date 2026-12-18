import 'dart:math' as math;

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

    return Scaffold(
      appBar: AppBar(title: const Text('Design system')),
      body: SafeArea(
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
                  padding: const EdgeInsets.fromLTRB(
                    KSpace.xl,
                    KSpace.lg,
                    KSpace.xl,
                    KSpace.xxxl,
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
                      subtitle:
                          'Geist + Instrument Serif (hero capped at 130%)',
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
              style: KText.rowTitle.copyWith(color: KColors.ink),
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
              color: selected ? KColors.ink : KColors.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: KText.secondary.copyWith(
                color: selected ? KColors.onInk : KColors.ink,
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
        Text(title, style: KText.sectionTitle.copyWith(color: KColors.ink)),
        const SizedBox(height: KSpace.xs),
        Text(
          subtitle,
          style: KText.secondary.copyWith(color: KColors.textSecondary),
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
        color: KColors.surface,
        borderRadius: BorderRadius.circular(KRadius.card),
        border: Border.all(color: KColors.hairline, width: KStroke.hairline),
      ),
      child: child,
    );
  }
}

class _ColourSection extends StatelessWidget {
  const _ColourSection();

  static const _items = <({String name, Color color, String hex, String role})>[
    (
      name: 'canvas',
      color: KColors.canvas,
      hex: '#F3F3F1',
      role: 'Screen background',
    ),
    (
      name: 'surface',
      color: KColors.surface,
      hex: '#FFFFFF',
      role: 'Cards, list groups, sheets',
    ),
    (
      name: 'surfaceFloating',
      color: KColors.surfaceFloating,
      hex: '#EBFFFFFF (92%)',
      role: 'Floating tab bar only',
    ),
    (
      name: 'surfaceMuted',
      color: KColors.surfaceMuted,
      hex: '#E9E9E7',
      role: 'Inputs, unselected chips, tracks',
    ),
    (
      name: 'silver',
      color: KColors.silver,
      hex: '#C9CCD1',
      role: 'Bars, dividers, disabled fills',
    ),
    (
      name: 'borderStrong',
      color: KColors.borderStrong,
      hex: '#888C93',
      role: 'Control boundaries',
    ),
    (
      name: 'hairline',
      color: KColors.hairline,
      hex: 'rgba(11,11,12,0.08)',
      role: '1 px borders and separators',
    ),
    (
      name: 'ink',
      color: KColors.ink,
      hex: '#0B0B0C',
      role: 'Primary text, primary buttons',
    ),
    (
      name: 'onInk',
      color: KColors.onInk,
      hex: '#FFFFFF',
      role: 'Text and icons on ink',
    ),
    (
      name: 'textSecondary',
      color: KColors.textSecondary,
      hex: '#62666D',
      role: 'Secondary text, inactive icons',
    ),
    (
      name: 'received',
      color: KColors.received,
      hex: '#14724A',
      role: 'Money received and refunds only',
    ),
    (
      name: 'destructive',
      color: KColors.destructive,
      hex: '#C23B2E',
      role: 'Delete actions only',
    ),
    (
      name: 'scrim',
      color: KColors.scrim,
      hex: 'rgba(11,11,12,0.40)',
      role: 'Backdrop behind sheets',
    ),
    (
      name: 'shadow',
      color: KColors.shadow,
      hex: 'rgba(11,11,12,0.10)',
      role: 'Floating bar and sheet shadow',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _TokenCard(
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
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
                    color: _items[i].color,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    border: Border.all(
                      color: KColors.borderStrong,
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
                        _items[i].name,
                        style: KText.rowTitle.copyWith(color: KColors.ink),
                      ),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        '${_items[i].hex} · ${_items[i].role}',
                        style: KText.secondary.copyWith(
                          color: KColors.textSecondary,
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
          name: 'serifDisplay (40 / 44)',
          style: KText.serifDisplay,
          sample: 'Quietly in order',
          isHero: false,
        ),
        (
          name: 'serifMonth (30 / 34)',
          style: KText.serifMonth,
          sample: 'November',
          isHero: false,
        ),
        (
          name: 'title (28 / 34)',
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
              style: KText.caption.copyWith(color: KColors.textSecondary),
            ),
            const SizedBox(height: KSpace.xs),
            if (_styles[i].isHero)
              MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: heroScaler),
                child: Text(
                  _styles[i].sample,
                  style: _styles[i].style.copyWith(color: KColors.ink),
                ),
              )
            else
              Text(
                _styles[i].sample,
                style: _styles[i].style.copyWith(color: KColors.ink),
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
          Text('KSpace', style: KText.rowTitle.copyWith(color: KColors.ink)),
          const SizedBox(height: KSpace.md),
          for (final item in _spacingItems) ...[
            Row(
              children: [
                SizedBox(
                  width: KSize.scrollBottomPad,
                  child: Text(
                    '${item.name} (${item.value.toInt()})',
                    style: KText.secondary.copyWith(
                      color: KColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Container(
                  width: item.value,
                  height: KSize.barTrack,
                  decoration: BoxDecoration(
                    color: KColors.ink,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.sm),
          ],
          const Divider(),
          const SizedBox(height: KSpace.md),
          Text('KSize', style: KText.rowTitle.copyWith(color: KColors.ink)),
          const SizedBox(height: KSpace.md),
          for (final item in _sizeItems) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: KText.body.copyWith(color: KColors.ink),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Text(
                  '${item.value.toInt()} dp',
                  style: KText.rowAmount.copyWith(color: KColors.textSecondary),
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
                    color: KColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(item.radius),
                    border: Border.all(
                      color: KColors.borderStrong,
                      width: KStroke.hairline,
                    ),
                  ),
                ),
                const SizedBox(height: KSpace.sm),
                Text(
                  item.name,
                  style: KText.caption.copyWith(color: KColors.textSecondary),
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
                    style: KText.rowTitle.copyWith(color: KColors.ink),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Flexible(
                  child: Text(
                    '${pair.enter.inMilliseconds} ms in / ${pair.exit.inMilliseconds} ms out',
                    textAlign: TextAlign.end,
                    style: KText.secondary.copyWith(
                      color: KColors.textSecondary,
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
            style: KText.secondary.copyWith(color: KColors.textSecondary),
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
                      color: KColors.ink,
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
