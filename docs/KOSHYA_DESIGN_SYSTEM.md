# Koshya — Design System v3.0 (Dark-first Flat Editorial Glass, v5)

**Direction: "dark-first flat editorial glass & quiet precision."** *(Updated 2026-12-23, Koshya v5 port from `docs/design_reference/figma_export.txt` / `figma_src/`.)* Koshya opens in **Dark** mode by default with user-selectable **Dark / Light / System** appearance persisted locally in `koshya_prefs.json`. Both palettes share `KPalette` (`context.kColors`).

**Flat transaction rows & unified glass controls (updated 2026-12-24):** Transaction rows (`KTxRow` on Home Recent and Activity) stay **flat** directly on the canvas + ambient glow, with zero horizontal row padding (`px: 0` inside the `20 dp` screen margin) and `0.5 px` `.hairline-in` inset dividers starting at `left: 58 dp`. All **controls, inputs, chips, secondary buttons, icon buttons, pickers, list rows inside sheets, settings groups, and category/account circles** share the single non-blurred floating-tab-bar glass style (`KGlassControlSurface`). See Section 1 below.

Source of truth: `docs/design_reference/figma_export.txt` (`figma_src/`), `docs/design_reference/render/`, `docs/design_reference/ANIMATION_SPEC.md`, and `docs/design_reference/PORT_MAP.md`. Rules live in `docs/KOSHYA_DESIGN_GUIDELINES.md`; when a design value breaks an accessibility, privacy, offline, or financial-integrity rule, the rule wins and the difference is recorded in `PORT_MAP.md`.

---

## 1. Colour tokens (`KPalette` — `KColors.dark` & `KColors.light`)

Only `lib/ui/tokens/colors.dart` may contain raw `Color(...)` literals.

| Token | Dark (default) | Light | Use |
|---|---|---|---|
| `canvas` | `#000000` | `#F5F5F7` | Screen background |
| `canvasSticky` | `#EB000000` (92%) | `#EBF5F5F7` (92%) | Pinned Activity date headers (no blur, AA-safe) |
| `surface` | `#1C1C1E` | `#FFFFFF` | Solid sheet fallback, status pill, month arrows |
| `surfaceFloating` | `#EB1C1C1E` (92%) | `#EBFFFFFF` (92%) | Solid fallback for `KGlass` chrome surfaces |
| `surfaceMuted` | `#2C2C2E` | `#E8E8ED` | Inputs, segmented track, unselected chips, skeletons, badges |
| `silver` | `#48484A` | `#D2D2D7` | Chart bars, inactive toggle, zero-amount hero, disabled fill |
| `borderStrong` | `#636366` *(source `--thumb`)* | `#888C93` | Visible control outlines (`≥ 3:1` UI contrast) |
| `hairline` | `#1AFFFFFF` (`10%` white) | `#14000000` (`8%` black) | `.hairline-in` (`0.5 px`) dividers |
| `ink` | `#F5F5F7` | `#1D1D1F` | Primary text, primary buttons, selected states |
| `onInk` | `#000000` | `#FFFFFF` | Text/icons on `ink` (and dark destructive button) |
| `textSecondary` | `#A6A6AE` *(bumped 2026-12-24 for `>= 4.5:1` inside glass controls & sheets)* | `#62666D` *(AA over ref `#6E6E73`)* | Secondary text, inactive icons |
| `received` | `#30D158` | `#14724A` *(AA over ref `#1D8348`)* | Money received and refunds only |
| `destructive` | `#FF6961` | `#D70015` | Delete/error actions only |
| `scrim` | `#99000000` (`60%`) | `#59000000` (`35%`) | Modal sheet backdrop |
| `shadow` | `#99000000` (`60%`) | `#1A1D1D1F` (`10%`) | Floating shadow base |
| `thumb` | `#636366` | `#FFFFFF` | Segmented control active pill |
| `navBead` | `#24FFFFFF` (`14%` white) | `#29787880` (`16%` slate) | Active tab bead inside `KFloatingTabBar` |
| `glassFillTop` → `Bottom` | `#B33C3C40` (`70%`) → `#801E1E20` (`50%`) | `#C7FFFFFF` (`78%`) → `#99FFFFFF` (`60%`) | `.tabbar-glass` / quick-action glass fill |
| `glassSheetFillTop` → `Bottom` | `#E62C2C2E` (`90.2%`) → `#E11C1C1E` (`88.2%`) | `#E6FFFFFF` (`90.2%`) → `#E1FFFFFF` (`88.2%`) | Modal sheet glass fill (AA-safe) |
| `glassBorder` | `#17FFFFFF` (`9%` white, newest TSX) | `#B3FFFFFF` (`70%` white) | `KGlass` hairline edge |
| `ambient1` / `2` / `3` | `#59465AA0` / `#38286E78` / `#475A4696` | `#8096AAD2` / `#73E1CDB4` / `#66AAB9D7` | App-wide `KAmbientGlow` radial ellipses |

**Unified glass control surface (updated 2026-12-24 — overrides TSX):**
All controls share `KGlassControlSurface` (`lib/ui/components/k_surfaces.dart`), built from the floating tab bar's tokens with **zero `BackdropFilter` or live blur** (falls back to opaque `surfaceMuted` / `surface` / `borderStrong` when `KEffects.glass` is off or `MediaQuery.highContrast` is enabled):
- **Standard (`KGlassControlVariant.standard`):** vertical gradient `glassFillTop -> glassFillBottom`, `0.5 dp` `glassBorder`, top/bottom inset highlights (`tabBarInsetTop` / `tabBarInsetBottom`). Applied to segmented tracks, search and text inputs, unselected chips, secondary buttons, icon buttons (`Back`, `+`, month arrows, `Close`, `Swap`), keypad circles (`PIN`), settings groups (`More`, `Categories`, `Accounts`, `App lock`, `Database health`, `Privacy`, `About`), and category/account circles.
- **Selected (`KGlassControlVariant.selected`):** active-pill fill (`navBead`) + subtle ring (`borderStrong` `1 dp` on `KSegmentedControl` matching `KFloatingTabBar`), or `ink` `1 dp` ring + trailing `check` cue on selected chips (`KChip`), active Activity filter pills, DailyBars tooltip, and picker rows (`_PickerCategoryRow`, `_AccountPickerSheet`, `_RefundAccountPickerSheet`), instead of solid white fills.
- **Subtle / Disabled:** `subtle` renders transparent until pressed/focused (ghost buttons, tappable sheet rows); `disabled` uses `0.50` / `0.40` glass fill alpha and `0.60` border alpha.
- **Solid white kept for primary & create CTAs and Add FAB:** `Save`, `Save refund`, `Add account`, `Add refund`, `Confirm`, `Done`, `Set up app lock`, and similar `KButtonVariant.primary` actions use solid white (`KInkSurface`) when enabled and solid soft white (`Color.lerp(ink, surface, 0.42)` with `onInk` text) when disabled (never a hollow dark glass box); the floating `+` button remains solid white (`ink`).
- **Transaction rows stay flat:** `KTxRow` rows on Home Recent and Activity have no surrounding card or glass container; only status badges (`Voided`, `Needs category`) use glass pills.
- **Activity sticky date headers:** Transparent when not overlapping content; when pinned/scrolled, `_BlendedStickyHeaderBackdrop` replays `paintAmbientEllipses` aligned via `KAmbientGlowScope` with a feathered `dstIn` bottom fade (`0.96 -> 0.94 -> 0.0`, zero `BackdropFilter`) so headers blend into the ambient glow while scrolled rows stay unreadable underneath.
- **Measured dark contrast (`test/contrast_test.dart`, `#A6A6AE` `textSecondary`):** control `textSecondary` top/bottom `5.91:1 / 7.92:1` over `#000` and `5.16:1 / 6.81:1` over `ambient1` (`ink` `13.12:1 / 11.46:1`); inside glass sheets `ink` `10.72–11.07:1`, `textSecondary` `4.83–4.98:1`, and `ink` on `navBead` `7.85–8.64:1`.

**Category icon containers (updated 2026-12-24 — overrides TSX):**
Every category icon container (and account icon container) uses `KCategoryTile` (`BorderRadius.circular(size / 2)`), which delegates directly to `KGlassControlSurface`:
- **Plain white (`ink`) monochrome icons everywhere** — all per-category colours/tints (`categoryHues`, `namedCategoryHues`, `categoryTileFillAlpha`) are removed. Amount colours (`received` green for income/refunds) stay unchanged.
- **`"Needs category"`** uses the same glass circle with a muted `textSecondary` icon.
- **Icon proportions:** `28 dp` icon box inside a `44 dp` circle (`categoryIconBoxRatio = 28 / 44`), scaling proportionally for all circle sizes (`40 -> 25.5`, `48 -> 30.5`). Vector `KIcon`s inside `KCategoryTile` use `strokeWidth = 1.05` to match the custom PNG line weight.
- **Selected state in pickers:** `2 dp` `ink` outer ring (`ringWidth: KStroke.focus`) plus a check mark (trailing check in rows; `18 dp` check badge in the icon picker grid) so selection never relies on colour alone.

**Money rules**
- Spent: `ink`, true minus (`U+2212`). Received / Refund: `received` green, `+`. Transfer: `textSecondary`, inline `swap` icon.
- Paise shown **only when non-zero** (`₹450`, `₹2,486.50`), Indian digit grouping via `Money` (`lib/domain/money.dart`), never truncated (`T5`).

---

## 2. Typography (`lib/ui/tokens/text.dart`)

- **Single font family (updated 2026-12-25, owner decision):** `Geist` (`400`, `500`, `600`, bundled in `assets/fonts/`). `Instrument Serif` and its font/licence files are permanently removed. No remote font downloads and no per-screen font overrides.
- Hero amounts, names, headings, splash wordmark, and month titles use `Geist` SemiBold (`w600`). All amount styles use `FontFeature.tabularFigures()`, and slightly tight negative letter spacing is applied only on large sizes (`>= 28 dp`).

| Token | Font / Size / LH | Weight / Tracking | Use |
|---|---|---|---|
| `displayHero` | `Geist` `56 / 58.8` | `600`, `-1.68`, `tnum` | Home hero total (capped at `130%` text scale) |
| `splashWordmark` | `Geist` `52 / 54.6` | `600`, `-1.3` | Splash wordmark |
| `display` | `Geist` `40 / 44` | `600`, `-1.0` | About wordmark / `displayMedium` |
| `onboardingTitle` | `Geist` `38 / 41.8` | `600`, `-0.95` | Onboarding & Profile headlines |
| `monthTitle` | `Geist` `30 / 33` | `600`, `-0.75` | Insights month switcher title / `displaySmall` |
| `greetingName` | `Geist` `30 / 33` | `600`, `-0.75` | Home greeting name (wraps; never truncated) |
| `hero` | `Geist` `48 / 56` | `600`, `-0.72`, `tnum` | Sans hero token |
| `addHero` / `detailAmount` | `Geist` `48 / 72` | `600`, `-1.2`, `tnum` | Add sheet, Accounts total & Detail hero amounts |
| `title` / `titleAmount` | `Geist` `34 / 40` | `600`, `-0.85` (`tnum` on `titleAmount`) | Tab screen titles & Insights selected-day figure |
| `keypadKey` | `Geist` `24 / 36` | `500`, `tnum` | Amount keypad keys |
| `sectionTitle` | `Geist` `20 / 30` | `600` | Section & sheet headers |
| `emptyTitle` / `homeStat` | `Geist` `18 / 24`–`27` | `600` / `500 tnum` | Empty-state titles; Home Received/Net stats |
| `rowTitle` / `rowAmount` | `Geist` `16 / 20`–`24` | `500` / `600 tnum` | `KTxRow` title & trailing amount |
| `button` / `input` | `Geist` `16 / 24` | `500` / `400` | Buttons, inputs, picker/More rows |
| `body` / `chip` | `Geist` `15 / 22` | `400` / `500` | Body copy, chips |
| `segment` / `quickAction` | `Geist` `14 / 21` | `500` | Segmented options, Home quick actions |
| `tabLabel` | `Geist` `13 / 19.5` | `600` | Expanding active tab bar label |
| `dateHeader` / `secondary` | `Geist` `13 / 19.5` | `500` / `400` | Date headers, subtitles, secondary lines |
| `caption` / `badge` / `tooltip` | `Geist` `12 / 16`–`18` | `500` | Badges, axes, sparkline scrub readout (minimum size) |

---

## 3. Spacing, Radii, Sizes & Global Atmosphere

- **Spacing (`KSpace`):** `4, 8, 12, 16, 20, 24, 32, 48`. Screen side margin `20` (`KSpace.xl`).
- **Radii (`KRadius`):** `tile = 14`, `input = 16`, `card = 22` (legacy token), `sheet = 32`, `pill = 999`.
- **Strokes (`KStroke`):** `thin = 0.5`, `hairline = 1.0`, `focus = 2.0`.
- **Component sizes (`KSize`):** `touchMin = 48`, `button = 52`, `input = 56`, `keypadKey = 52`, `listRowMin = 64`, `txRowMin = 68`, `iconCircle = 40`, `txTile = 44`, `tabBar = 60`, `addFab = 60`, `tabBarOffset = 16`, `handle = 40×4`, `barTrack = 8`, `scrollBottomPad = 120`, `fadeHeight = 32`.
- **TSX literal geometry (`KGlassMetrics`):** `screenTopPad = 54`, `bottomHomePad = 34`, `scrollBottomPadTsx = 140`, `tabBarBottom = 30`, `tabBarGap = 10`, `tabBarInnerPad = 6`, `tabIconSize = 22`, `tabBarAddIconSize = 24`, `topFadeHeight = 58`, `topFadeSigma = 9.0` (`blur 18px`), `topFadeSaturation = 1.6`, `standardSigma = 14.0` (`blur 28px`), `tabBarSigma = 15.0` (`blur 30px`), `hairlineInsetLeft = 58`, `sheetHeightFraction = 0.88`, `sheetPickerHeightFraction = 0.70`, `sheetDragDismissPx = 110`, `paperGrainTileSize = 160` (`opacity 0.5 light / 0.35 dark`).
- **Global layers:**
  - `KAmbientGlow` — 3 CSS radial ellipses behind `KoshyaShell` (`14 s` `-14 dp` drift, paused on scroll/sheet/hidden tab).
  - `KPaperGrain` — cached `160×160` noise tile (`BlendMode.screen` dark / `multiply` light, zero per-frame work).
  - `KTopFade` — static `58 dp` blurred top edge mask.
  - `KGlass` — single `BackdropFilter` per surface inside `ClipRRect` + `RepaintBoundary` (solid fallback on `highContrast` or `KEffects.glass = false`).

---

## 4. Iconography (`KIcon` & `KCategoryTile`)

15 custom monochrome `512×512` PNG category icons (`assets/category_icons/*.png`, decoded at display size × device pixel ratio and tinted via `BlendMode.srcIn`) plus 40 ported rounded-stroke SVG paths (`KIcon`, zero external icon dependency). Category icons always render inside `KCategoryTile` circles in plain `ink` (or `textSecondary` for `"Needs category"`), with `28 dp` icon boxes inside `44 dp` circles (`28 / 44` ratio) and `1.05` stroke width for vector icons inside circles. Tab bar keeps `1.9` active (`duo` fill) / `1.5` inactive.

---

## 5. Motion Tokens (`lib/ui/tokens/motion.dart`)

Effective TSX values (after CSS cascade) mapped into the approved tiered limits. Full line-by-line mapping in `docs/design_reference/PORT_MAP.md`.

| Token | Effective duration | Curve | TSX source -> tier note |
|---|---|---|---|
| `fastIn` / `fastOut` | `150 ms` / `100 ms` (`67%`) | `enter` / `exit` | Press, chip, toggle, toast |
| `baseIn` / `baseOut` | `220 ms` / `160 ms` (`73%`) | `enter` / `exit` | Micro controls |
| `tabExpand` / `tabIconPop` | `300 ms` / `300 ms` | `apple` / `pop` | TSX `0.5 s` / `0.55 s` -> `0.3 s` (micro ceiling) |
| `segmentSlide` | `300 ms` | `apple` | TSX `0.5 s` -> `0.3 s` (micro ceiling) |
| `screenIn` / `screenOut` | `400 ms` / `280 ms` (`70%`) | `apple` | TSX `vtOut/In 0.5 s` -> `0.4 s / 0.28 s` (screen tier) |
| `sheetIn` / `sheetOut` | `420 ms` / `280 ms` (`67%`) | `apple` / `exit` | TSX `0.5 s / 0.23 s` -> `0.42 s / 0.28 s` (sheet tier) |
| `onboardingSlide` / `Dot` | `500 ms` / `300 ms` | `apple` | TSX `0.7 s` / `0.5 s` -> `0.5 s` / `0.3 s` |
| `dailyBarGrow` | `550 ms` (`+12 ms` step capped) | `snap` | Showpiece tier `<= 900 ms` |
| `categoryBarGrow` | `700 ms` | `apple` | Compositor `Transform.scale(scaleX:)` |
| `sparklineDraw` / `splashLogoDraw` | `900 ms` / `900 ms` | `apple` | TSX `1.4 s` / `1.1 s + 0.25 s` -> `0.9 s` (showpiece ceiling) |
| `showpiece` (`KCountUp`) | `900 ms` | `easeOutQuart` | Integer paise, Home totals only |
| `ambientDrift` / `liveDotPing` | `14 s` / `2200 ms` | `easeInOut` / `easeOut` | Only approved infinite loops (`KEffects.ambient`, `TickerMode`, `!disableAnimations`) |
| `splashAutoAdvance` | `2600 ms` | timer | Tap skips immediately |
| `toastDisplay` / `toastUndoDisplay` | `4 s` / `6 s` | timer | `U3` override of TSX `1.8 s` |

---

## 6. Components & Screen Inventory

- **Components:** `KButton`, `KChip`, `KSegmentedControl` (content-sized + stacked fallback per `T13`), `KToggle`, `KTextField` (placeholder-only on search & description w/ `Semantics`), `KAvatar`, `KAmountText`, `KTxRow` (flat `px: 0`, `0.5 px` `.hairline-in` @ `left: 58`, `.lift` press), `KSkeletonBox/Row` (static per M9), `KMonthSwitcher`, `KDailyBars`, `KCategoryBar`, `KSparkline` (projection + scrub + ping), `KSheet` (`KGlass` + `110 dp` drag-to-dismiss), `KFloatingTabBar` (detached `60 dp` glass pill + expanding active tab + detached `60×60` Add FAB; equal-width fallback `> 1.3×`), `KToast`, `KBackBar`, `KLogoMark`, `KCountUp`, `KScreenTransition`, `KPaperGrain`, `KTopFade`, `KAmbientGlow`.
- **Screens:** `Home`, `Activity`, `TransactionDetail` (`/activity/detail/:id`), `Insights`, `Review` (`/home/review`), `More` (footer `"Koshya · Private, local-first"`), `Categories` (`/more/categories`), `Splash` (`/splash`), `Onboarding` (`/onboarding`), `Profile` (`/profile`), `AddSheet` (states A/B/C), `CategoryPicker` (`70%`).
