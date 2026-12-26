# Koshya — Technical UI Inventory

**Branch:** `feat/v1-cleanup-intro` (commit `3e9d559`)  
**Scope:** Factual description of the UI as implemented in `lib/`, `assets/`, and rendered captures in `docs/ui_inventory/screenshots/`. No opinions, recommendations, fixes, or code changes.  
**Note on request text:** The prompt cut off after `borders,`. This inventory documents elements, positions, wording, behavior, dp geometry, colours (`#AARRGGBB` + opacity), gradients, shadows, borders, and also includes typography, icons/assets, glass/effects, motion/animations, states, and accessibility semantics read directly from source.

---

## 1. Capture Method & Harness Notes

- **Viewport:** `393 × 852 dp` at `devicePixelRatio: 1.0`, exported at `pixelRatio: 2.0` (`786 × 1704 px` PNGs), except `27_tab_bar_fallback_200pct.png` (`320 × 640 dp`, `textScaler: 2.0`). Motion contact sheets are `210 × 455 px` frames on `#FF18181A` background with `8 px` padding and `26 px` Geist header labels.
- **Data source:** In-memory `buildSampleModeRepositories` (all 19 ready-made categories/icons, Cash & UPI, transfers, refunds, needs-category, voided, soft-deleted) and `buildFreshInstallRepositories` (0 transactions, 0 categories, Cash & UPI), pinned clock `2026-12-26T12:00:00Z`. The real app database and real device data were never accessed, captured, modified, or cleared.
- **Theme:** Dark only (`KoshyaTheme.dark`, `ThemeMode.dark`). Light mode does not exist in code.
- **Effects in static captures:** `StaticAmbientEffectsController` (`ambientDrift: false`, `countUp: false`, glass/blur ON, `debugDisableShadows: false`). Motion strips `anim_home_entrance.png` and `anim_insights_bars.png` use `ambientDrift: false` with live entrance animations enabled.
- **Known test-renderer artifacts in captures (do not occur from app logic):**
  - `05_intro_overlay_blank_frame.png`: `video_player` platform texture (`assets/splash_intro.mp4`) is unavailable in `flutter test`; capture shows the `#FF000000` canvas fallback container.
  - `30_add_sheet_received_empty.png`, `33_add_sheet_all_categories_picker.png`, `35_add_sheet_icon_picker.png`, `37_detail_expense_with_refund.png`, `68_about_screen.png`: some `Image.asset` PNGs were still decoding asynchronously when `toImage()` ran in the test harness, appearing as empty circles or blank logo square. Re-captured files `11`, `12`, `14`, `15`, `22`, `23`, `24`, `28`, `43`, `44`, `45` were explicitly pre-cached via `precacheImage` and display the decoded PNGs.
  - `64_restore_confirm_sheet.png`: the large translucent grey circle behind the scrim is the test harness's `Run restore` button rendered at the center of an empty `Scaffold`.
  - `68_about_screen.png`: reads `Version unavailable` because `AndroidAppInfoClient` platform channel is absent in widget tests.
  - `59_app_lock_screen_error_cooldown.png`: shows `assets/logo_icon.png` decoded cleanly.

---

## 2. Design Tokens (`lib/ui/tokens/`)

### 2.1 Colour Tokens — `KColors.dark` (`lib/ui/tokens/colors.dart`)

Utility constants: `transparent = #00000000` (`0%`), `pureWhite = #FFFFFFFF` (`100%`).

| Token | Hex (`#AARRGGBB`) | Opacity | Role / Usage |
|---|---|---:|---|
| `canvas` | `#FF000000` | 100% | Screen background, `KTopFade` start, `IntroVideoOverlay` backdrop |
| `canvasSticky` | `#EB000000` | 92.2% | Defined for sticky headers (Activity currently paints via `_StickyAmbientHeaderPainter`) |
| `surface` | `#FF1C1C1E` | 100% | Solid sheet fallback, disabled `KGlassControlSurface` solid fallback |
| `surfaceFloating` | `#EB1C1C1E` | 92.2% | Solid fallback for `KGlass` |
| `surfaceMuted` | `#FF2C2C2E` | 100% | `KSkeletonBox`, `KSampleDataBanner` fill, future bar dashes, fallback pressed states |
| `silver` | `#FF48484A` | 100% | Drag handles, dashed pill stroke, inactive `KDailyBars` |
| `borderStrong` | `#FF636366` | 100% | Selected `KSegmentedControl` pill border, pressed glass border, disabled focus ring, PIN dot border |
| `hairline` | `#1AFFFFFF` | 10.2% | `0.5 dp` dividers (`.hairline-in`, card rows, settings separators, borders) |
| `ink` | `#FFF5F5F7` | 100% | Primary text, primary button bottom stop, active icon, selected ring, toast fill, `KAvatar` fill |
| `onInk` | `#FF000000` | 100% | Text/icons on `ink` and `destructive` buttons, toggle knob (ON), toast text |
| `textSecondary` | `#FFA6A6AE` | 100% | Secondary labels, inactive icons, placeholders, disabled text, transfer amounts |
| `received` | `#FF30D158` | 100% | Received amounts, refund amounts, net-refund hero, negative delta chip |
| `destructive` | `#FFFF6961` | 100% | Destructive buttons, validation/PIN errors, positive spend delta chip, negative account balance |
| `scrim` | `#99000000` | 60.0% | Modal bottom sheet barrier |
| `shadow` | `#99000000` | 60.0% | `KToastBanner` drop shadow |
| `thumb` | `#FF636366` | 100% | Token retained from reference |
| `thumbShadow` | `#4D000000` | 30.2% | `KSegmentedControl` selected pill shadow |
| `thumbRing` | `#14FFFFFF` | 7.8% | Token retained from reference |
| `navBead` | `#24FFFFFF` | 14.1% | Active tab bead fill, `KGlassControlVariant.selected` fill |
| `navBeadRing` | `#59FFFFFF` | 34.9% | Active tab bead inset ring |
| `navBeadInsetTop` | `#4DFFFFFF` | 30.2% | Active tab bead top inset highlight |
| `navBeadShadow` | `#1F000000` | 12.2% | Active tab bead drop shadow |
| `glassFillTop` | `#B33C3C40` | 70.2% | Top gradient stop for `KGlass` and `KGlassControlSurface` |
| `glassFillBottom` | `#801E1E20` | 50.2% | Bottom gradient stop for `KGlass` and `KGlassControlSurface` |
| `glassSheetFillTop` | `#E62C2C2E` | 90.2% | Top gradient stop for modal bottom sheets |
| `glassSheetFillBottom` | `#E11C1C1E` | 88.2% | Bottom gradient stop for modal bottom sheets |
| `glassBorder` | `#17FFFFFF` | 9.0% | Border on `KGlass` and standard `KGlassControlSurface` |
| `glassShadow` | `#99000000` | 60.0% | Standard `KGlass` shadow |
| `glassInsetTop` | `#24FFFFFF` | 14.1% | Standard `KGlass` top inset highlight |
| `tabBarShadowPrimary` | `#CC000000` | 80.0% | Tab bar primary drop shadow |
| `tabBarShadowSecondary` | `#00000000` | 0% | Tab bar secondary drop shadow (transparent in dark) |
| `tabBarInsetTop` | `#33FFFFFF` | 20.0% | Top inset highlight on tab bar & `KGlassControlSurface` |
| `tabBarInsetBottom` | `#0AFFFFFF` | 3.9% | Bottom inset highlight on tab bar & `KGlassControlSurface` |
| `tabBarInsetGlow` | `#00000000` | 0% | Tab bar inner glow (transparent in dark) |
| `cardRing` | `#12FFFFFF` | 7.1% | `kCardShadows` spread ring |
| `cardShadowAmbient` | `#00000000` | 0% | Disabled in dark |
| `cardShadowDrop` | `#00000000` | 0% | Disabled in dark |
| `btnInkTop` | `#FFF6F6F8` | 100% | `KInkSurface` top gradient stop |
| `btnInkInsetTop` | `#38FFFFFF` | 22.0% | `KInkSurface` top inset highlight |
| `btnInkShadow` | `#73000000` | 45.1% | `KInkSurface` drop shadow |
| `heroGradStart` / `Mid` / `End` | `#FF4A4E58` / `#FF25272D` / `#FF17181C` | 100% | Tokens defined in palette |
| `heroSpotlight` / `Shadow` / `InsetTop` / `InsetRing` | `#29FFFFFF` / `#8C0A0C18` / `#2EFFFFFF` / `#14FFFFFF` | 16% / 55% / 18% / 8% | Tokens defined in palette |
| `liftPressed` | `#1A787880` | 10.2% | Pressed fill tint on `KTxRow`, `KCategoryBar`, `_MoreRow`, `_AccountRow`, Review banner |
| `ambient1` | `#59465AA0` | 34.9% | Ambient glow top-right ellipse |
| `ambient2` | `#38286E78` | 22.0% | Ambient glow mid-left ellipse |
| `ambient3` | `#475A4696` | 27.8% | Ambient glow bottom-right ellipse |

### 2.2 Typography Tokens — `KText` (`lib/ui/tokens/text.dart`)

Sole font family: `Geist` (`assets/fonts/Geist-Regular.ttf` 400, `Geist-Medium.ttf` 500, `Geist-SemiBold.ttf` 600). `heroMaxScale = 1.3`. `tnum` = `FontFeature.tabularFigures()`.

| Token | Size (dp) | Line Height (`height` × size) | Weight | Tracking | Features |
|---|---:|---:|---:|---:|---|
| `displayHero` | 56 | 58.8 (`1.05`) | 600 | `-1.68` | `tnum` |
| `hero` | 48 | 56 (`56/48`) | 600 | `-0.72` | `tnum` |
| `addHero` | 48 | 72 (`1.5`) | 600 | `-1.2` | `tnum` |
| `detailAmount` | 48 | 72 (`1.5`) | 600 | `-1.2` | `tnum` |
| `display` | 40 | 44 (`44/40`) | 600 | `-1.0` | — |
| `onboardingTitle` | 38 | 41.8 (`1.1`) | 600 | `-0.95` | — |
| `title` | 34 | 40 (`40/34`) | 600 | `-0.85` | — |
| `titleAmount` | 34 | 40 (`40/34`) | 600 | `-0.85` | `tnum` |
| `greetingName` | 30 | 33 (`1.1`) | 600 | `-0.75` | — |
| `monthTitle` | 30 | 33 (`1.1`) | 600 | `-0.75` | — |
| `keypadKey` | 24 | 36 (`1.5`) | 500 | `0` | `tnum` |
| `sectionTitle` | 20 | 30 (`1.5`) | 600 | `0` | — |
| `emptyTitle` | 18 | 24 (`24/18`) | 600 | `0` | — |
| `homeStat` | 18 | 27 (`1.5`) | 500 | `0` | `tnum` |
| `rowTitle` | 16 | 20 (`20/16`) | 500 | `0` | — |
| `rowAmount` | 16 | 24 (`1.5`) | 600 | `0` | `tnum` |
| `input` | 16 | 24 (`1.5`) | 400 | `0` | — |
| `button` | 16 | 24 (`1.5`) | 500 | `0` | — |
| `body` | 15 | 22 (`22/15`) | 400 (default) | `0` | — |
| `chip` | 15 | 22.5 (`1.5`) | 500 | `0` | — |
| `segment` | 14 | 21 (`1.5`) | 500 | `0` | — |
| `quickAction` | 14 | 21 (`1.5`) | 500 | `0` | — |
| `tabLabel` | 13 | 19.5 (`1.5`) | 600 | `0` | — |
| `dateHeader` | 13 | 19.5 (`1.5`) | 500 | `0` | — |
| `secondary` | 13 | 19.5 (`1.5`) | 400 (default) | `0` | — |
| `caption` | 12 | 16 (`16/12`) | 500 | `0` | — |
| `tooltip` | 12 | 18 (`1.5`) | 500 | `0` | `tnum` |
| `badge` | 12 | 16 (`16/12`) | 500 | `0` | — |

### 2.3 Spacing, Radii, Strokes, Sizes & Literal Metrics

- **`KSpace` (`spacing.dart`):** `xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=20`, `xxl=24`, `xxxl=32`, `huge=48` dp.
- **`KRadius` (`radius.dart`):** `tile=14`, `input=16`, `card=22`, `sheet=32`, `pill=999` dp.
- **`KStroke` (`radius.dart`):** `thin=0.5`, `hairline=1.0`, `focus=2.0` dp.
- **`KSize` (`size.dart`):** `touchMin=48`, `button=52`, `input=56`, `keypadKey=52`, `listRowMin=64`, `txRowMin=68`, `iconCircle=40`, `txTile=44`, `tabBar=60`, `addFab=60`, `tabBarOffset=16`, `handleWidth=40`, `handleHeight=4`, `barTrack=8`, `scrollBottomPad=120`, `fadeHeight=32`, `glassBlur=20` dp.
- **`KGlassMetrics` (`glass.dart`):**
  - Blurs: `standardSigma=14.0`, `standardSaturation=1.8`; `tabBarSigma=15.0`, `tabBarSaturation=2.0`; `topFadeSigma=9.0`, `topFadeSaturation=1.6`.
  - Geometry: `screenTopPad=54`, `bottomHomePad=34`, `scrollBottomPadTsx=140`, `topFadeHeight=58`, `tabBarGap=10`, `tabBarInnerPad=6`, `tabIconSize=22`, `tabBarBottom=30`, `tabBarAddIconSize=24`, `segmentedVisualHeight=44`, `segmentedThumbHeight=36`, `chipVisualHeight=44`, `searchIconSize=18`, `tileIconSize=20`, `transferIconSize=14`, `hairlineInsetLeft=58`, `sheetHeightFraction=0.88`, `sheetPickerHeightFraction=0.70`, `addHeroHeight=72`, `headerGap=10`, `activeDotSize=6`, `chipIconGap=6`, `keypadGapX=12`, `keypadGapY=4`, `handleBarHeight=32`, `sheetDragDismissPx=110`, `avatarMore=52`, `avatarProfile=88`, `sparklineWidth=353`, `sparklineHeight=64`, `dailyBarsHeight=132`, `dailyBarsMaxBar=128`, `dailyBarsTopPad=48`, `monthArrowVisualSize=32`, `quickActionHeight=44`, `toastBottomOffset=112`, `paperGrainTileSize=160`, `paperGrainOpacityDark=0.35`, `categoryIconBoxRatio=28/44` (`≈0.6364`), `categoryTileVectorStrokeWidth=1.05`, `categoryCheckBadgeSize=18`, `categoryCheckIconSize=11`.

### 2.4 Motion Tokens (`lib/ui/tokens/motion.dart`)

- **Ceilings:** micro `300 ms`, transition `500 ms`, showpiece `900 ms`.
- **Durations:** `fastIn=150 ms`, `fastOut=100 ms`, `baseIn=220 ms`, `baseOut=160 ms`, `screenIn=400 ms`, `screenOut=280 ms`, `sheetIn=420 ms`, `sheetOut=280 ms`, `tabExpand=300 ms`, `tabIconPop=300 ms`, `segmentSlide=300 ms`, `chipToggle=200 ms`, `rowLift=250 ms`, `tooltipIn=200 ms`, `showpiece=900 ms`, `dailyBarGrow=550 ms` (`dailyBarStep=12 ms`), `categoryBarGrow=700 ms`, `sparklineDraw=900 ms`, `sparklineScrub=120 ms`, `logoReveal=900 ms`, `introFade=250 ms`, `reduceMotion=100 ms`.
- **Timers/lifetimes:** `toastDisplay=4 s`, `toastUndoDisplay=6 s`, `appLockCooldownTick=1 s`, `introInitTimeout=2500 ms`, `introStallTimeout=1500 ms`, `introHardMaxDuration=4500 ms`, `sheetDragSettle=250 ms`, `ambientDrift=14 s` (step `250 ms` = `4 Hz`, resume delay `1000 ms`), `liveDotPing=2200 ms` (step `66 ms`, max `3` pulses, delay `1200 ms`).
- **Curves:** `enter = Cubic(0.05, 0.7, 0.1, 1)`, `exit = Cubic(0.3, 0, 0.8, 0.15)`, `standard = Cubic(0.2, 0, 0, 1)`, `apple = Cubic(0.32, 0.72, 0, 1)`, `snap = Cubic(0.2, 0.8, 0.2, 1)`, `pop = Cubic(0.34, 1.56, 0.64, 1)`, `easeOutQuart = 1 - (1 - t)^4`.

---

## 3. Shared Surfaces, Shell & Chrome

### 3.1 `KGlass` (`k_glass.dart`)
- Single `BackdropFilter` inside `ClipRRect` + `RepaintBoundary` (no blur when `KEffects.glass == false` or `highContrast == true`; solid fallback `surfaceFloating` `#EB1C1C1E` or explicit `solidFallbackColor` `#FF1C1C1E` on sheets, `1 dp` `hairline` border).
- **Standard variant:** `sigma=14`, `saturation=1.8`, vertical gradient `glassFillTop -> glassFillBottom` (`sheet` passes `glassSheetFillTop -> glassSheetFillBottom`), border `1 dp` `glassBorder`, top inset highlight `glassInsetTop`, shadow `offset(0,12) blur=36 color=glassShadow` (when `showShadow`).
- **TabBar variant:** `sigma=15`, `saturation=2.0`, vertical gradient `glassFillTop -> glassFillBottom`, border `0.5 dp` `glassBorder`, inset top `tabBarInsetTop` + bottom `tabBarInsetBottom`, shadows `offset(0,18) blur=40 spread=-12 color=tabBarShadowPrimary` (plus `tabBarShadowSecondary`, alpha `0`).

### 3.2 `KGlassControlSurface` (`k_surfaces.dart`)
Zero `BackdropFilter`. Falls back to opaque `surface` / `surfaceMuted` / `silver` + `1 dp` `borderStrong` when glass effects are off or high contrast is enabled.
- **`standard`:** vertical gradient `glassFillTop -> glassFillBottom` (pressed blends `ink` at `14%` top / `10%` bottom); border `0.5 dp` `glassBorder` (pressed `borderStrong`, focused `2 dp` `ink`, error `2 dp` `destructive`); inset highlights `tabBarInsetTop` & `tabBarInsetBottom`.
- **`selected`:** solid `navBead` (`#24FFFFFF`, pressed blends `ink` `14%`); border `1 dp` (`ringWidth` override) `borderStrong` (or `ink` if `strongRing`); optional `thumbShadow` `offset(0,2) blur=8`; inset highlights ON.
- **`subtle`:** transparent until pressed/focused; border `0.5 dp` transparent when idle.
- **`disabled`:** vertical gradient `glassFillTop @ 0.50 -> glassFillBottom @ 0.40`; border `0.5 dp` `glassBorder @ 0.60`; no inset highlights.

### 3.3 `KInkSurface` (`k_surfaces.dart`)
- Vertical gradient `btnInkTop (#FFF6F6F8) -> ink (#FFF5F5F7)` (pressed blends `surface` `22%` top / `18%` bottom).
- Border: `2 dp` `borderStrong` when focused, none otherwise.
- Shadow (when `showShadow`): `offset(0,8) blur=18 spread=-8 color=btnInkShadow (#73000000)`.
- Top inset highlight: `btnInkInsetTop (#38FFFFFF)`.

### 3.4 `KAmbientGlow` + `KPaperGrain` + `KTopFade`
- **`KAmbientGlow` (`k_ambient_glow.dart`):** 3 radial elliptical gradients (`stops: [0.0, 0.72]`, center color -> alpha `0`):
  1. Center `(1.0w, 0.0h)`, radii `(0.60w, 0.38h)`, `ambient1 (#59465AA0)`.
  2. Center `(0.0w, 0.34h)`, radii `(0.55w, 0.34h)`, `ambient2 (#38286E78)`.
  3. Center `(0.90w, 1.0h)`, radii `(0.70w, 0.40h)`, `ambient3 (#475A4696)`.
  Drifts vertically `0 -> -14 dp` easeInOut over `14 s` half-cycle (`28 s` full), quantized to physical pixels at `4 Hz` (`250 ms` timer). Paused during scroll (resumes `1000 ms` after `ScrollEndNotification`), when any popup/sheet route is open, when `TickerMode` is false, or when `disableAnimations` is true. Exposes current `dy` via `KAmbientGlowScope`.
- **`KPaperGrain` (`k_paper_grain.dart`):** Cached `160 × 160` premultiplied RGBA noise image (`alpha=18/255 ≈ 0.07`, random seed `20261223`), tiled with `BlendMode.screen` at `0.35` white opacity inside `RepaintBoundary`.
- **`KTopFade` (`k_top_fade.dart`):** Static full-width `58 dp` tall overlay. `BackdropFilter(blur 9.0, saturation 1.6)` masked by `dstIn` linear gradient (`stops [0.0, 0.40, 1.0]`, alpha `1 -> 1 -> 0`) over vertical `canvas -> transparent` gradient. Falls back to plain gradient without blur if glass is off.

### 3.5 `KoshyaShell` (`lib/app/shell.dart`)
- Persistent 4-tab `PageView.builder` (`key: k_tab_pager`) with `PageScrollPhysics(parent: ClampingScrollPhysics())` and `AutomaticKeepAliveClientMixin` (`_KeepAliveTabPage`). Swipe disabled when `_sheetOpen || isSubRoute`. Any user drag (`ScrollStartNotification` or `ScrollUpdateNotification` with `dragDetails != null`) immediately takes over even mid-animation.
- Stack order: `contentLayer` (`Offstage` switcher between `GoRouter` sub-route `widget.child` and `PageView`), `KTopFade` at `top: 0`, `KFloatingTabBar` at `bottom: 0`.
- `PopScope`: back on sub-route pops; back on non-Home tab returns to Home; back on Home exits app.

### 3.6 `KFloatingTabBar` (`k_floating_tab_bar.dart`)
- **Default expanding layout (`textScale <= 1.3`, sufficient width):**
  - Outer padding: `left/right = 20 dp` (compact `360–379 dp` phones: `12 dp`), `bottom = max(30, viewPadding.bottom + 16)`.
  - Left glass pill (`KGlassVariant.tabBar`, `radius=999`, `height=60 dp`, inner padding `6 dp`): 4 tabs (`Home`, `Activity`, `Insights`, `More`), inner gap `4 dp` (compact `0 dp`). Active tab gets flex `2.3` vs `1.0` inactive (minimum `48 dp` width/height).
  - Active tab bead: `navBead` (`#24FFFFFF`), `navBeadRing` (`#59FFFFFF`), `navBeadInsetTop` (`#4DFFFFFF`), shadow `offset(0,2) blur=8 navBeadShadow`, scale `0.75 -> 1.0` with `300 ms` `apple` width transition and `iconPop` (`0.70/y+3 -> 1.18/y-2 -> 1.0/0` over `300 ms`). Outgoing label fades out first (`fastOut=100 ms`), incoming fades in after.
  - Icons: `22 dp`, active `strokeWidth=1.9, duo=true, ink`, inactive `strokeWidth=1.5, duo=false, textSecondary`. Active label: `tabLabel (13 w600)`. Inactive tabs wrapped in `Tooltip`.
  - Live swipe: interpolates width, bead opacity, and label crossfade (`0..0.45` fade out, `0.55..1.0` fade in) 1:1 from `swipePage`.
  - Right detached `+` FAB (`_AddActionButton`): `60 × 60 dp` `KInkSurface` circle, `gap=10 dp` (compact `8 dp`), `plus` icon `24 dp` (`sw=2.0`, `onInk`), press scale `0.90`, `turns: 0.5` rotation on press (`220 ms` `apple`). Label: `"Add transaction"`.
- **Fallback layout (`textScale > 1.3` or narrow width):** See `27_tab_bar_fallback_200pct.png`. Single glass pill (`left/right=12 dp`, `minHeight=60 dp`, padding `h=8, v=4`), equal-width labelled columns (`Home`, `Activity`, centre `52 × 52 dp` `+` button, `Insights`, `More`), `8 dp` gaps, `24 dp` icons, `caption` labels (`maxLines: 1, overflow: ellipsis`). At `320×640 @ 2.0×`, labels truncate to `H...`, `A...`, `In...`, `M...`.

### 3.7 `KSampleDataBanner` (`lib/app/sample_mode.dart`)
- Shown above `MaterialApp.router` contents whenever in sample mode (`MediaQuery.removePadding(removeTop: true)` applied to child).
- `Material` fill `surfaceMuted (#FF2C2C2E)`, `minHeight=48 dp`, bottom border `0.5 dp hairline`, `SafeArea(bottom: false)`, horizontal padding `16 dp`.
- Contents: `8 × 8 dp` `ink` circle dot, `8 dp` gap, expanded `"Sample data"` (`dateHeader 13 w500 ink`), `8 dp` gap, `"Exit"` button (`48×48 dp` min target, padding `h=12`, `dateHeader 13 w600 ink`, pressed `textSecondary`, semantic label `"Exit sample data"`).

### 3.8 `KToastBanner` / `KToast` (`k_toast.dart`)
- Positioned `left: 20, right: 20, bottom: viewPadding.bottom + 112`. One active toast at a time.
- Container: `minHeight=48 dp`, fill `ink`, `radius=999`, shadow `offset(0,8) blur=24 color=shadow (#99000000)`.
- Padding: `left=20`, `right=8` (with Undo) or `20` (no Undo), `v=4`.
- Without Undo (`69`/`70`): `16 dp` `check` icon (`onInk`) + `8 dp` gap + `body` message (`onInk`). Auto-dismiss `4 s`.
- With Undo: `body` message + `8 dp` gap + `"Undo"` button (`48×48 dp` min, padding `h=12, v=8`, `rowTitle` `onInk`, pressed `surface @ 18%`, focused `2 dp onInk`). Auto-dismiss `6 s`.
- Motion: `fastIn=150 ms` / `fastOut=100 ms`, fade + `SlideTransition` (`dy: 0.25 -> 0`).

---

## 4. Shared Components (`lib/ui/components/`)

- **`KInteractiveSurface`:** Passive `Listener` press detection (`pointerMove > 8 dp` cancels press), `FocusableActionDetector`, `AnimatedScale`, `ClipRRect(borderRadius ?? 999)`, `minWidth=48, minHeight=48`. Note: `ClipRRect` clips any child positioned outside bounds (see `KCategoryTile` badge in `35_add_sheet_icon_picker.png`).
- **`KButton` (`k_button.dart`):** `minWidth=48, minHeight=52`, padding `h=24, v=12`, `radius=999`, press scale `0.98`, icon `20 dp` + `8 dp` gap, single-word labels `maxLines: 1, softWrap: false`, multi-word labels wrap.
  - `primary` enabled: `KInkSurface` (`onInk` text). Disabled: solid `Color.lerp(ink, surface, 0.42)` (`onInk` text).
  - `secondary`: `KGlassControlSurface.standard` (`ink` text). Disabled: `.disabled`.
  - `ghost`: `KGlassControlSurface.subtle` (`ink` text). Disabled: transparent (`textSecondary`).
  - `destructive`: solid `destructive (#FFFF6961)` (`onInk` text; pressed blends `ink` `22%`; focus `2 dp ink`). Disabled: `KGlassControlSurface.disabled`.
  - Optional `disabledReason` caption (`12 dp textSecondary`, `4 dp` top gap).
- **`KChip` (`k_chip.dart`):** `48×48 dp` min hit target, default pill `minHeight=44 dp` (`KSize.touchMin=48` when overridden in Add sheet), default padding `h=16, v=4`, `radius=999`, press scale `0.97`, haptic `selectionClick`. Leading icon `16 dp` + `6 dp` gap + `chip (15 w500)` label + (if selected & enabled) `6 dp` gap + `14 dp check` (`sw=2.2`). `suggested` adds `sparkle` icon (`fade + scale 0.96 -> 1.0`, `fastIn`) and prefixes `"Suggested: "`. `dashed` draws `1 dp silver` dashed outline (`dash=5, gap=4`).
- **`KSegmentedControl` (`k_segmented_control.dart`):** Full-width `KGlassControlSurface.standard` track (`radius=999`, stacked fallback `radius=32`), outer `minHeight=48 dp`, inner padding `4 dp`, thumb `minHeight=36 dp` (`KGlassControlSurface.selected`, `strongRing: false`, `showShadow: true`). Slides via `Transform.translate` + `Transform.scale(scaleX)` over `300 ms` (`apple`); haptic `selectionClick`. Content-sized when equal thirds don't fit; stacks vertically (`rowHeight >= 48 dp`, `4 dp` gap) when total width exceeds container.
- **`KToggle` (`k_figma_primitives.dart`):** Hit target `52×48 dp`, visual pill `52×32 dp`, padding `4 dp`, thumb circle `24×24 dp`. ON: `ink` track + `onInk` right-aligned knob; OFF: `KGlassControlSurface.standard` + `textSecondary` left-aligned knob. Transitions `fastIn=150 ms` / `fastOut=100 ms`.
- **`KTextField` (`k_text_field.dart`):** Optional label above (`secondary`, `4 dp` gap). Container `KGlassControlSurface` (`radius=16`, `minHeight=56 dp`, `compactHeight=52 dp`), padding `h=16, v=8` (compact `v=0`). Prefix icon `20 dp` (compact `18 dp`) + `8 dp` gap; `TextField` (`body` or compact `input`, cursor `ink`); optional suffix icon. Error state: `2 dp destructive` border + `16 dp x` icon + `liveRegion` `secondary destructive` text. Validates on blur/submit only.
- **`KCategoryTile` (`k_category_tile.dart`):** Always circular (`BorderRadius.circular(size / 2)`) `KGlassControlSurface`, zero blur. Default `size=44 dp` (`txTile`); `40 dp` (`iconCircle`) in Add chips/pickers/Insights. Inner icon box = `size × (28/44)` (`44 -> 28 dp`, `40 -> 25.45 dp`). Plain `ink` icon (`textSecondary` when `isMuted || disabled`); vector `strokeWidth=1.05`. Selected: `variant: selected`, `strongRing: true`, `ringWidth: 2.0`. Optional check badge (`18×18 dp ink` circle, `1 dp canvas` border, `11 dp check` in `onInk`, positioned `top: -2, right: -2`).
- **`KAmountText` (`k_amount_text.dart`):** Tabular figures, `maxLines: 1, softWrap: false, overflow: visible`. Tones: `spent=ink`, `received=received`, `transfer=textSecondary`. `hero`/`addHero` capped at `130%` text scale. Optional `AnimatedSwitcher` fade (`150 ms / 100 ms`).
- **`KCountUp` (`k_count_up.dart`):** Home totals only. Integer-paise interpolation over `900 ms` (`easeOutQuart`), `FittedBox(scaleDown)`, scale clamped to `1.3×`, immediate final `Semantics` label.
- **`KTxRow` (`k_tx_row.dart`):** Flat directly on canvas, zero horizontal padding, `minHeight=68 dp`, vertical padding `12 dp`, press scale `0.985` + `liftPressed` (`250 ms` / `100 ms`). Left: `44 dp KCategoryTile` + `12 dp` gap. Middle: `rowTitle` (`16 w500`) + `2 dp` gap + `Wrap` of `secondary` subtitle and optional glass badge pill (`h=8, v=2`, `radius=999`, `badge 12 w500 ink`). Right: `KAmountText` (transfers prefix `14 dp self_transfer` + `4 dp` gap); stacks below title if inline title width `< 100 dp`. Bottom inset divider: `left: 58 dp, right: 0, height: 0.5 dp, hairline`.
- **`KAvatar` / `KGlassAvatar` (`k_figma_primitives.dart`):** `KAvatar` (solid `ink` circle, `onInk` initial, default `40`, More `52`, fallback `'K'`). `KGlassAvatar` (`KGlassControlSurface` circle, `ink` initial or `textSecondary user` icon, never `'K'`, Home `48`, Edit name `52`, Profile `88`).
- **`KBackBar` (`k_figma_primitives.dart`):** `height=48 dp`. Left `48×48` glass circle (`20 dp left`), centered `rowAmount` title (`maxLines: 1, ellipsis`), right `48 dp` trailing slot.
- **`KMonthSwitcher` (`k_figma_primitives.dart`):** Left/right `48×48` glass circles (`20 dp left/right`, `.disabled` when unavailable) + centered `monthTitle (30 w600)` text.
- **`KDailyBars` (`k_figma_primitives.dart`):** Top tooltip slot `minHeight=48 dp` (`KGlassControlSurface.selected`, `strongRing`, `radius=12`, padding `h=12, v=6`, `secondary tnum`, `AnimatedSwitcher 200 ms`). Chart height `132 dp` (`maxBar=128 dp`, min bar `5 dp`, future empty bar `2 dp`), `1.5 dp` horizontal padding per day, `radius=999`, selected `ink`, past `silver`, future `surfaceMuted`. Supports tap & horizontal drag scrubbing. Bottom X-axis labels `[1, 8, 15, 22, n]` (`caption 12 w400 tnum`).
- **`KCategoryBar` (`k_figma_primitives.dart`):** `minHeight=48 dp`, vertical padding `12 dp`, press `liftPressed`. Header row (stacks `>1.3×`): `icon` + `8 dp` + `body w500` name + `8 dp` + `rowAmount` + `4 dp` + `secondary` `%`. Track below (`8 dp` gap): `height=8 dp`, `radius=999`, `surfaceMuted` track, `ink` fill scaled via `Transform.scale(scaleX)` over `700 ms` `apple`.
- **`KSparkline` (`k_sparkline.dart`):** Top scrub readout `height=16 dp` (`tooltip 12 w500 tnum`, fades `300 ms`). Chart height `64 dp`. Draws cumulative curve over `900 ms` `apple`, static vertical gradient fill (`0.14 -> 0`), dotted projection (`1.5/5` dashes, `0.35` alpha), endpoint dot (`r=4`), and bounded `3`-pulse ping ring (`2200 ms` period, `r=9`, scale `0.6 -> 2.2`, opacity `0.5 -> 0`). Claims horizontal drags for day scrubbing.
- **`KAmountKeypad` (`k_amount_keypad.dart`):** 3×4 borderless grid (`1..9`, `.`, `0`, `backspace 24 dp`). Keys `minHeight=48 dp`, `radius=16`, `keypadKey (24 w500 tnum)`, gaps `12 dp` horizontal / `4 dp` vertical, transparent idle / `surfaceMuted` pressed, scale `0.98`, zero haptics.
- **`KPinEntryPanel` (`pin_pad.dart`):** 6 masked dots (`12×12 dp`, `16 dp` gap, `1.5 dp` border `borderStrong` / `destructive` on error / filled `ink`). Status slot (`minHeight=32 dp`, `x 16 dp` + `destructive` error text or `"Checking PIN..."`). 3×4 glass pill keypad (`height=52 dp`, `radius=999`, gaps `h=12, v=4`, press scale `0.94`, haptic `selectionClick`), bottom-left optional biometric button (`shield 24 dp`), bottom-right backspace (`left 24 dp`).
- **`KSheet` (`k_sheet.dart`):** `KGlass` (`top radius=32`, `glassSheetFillTop -> Bottom`), drag handle `40×4 dp silver` inside `32 dp` hit bar (tap or drag down `> 110 dp` or fling `> 700 px/s` closes; otherwise settles back `250 ms apple`). Presented via `showKoshyaSheet`: `barrierColor=scrim`, `sheetIn=420 ms apple`, `sheetOut=280 ms exit`.
- **`KEmptyState` (`k_empty_state.dart`):** Padding `24 dp`, `56×56 dp` glass circle (`24 dp` icon `textSecondary`), `16 dp` gap, `emptyTitle (18 w600 ink)`, `4 dp` gap, `body (textSecondary)`, optional `20 dp` gap + `secondary KButton`.
- **`KSkeletonBox` / `KSkeletonRow` (`k_skeleton.dart`):** Static `surfaceMuted` blocks (no shimmer/pulse). Row `minHeight=68 dp`, `44 dp` circle + `12 dp` + `0.66w×16` & `0.33w×12` bars + `56×16` trailing bar.
- **`KLogoMark` (`k_logo_mark.dart`):** `assets/logo_icon.png`, rounded square `radius = size * 0.24`, `canvas` bg, `0.5 dp hairline` border; one-time `900 ms` `apple` fade + scale `0.96 -> 1.0`.
- **`KStaggerItem` (`k_stagger.dart`):** Opacity + `14 dp -> 0` vertical slide over `400 ms apple`, start interval `min(index * 0.05, 0.20)`.

---

## 5. Icons & Bundled Assets

- **Fonts (`assets/fonts/`):** `Geist-Regular.ttf` (400), `Geist-Medium.ttf` (500), `Geist-SemiBold.ttf` (600). Licences in `assets/fonts/licenses/Geist-OFL.txt` (plus `InstrumentSerif-OFL.txt` file if still present? Note font files for Instrument Serif are removed).
- **Brand & media:** `assets/logo_icon.png`, `assets/splash_intro.mp4` (`video_player`, muted portrait `BoxFit.cover`). Note `assets/logo_splash.png` exists untracked and is not referenced by the UI.
- **21 custom monochrome PNG icons (`assets/category_icons/`, `512×512 RGBA`, tinted via `BlendMode.srcIn`, `FilterQuality.medium`, decoded at `(size * dpr).round().clamp(16, 512)`):**
  - 15 Spent category keys: `food_dining`, `groceries`, `transport`, `shopping_clothing`, `household`, `bills_utilities`, `internet_subscriptions`, `health`, `personal_care`, `fitness_sports`, `social`, `games`, `education`, `tech_gadgets`, `repairs_services`.
  - 4 Received category keys: `salary` (`salary.png`), `freelance` (`freelance.png`), `pocket_money` (`pocket money.png`), `debt_return` (`debt_return.png`).
  - 2 system-only keys (not shown in icon picker): `self_transfer` (`self transfer.png`), `needs_category` (`needs_category.png`).
  - *Observed visual details:* `needs_category.png` has smaller inner artwork bounds inside the `512×512` frame, rendering noticeably smaller inside the `44 dp` circle (`11_home_sample_top.png`, `14_activity_sample_top.png`). Thin linework in `pocket money.png`, `self transfer.png`, `freelance.png`, and `debt_return.png` exhibits aliasing/speckling when downscaled to `14–28 dp` with `srcIn`.
- **40 SVG vector icons (`KIcon`):** `plus`, `home`, `list`, `chart`, `more`, `left`, `right`, `down`, `sparkle`, `swap`, `search`, `utensils`, `car`, `bag`, `bolt`, `play`, `heart`, `cart`, `wallet`, `x`, `check`, `lock`, `calendar`, `trash`, `pencil`, `down_left`, `up_right`, `inbox`, `user`, `tag`, `download`, `shield`, `backspace`, `bank`, `repeat`, `gift`, `book`, `plane`, `coin`, `sliders`. Unknown keys fall back to `tag`.

---

## 6. Screen, Sheet, Dialog, Picker & State Inventory

All top-level tab/push screens use side margin `20 dp` (`KSpace.xl`), `topPad = max(54, media.padding.top + 12)`, `bottomPad = 140 + viewPadding.bottom` (Activity uses `120 + 20 + viewPadding.bottom`).

### 6.1 Startup, First Launch & Recovery

| ID | Screen / State | Route / Trigger | Screenshot(s) |
|---|---|---|---|
| S1 | **Intro video overlay** | Cold start (`playIntroOnStart`) | `05_intro_overlay_blank_frame.png` |
| | Full-screen `#FF000000` canvas playing `assets/splash_intro.mp4` muted with `BoxFit.cover`. Tap anywhere skips (`"Intro video. Tap to skip."`). Fades out `250 ms`. Skips immediately if `disableAnimations` or backgrounded. Watchdogs: init `2500 ms`, stall `1500 ms`, hard max `4500 ms`. | | |
| S2 | **First launch — Name entry** | `/profile` | `01_first_launch_profile_empty.png`, `02_first_launch_profile_filled.png` |
| | No logo. Top: `"Make it yours"` (`onboardingTitle 38 w600 ink`), `8 dp` gap, `"Just a name. You can change it any time."` (`input textSecondary`), `32 dp` gap, centered `88×88 dp KGlassAvatar`, `32 dp` gap, `KTextField` (`label: "Your name"`, `hint: "e.g. Aarav"`), two `16 dp` icon + `secondary` hints (PIN lock in `More → App lock`; no account needed). Bottom: primary `"Get started"` (`52 dp`) + `12 dp` + secondary `"Restore from backup"`. No sample-data button. | | |
| S3 | **Database recovery error** | `DatabaseErrorApp` (unreadable/missing key/corrupt DB) | `03_recovery_database_error.png` |
| | Full `#FF000000` screen, centered `SingleChildScrollView(pad: 20)`. `KEmptyState` (`lock 24 dp`, `"Cannot open your data"`, plain explanation that existing file is untouched) + `24 dp` + primary `"Restore backup"` (`shield 16 dp`). No wipe/reset button. | | |
| S4 | **App lock storage error** | `AppLockErrorApp` (fail-closed read error) | `04_recovery_app_lock_error.png` |
| | Full `#FF000000` screen, centered `KEmptyState` (`lock`, `"App lock unavailable"`, keys/data untouched message) + `24 dp` + primary `"Retry"`. | | |

### 6.2 Home Tab (`/home`)

- **Screenshots:** `06_home_empty.png`, `11_home_sample_top.png`, `12_home_sample_scrolled.png`, `13_home_sample_pressed_action.png`, `27_tab_bar_fallback_200pct.png`.
- **Header (`minHeight=56 dp`):** Left `48×48 dp KGlassAvatar` (tap opens `_EditProfileNameSheet`, semantic `"Set your name"` or `"<Name>, edit name"`), `12 dp` gap, `"Good morning/afternoon/evening"` (`secondary textSecondary`) above name or `"there"` (`greetingName 30 w600 ink`).
- **Hero block (`8 dp` top gap):**
  - Row: `"Spent in <Month>"` (or `"Net refund in <Month>"` when negative) + two `48×48` mini arrow buttons (`32×32` glass circle inside, `16 dp left/right`, `.disabled` when at boundary).
  - `KCountUp` hero total (`displayHero 56 w600 tnum`, capped `1.3×`, `received` green if net refund, else `ink`).
  - `12 dp` gap + `Wrap`: delta pill (`down_left`/`up_right 13 dp sw=2.2`, `received`/`destructive @ 10%` bg, `radius=999`, pad `h=10, v=4`, `"X% vs MMM"`) or glass `"First month"` pill; `"₹X a day"` (`secondary tnum`).
  - Optional refund notice (`8 dp` top gap): `"Refunds: −₹X reduced this month's total (chart shows gross daily expenses)."` (`secondary`).
  - `KSparkline` (`height=64 dp` + `16 dp` scrub label).
  - `20 dp` gap + 2-column stats (stacked `>1.3×`, `36 dp` horizontal gap): `"Received"` (`caption` + `homeStat 18 w500 received`, signed `+`), `"Net"` (`caption` + `homeStat 18 w500 ink`, signed).
- **Quick actions (`28 dp` top gap):** Row of 3 glass pills (`Expense` `up_right`, `Income` `down_left`, `Transfer` `self_transfer`; stacked `>1.3×`, `8 dp` gap, visual `44 dp` inside `48 dp` target, `quickAction 14 w500`). `13_home_sample_pressed_action.png` shows pressed tonal shift + `borderStrong` border.
- **Conditional Review banner (`kDebugMode` only when pending items non-empty):** `40 dp` glass circle (`inbox 20`), `"N to review"`, `"Detected items need your input"`, chevron `right`, horizontal `0.5 dp hairline` borders.
- **Recent (`32 dp` top gap):** Header `"Recent"` (`sectionTitle`) + `"View all"` (`48 dp` min button -> Activity tab). Empty: `KEmptyState` (`home`, `"No transactions yet"`, `"Your first record will appear here."`). Filled: up to 5 flat `KTxRow` items (tap -> `/activity/detail/:id`). Icons: `self_transfer` for transfers, `repeat` for refunds, `needs_category` (muted) for uncategorised.

### 6.3 Activity Tab (`/activity`)

- **Screenshots:** `07_activity_empty.png`, `14_activity_sample_top.png`, `15_activity_sample_scrolled_sticky.png`, `16_activity_sample_search_filtered.png`, `17_activity_sample_no_results.png`, `18_activity_sample_transfers_tab.png`, `19_activity_sample_small_spends_chip.png`, `20_activity_sample_loading.png`, `21_activity_sample_filters_sheet.png`.
- **Header (`CustomScrollView`):** `"Activity"` (`title 34 w600`, `minHeight=56`), `8 dp` gap, `KTextField` (`compactHeight=52`, `hideLabel`, hint `"Search transactions"`, `search 18`, trailing conditional `x` clear button `48×48` + `sliders 18` filters button `48×48` with `6 dp ink` active dot + selected glass ring when sheet filter active), `10 dp` gap, `KSegmentedControl` (`All`, `Spent`, `Received`, `Transfers`). Optional `Wrap` of removable glass chips (`Under ₹50`, month, `Needs category` / category name, `12 dp x`, `strongRing`).
- **States:**
  - Loading (`20`): 6 static `KSkeletonRow`s.
  - Empty fresh (`07`): `KEmptyState` (`list`, `"Nothing to review yet"`, CTA `"Add transaction"`).
  - No filter match (`17`): `KEmptyState` (`search`, `"Nothing here"`, `"No transactions match this search or filter."`, CTA `"Clear filters"`).
  - Error: `KEmptyState` (`x`, `"Could not load activity"`).
  - Loaded (`14`, `15`): `SliverMainAxisGroup` per day with pinned `SliverPersistentHeader` (`_BlendedStickyHeaderBackdrop`: `saveLayer` opaque `canvas` + aligned `paintAmbientEllipses` + `dstIn` fade `stops [0.0, 0.78, 1.0]`, alpha `0.96 -> 0.94 -> 0.0`) and lazy `SliverList.builder` of flat `KTxRow`s (`Needs category` or `Voided` badge pill once). Optional `"Load more"` secondary button.
- **`Filters` sheet (`21`):** `KGlass` (`top radius=32`, pad `20, 12, 20, 34`), handle `40×4`, header `"Filters"` + conditional ghost `"Clear"`. `"Period"` `Wrap` of `KChip`s (`All time`, `This month`, `Last month`). `"Category"` `Wrap` of picker `KChip` (`needs_category` icon when `Needs category`, else `tag`) + conditional `"Reset"` chip. Full-width primary `"Done"`.

### 6.4 Insights Tab (`/insights`)

- **Screenshots:** `08_insights_empty.png`, `22_insights_sample_spent_top.png`, `23_insights_sample_spent_scrolled.png`, `24_insights_sample_received.png`.
- **Top:** `"Insights"` (`title`, `minHeight=56`), `8 dp` gap, `KMonthSwitcher`, optional `"Your first record: D MMM"` caption on earliest month, `16 dp` gap, `KSegmentedControl` (`Spent`, `Received`).
- **Chart section (`24 dp` top gap, `20 dp` top pad, top `0.5 dp hairline`):** Selected day label (`"26 Dec · Spent"`), `titleAmount (34 w600 tnum, FittedBox)`, `KDailyBars` (future days as `2 dp` `surfaceMuted` dashes).
- **3 stat tiles (`24 dp` top gap; stacked `>1.3×`, vertical `0.5 dp hairline` dividers):** `Spent` (or `Net refund`), `Received` (`received`), `Net` (`ink`). Optional refund explanation note below when `refundsPaise > 0`.
- **`By category` (`32 dp` top gap):** Empty (`08`): `KEmptyState` (`chart`, `"No spending yet"` / `"Nothing received yet"`). Filled: `KCategoryBar` list with `40 dp KCategoryTile` (`needs_category` muted for uncategorised; tap -> Activity filtered to month + category). Spent also shows `"Credits / refunds"` sub-list of `KTxRow`s when refund credits exist.
- **`Small spends` (`24 dp` top gap, top `0.5 dp hairline`):** Shown when count > 0. `"Small spends"`, `"Transactions under ₹50: N this month, ₹X total"`, `"Confirmed expenses under ₹50 in <Month>."`, secondary full-width `"See small spends"` button -> Activity with removable `Under ₹50` chip.
- **Comparison row (`24 dp` top gap, top `0.5 dp hairline`):** `40 dp KCategoryTile('sparkle')`, bold delta title (`"<Category> is up/down X% vs <PrevMonth>"`), neutral body text.

### 6.5 More Tab (`/more`)

- **Screenshots:** `09_more_normal.png`, `10_more_normal_scrolled.png`, `25_more_sample_top.png`, `26_more_sample_scrolled.png`.
- **Header:** `"More"` (`title`, `minHeight=56`).
- **Profile card (`KGlassControlSurface`, `radius=22`, pad `16`):** `52 dp KAvatar` (`ink` circle) + name/`"You"` (`emptyTitle`) + `"Stored only on this phone"` (`secondary`) + `18 dp pencil`. Tap opens `_EditProfileNameSheet`.
- **Groups (`24 dp` gap between sections, `KGlassControlSurface` `radius=22`, horizontal pad `16`, rows `minHeight=56`, `20 dp` icon + `12 dp` + `input 16` label + optional trailing + `18 dp` chevron, `0.5 dp hairline` dividers):**
  - **Manage:** `Review inbox` (`kDebugMode` only, `inbox`), `Categories` (`tag`), `Accounts` (`bank`, trailing `"N active"` or `"Cash & UPI"`).
  - **Privacy & data:** In sample mode adds `kSampleModeDisabledMessage` caption above card, sets rows disabled (`textSecondary` text, no chevron, trailing `"Unavailable"`). Items: `App lock` (`lock`, trailing `"On"`/`"Off"`/`"Unavailable"`), `Export my data` (`download`, trailing `"No backup yet"`/`"Last: ..."`/`"Unavailable"`), `Restore backup` (`shield`).
  - **About:** `Privacy & honest limits` (`shield`), `About Koshya` (`book`).
  - **Sample data:** Note above card (`"Explore with example entries. Your own data stays untouched."` or `"You are viewing sample data. Your own data stays untouched."`). Single row: `Try sample data` (`play`) or `Back to my data` (`left`).
- **Footer:** `"Koshya · Private, local-first"` centered (`secondary textSecondary`).

### 6.6 Add / Edit Transaction Sheet & Pickers

- **Screenshots:** `28_add_sheet_spent_empty.png`, `29_add_sheet_spent_filled.png`, `30_add_sheet_received_empty.png`, `31_add_sheet_transfer.png`, `32_add_sheet_discard_dialog.png`, `33_add_sheet_all_categories_picker.png`, `34_add_sheet_new_category_sheet.png`, `35_add_sheet_icon_picker.png`, `36_add_sheet_icon_picker_scrolled.png`.
- **Container:** `KGlass` (`top radius=32`, `glassSheetFillTop -> Bottom`), target `88%` viewport height (max `94%`; compact scroll order on short/large-text screens), handle `40×4` inside `32 dp` bar.
- **Form order:**
  1. Header: `"Add transaction"` / `"Edit transaction"` (`sectionTitle`) + `48×48` touch target (`44×44` glass circle, `x` icon) `"Close"`.
  2. `KSegmentedControl` (`Spent`, `Received`, `Transfer`).
  3. Hero amount (`KAmountText addHero 48 w600`, `−₹0` / `+₹0` / `₹0`, `textSecondary` when zero).
  4. `KAmountKeypad` (collapses when note field focused or keyboard open).
  5. Chips row: Date (`calendar`, `"Today"` / `"Yesterday"` / `"D MMM"`), Accounts (Cash/UPI chips, or Transfer From/To + `48×48` circular `swap` button).
  6. Note `KTextField` (`hint: "What was this for?"`, max `120` chars).
  7. `CATEGORY` section (hidden for `Transfer`): `Wrap` of up to 5 quick category chips (`KChip`, `minVisualHeight=48`, padding `4, 4, 16, 4`, nested `40 dp KCategoryTile` with `selected` ring on active choice) + `"All categories"` chip + `"New"` chip (`plus 20`). Helper caption when none selected: `"Optional · Leave unselected for Needs category"`.
     - **Observed layout fact (`28_add_sheet_spent_empty.png`, `30_add_sheet_received_empty.png`):** at `393×852 dp` (`1.0×` text), the second row of `48 dp` category chips (`Repairs & Services`, `Transport` on Spent; `Pocket Money`, `Repayment` on Received) sits partially clipped behind the pinned bottom `Save` button inside the scrollable region.
  8. Pinned full-width primary `"Save"` button (solid soft-white disabled state with `"Enter an amount"` / reason when invalid; solid white when valid).
- **`_DiscardEntrySheet` (`32`):** `KGlass` sheet, `"Discard this entry?"` / `"Discard changes?"`, destructive `"Discard"`, secondary `"Keep editing"`.
- **`All categories` picker (`33`):** `70%` height (max `85%`), handle, `"All categories"`, compact search `KTextField`, `ListView` of `_PickerCategoryRow` (`40 dp KCategoryTile`, `minHeight=48` inside `56` target, `selected` glass row + `2 dp` ring + trailing `check`): optional `"All categories"` (`list`), `"Needs category"` (`needs_category`, muted), active categories, `"Ready-made"` section (Spent or Received non-duplicate presets), `"Archived"` section.
- **`+ New` category name sheet (`34`):** Handle, title, `KTextField` (`maxLength=40`), icon selector row (`40 dp KCategoryTile` + `"Icon: <Name>"` + chevron; hidden if duplicate detected, showing live-region reuse notice instead), primary `"Use category"` / `"Use existing"`, secondary `"Cancel"`.
- **`Choose icon` picker (`35`, `36`):** Max `78%` height, handle, `"Choose icon"`, `"Category icons"` grid (19 custom PNGs in circular `KCategoryTile`s), `"More icons"` grid (24 vector icons in circular `KCategoryTile`s).
  - *Observed visual fact (`35_add_sheet_icon_picker.png`):* the selected icon's top-right `18×18 dp` check badge (`top: -2, right: -2`) is clipped by the parent `KInteractiveSurface`'s `ClipRRect`.

### 6.7 Transaction Detail (`/activity/detail/:id`) & Refund Sheet

- **Screenshots:** `37_detail_expense_with_refund.png`, `38_detail_refund.png`, `39_detail_transfer.png`, `40_detail_voided.png`, `41_detail_needs_category.png`, `42_refund_sheet.png`.
- **Detail layout:** `KBackBar("Transaction")`, `"<Kind> · <Title>"` (`body textSecondary`), `KAmountText addHero` (signed, green for income/refund, muted for transfer), status pill `Wrap` (`Confirmed` / `Refund` green / `Failed / reversed` `x`, plus `Refunded ₹X` green pill when expense has refunds), `minHeight=56` key-value rows (`0.5 dp hairline` tops: `Date`, `Payment method`/`Received in`/`Accounts`, `Linked to` underlined link on refunds, `Category` with `40 dp KCategoryTile` + tappable `KChip`, `Note`).
- **Linked `Refunds` section (on expenses with refunds):** flat `KTxRow`s (`repeat` icon, tap opens refund detail).
- **Actions:** Primary `"Add refund"` (expenses, not voided, remainder > 0), secondary `"Mark as failed / reversed"` / `"Undo failed / reversed"` (disabled with reason if expense has active refunds), row of secondary `"Edit"` + destructive `"Delete"` (disabled with reason if expense has active refunds; immediate soft delete + `6 s` Undo toast).
- **`Add refund` / `Edit refund` sheet (`42`):** `KSheet`, title, `"Max refundable: ₹X · reduces Spent under original category"`, numeric `KTextField` `"Refund amount"`, horizontal date/Cash/UPI chips (account picker sheet if >1 account of kind), optional `"Note (optional)"` `KTextField`, primary `"Save refund"`.

### 6.8 Categories (`/more/categories`) & Management Sheets

- **Screenshots:** `43_categories_spent.png`, `44_categories_spent_scrolled.png`, `45_categories_received.png`, `46_categories_empty.png`, `47_category_manage_sheet.png`, `48_category_rename_sheet.png`, `49_category_merge_sheet.png`, `50_category_delete_sheet.png`.
- **Categories screen:** `KBackBar("Categories")`, `KSegmentedControl` (`Spent`, `Received`). Empty (`46`): `KEmptyState`. Filled (`43–45`): `KGlassControlSurface` card (`radius=22`, pad `h=16`) of `_CategoryManageRow`s (`44 dp KCategoryTile`, name, record count incl. deleted/voided, chevron, `0.5 dp hairline`), plus optional `"Archived"` card below.
- **`_CategoryManageSheet` (`47`):** Category header + buttons: `Rename`, `Change icon`, `Merge into another`, `Archive` / `Restore`, destructive `Delete category`.
- **`_RenameCategorySheet` (`48`):** `KTextField("Category name")`, conditional duplicate merge offer button, primary `"Save name"`, secondary `"Cancel"`.
- **`_MergeCategorySheet` (`49`):** Destination category list, primary `"Merge categories"`, secondary `"Cancel"`.
- **`_DeleteCategorySheet` (`50`):** Confirmation title `"Delete '<Name>'?"`, record count note, `"Needs category"` (`needs_category`, muted, `"Leave uncategorised"`) + destination rows (`_DestinationCategoryRow`), destructive `"Move and delete"` / `"Delete"`, secondary `"Cancel"`.
  - **Observed layout bug (`50_category_delete_sheet.png`):** `_DeleteCategorySheet` uses a non-scrollable `Column(mainAxisSize: MainAxisSize.min)` inside `KSheet`. When 14 other Spent destination rows are present, it overflows vertically by **`281 px`** at `393×852 dp` (and **`205 px`** when under the `48 dp` sample-mode banner), displaying yellow/black overflow stripes over `Shopping & Clothing` and `Social` and pushing action buttons off-screen.

### 6.9 Accounts (`/more/accounts`) & Profile Edit Sheet

- **Screenshots:** `51_accounts_screen.png`, `52_account_editor_sheet.png`, `53_edit_profile_name_sheet.png`.
- **Accounts screen:** `KBackBar("Accounts")`, `"Total balance"`, `KAmountText addHero` (red if negative), explanation caption, `"Active accounts"` glass card (`radius=22`, `44 dp` `wallet`/`bank` glass circle, name, kind, tabular balance, chevron), optional `"Archived"` card, full-width primary `"Add account"` (`plus 16`).
- **`_AccountEditorSheet` (`52`):** Add/edit name, kind (`Cash`/`UPI` on create), opening balance (`KTextField numeric`), archive/restore & unused-account delete (disabled when records incl. soft-deleted/voided exist).
- **`_EditProfileNameSheet` (`53`):** `KSheet`, `"Your name"`, centered `52 dp KGlassAvatar`, `KTextField` (`hideLabel`, `hint: "e.g. Aarav"`), primary `"Save"`.

### 6.10 App Lock, Settings & Error/Cooldown States

- **Screenshots:** `54_app_lock_settings_off.png`, `55_app_lock_settings_on.png`, `56_app_lock_warning_sheet.png`, `57_app_lock_pin_setup_sheet.png`, `58_app_lock_screen_default.png`, `59_app_lock_screen_error_cooldown.png`, `60_app_lock_settings_disabled_sample.png`.
- **Settings OFF (`54`):** `KBackBar("App lock")`, description, primary `"Set up app lock"` (`lock 16`), `"Hide in recent apps"` glass card with `KToggle`, Android Keystore / Argon2id footnote.
- **Settings ON (`55`):** Biometric glass card (`Fingerprint / face unlock` + `KToggle`), secondary `"Change PIN"` (`pencil 16`), destructive `"Turn off app lock"`, `"Hide in recent apps"` card, footnote.
- **Settings in sample mode (`60`):** `KEmptyState` (`lock`, `"Disabled in sample mode"`, `kSampleModeDisabledMessage`).
- **Warning sheet (`56`):** `"Before turning on app lock"`, recovery explanation, primary `"Continue to set PIN"`, secondary `"Export backup first"`, ghost `"Cancel"`.
- **PIN setup / verify sheets (`57`):** `"Set 6-digit PIN"` / `"Confirm PIN"` / `"Enter current PIN"` / `"Turn off app lock"` + `KPinEntryPanel`.
- **Full-screen `AppLockScreen` (`58`, `59`):** `KAmbientGlow(paused: true)`, `60 dp KLogoMark`, `"Unlock Koshya"` (`title`), `"Enter your 6-digit PIN to continue."`, `KPinEntryPanel` (biometric `shield` bottom-left when enrolled), cooldown/wrong-PIN error (`59`: `x 16` + `"Too many wrong attempts. Try again in 0:30."`, red dot borders, disabled glass keypad), bottom forgot-PIN footnote.

### 6.11 Backup & Restore Sheets

- **Screenshots:** `61_export_backup_sheet.png`, `62_export_backup_error_sheet.png`, `63_restore_passphrase_sheet.png`, `64_restore_confirm_sheet.png`.
- **`_ExportBackupSheet` (`61`, `62`):** `"Export encrypted backup"`, `shield` warning (lost passphrase unrecoverable), two obscured `KTextField`s (`Passphrase`, `Confirm passphrase`), error row (`62`: `"Passphrases do not match."`), primary `"Export backup"` (`"Encrypting..."` while busy).
- **`_RestorePassphraseSheet` (`63`):** `"Unlock backup"`, subtitle, obscured `Passphrase` `KTextField`, primary `"Verify backup"` (`"Verifying..."` while busy).
- **`_RestoreConfirmSheet` (`64`):** `"Restore this backup?"`, destructive warning copy, summary rows (`Accounts`, `Categories`, `Transactions` with active/deleted/voided counts, `Date range`, `Backup date` + elapsed time), side-by-side secondary `"Cancel"` + destructive `"Replace & restore"` (wraps to 2 lines at `393 dp` width).

### 6.12 Privacy, About, Database Health & Debug Review Inbox

- **Screenshots:** `65_database_health_screen.png`, `66_privacy_screen_top.png`, `67_privacy_screen_scrolled.png`, `68_about_screen.png`, `71_review_inbox_debug_sample.png`, `72_review_inbox_empty.png`.
- **`DatabaseHealthScreen` (`65`):** `KBackBar("Database health")`, read-only report cards / status rows showing integrity, foreign keys, amounts > 0, transfers, refunds, orphans, balance reconciliation (never auto-repairs).
- **`PrivacyScreen` (`66`, `67`):** `KBackBar("Privacy")`, intro subtitle, 5 `KGlassControlSurface(radius=22, pad=16)` cards with `16 dp` icon + `sectionTitle` + bulleted `body` points: `"Stays on this phone"`, `"Permissions and why"`, `"Encrypted backups"`, `"App lock & Hide in recent apps"`, `"What deletes data & forgotten PIN"`.
- **`AboutScreen` (`68`):** `KBackBar("About")`, `KLogoMark`, `"Koshya"` (`display 40 w600`), version/build label, Sanskrit origin paragraph, glass card (`radius=22`) with 3 rows: `"Open-source licences"` (opens Flutter `LicensePage`), `"Privacy & honest limits"`, `"Database health"`.
- **`ReviewScreen` (`71`, `72`, `kDebugMode` only):** `KBackBar("Review inbox")`, subtitle. Empty (`72`): `KEmptyState` (`check`, `"All caught up"`). Populated (`71`): title, source subtitle, `KAmountText`, horizontal `SingleChildScrollView` of `KChip`s (first uses `KChipVariant.suggested` with sparkle), primary `"Confirm"` + secondary `"Dismiss"`.

---

## 7. Animation & Motion Frame Sequences (`docs/ui_inventory/screenshots/motion/`)

| File | Trigger / Animation | Frame Timestamps | Tokens & Properties Animated |
|---|---|---|---|
| `anim_tab_switch_home_to_activity.png` | Tap `Activity` tab from `Home` | `0, 40, 80, 120, 160, 200, 260, 320, 400 ms` | `PageController.animateToPage` (`screenIn=400 ms`, `apple`); `KFloatingTabBar` bead expand/shrink (`tabExpand=300 ms`, `apple`), icon pop (`300 ms`, `pop`), label fade-out (`100 ms`) before fade-in. |
| `anim_tab_swipe_mid.png` | Horizontal finger drag `Activity → Insights` | `0%, 25%, 50%, 75%, 100% drag` | `PageView` 1:1 offset; `KFloatingTabBar` `swipePage` interpolates tab widths, bead opacity, and label crossfade (`0..0.45` out, `0.55..1.0` in). |
| `anim_add_sheet_open.png` | Tap `+` Add FAB | `0, 40, 80, 120, 180, 260, 340, 420 ms` | Modal sheet slide up (`sheetIn=420 ms`, `apple`), barrier `scrim` fade-in, FAB press scale `0.90` + `0.5` turn (`220 ms`). |
| `anim_add_sheet_close.png` | Confirm `Discard` on Add sheet | `0, 40, 80, 140, 200, 280 ms` | Modal sheet slide down (`sheetOut=280 ms`, `exit`), barrier fade-out. |
| `anim_segmented_slide.png` | Tap `Transfers` on Activity segment | `0, 40, 80, 140, 200, 260, 300 ms` | `KSegmentedControl` pill `Transform.translate` + `Transform.scale(scaleX)` (`segmentSlide=300 ms`, `apple`), label colour cross-fade (`fastIn=150 / fastOut=100`). |
| `anim_home_entrance.png` | Initial Home mount | `0, 80, 160, 280, 450, 650, 900 ms` | `KStaggerItem` opacity + `14 dp` slide (`screenIn=400 ms`, stagger `0..0.20`), `KCountUp` integer paise (`900 ms`, `easeOutQuart`), `KSparkline` curve draw (`900 ms`, `apple`), then 3 bounded live-dot pings (`2200 ms` period). |
| `anim_insights_bars.png` | Open Insights tab | `0, 80, 180, 320, 500, 700 ms` | `KDailyBars` staggered vertical `scaleY` (`550 ms`, `12 ms` step capped `0.35`, `snap`), `KCategoryBar` `scaleX` (`700 ms`, `apple`). |

---

## 8. Screenshot File Index (`docs/ui_inventory/screenshots/`)

- **01–05 (Startup/Recovery):** `01_first_launch_profile_empty.png`, `02_first_launch_profile_filled.png`, `03_recovery_database_error.png`, `04_recovery_app_lock_error.png`, `05_intro_overlay_blank_frame.png`
- **06–10 (Empty/Normal tabs):** `06_home_empty.png`, `07_activity_empty.png`, `08_insights_empty.png`, `09_more_normal.png`, `10_more_normal_scrolled.png`
- **11–13 (Home sample):** `11_home_sample_top.png`, `12_home_sample_scrolled.png`, `13_home_sample_pressed_action.png`
- **14–21 (Activity sample):** `14_activity_sample_top.png`, `15_activity_sample_scrolled_sticky.png`, `16_activity_sample_search_filtered.png`, `17_activity_sample_no_results.png`, `18_activity_sample_transfers_tab.png`, `19_activity_sample_small_spends_chip.png`, `20_activity_sample_loading.png`, `21_activity_sample_filters_sheet.png`
- **22–24 (Insights sample):** `22_insights_sample_spent_top.png`, `23_insights_sample_spent_scrolled.png`, `24_insights_sample_received.png`
- **25–27 (More sample & 200% tab bar):** `25_more_sample_top.png`, `26_more_sample_scrolled.png`, `27_tab_bar_fallback_200pct.png`
- **28–36 (Add sheet & pickers):** `28_add_sheet_spent_empty.png`, `29_add_sheet_spent_filled.png`, `30_add_sheet_received_empty.png`, `31_add_sheet_transfer.png`, `32_add_sheet_discard_dialog.png`, `33_add_sheet_all_categories_picker.png`, `34_add_sheet_new_category_sheet.png`, `35_add_sheet_icon_picker.png`, `36_add_sheet_icon_picker_scrolled.png`
- **37–42 (Transaction detail & refund):** `37_detail_expense_with_refund.png`, `38_detail_refund.png`, `39_detail_transfer.png`, `40_detail_voided.png`, `41_detail_needs_category.png`, `42_refund_sheet.png`
- **43–50 (Categories):** `43_categories_spent.png`, `44_categories_spent_scrolled.png`, `45_categories_received.png`, `46_categories_empty.png`, `47_category_manage_sheet.png`, `48_category_rename_sheet.png`, `49_category_merge_sheet.png`, `50_category_delete_sheet.png`
- **51–53 (Accounts & profile edit):** `51_accounts_screen.png`, `52_account_editor_sheet.png`, `53_edit_profile_name_sheet.png`
- **54–60 (App lock):** `54_app_lock_settings_off.png`, `55_app_lock_settings_on.png`, `56_app_lock_warning_sheet.png`, `57_app_lock_pin_setup_sheet.png`, `58_app_lock_screen_default.png`, `59_app_lock_screen_error_cooldown.png`, `60_app_lock_settings_disabled_sample.png`
- **61–64 (Backup & restore):** `61_export_backup_sheet.png`, `62_export_backup_error_sheet.png`, `63_restore_passphrase_sheet.png`, `64_restore_confirm_sheet.png`
- **65–68 (Health, Privacy, About):** `65_database_health_screen.png`, `66_privacy_screen_top.png`, `67_privacy_screen_scrolled.png`, `68_about_screen.png`
- **69–72 (Toasts & debug Review):** `69_toast_undo.png`, `70_toast_saved.png`, `71_review_inbox_debug_sample.png`, `72_review_inbox_empty.png`
- **Motion strips (`motion/`):** `anim_tab_switch_home_to_activity.png`, `anim_tab_swipe_mid.png`, `anim_add_sheet_open.png`, `anim_add_sheet_close.png`, `anim_segmented_slide.png`, `anim_home_entrance.png`, `anim_insights_bars.png`
