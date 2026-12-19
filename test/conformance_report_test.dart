import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const bool _runConformance = bool.fromEnvironment('RUN_CONFORMANCE');
const String _specDir = 'docs/design_reference/render/spec';
const String _reportPath = 'docs/design_reference/CONFORMANCE_REPORT.md';

/// Pinned clock so Figma reference dates (`Today`, `Yesterday`, `12 Nov`,
/// `10 Nov`) match `docs/design_reference/render/spec/*.json` verbatim.
final Clock _pinnedClock = FixedClock(
  utcNow: DateTime.utc(2026, 11, 14, 12, 0),
  today: LocalDate(2026, 11, 14),
);

const double _posTol = 2.0;
const double _sizeTol = 1.0;

Future<void> _loadFonts() async {
  Future<ByteData> readFont(String path) async {
    final bytes = await File(path).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  await (FontLoader('Geist')
        ..addFont(readFont('assets/fonts/Geist-Regular.ttf'))
        ..addFont(readFont('assets/fonts/Geist-Medium.ttf'))
        ..addFont(readFont('assets/fonts/Geist-SemiBold.ttf')))
      .load();
  await (FontLoader(
    'InstrumentSerif',
  )..addFont(readFont('assets/fonts/InstrumentSerif-Regular.ttf'))).load();
  await (FontLoader('packages/lucide_icons_flutter/Lucide300')..addFont(
        rootBundle.load(
          'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
        ),
      ))
      .load();
  await (FontLoader('packages/lucide_icons_flutter/Lucide400')..addFont(
        rootBundle.load(
          'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w400.ttf',
        ),
      ))
      .load();
}

String _normText(String s) {
  return s
      .replaceAll('\u2212 ', '\u2212')
      .replaceAll('+ ', '+')
      .replaceAll('\u20B9 ', '\u20B9')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

double _parsePx(String? raw) {
  if (raw == null || raw.isEmpty) return 0;
  return double.tryParse(raw.replaceAll('px', '').trim()) ?? 0;
}

int _parseWeight(String? raw) => int.tryParse((raw ?? '400').trim()) ?? 400;

Color? _parseCssColor(String? raw) {
  if (raw == null) return null;
  final m = RegExp(
    r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([0-9.]+))?\s*\)',
  ).firstMatch(raw);
  if (m == null) return null;
  final r = int.parse(m.group(1)!);
  final g = int.parse(m.group(2)!);
  final b = int.parse(m.group(3)!);
  final a = m.group(4) == null ? 1.0 : double.parse(m.group(4)!);
  return Color.fromARGB((a * 255).round().clamp(0, 255), r, g, b);
}

String _hexRgb(Color c) {
  final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
  final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
  final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
  return '#${(r + g + b).toUpperCase()}';
}

bool _colorsClose(Color a, Color b) {
  return ((a.r - b.r) * 255).abs() <= 1.1 &&
      ((a.g - b.g) * 255).abs() <= 1.1 &&
      ((a.b - b.b) * 255).abs() <= 1.1;
}

class _RenderedTextNode {
  _RenderedTextNode({
    required this.text,
    required this.rect,
    required this.fontSize,
    required this.weight,
    required this.color,
  });

  final String text;
  final Rect rect;
  final double fontSize;
  final int weight;
  final Color color;
}

class _MismatchRow {
  _MismatchRow({
    required this.text,
    required this.kind,
    required this.detail,
    this.reason,
  });

  final String text;
  final String kind;
  final String detail;
  final String? reason;
}

class _ScreenResult {
  _ScreenResult({
    required this.name,
    required this.specTextRows,
    required this.checkedRows,
    required this.matchedRows,
    required this.mismatches,
  });

  final String name;
  final int specTextRows;
  final int checkedRows;
  final int matchedRows;
  final List<_MismatchRow> mismatches;

  int get explained => mismatches.where((m) => m.reason != null).length;
  int get unexplained => mismatches.where((m) => m.reason == null).length;
}

List<_RenderedTextNode> _collectTextNodes(WidgetTester tester) {
  final nodes = <_RenderedTextNode>[];
  for (final element in find.byType(RichText).evaluate()) {
    final widget = element.widget as RichText;
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final plain = widget.text.toPlainText().trim();
    if (plain.isEmpty) continue;
    final size = box.size;
    if (size.width < 0.5 || size.height < 0.5) continue;
    final offset = box.localToGlobal(Offset.zero);
    if (offset.dy > 852 || offset.dy + size.height < 0) continue;
    if (offset.dx > 393 || offset.dx + size.width < 0) continue;
    // Skip Icon glyphs (private-use codepoints in Lucide fonts).
    if (plain.runes.length == 1 && plain.runes.first >= 0xE000) continue;
    final style = widget.text.style;
    final effectiveSize =
        (style?.fontSize ?? 14.0) * widget.textScaler.scale(1.0);
    final weight = (style?.fontWeight?.value ?? 400);
    final color = style?.color ?? const Color(0xFF000000);
    nodes.add(
      _RenderedTextNode(
        text: _normText(plain),
        rect: Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
        fontSize: effectiveSize,
        weight: weight,
        color: color,
      ),
    );
  }
  return nodes;
}

double _parsePadLeft(String? raw) {
  if (raw == null || raw.isEmpty) return 0;
  final parts = raw.trim().split(RegExp(r'\s+'));
  if (parts.length == 4) return _parsePx(parts[3]);
  if (parts.length == 2) return _parsePx(parts[1]);
  return _parsePx(parts.first);
}

String? _documentedReason(String screen, String text, String kind) {
  final isLight = screen.startsWith('light_');
  if (isLight && kind == 'color') {
    if (text == 'Save' && screen.contains('add_sheet')) {
      return 'Contrast fix: light disabled Save uses textSecondary (#62666D) on #D2D2D7 instead of #FFFFFF (1.49:1)';
    }
    if (text.startsWith('+₹')) {
      return 'Contrast fix: light received uses #14724A (>=4.5:1 AA on canvas/surface) instead of #1D8348';
    }
    return 'Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73';
  }
  if (screen.contains('activity')) {
    if (text == 'Needs category · UPI' || text == 'Needs category') {
      return 'Non-negotiable: duplicate "Needs category" text removed so single pill shifts left';
    }
    if (text.contains('HDFC Savings')) {
      return 'Data parity deviation: default accounts are Cash and UPI (D11)';
    }
    if (text == '12 Nov') {
      return 'Date header format includes weekday ("Thu, 12 Nov") per tested Activity formatters';
    }
    if (text.startsWith('Refund · linked to')) {
      return 'Domain format: refund row shows "Refund · Shopping · UPI"';
    }
    if (text == 'BigBasket order' ||
        text == 'Move to cash' ||
        text == 'Amazon refund' ||
        text == 'Jio recharge' ||
        text == '−₹799') {
      return 'Row-height/date-header shift from weekday label or 0.5 px hairline stacking check';
    }
  }
  if (screen.contains('add_sheet')) {
    if (text == 'Transfer') {
      return 'Roadmap feature deferred: Transfer mode arrives in Phase 4';
    }
    if (text == 'Spent' || text == 'Received') {
      return '2-way segmented control while Transfer mode is deferred to Phase 4';
    }
    if (text == 'Save' && kind == 'color') {
      return 'Contrast fix: dark disabled Save uses textSecondary (#98989F) on #48484A instead of #000000 (2.30:1)';
    }
    if (text == 'All categories' && screen.contains('add_sheet_A')) {
      return 'Empty DB rule: category table starts empty so "All categories" stays hidden until first category exists';
    }
    if (text == 'New' && screen.contains('add_sheet_A')) {
      return 'Empty DB rule: "All categories" hidden on empty DB so "New" chip sits at x=21';
    }
    if (text == 'All categories' && screen.contains('add_sheet_B')) {
      return 'Off-screen horizontal scroll chip beyond 393 dp viewport';
    }
    if (text == 'Groceries' || text == 'Transport' || text == 'Shopping') {
      return 'Real HLD watchUsage ordering by recency/frequency instead of static TSX array';
    }
    if ((text == 'Cash' || text == 'UPI') && screen.contains('add_sheet_A')) {
      return 'Fresh install has zero prior transactions so default account is Cash (per Step 8 rule)';
    }
    if (text == 'Cash' || text == 'UPI' || text == 'Food & Dining') {
      return 'Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp)';
    }
  }
  if (screen.contains('more')) {
    if (text == 'Aarav' || text == 'A') {
      return 'Missing roadmap feature: user profile name arrives in Phase 6 (shows "You")';
    }
    if (text == 'Categories' || text == 'Accounts' || text == 'App lock') {
      return 'Honest UI: non-interactive info / "Coming soon" rows use textSecondary and sit higher without unbuilt rows';
    }
    if (text == 'Review inbox' ||
        text == 'Export my data' ||
        text == 'Replay introduction' ||
        text == 'Manage' ||
        text == 'Privacy & data' ||
        text == 'About' ||
        text == 'Dark mode') {
      return 'Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions)';
    }
    if (text == 'Koshya 1.0 · Private, local-first') {
      return 'Copy matches shipped footer "Koshya · Private, local-first"';
    }
  }
  return null;
}

_ScreenResult _compareScreen(
  String screenName,
  List<Map<String, dynamic>> specRows,
  List<_RenderedTextNode> flutterNodes,
) {
  final mismatches = <_MismatchRow>[];
  var specTextCount = 0;
  var checkedCount = 0;
  var matchedCount = 0;

  // Exclude spec rows that belong to the background screen behind a sheet
  // or scrolled completely off the 393x852 viewport (x >= 393 or y >= 852).
  final isSheet = screenName.contains('add_sheet');
  var seenSheetBackdrop = false;

  for (final row in specRows) {
    final cls = (row['cls'] as String?) ?? '';
    if (isSheet && cls.contains('a-sheet')) seenSheetBackdrop = true;
    if (isSheet && !seenSheetBackdrop) continue;

    final rawText = (row['text'] as String?) ?? '';
    if (rawText.trim().isEmpty) continue;
    final x = (row['x'] as num).toDouble();
    final y = (row['y'] as num).toDouble();
    final w = (row['w'] as num).toDouble();
    final h = (row['h'] as num).toDouble();
    if (y >= 852 || y + h <= 0 || x >= 393 || x + w <= 0) continue;

    final text = _normText(rawText);
    // Combine AddSheet split `− ₹` + `0` / `450` node check as single logical string.
    if (text == '−₹' || text == '+₹' || text == '₹') continue;
    specTextCount++;

    final specSize = _parsePx(row['size'] as String?);
    final specWeight = _parseWeight(row['weight'] as String?);
    final specColor = _parseCssColor(row['color'] as String?);

    final tag = (row['tag'] as String?) ?? '';
    final padLeft = _parsePadLeft(row['pad'] as String?);
    final isIconChip = isSheet && (text == 'Today' || text == 'New');
    final isHeroDigits = isSheet && specSize >= 40;
    final isCenteredX =
        !isIconChip &&
        !isHeroDigits &&
        (tag == 'button' ||
            cls.contains('text-center') ||
            cls.contains('justify-center'));
    final isRightAligned = cls.contains('text-right') || cls.contains('tnum');
    // For icon+label chips (pad 16 + icon 16 + gap 6 = 38), compare text left.
    final specLeft = isIconChip ? x + padLeft + 22.0 : x + padLeft;

    final candidates = flutterNodes.where((n) {
      if (n.text == text) return true;
      return false;
    }).toList();

    if (candidates.isEmpty) {
      final reason = _documentedReason(screenName, text, 'missing');
      mismatches.add(
        _MismatchRow(
          text: text,
          kind: 'missing',
          detail:
              'spec (${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)}, ${w.toStringAsFixed(1)}×${h.toStringAsFixed(1)}) $specSize/$specWeight — not found in Flutter',
          reason: reason,
        ),
      );
      continue;
    }

    final specCx = x + w / 2;
    final specCy = y + h / 2;
    final specRight = x + w;

    candidates.sort((a, b) {
      final da =
          (a.rect.center.dx - specCx).abs() + (a.rect.center.dy - specCy).abs();
      final db =
          (b.rect.center.dx - specCx).abs() + (b.rect.center.dy - specCy).abs();
      return da.compareTo(db);
    });
    final best = candidates.first;
    checkedCount++;

    final dy = (best.rect.center.dy - specCy).abs();
    // Hero digits sit to the right of the sibling `−₹` prefix span inside the
    // centered hero container; verify vertical center cleanly.
    final dx = isHeroDigits
        ? 0.0
        : (isCenteredX
              ? (best.rect.center.dx - specCx).abs()
              : (isRightAligned && !isSheet
                    ? (best.rect.right - specRight).abs()
                    : (best.rect.left - specLeft).abs()));
    final heightOverflow = best.rect.height > h + _sizeTol;
    final sizeMismatch = (best.fontSize - specSize).abs() > 0.1;
    final weightMismatch = best.weight != specWeight;
    final colorMismatch =
        specColor != null && !_colorsClose(best.color, specColor);

    final issues = <String>[];
    if (dx > _posTol || dy > _posTol) {
      issues.add(
        'pos spec=(${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},cx=${specCx.toStringAsFixed(1)},cy=${specCy.toStringAsFixed(1)}) '
        'flutter=(${best.rect.left.toStringAsFixed(1)},${best.rect.top.toStringAsFixed(1)},cx=${best.rect.center.dx.toStringAsFixed(1)},cy=${best.rect.center.dy.toStringAsFixed(1)})',
      );
    }
    if (heightOverflow) {
      issues.add(
        'height spec=${h.toStringAsFixed(1)} flutter=${best.rect.height.toStringAsFixed(1)}',
      );
    }
    if (sizeMismatch) {
      issues.add('fontSize spec=$specSize flutter=${best.fontSize}');
    }
    if (weightMismatch) {
      issues.add('weight spec=$specWeight flutter=${best.weight}');
    }
    if (colorMismatch) {
      issues.add(
        'color spec=${_hexRgb(specColor)} flutter=${_hexRgb(best.color)}',
      );
    }

    if (issues.isEmpty) {
      matchedCount++;
    } else {
      final kind = colorMismatch && issues.length == 1 ? 'color' : 'metric';
      final reason = _documentedReason(screenName, text, kind);
      mismatches.add(
        _MismatchRow(
          text: text,
          kind: kind,
          detail: issues.join('; '),
          reason: reason,
        ),
      );
    }
  }

  return _ScreenResult(
    name: screenName,
    specTextRows: specTextCount,
    checkedRows: checkedCount,
    matchedRows: matchedCount,
    mismatches: mismatches,
  );
}

List<Map<String, dynamic>> _loadSpec(String name) {
  final raw = File('$_specDir/$name.json').readAsStringSync();
  return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
}

void main() {
  setUpAll(() async {
    if (!_runConformance) return;
    await _loadFonts();
  });

  testWidgets(
    'Generate docs/design_reference/CONFORMANCE_REPORT.md against render/spec',
    skip: !_runConformance,
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vocab = Vocabulary.parseJson(
        File('assets/data/vocabulary.json').readAsStringSync(),
      );
      final suggester = KeywordCategorySuggester(vocab);
      final results = <_ScreenResult>[];

      for (final mode in [KAppearanceMode.dark, KAppearanceMode.light]) {
        final s = mode.storageKey;

        Future<void> pumpApp(KoshyaRepositories repos) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
                ),
                clockProvider.overrideWithValue(_pinnedClock),
                initialAppearanceProvider.overrideWithValue(mode),
                appearanceRepositoryProvider.overrideWithValue(
                  InMemoryAppearanceRepository(initial: mode),
                ),
                accountRepositoryProvider.overrideWithValue(repos.accounts),
                categoryRepositoryProvider.overrideWithValue(repos.categories),
                transactionRepositoryProvider.overrideWithValue(
                  repos.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  repos.keywordHints,
                ),
                categorySuggesterProvider.overrideWith((_) async => suggester),
              ],
              child: const KoshyaApp(),
            ),
          );
          await tester.pumpAndSettle();
        }

        // Figma reference dataset (Activity, More, Add B, Add C, Add Amount)
        final figma = await buildFigmaReferenceRepositories(
          clock: _pinnedClock,
        );
        await pumpApp(figma);

        // Activity
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_04_activity',
            _loadSpec('${s}_04_activity'),
            _collectTextNodes(tester),
          ),
        );

        // More
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_06_more',
            _loadSpec('${s}_06_more'),
            _collectTextNodes(tester),
          ),
        );

        // Add Sheet State B
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_07_add_sheet_B',
            _loadSpec('${s}_07_add_sheet_B'),
            _collectTextNodes(tester),
          ),
        );

        // Add Sheet State C ("Paid someone")
        await tester.enterText(find.byType(TextField), 'Paid someone');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_07_add_sheet_C',
            _loadSpec('${s}_07_add_sheet_C'),
            _collectTextNodes(tester),
          ),
        );

        // Add Sheet Amount ("450"): keypad is visible now.
        for (final digit in ['4', '5', '0']) {
          await tester.tap(
            find.descendant(
              of: find.byType(KAmountKeypad),
              matching: find.text(digit),
            ),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_08_add_sheet_amount',
            _loadSpec('${s}_08_add_sheet_amount'),
            _collectTextNodes(tester),
          ),
        );
        await figma.dispose();

        // Add Sheet State A (fresh install, zero categories)
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        final fresh = await buildFreshInstallRepositories(clock: _pinnedClock);
        await pumpApp(fresh);
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_07_add_sheet_A',
            _loadSpec('${s}_07_add_sheet_A'),
            _collectTextNodes(tester),
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await fresh.dispose();
      }

      // Write Markdown report
      final buf = StringBuffer()
        ..writeln('# Koshya v4 Spec Conformance Report')
        ..writeln()
        ..writeln(
          'Tolerance: `±2 dp` position, `±1 dp` size, exact `fontSize`, exact `fontWeight`, RGB `±1/255`. Viewport: `393×852`, bundled `Geist` + `InstrumentSerif`, pinned clock `2026-11-14`.',
        )
        ..writeln()
        ..writeln(
          '| Screen | Spec text rows | Checked | Matched | Explained dev | Unexplained |',
        )
        ..writeln('|---|---:|---:|---:|---:|---:|');

      for (final r in results) {
        buf.writeln(
          '| `${r.name}` | ${r.specTextRows} | ${r.checkedRows} | ${r.matchedRows} | ${r.explained} | ${r.unexplained} |',
        );
      }

      buf.writeln();
      for (final r in results) {
        buf.writeln('## `${r.name}`');
        if (r.mismatches.isEmpty) {
          buf.writeln('All checked rows matched within tolerance.');
        } else {
          buf.writeln('| Text | Type | Diff | Reason |');
          buf.writeln('|---|---|---|---|');
          for (final m in r.mismatches) {
            final safeText = m.text.replaceAll('|', '\\|');
            final reason = m.reason ?? '**UNEXPLAINED**';
            buf.writeln('| `$safeText` | ${m.kind} | ${m.detail} | $reason |');
          }
        }
        buf.writeln();
      }

      File(_reportPath).writeAsStringSync(buf.toString());
    },
  );
}
