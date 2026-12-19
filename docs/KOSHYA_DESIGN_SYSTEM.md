# Koshya — Design System v2.0 (Dark-first, Flutter edition)

**Direction: "dark-first frosted glass & quiet precision."** *(Amended 2026-12-19, Design refresh v3.)* Koshya opens in **Dark** mode by default with user-selectable **Dark / Light / System** appearance persisted locally in `koshya_prefs.json`. Both palettes share the same role-named `KPalette` `ThemeExtension` (`context.kColors`).

This document holds the **values** (colours, sizes, specs). The **rules** that every value and every new component must obey (motion limits, spacing logic, typography rules, modern-component rules, accessibility, performance) live in `KOSHYA_DESIGN_GUIDELINES.md`. If a value here breaks a hard rule there, the hard rule wins and this document must be corrected.

Source of truth: this document for values, and `docs/design_reference/figma_frontend_code.md` + `docs/design_reference/PORT_MAP.md` for ported Figma v3 details. If a reference value breaks an accessibility, privacy, or financial-integrity rule, our rule wins and the deviation is recorded in `PORT_MAP.md`.

**Principles**
1. Numbers come first. Money is the hero of every screen.
2. One accent idea: monochrome ink (`#F5F5F7` dark / `#1D1D1F` light) on quiet obsidian or stone surfaces. Colour is reserved for meaning (`received`, `destructive`) and 12-hue category tiles.
3. Depth through frosted glass (`KGlass`), subtle static inset highlights (`KInsetHighlight`), hairline rings, and an app-wide ambient glow (`KAmbientGlow`) that pauses on scroll and modal sheets.
4. Every animation explains a change of state within tiered `KMotion` limits.
5. Readability beats decoration: no text below 12, no touch target below 48, worst-case AA contrast verified in both themes.
6. Performance on low-end Android stays protected: every glass/ambient layer is isolated in a `RepaintBoundary` with `KEffects` switches and automatic OS fallbacks.

---

## 1. Colour tokens (`KPalette` — `KColors.dark` & `KColors.light`)

All widgets read `context.kColors`. Only `lib/ui/tokens/colors.dart` may contain raw `Color(...)` literals.

| Token | Dark (default) | Light | Use |
|---|---|---|---|
| `canvas` | `#000000` | `#F5F5F7` | Screen background |
| `canvasSticky` | `#EB000000` (92%) | `#EBF5F5F7` (92%) | Pinned Activity date headers (no blur) |
| `surface` | `#1C1C1E` | `#FFFFFF` | Cards, list groups, solid sheet fallback |
| `surfaceFloating` | `#EB1C1C1E` (92%) | `#EBFFFFFF` (92%) | Solid fallback for `KGlass` chrome surfaces |
| `surfaceMuted` | `#2C2C2E` | `#E8E8ED` | Inputs, unselected chips, tracks, skeletons |
| `silver` | `#48484A` | `#D2D2D7` | Chart bars, dividers, disabled/zero-amount fills (decorative only) |
| `borderStrong` | `#636366` *(source `--thumb`, `3.51:1`)* | `#888C93` *(`3.10:1`)* | Visible control outline (`≥ 3:1` UI contrast) |
| `hairline` | `#1AFFFFFF` (10% white) | `#141D1D1F` (8% ink) | Dividers and fallback borders |
| `ink` | `#F5F5F7` | `#1D1D1F` | Primary text, primary buttons, selected states |
| `onInk` | `#000000` | `#FFFFFF` | Text/icons on `ink` (and dark destructive button) |
| `textSecondary` | `#98989F` | `#62666D` *(over ref `#6E6E73`)* | Secondary text, inactive icons |
| `received` | `#30D158` | `#14724A` *(over ref `#1D8348`)* | Money received and refunds only |
| `destructive` | `#FF6961` | `#D70015` | Delete/error actions only |
| `scrim` | `#99000000` (60% black) | `#661D1D1F` (40% ink) | Backdrop behind modal sheets |
| `shadow` | `#99000000` (60% black) | `#1A1D1D1F` (10% ink) | Floating shadow base |
| `thumb` | `#636366` | `#FFFFFF` | Segmented control active pill |
| `thumbShadow` | `#4D000000` (30% black) | `#1F000000` (12% black) | Segmented thumb drop shadow |
| `thumbRing` | `#14FFFFFF` (8% white) | `#0A000000` (4% black) | Segmented thumb outline ring |
| `navBead` | `#24FFFFFF` (14% white) | `#29787880` (16% slate) | Active tab pill inside `KFloatingTabBar` |
| `navBeadRing` / `InsetTop` / `Shadow` | `35% w` / `30% w` / `12% b` | `35% w` / `30% w` / `6% b` | Active bead highlight and lift |
| `glassFillTop` → `Bottom` | `#B33C3C40` (70%) → `#801E1E20` (50%) *(exact source)* | `#C7FFFFFF` (78%) → `#99FFFFFF` (60%) | `KGlass` tab bar / chrome gradient |
| `glassSheetFillTop` → `Bottom` | `#E62C2C2E` (90.2%) → `#E11C1C1E` (88.2%) *(raised for AA)* | `#E6FFFFFF` (90.2%) → `#E1FFFFFF` (88.2%) | `KGlass` modal sheet fills |
| `glassBorder` / `glassInsetTop` | `#24FFFFFF` (14% white) | `#B3FFFFFF` (70%) / `#E6FFFFFF` (90%) | `KGlass` hairline & top specular edge |
| `glassShadow` | `#99000000` (60% black) | `#24000000` (14% black) | Standard `KGlass` shadow |
| `tabBarShadowPrimary` / `Secondary` | `#CC000000` / transparent | `#4714192D` / `#0F000000` | `.tabbar-glass` elevation |
| `cardRing` / `Ambient` / `Drop` | `#12FFFFFF` / transparent / transparent | `#0F000000` / `#08000000` / `#1F1E2846` | `--card-shadow` on opaque `KCard` |
| `btnInkTop` | `#F6F6F8` *(sRGB mix)* | `#3D3D3E` *(sRGB mix)* | `.btn-ink` vertical gradient top |
| `heroGradStart` / `Mid` / `End` | `#4A4E58` / `#25272D` / `#17181C` | `#34373E` / `#15161A` / `#0A0A0C` | `KHeroSurface` `150°` gradient |
| `ambient1` / `ambient2` / `ambient3` | `#59465AA0` / `#38286E78` / `#475A4696` | `#8096AAD2` / `#73E1CDB4` / `#66AAB9D7` | App-wide `KAmbientGlow` radial blobs |

**Category tile palette (`categoryHues`, 15% tint fill via `categoryTileFillAlpha = 0.15`):**
No pure green or red (reserved for `received` / `destructive`). Stable FNV-1a hash of `category.id` selects the hue (no schema change; Phase 4 will let users pick).

| Hue | Light Hex | Dark Hex |
|---|---|---|
| terracotta | `#C84E1D` | `#F08A5D` |
| ochre | `#9B6F00` | `#E5B53A` |
| bronze | `#8A6238` | `#C99B6B` |
| olive | `#6D7A1F` | `#B5C44F` |
| teal | `#0B7B7E` | `#3CC2C5` |
| cyan | `#0A7898` | `#38B6DB` |
| blue | `#2563C9` | `#64A0FF` |
| indigo | `#4F46C5` | `#938BFF` |
| violet | `#7340D6` | `#B286FF` |
| plum | `#9A3586` | `#E07BC7` |
| rose | `#B83276` | `#F078AD` |
| slate | `#5A6270` | `#9FA7B5` |

All light hues are `≥ 3.73:1` on `surface` / `≥ 3.45:1` on `canvas`. All dark hues are `≥ 4.73:1` on `surface` (`#1C1C1E`) / `≥ 6.31:1` on `canvas` (`#000000`).

**Verified contrast (`test/contrast_test.dart`):**
- **Dark base:** `ink/canvas 19.29:1`, `ink/surface 15.63:1`, `ink/surfaceMuted 12.80:1`, `onInk/ink 19.29:1`, `textSecondary/canvas 7.33:1`, `textSecondary/surface 5.94:1`, `textSecondary/surfaceMuted 4.86:1`, `received/surface 8.42:1`, `received/canvas 10.39:1`, `destructive/surface 6.03:1`, `destructive/canvas 7.45:1`, `borderStrong/canvas 3.51:1`, `onInk/destructive 7.45:1`, `textSecondary on canvasSticky over ink 6.47:1`.
- **Dark chrome glass (`70% → 50%`) over `{#000, #2C2C2E, #48484A, ambient1}`:** `ink` `9.55–17.59:1`, `ink on navBead` `6.25–11.95:1`; `surfaceFloating` `ink` `15.03–15.99:1`, `navBead` `9.65–10.40:1`.
- **Dark sheet glass (`90.2% → 88.2%`) over `{#000, #2C2C2E, #48484A, ambient1}`:** `ink` `12.31–16.17:1`, `textSecondary` `4.68–6.14:1`, `received` `6.63–8.71:1`, `destructive` `4.75–6.24:1`.
- **Light key pairs:** `ink/canvas 15.46:1`, `textSecondary/surfaceMuted 4.72:1`, `received/canvas 5.46:1`, `destructive/canvas 4.94:1`, `borderStrong/canvas 3.10:1`, `textSecondary on canvasSticky over ink 4.55:1`; chrome glass worst `ink` `10.50:1` (`navBead` `9.13:1`); sheet glass worst `destructive` `4.73:1`.

**Money colour rules**
- Spent: `ink`, with a true minus sign (`U+2212`) on individual transactions (`−₹450`).
- Received: `received` green, plus sign (`+₹65,000`).
- Refund: `received` green, plus sign, always with the label "Refund".
- Transfer: `textSecondary`, swap icon, no sign (`₹2,000`).
- Aggregate totals (hero, tiles) carry no sign; colour and label say what they are.
- Colour never carries meaning alone: a label, sign or icon is always present.

## 2. Typography

- **UI font:** Geist (fallback Inter, then system sans). **Serif:** Instrument Serif. Both are open-source (SIL OFL); bundle the font files in `assets/fonts` and declare them in `pubspec.yaml`. No remote font loading (never the `google_fonts` runtime download).
- Serif is used only for: splash wordmark, onboarding headlines, the large month title.
- All amounts use tabular numerals (`FontFeature.tabularFigures()`).

| Style | Size / line height | Weight | Use |
|---|---|---|---|
| `hero` | 48 / 56 | 600, tracking −1.5% | Main amount on Home |
| `serifDisplay` | 40 / 44 | 400 serif | Onboarding headlines, splash |
| `serifMonth` | 30 / 34 | 400 serif | Month title |
| `title` | 34 / 40 | 600, tracking −2.5% (−0.85) | Tab screen titles *(amended 2026-12-19)* |
| `keypadKey` | 22 / 28 | 500, tabular | `KAmountKeypad` digits |
| `sectionTitle` | 20 / 26 | 600 | "Recent", "By category" |
| `emptyTitle` | 18 / 24 | 600 | Empty-state headline |
| `rowTitle` | 16 / 22 | 500 | List row title |
| `rowAmount` | 16 / 22 | 600, tabular | List row amount |
| `body` | 15 / 22 | 400 | Body text, inputs |
| `tabLabel` | 13 / 16 | 600 | Expanding active label in `KFloatingTabBar` |
| `secondary` | 13 / 18 | 400 | Secondary lines, helper text |
| `caption` | 12 / 16 | 500 | Axis labels, badges (the minimum size) |

Respect the system font-size setting; layouts must survive 200% text scaling without clipping or overlap The one exception: `hero` is capped at 130% text scale so it fits on one line; every other style scales fully.

## 3. Spacing, radius, elevation

- **Spacing scale (4 pt grid):** 4, 8, 12, 16, 20, 24, 32, 48. Screen side padding 20.
- **Radius:** category tile 14, input 16, card 22, sheet top corners 32, chips and buttons 999 (pill), icon circle 999.
- **Strokes (`KStroke`):** `thin = 0.5`, `hairline = 1.0`, `focus = 2.0`.
- **Card shadow (`kCardShadows(p)`):** opaque `p.surface` with `0.5 px` `cardRing` plus soft ambient/drop shadows in Light (`cardShadowAmbient`, `cardShadowDrop`).
- **Surface treatment (`KGlass`, v3):** `.glass` (`sigma: 14, saturate: 1.8`) and `.tabbar-glass` (`sigma: 15, saturate: 2.0`) compose `ImageFilter.blur` with Rec.709 `cssSaturationColorMatrix`, vertical gradient, border, `KInsetHighlight`, and drop shadows inside `ClipRRect` + `RepaintBoundary`. Falls back to solid `surfaceFloating` / `surface` when `KEffects.glass` is off or `MediaQuery.highContrast` is true.
- **Ink & hero surfaces:** `KInkSurface` (`.btn-ink`) and `KHeroSurface` (`150°` linear gradient + radial spotlight) live in `lib/ui/components/k_surfaces.dart`.
- **App-wide ambient glow (`KAmbientGlow`):** 3 CSS elliptical radial gradients behind `KoshyaShell` with `14 s` `-14 dp` drift, paused on scroll (`~1 s` idle resume) and while modal sheets are open, gated by `KEffects.ambient`, `KEffects.ambientDrift`, `TickerMode`, and reduce-motion.

**Component sizes.** Spacing uses the scale above. Fixed component dimensions are also tokens (`KSize`): every value is a multiple of 4 and defined once. Non-4pt Figma chrome geometry lives separately in `KGlassMetrics` (`tabBarGap: 10`, `tabBarInnerPad: 6`, `tabIconSize: 22`, `standardSigma: 14`, `tabBarSigma: 15`, `heroGradientDegrees: 150`).

| Size token | Value |
|---|---|
| `touchMin` | 48 |
| `button` | 52 |
| `input` | 56 |
| `keypadKey` | 52 |
| `listRowMin` | 64 |
| `txRowMin` | 68 *(Activity `TxRow`)* |
| `iconCircle` | 40 |
| `txTile` | 44 *(Activity category tile)* |
| `tabBar` | 60 |
| `addFab` | 60 |
| `tabBarOffset` | 16 |
| `handleWidth` × `handleHeight` | 40 × 4 |
| `barTrack` | 8 |
| `scrollBottomPad` | 120 |
| `fadeHeight` | 32 |
| `glassBlur` | 20 *(legacy reference token)* |

## 4. Layout

- Design size 393 × 852 dp; layouts must flex to other Android sizes.
- Edge-to-edge: content draws behind the system bars and respects insets through `SafeArea` / `MediaQuery.viewPadding`; never fake status bars or device frames.
- Floating tab bar: 64 high, 12 from sides, 16 above the bottom inset. Every scrolling screen has at least 120 bottom padding plus a 32 high fade from `canvas` to transparent above the bar so rows never collide with its labels.
- Minimum touch target 48 × 48 (a control may look smaller, but its tappable area may not).

## 5. Iconography

- Lucide icons (ISC licence) through a maintained Flutter package or bundled SVG files (package and licence confirmed with the owner in Phase 1), stroke 1.75, size 20 (24 in the tab bar), colour `ink` or `textSecondary`.
- Category icons come from a fixed icon set chosen by the suggester's `iconKey`, with a neutral "tag" icon as the fallback. This is an icon, not a seeded category.

## 6. Motion

Values only. The rules (300 ms ceiling, entry slower than exit, what may animate, reduce-motion, performance) are in `KOSHYA_DESIGN_GUIDELINES.md`, section 3.

| Token | Enter | Exit | Tier / Use |
|---|---|---|---|
| `fast` | 150 ms | 100 ms | Micro (≤300 ms): press feedback, chip select, toast |
| `base` | 220 ms | 160 ms | Micro (≤300 ms): tab icon/label expansion, toggles |
| `sheet` | 420 ms | 280 ms | Sheet (≤500 ms, 67% exit): bottom sheet slide up and down |
| `screen` | 400 ms | 280 ms | Screen/tab (≤500 ms, 70% exit): screen & tab transitions |
| `showpiece` | 900 ms | — | One-time Home showpiece (≤900 ms): hero count-up, sparkline draw |

| Curve | Value | Use |
|---|---|---|
| `enter` | cubic-bezier(0.05, 0.7, 0.1, 1) | Things appearing (decelerate) |
| `exit` | cubic-bezier(0.3, 0, 0.8, 0.15) | Things leaving (accelerate) |
| `standard` | cubic-bezier(0.2, 0, 0, 1) | Things moving or changing in place |
| `apple` | cubic-bezier(0.32, 0.72, 0, 1) | Smooth screen/sheet/tab transitions |
| `snap` | cubic-bezier(0.2, 0.8, 0.2, 1) | Ported CSS `.a-screen/.a-sheet/.a-bar` easing |
| `pop` | cubic-bezier(0.34, 1.56, 0.64, 1) | Micro pops ≤ 300 ms only (e.g. active tab icon) |

- Ambient loop tokens (excluded from `KMotion.durations`): `ambientDrift = 14 s`, `ambientResumeDelay = 1000 ms`, `liveDotPing = 1800 ms`.
- `KStaggerItem`: opacity + `12 dp` vertical translate (`KMotion.screenIn = 400 ms`), never animates blur.
- Press state: scale 0.98 on buttons (`0.90` on detached Add button), `fast` in.
- Reduce motion: replace movement with a fade of at most 100 ms.
- Only approved ambient/live-dot loops run (gated by `KEffects`, `TickerMode`, scroll/sheet pause, and reduce-motion).

## 7. Components

| Component | Spec |
|---|---|
| **Button** | Height 52, pill. Variants: primary (ink fill, `onInk` text), secondary (`surfaceMuted`), ghost (text only), destructive (`destructive` fill). Disabled: `silver` fill and `textSecondary` text. Optional leading icon. |
| **Chip** | Height 36–40, pill, 13 text. Default `surfaceMuted`; selected ink fill with `onInk` text; suggested = selected style with a sparkle icon and the text "Suggested: Name". |
| **Segmented control** | Height 48, `surfaceMuted` track, selected segment `surface` with a hairline and ink text. |
| **Text input** | Height 56, radius 16, `surfaceMuted` fill, 15 text, label above in `secondary`. Focus: 2 px ink outline. Error: `destructive` helper text with an icon. |
| **Amount keypad** | 3 × 4 grid, key height 52, 22 text, press feedback; backspace key; decimal key limits to 2 decimals. |
| **List row** | Min height 64. Left: 40 px `surfaceMuted` circle with a category icon. Middle: title (`rowTitle`) and second line (`secondary`: "Category · Cash/UPI"). Right: amount (`rowAmount`). Hairline separator. |
| **Card / list group** | `surface`, radius 24, hairline border, rows inside. |
| **Bottom sheet** | Fully opaque `surface`, top radius 32, 4 × 40 drag handle, scrim behind, swipe down or tap the scrim to dismiss. Content is never see-through. |
| **Floating tab bar** | Detached `60` dp `KGlass` pill (`20` from sides, `16` above bottom inset) holding 4 tabs (active tab expands to icon + `12` w600 label on a `navBead` pill; inactive tabs icon-only with `Semantics` label and tooltip; falls back to always-labelled equal-width layout at text scale > 1.3 or narrow width) plus detached `60` dp ink circle Add button at right (`"Add transaction"` label). *(Amended 2026-12-19.)* |
| **Toast** | Ink pill with `onInk` text, above the tab bar, announced to TalkBack. 4 s; 6 s when it carries an Undo action. |
| **Empty state** | 56 px icon circle, `rowTitle` headline, `secondary` explanation, optional action. Each screen has its own honest copy (section 9). |
| **Skeleton row** | Static `surfaceMuted` shapes, no pulse or shimmer. Local data loads fast, so show a skeleton only if loading exceeds about 150 ms. |
| **Month switcher** | Previous and next buttons (48 targets) around the serif month title. Next disabled for the current month; previous disabled on the first month with the caption "Your first record: 3 Oct". |
| **Daily bar chart** | One bar per day, `silver`; selected day `ink`; future days shown as faint dashes. Tap selects a day and updates the total above the chart (the amount appears once). Axis labels 12. Accessible label per bar ("14 November, ₹540"). |
| **Category bar** | Name and amount on one line, percentage in `secondary`, 8 px track in `surfaceMuted`, fill `silver` (top category `ink`). |
| **Review item (future)** | Dashed hairline outline, "Unconfirmed" badge, prompt "What did you spend ₹450 on?", input, suggested chip, Confirm / Edit / Postpone / Dismiss. |

## 8. Screen inventory and navigation

Tabs: **Home**, **Activity**, **Add (+)**, **Insights**, **More**.

| Screen | Key rules |
|---|---|
| Splash | Serif wordmark fades in, hairline, tagline "Your money, quietly in order." |
| Onboarding (3 slides) | Serif headlines; abstract graphics from layered rounded rectangles in silver and ink |
| Create profile | Name, optional lock toggle, note "No account needed. Your data stays on this phone." |
| Home | Greeting; month switcher; "Spent in {month}" hero amount directly on the canvas (no card); Received and Net columns; three pill actions (Add expense, Add income, Transfer) of equal width; "n to review" banner (future, hidden until detection exists); "Recent" card with 5 rows |
| Add transaction (sheet) | Figma order top to bottom: handle, title and close, Spent / Received segmented control, hero amount, keypad (collapses when Description has focus or keyboard opens), date and Cash / UPI chips, description, category row, pinned Save. On short + large-text screens (`baseAvailableHeight < 560` or `textScale > 1.5 && baseAvailableHeight < 660`, e.g. `320×640` at `2.0×`), automatically falls back to the compact order (chips, description, category before keypad inside the scroll view) with Save pinned. See states below. |
| Transaction detail | Amount, status, date, account, category chip (tap to change), note, Edit, Delete (removes at once and shows a 6 s Undo toast; no confirmation, because it is a soft delete) |
| Activity | Search, `KSegmentedControl` Kind filter (All / Spent / Received), Period & Category chips, pinned sticky date headers (`canvasSticky`, 92% canvas, no blur), opaque `kCardShadows` card groups (`KRadius.card = 22`) with `44 dp` rounded-square `KCategoryTile` (`KRadius.tile = 14`) icons, `68 dp` min row height, `0.5 px` inset dividers, inline swap icon on transfer amounts, static 6-row skeleton and empty states |
| Insights | Month switcher, Spent / Received toggle, daily chart, three tiles, "By category", neutral "Small spends" card, neutral insight card, empty state |
| More | Profile `KAvatar` card (`"You · Stored only on this phone"`), grouped opaque `KCard`s with `0.5 px` inset dividers: `Appearance` (`Dark` default / `Light` / `System`, persisted in `koshya_prefs.json`), `Categories` (`"Coming soon"`), `Accounts` (`"Cash & UPI"`), `App lock` (`"Coming soon"`), plus debug-only `Developer` group |
| Categories / Category detail | List with count and total; Rename, Archive, Delete (safe flow) |
| Accounts / Transfer | Cash and UPI accounts, balances, transfer sheet with the note that transfers are not spending or income |
| Backup, Privacy, App lock | Plain-language, honest limits stated |

**Add sheet category row states**
- **A. Zero categories:** helper text "Categories appear as you add expenses"; after typing, a "Suggested: …" chip appears.
- **B. Has categories:** recent and frequent chips first, then "All categories" (searchable picker) and "+ New".
- **C. Unclear description:** a grey "Needs category" chip with the hint "You can categorise this later".
- The suggested chip is preselected only when the match is clear. No extra confirmation step; Save also saves the category.

## 9. Content and tone

- Calm, plain, neutral. Never judgmental: avoid words like "wasteful", "overspending", "bad".
- Patterns are observations, not verdicts: "Small purchases add up. Here is what they are."
- Empty states, exact copy: Home "No transactions yet. Your first record will appear here."; Categories "No categories yet. They appear automatically as you record expenses."; Insights "No transactions in this month yet."; Review "All caught up."
- Currency: ₹ with Indian grouping everywhere. Paise are shown only when non-zero (₹450, ₹450.50) and are never rounded away, in lists, totals and detail alike.
- Dates like "14 Nov", "Today", "Yesterday".

## 10. Accessibility checklist

- Text at least 12; targets at least 48; contrast checked against the token table.
- Every icon-only button has an accessibility label.
- Screens work with TalkBack and with font scaling up to 200%.
- Reduce-motion respected.
- Sign and label always accompany colour.

## 11. Implementation notes

Create `lib/ui/tokens/` as the only place that holds raw values. Each file below is one file in that folder.

```dart
// colors.dart
abstract final class KColors {
  static const canvas = Color(0xFFF3F3F1);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceFloating = Color(0xEBFFFFFF); // surface at 92%
  static const surfaceMuted = Color(0xFFE9E9E7);
  static const silver = Color(0xFFC9CCD1);
  static const borderStrong = Color(0xFF888C93);
  static const hairline = Color(0x140B0B0C); // 8% ink
  static const ink = Color(0xFF0B0B0C);
  static const onInk = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF62666D);
  static const received = Color(0xFF14724A);
  static const destructive = Color(0xFFC23B2E);
  static const scrim = Color(0x660B0B0C); // 40% ink
}

// spacing.dart
abstract final class KSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0;
  static const xl = 20.0, xxl = 24.0, xxxl = 32.0, huge = 48.0;
}

// radius.dart
abstract final class KRadius {
  static const tile = 12.0; // concentric: card (24) - row padding (12)
  static const input = 16.0, card = 24.0, sheet = 32.0, pill = 999.0;
}

// size.dart (component dimensions; all multiples of 4)
abstract final class KSize {
  static const touchMin = 48.0, button = 52.0, input = 56.0, keypadKey = 52.0;
  static const listRowMin = 64.0, iconCircle = 40.0, tabBar = 64.0, tabBarOffset = 16.0;
  static const handleWidth = 40.0, handleHeight = 4.0, barTrack = 8.0;
  static const scrollBottomPad = 120.0, fadeHeight = 32.0;
}

// motion.dart
abstract final class KMotion {
  static const fastIn = Duration(milliseconds: 150);
  static const fastOut = Duration(milliseconds: 100);
  static const baseIn = Duration(milliseconds: 220);
  static const baseOut = Duration(milliseconds: 160);
  static const sheetIn = Duration(milliseconds: 280);
  static const sheetOut = Duration(milliseconds: 200);
  static const enter = Cubic(0.05, 0.7, 0.1, 1);
  static const exit = Cubic(0.3, 0, 0.8, 0.15);
  static const standard = Cubic(0.2, 0, 0, 1);
  static const ambientDrift = Duration(seconds: 12); // opt-in loop only
  static const liveDotPing = Duration(milliseconds: 1800); // opt-in loop only
}

// text.dart (font families 'Geist' and 'InstrumentSerif' declared in pubspec.yaml)
abstract final class KText {
  static const _tabular = [FontFeature.tabularFigures()];
  static const hero = TextStyle(fontFamily: 'Geist', fontSize: 48, height: 56 / 48,
      fontWeight: FontWeight.w600, letterSpacing: -0.72, fontFeatures: _tabular);
  static const serifHeroComparison = TextStyle(fontFamily: 'InstrumentSerif', fontFamilyFallback: ['Geist'], fontSize: 64, height: 68 / 64); // debug-only Showpiece comparison
  static const serifDisplay = TextStyle(fontFamily: 'InstrumentSerif', fontSize: 40, height: 44 / 40);
  static const serifMonth = TextStyle(fontFamily: 'InstrumentSerif', fontSize: 30, height: 34 / 30);
  static const title = TextStyle(fontFamily: 'Geist', fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w600);
  static const sectionTitle = TextStyle(fontFamily: 'Geist', fontSize: 20, height: 26 / 20, fontWeight: FontWeight.w600);
  static const rowTitle = TextStyle(fontFamily: 'Geist', fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w500);
  static const rowAmount = TextStyle(fontFamily: 'Geist', fontSize: 16, height: 22 / 16,
      fontWeight: FontWeight.w600, fontFeatures: _tabular);
  static const body = TextStyle(fontFamily: 'Geist', fontSize: 15, height: 22 / 15);
  static const secondary = TextStyle(fontFamily: 'Geist', fontSize: 13, height: 18 / 13);
  static const caption = TextStyle(fontFamily: 'Geist', fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500);
}
```

Rules for using them:
- Components read tokens only. A review check (and, where possible, a custom lint) rejects raw `Color(0x...)`, literal font sizes, literal durations and magic spacing numbers outside `lib/ui/tokens/`.
- The Chrome preview frame lives only in `lib/main_preview.dart` (a built-in widget, no package) and must never be part of the release app.
- Colour values are applied with `Color.withValues(alpha: ...)`, never the deprecated `withOpacity`.

## 12. Differences from the first Figma mockup (to implement correctly)

1. The Add sheet uses `KGlass` sheet fills (`90.2% → 88.2%` white with `KColors.surface` solid fallback and scrim) and Figma order (keypad between hero amount and chips), collapsing on keyboard focus and falling back to compact order on short + large-text viewports (`320×640 @ 2.0×`).
2. The floating tab bar uses `KGlass` chrome fills (`78% → 60%` white with `92%` solid fallback) and fade-out above it; no text collides with it. Activity sticky date headers use `canvasSticky` (`92%` canvas) with no blur.
3. Totals have no sign; transactions do. Showpiece widgets (`KCountUp`, `KAmbientGlow`, `KSparkline`) live in `lib/ui/components/` and are demonstrated in the debug-only `More → Showpiece` gallery.
4. Uncategorised rows show a single "Needs category" badge, not duplicate text.
5. No scrollbars, no horizontal overflow, no device frame or fake status bar.
