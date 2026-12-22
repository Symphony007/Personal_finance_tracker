import 'package:material_ui/material_ui.dart';

/// Role-named colour palette for Koshya with Light and Dark value sets.
///
/// Only `lib/ui/tokens/` may hold raw `Color(...)` literals. All widgets read
/// the active theme's palette via `context.kColors` (or [KPalette.of]).
@immutable
class KPalette extends ThemeExtension<KPalette> {
  const KPalette({
    required this.isDark,
    required this.canvas,
    required this.canvasSticky,
    required this.surface,
    required this.surfaceFloating,
    required this.surfaceMuted,
    required this.silver,
    required this.borderStrong,
    required this.hairline,
    required this.ink,
    required this.onInk,
    required this.textSecondary,
    required this.received,
    required this.destructive,
    required this.scrim,
    required this.shadow,
    required this.thumb,
    required this.thumbShadow,
    required this.thumbRing,
    required this.navBead,
    required this.navBeadRing,
    required this.navBeadInsetTop,
    required this.navBeadShadow,
    required this.glassFillTop,
    required this.glassFillBottom,
    required this.glassSheetFillTop,
    required this.glassSheetFillBottom,
    required this.glassBorder,
    required this.glassShadow,
    required this.glassInsetTop,
    required this.tabBarShadowPrimary,
    required this.tabBarShadowSecondary,
    required this.tabBarInsetTop,
    required this.tabBarInsetBottom,
    required this.tabBarInsetGlow,
    required this.cardRing,
    required this.cardShadowAmbient,
    required this.cardShadowDrop,
    required this.btnInkTop,
    required this.btnInkInsetTop,
    required this.btnInkShadow,
    required this.heroGradStart,
    required this.heroGradMid,
    required this.heroGradEnd,
    required this.heroSpotlight,
    required this.heroShadow,
    required this.heroInsetTop,
    required this.heroInsetRing,
    required this.liftPressed,
    required this.ambient1,
    required this.ambient2,
    required this.ambient3,
    required this.categoryHues,
    required this.namedCategoryHues,
  });

  /// Fill opacity for rounded-square category icon tiles (`15%`).
  static const double categoryTileFillAlpha = 0.15;

  final bool isDark;
  final Color canvas;
  final Color canvasSticky;
  final Color surface;
  final Color surfaceFloating;
  final Color surfaceMuted;
  final Color silver;
  final Color borderStrong;
  final Color hairline;
  final Color ink;
  final Color onInk;
  final Color textSecondary;
  final Color received;
  final Color destructive;
  final Color scrim;
  final Color shadow;
  final Color thumb;
  final Color thumbShadow;
  final Color thumbRing;
  final Color navBead;
  final Color navBeadRing;
  final Color navBeadInsetTop;
  final Color navBeadShadow;
  final Color glassFillTop;
  final Color glassFillBottom;
  final Color glassSheetFillTop;
  final Color glassSheetFillBottom;
  final Color glassBorder;
  final Color glassShadow;
  final Color glassInsetTop;
  final Color tabBarShadowPrimary;
  final Color tabBarShadowSecondary;
  final Color tabBarInsetTop;
  final Color tabBarInsetBottom;
  final Color tabBarInsetGlow;
  final Color cardRing;
  final Color cardShadowAmbient;
  final Color cardShadowDrop;
  final Color btnInkTop;
  final Color btnInkInsetTop;
  final Color btnInkShadow;
  final Color heroGradStart;
  final Color heroGradMid;
  final Color heroGradEnd;
  final Color heroSpotlight;
  final Color heroShadow;
  final Color heroInsetTop;
  final Color heroInsetRing;
  final Color liftPressed;
  final Color ambient1;
  final Color ambient2;
  final Color ambient3;
  final List<Color> categoryHues;
  final Map<String, Color> namedCategoryHues;

  /// Resolves the active [KPalette] from [BuildContext].
  static KPalette of(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<KPalette>();
    if (ext != null) return ext;
    return theme.brightness == Brightness.dark ? KColors.dark : KColors.light;
  }

  @override
  KPalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? canvasSticky,
    Color? surface,
    Color? surfaceFloating,
    Color? surfaceMuted,
    Color? silver,
    Color? borderStrong,
    Color? hairline,
    Color? ink,
    Color? onInk,
    Color? textSecondary,
    Color? received,
    Color? destructive,
    Color? scrim,
    Color? shadow,
    Color? thumb,
    Color? thumbShadow,
    Color? thumbRing,
    Color? navBead,
    Color? navBeadRing,
    Color? navBeadInsetTop,
    Color? navBeadShadow,
    Color? glassFillTop,
    Color? glassFillBottom,
    Color? glassSheetFillTop,
    Color? glassSheetFillBottom,
    Color? glassBorder,
    Color? glassShadow,
    Color? glassInsetTop,
    Color? tabBarShadowPrimary,
    Color? tabBarShadowSecondary,
    Color? tabBarInsetTop,
    Color? tabBarInsetBottom,
    Color? tabBarInsetGlow,
    Color? cardRing,
    Color? cardShadowAmbient,
    Color? cardShadowDrop,
    Color? btnInkTop,
    Color? btnInkInsetTop,
    Color? btnInkShadow,
    Color? heroGradStart,
    Color? heroGradMid,
    Color? heroGradEnd,
    Color? heroSpotlight,
    Color? heroShadow,
    Color? heroInsetTop,
    Color? heroInsetRing,
    Color? liftPressed,
    Color? ambient1,
    Color? ambient2,
    Color? ambient3,
    List<Color>? categoryHues,
    Map<String, Color>? namedCategoryHues,
  }) {
    return KPalette(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      canvasSticky: canvasSticky ?? this.canvasSticky,
      surface: surface ?? this.surface,
      surfaceFloating: surfaceFloating ?? this.surfaceFloating,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      silver: silver ?? this.silver,
      borderStrong: borderStrong ?? this.borderStrong,
      hairline: hairline ?? this.hairline,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      textSecondary: textSecondary ?? this.textSecondary,
      received: received ?? this.received,
      destructive: destructive ?? this.destructive,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      thumb: thumb ?? this.thumb,
      thumbShadow: thumbShadow ?? this.thumbShadow,
      thumbRing: thumbRing ?? this.thumbRing,
      navBead: navBead ?? this.navBead,
      navBeadRing: navBeadRing ?? this.navBeadRing,
      navBeadInsetTop: navBeadInsetTop ?? this.navBeadInsetTop,
      navBeadShadow: navBeadShadow ?? this.navBeadShadow,
      glassFillTop: glassFillTop ?? this.glassFillTop,
      glassFillBottom: glassFillBottom ?? this.glassFillBottom,
      glassSheetFillTop: glassSheetFillTop ?? this.glassSheetFillTop,
      glassSheetFillBottom: glassSheetFillBottom ?? this.glassSheetFillBottom,
      glassBorder: glassBorder ?? this.glassBorder,
      glassShadow: glassShadow ?? this.glassShadow,
      glassInsetTop: glassInsetTop ?? this.glassInsetTop,
      tabBarShadowPrimary: tabBarShadowPrimary ?? this.tabBarShadowPrimary,
      tabBarShadowSecondary:
          tabBarShadowSecondary ?? this.tabBarShadowSecondary,
      tabBarInsetTop: tabBarInsetTop ?? this.tabBarInsetTop,
      tabBarInsetBottom: tabBarInsetBottom ?? this.tabBarInsetBottom,
      tabBarInsetGlow: tabBarInsetGlow ?? this.tabBarInsetGlow,
      cardRing: cardRing ?? this.cardRing,
      cardShadowAmbient: cardShadowAmbient ?? this.cardShadowAmbient,
      cardShadowDrop: cardShadowDrop ?? this.cardShadowDrop,
      btnInkTop: btnInkTop ?? this.btnInkTop,
      btnInkInsetTop: btnInkInsetTop ?? this.btnInkInsetTop,
      btnInkShadow: btnInkShadow ?? this.btnInkShadow,
      heroGradStart: heroGradStart ?? this.heroGradStart,
      heroGradMid: heroGradMid ?? this.heroGradMid,
      heroGradEnd: heroGradEnd ?? this.heroGradEnd,
      heroSpotlight: heroSpotlight ?? this.heroSpotlight,
      heroShadow: heroShadow ?? this.heroShadow,
      heroInsetTop: heroInsetTop ?? this.heroInsetTop,
      heroInsetRing: heroInsetRing ?? this.heroInsetRing,
      liftPressed: liftPressed ?? this.liftPressed,
      ambient1: ambient1 ?? this.ambient1,
      ambient2: ambient2 ?? this.ambient2,
      ambient3: ambient3 ?? this.ambient3,
      categoryHues: categoryHues ?? this.categoryHues,
      namedCategoryHues: namedCategoryHues ?? this.namedCategoryHues,
    );
  }

  @override
  KPalette lerp(covariant ThemeExtension<KPalette>? other, double t) {
    if (other is! KPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t) ?? b;
    final hues = <Color>[
      for (var i = 0; i < categoryHues.length; i++)
        l(categoryHues[i], other.categoryHues[i]),
    ];
    return KPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: l(canvas, other.canvas),
      canvasSticky: l(canvasSticky, other.canvasSticky),
      surface: l(surface, other.surface),
      surfaceFloating: l(surfaceFloating, other.surfaceFloating),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      silver: l(silver, other.silver),
      borderStrong: l(borderStrong, other.borderStrong),
      hairline: l(hairline, other.hairline),
      ink: l(ink, other.ink),
      onInk: l(onInk, other.onInk),
      textSecondary: l(textSecondary, other.textSecondary),
      received: l(received, other.received),
      destructive: l(destructive, other.destructive),
      scrim: l(scrim, other.scrim),
      shadow: l(shadow, other.shadow),
      thumb: l(thumb, other.thumb),
      thumbShadow: l(thumbShadow, other.thumbShadow),
      thumbRing: l(thumbRing, other.thumbRing),
      navBead: l(navBead, other.navBead),
      navBeadRing: l(navBeadRing, other.navBeadRing),
      navBeadInsetTop: l(navBeadInsetTop, other.navBeadInsetTop),
      navBeadShadow: l(navBeadShadow, other.navBeadShadow),
      glassFillTop: l(glassFillTop, other.glassFillTop),
      glassFillBottom: l(glassFillBottom, other.glassFillBottom),
      glassSheetFillTop: l(glassSheetFillTop, other.glassSheetFillTop),
      glassSheetFillBottom: l(glassSheetFillBottom, other.glassSheetFillBottom),
      glassBorder: l(glassBorder, other.glassBorder),
      glassShadow: l(glassShadow, other.glassShadow),
      glassInsetTop: l(glassInsetTop, other.glassInsetTop),
      tabBarShadowPrimary: l(tabBarShadowPrimary, other.tabBarShadowPrimary),
      tabBarShadowSecondary: l(
        tabBarShadowSecondary,
        other.tabBarShadowSecondary,
      ),
      tabBarInsetTop: l(tabBarInsetTop, other.tabBarInsetTop),
      tabBarInsetBottom: l(tabBarInsetBottom, other.tabBarInsetBottom),
      tabBarInsetGlow: l(tabBarInsetGlow, other.tabBarInsetGlow),
      cardRing: l(cardRing, other.cardRing),
      cardShadowAmbient: l(cardShadowAmbient, other.cardShadowAmbient),
      cardShadowDrop: l(cardShadowDrop, other.cardShadowDrop),
      btnInkTop: l(btnInkTop, other.btnInkTop),
      btnInkInsetTop: l(btnInkInsetTop, other.btnInkInsetTop),
      btnInkShadow: l(btnInkShadow, other.btnInkShadow),
      heroGradStart: l(heroGradStart, other.heroGradStart),
      heroGradMid: l(heroGradMid, other.heroGradMid),
      heroGradEnd: l(heroGradEnd, other.heroGradEnd),
      heroSpotlight: l(heroSpotlight, other.heroSpotlight),
      heroShadow: l(heroShadow, other.heroShadow),
      heroInsetTop: l(heroInsetTop, other.heroInsetTop),
      heroInsetRing: l(heroInsetRing, other.heroInsetRing),
      liftPressed: l(liftPressed, other.liftPressed),
      ambient1: l(ambient1, other.ambient1),
      ambient2: l(ambient2, other.ambient2),
      ambient3: l(ambient3, other.ambient3),
      categoryHues: hues,
      namedCategoryHues: t < 0.5 ? namedCategoryHues : other.namedCategoryHues,
    );
  }
}

/// Concise context accessor for the active [KPalette].
extension KPaletteContext on BuildContext {
  KPalette get kColors => KPalette.of(this);
}

/// Raw Light and Dark token sets ported from `src/index.css` (Design refresh v3).
///
/// Widgets must NOT read static palette colours directly; use `context.kColors`.
/// [transparent] is theme-invariant.
abstract final class KColors {
  static const transparent = Color(0x00000000);

  static const light = KPalette(
    isDark: false,
    canvas: Color(0xFFF5F5F7),
    // 92% canvas (no blur): keeps textSecondary >= 4.53:1 over ink.
    canvasSticky: Color(0xEBF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceFloating: Color(0xEBFFFFFF), // 92% solid fallback
    surfaceMuted: Color(0xFFE8E8ED),
    silver: Color(0xFFD2D2D7),
    borderStrong: Color(0xFF888C93),
    hairline: Color(0x14000000), // rgba(0,0,0,.08)
    ink: Color(0xFF1D1D1F),
    onInk: Color(0xFFFFFFFF),
    // Kept over ref `#6E6E73` to pass WCAG AA on `surfaceMuted`.
    textSecondary: Color(0xFF62666D),
    // Kept over ref `#1D8348` to pass WCAG AA on `canvas`.
    received: Color(0xFF14724A),
    destructive: Color(0xFFD70015),
    scrim: Color(0x59000000), // rgba(0,0,0,.35)
    shadow: Color(0x1A1D1D1F), // 10% ink
    thumb: Color(0xFFFFFFFF),
    thumbShadow: Color(0x1F000000), // 12% black
    thumbRing: Color(0x0A000000), // 4% black
    navBead: Color(0x29787880), // 16% slate
    navBeadRing: Color(0x59FFFFFF), // 35% white
    navBeadInsetTop: Color(0x4DFFFFFF), // 30% white
    navBeadShadow: Color(0x0F000000), // 6% black
    glassFillTop: Color(0xC7FFFFFF), // 78% white
    glassFillBottom: Color(0x99FFFFFF), // 60% white
    glassSheetFillTop: Color(0xE6FFFFFF), // 90.2% white
    glassSheetFillBottom: Color(0xE1FFFFFF), // 88.2% white
    glassBorder: Color(0xB3FFFFFF), // 70% white
    glassShadow: Color(0x24000000), // 14% black
    glassInsetTop: Color(0xE6FFFFFF), // 90% white
    tabBarShadowPrimary: Color(0x4714192D), // rgba(20,25,45,.28)
    tabBarShadowSecondary: Color(0x0F000000), // rgba(0,0,0,.06)
    tabBarInsetTop: Color(0x8CFFFFFF), // rgba(255,255,255,.55)
    tabBarInsetBottom: Color(0x1FFFFFFF), // rgba(255,255,255,.12)
    tabBarInsetGlow: Color(0x14FFFFFF), // rgba(255,255,255,.08)
    cardRing: Color(0x0F000000), // rgba(0,0,0,.06)
    cardShadowAmbient: Color(0x08000000), // rgba(0,0,0,.03)
    cardShadowDrop: Color(0x1F1E2846), // rgba(30,40,70,.12)
    // sRGB approx of `color-mix(in oklab, #1D1D1F 86%, white)`.
    btnInkTop: Color(0xFF3D3D3E),
    btnInkInsetTop: Color(0x38FFFFFF), // rgba(255,255,255,.22)
    btnInkShadow: Color(0x73000000), // rgba(0,0,0,.45)
    heroGradStart: Color(0xFF34373E),
    heroGradMid: Color(0xFF15161A),
    heroGradEnd: Color(0xFF0A0A0C),
    heroSpotlight: Color(0x29FFFFFF), // rgba(255,255,255,.16)
    heroShadow: Color(0x8C0A0C18), // rgba(10,12,24,.55)
    heroInsetTop: Color(0x2EFFFFFF), // rgba(255,255,255,.18)
    heroInsetRing: Color(0x14FFFFFF), // rgba(255,255,255,.08)
    liftPressed: Color(0x1A787880), // rgba(120,120,128,.1)
    ambient1: Color(0x8096AAD2), // rgba(150,170,210,.5)
    ambient2: Color(0x73E1CDB4), // rgba(225,205,180,.45)
    ambient3: Color(0x66AAB9D7), // rgba(170,185,215,.4)
    categoryHues: <Color>[
      Color(0xFFC84E1D), // terracotta
      Color(0xFF9B6F00), // ochre
      Color(0xFF8A6238), // bronze
      Color(0xFF6D7A1F), // olive
      Color(0xFF0B7B7E), // teal
      Color(0xFF0A7898), // cyan
      Color(0xFF2563C9), // blue
      Color(0xFF4F46C5), // indigo
      Color(0xFF7340D6), // violet
      Color(0xFF9A3586), // plum
      Color(0xFFB83276), // rose
      Color(0xFF5A6270), // slate
    ],
    // Contrast-safe darkened equivalents of TSX CAT_HUE for light theme.
    namedCategoryHues: <String, Color>{
      'Food & Dining': Color(0xFFB84919),
      'Groceries': Color(0xFF1E7E42),
      'Transport': Color(0xFF2563C9),
      'Shopping': Color(0xFFB03578),
      'Bills': Color(0xFF8C6600),
      'Health': Color(0xFFC42D2D),
      'Entertainment': Color(0xFF6D3FD6),
      'Travel': Color(0xFF0A7888),
      'Education': Color(0xFF4F46C5),
      'Gifts': Color(0xFFB82B71),
      'Salary': Color(0xFF147E44),
      'Refund': Color(0xFF147E44),
      'Interest': Color(0xFF0A7888),
      'Other': Color(0xFF5A6270),
    },
  );

  /// Dark-first palette matching `.dark` in `src/index.css`.
  static const dark = KPalette(
    isDark: true,
    canvas: Color(0xFF000000),
    // 92% canvas (no blur): keeps textSecondary >= 6.45:1 over ink.
    canvasSticky: Color(0xEB000000),
    surface: Color(0xFF1C1C1E),
    surfaceFloating: Color(0xEB1C1C1E), // 92% solid fallback
    surfaceMuted: Color(0xFF2C2C2E),
    silver: Color(0xFF48484A),
    // Control outline (>= 3:1 UI contrast on #000); reuses source `--thumb`.
    borderStrong: Color(0xFF636366),
    hairline: Color(0x1AFFFFFF), // rgba(255,255,255,.1)
    ink: Color(0xFFF5F5F7),
    onInk: Color(0xFF000000),
    textSecondary: Color(0xFF98989F),
    received: Color(0xFF30D158),
    destructive: Color(0xFFFF6961),
    scrim: Color(0x99000000), // rgba(0,0,0,.6)
    shadow: Color(0x99000000), // 60% black
    thumb: Color(0xFF636366),
    thumbShadow: Color(0x4D000000), // 30% black
    thumbRing: Color(0x14FFFFFF), // 8% white
    navBead: Color(0x24FFFFFF), // rgba(255,255,255,.14)
    navBeadRing: Color(0x59FFFFFF), // 35% white
    navBeadInsetTop: Color(0x4DFFFFFF), // 30% white
    navBeadShadow: Color(0x1F000000), // 12% black
    // Exact source `.dark --glass-bg` (passes ink >= 9.54:1, bead >= 6.27:1).
    glassFillTop: Color(0xB33C3C40), // rgba(60,60,64,.7)
    glassFillBottom: Color(0x801E1E20), // rgba(30,30,32,.5)
    // Raised for sheets so textSecondary / destructive stay >= 4.67:1 over #48484A.
    glassSheetFillTop: Color(0xE62C2C2E), // 90.2% surfaceMuted
    glassSheetFillBottom: Color(0xE11C1C1E), // 88.2% surface
    glassBorder: Color(0x17FFFFFF), // rgba(255,255,255,.09) exact newest TSX
    glassShadow: Color(0x99000000), // rgba(0,0,0,.6)
    glassInsetTop: Color(0x24FFFFFF), // rgba(255,255,255,.14)
    tabBarShadowPrimary: Color(0xCC000000), // rgba(0,0,0,.8)
    tabBarShadowSecondary: Color(0x00000000),
    tabBarInsetTop: Color(0x33FFFFFF), // rgba(255,255,255,.2)
    tabBarInsetBottom: Color(0x0AFFFFFF), // rgba(255,255,255,.04)
    tabBarInsetGlow: Color(0x00000000),
    cardRing: Color(0x12FFFFFF), // rgba(255,255,255,.07)
    cardShadowAmbient: Color(0x00000000),
    cardShadowDrop: Color(0x00000000),
    // sRGB approx of `color-mix(in oklab, #F5F5F7 86%, white)`.
    btnInkTop: Color(0xFFF6F6F8),
    btnInkInsetTop: Color(0x38FFFFFF), // rgba(255,255,255,.22)
    btnInkShadow: Color(0x73000000), // rgba(0,0,0,.45)
    heroGradStart: Color(0xFF4A4E58),
    heroGradMid: Color(0xFF25272D),
    heroGradEnd: Color(0xFF17181C),
    heroSpotlight: Color(0x29FFFFFF), // rgba(255,255,255,.16)
    heroShadow: Color(0x8C0A0C18), // rgba(10,12,24,.55)
    heroInsetTop: Color(0x2EFFFFFF), // rgba(255,255,255,.18)
    heroInsetRing: Color(0x14FFFFFF), // rgba(255,255,255,.08)
    liftPressed: Color(0x1A787880), // rgba(120,120,128,.1)
    ambient1: Color(0x59465AA0), // rgba(70,90,160,.35)
    ambient2: Color(0x38286E78), // rgba(40,110,120,.22)
    ambient3: Color(0x475A4696), // rgba(90,70,150,.28)
    // Dark-tuned 12-hue palette: every hue >= 4.73:1 over 15% tint on #1C1C1E.
    categoryHues: <Color>[
      Color(0xFFF08A5D), // terracotta
      Color(0xFFE5B53A), // ochre
      Color(0xFFC99B6B), // bronze
      Color(0xFFB5C44F), // olive
      Color(0xFF3CC2C5), // teal
      Color(0xFF38B6DB), // cyan
      Color(0xFF64A0FF), // blue
      Color(0xFF938BFF), // indigo
      Color(0xFFB286FF), // violet
      Color(0xFFE07BC7), // plum
      Color(0xFFF078AD), // rose
      Color(0xFF9FA7B5), // slate
    ],
    // Exact TSX CAT_HUE values from figma_src/ui.tsx (all >= 4.2:1 on #000).
    namedCategoryHues: <String, Color>{
      'Food & Dining': Color(0xFFE8743B),
      'Groceries': Color(0xFF2FA85A),
      'Transport': Color(0xFF3B82F6),
      'Shopping': Color(0xFFD6559B),
      'Bills': Color(0xFFD9A000),
      'Health': Color(0xFFEE4B4B),
      'Entertainment': Color(0xFF8B5CF6),
      'Travel': Color(0xFF0EA5B7),
      'Education': Color(0xFF6366F1),
      'Gifts': Color(0xFFEC4899),
      'Salary': Color(0xFF14924F),
      'Refund': Color(0xFF14924F),
      'Interest': Color(0xFF0EA5B7),
      'Other': Color(0xFF7A7F87),
    },
  );
}
