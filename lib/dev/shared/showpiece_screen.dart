import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Debug-only gallery (`More -> Showpiece`) for owner visual review of
/// Refresh v2 Part 2 showpiece components:
/// - (a) Instrument Serif 64 vs Geist 48/56 hero comparison (do not pick here)
/// - (b) [KCountUp] integer-paise count-up
/// - (c) [KAmbientGlow] behind a [KGlass] card
/// - (d) [KSparkline] one-time draw with static fill and live endpoint ping
class ShowpieceScreen extends ConsumerStatefulWidget {
  const ShowpieceScreen({super.key});

  @override
  ConsumerState<ShowpieceScreen> createState() => _ShowpieceScreenState();
}

class _ShowpieceScreenState extends ConsumerState<ShowpieceScreen> {
  static final List<Money> _comparisonAmounts = <Money>[
    Money.zero,
    Money.fromRupees(450),
    Money.fromRupees(124350, 50),
    Money.fromRupees(999999999, 99),
  ];

  static final Money _monthA = Money.fromRupees(38420, 50);
  static final Money _monthB = Money.fromRupees(52910);

  static const List<int> _sampleCumulativePaise = <int>[
    0,
    45000,
    120000,
    185050,
    240000,
    312500,
    384205,
    410000,
    462000,
    529100,
  ];

  double _previewScale = 1.0;
  bool _showMonthB = false;
  int _sparklineRun = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final activeMonthAmount = _showMonthB ? _monthB : _monthA;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(title: const Text('Showpiece')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KSpace.xl),
          children: [
            // (a) Hero typography comparison
            Text(
              'Hero amount comparison',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'Compare Instrument Serif 64 (rupee falls back to Geist) against '
              'Geist 48/56. Scaled with FittedBox so amounts never truncate.',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.md),
            KSegmentedControl<double>(
              options: const [
                KSegmentOption(value: 1.0, label: '1.0x'),
                KSegmentOption(value: 1.3, label: '1.3x'),
                KSegmentOption(value: 2.0, label: '2.0x'),
              ],
              selectedValue: _previewScale,
              onChanged: (value) => setState(() => _previewScale = value),
            ),
            const SizedBox(height: KSpace.md),
            KCard(
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(_previewScale)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _comparisonAmounts.length; i++) ...[
                      if (i > 0) ...[
                        const SizedBox(height: KSpace.md),
                        const Divider(),
                        const SizedBox(height: KSpace.md),
                      ],
                      Text(
                        'Instrument Serif 64',
                        style: KText.caption.copyWith(
                          color: context.kColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: KSpace.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _comparisonAmounts[i].format(),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: KText.serifHeroComparison.copyWith(
                            color: context.kColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: KSpace.sm),
                      Text(
                        'Geist 48/56',
                        style: KText.caption.copyWith(
                          color: context.kColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: KSpace.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _comparisonAmounts[i].format(),
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: KText.hero.copyWith(
                            color: context.kColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: KSpace.xxl),

            // (b) KCountUp demo
            Text(
              'KCountUp (Home totals only)',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'Interpolates integer paise in 900 ms via Money. Semantics '
              'announces the final amount immediately.',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.md),
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _showMonthB ? 'December' : 'November',
                    style: KText.caption.copyWith(
                      color: context.kColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: KSpace.xs),
                  KCountUp(value: activeMonthAmount),
                  const SizedBox(height: KSpace.md),
                  KButton(
                    label: 'Change month',
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => setState(() => _showMonthB = !_showMonthB),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KSpace.xxl),

            // (c) KAmbientGlow behind KGlass card
            Text(
              'KAmbientGlow + KGlass',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'Pre-rendered radial blobs drifting with transform only. '
              'Respects Effects toggle, TickerMode, and reduce-motion.',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(KRadius.card),
              child: KAmbientGlow(
                child: Padding(
                  padding: const EdgeInsets.all(KSpace.xl),
                  child: KGlass(
                    borderRadius: BorderRadius.circular(KRadius.card),
                    padding: const EdgeInsets.all(KSpace.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spent this month',
                          style: KText.secondary.copyWith(
                            color: context.kColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: KSpace.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            activeMonthAmount.format(),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            style: KText.hero.copyWith(
                              color: context.kColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: KSpace.xxl),

            // (e) .hero + spotlight gradient surface preview
            Text(
              'KHeroSurface (.hero + spotlight)',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.sm),
            KHeroSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spent in November',
                    style: KText.secondary.copyWith(
                      color: KColors.dark.textSecondary,
                    ),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    activeMonthAmount.format(),
                    style: KText.hero.copyWith(color: KColors.dark.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KSpace.xxl),

            // (d) KSparkline demo
            Text(
              'KSparkline',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.xs),
            Text(
              'One-time path draw (900 ms), static vertical fill, and live '
              'endpoint ping disabled under reduce-motion or ambient OFF.',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            const SizedBox(height: KSpace.md),
            KCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KSparkline(
                    key: ValueKey<int>(_sparklineRun),
                    values: _sampleCumulativePaise,
                    height: KSize.listRowMin + KSpace.xl,
                  ),
                  const SizedBox(height: KSpace.md),
                  KButton(
                    label: 'Replay',
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => setState(() => _sparklineRun++),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
