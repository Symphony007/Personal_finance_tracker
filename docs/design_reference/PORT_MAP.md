# Koshya Design Refresh v3 — Figma-to-Flutter Port Map

Source of truth: [figma_frontend_code.md](file:///d:/Side%20project/Dev%20folders/Personal_finance/docs/design_reference/figma_frontend_code.md) and [figma_design_system.md](file:///d:/Side%20project/Dev%20folders/Personal_finance/docs/design_reference/figma_design_system.md).

Statuses:
- **ported 1:1** — exact values translated from CSS/TSX.
- **ported with deviation** — intentional change required by accessibility, financial integrity, privacy, motion tiers, or Flutter rendering.
- **not ported** — screen/item out of scope for this phase (or explicitly rejected defect).

## Tokens & Surfaces

| Flutter file + symbol | Source (file, lines) | Status | Deviation / Notes |
|---|---|---|---|
| `lib/ui/tokens/colors.dart` — `KColors.dark` core palette (`canvas`, `surface`, `surfaceMuted`, `silver`, `textSecondary`, `ink`, `onInk`, `hairline`, `received`, `destructive`, `scrim`, `thumb`, `navBead`, `ambient1..3`, `heroGrad*`, `cardRing`) | `src/index.css` L24–38 | ported 1:1 | Exact hex/rgba values from `.dark` block. |
| `lib/ui/tokens/colors.dart` — `KColors.dark.borderStrong` (`#636366`) | `src/index.css` L25, L34 | ported with deviation | `--silver #48484A` on `#000` is `2.30:1` (`< 3.0:1`). Reuses source `--thumb #636366` (`3.51:1`) for control outlines only; `silver` remains `#48484A`. |
| `lib/ui/tokens/colors.dart` — `KColors.light` core palette | `src/index.css` L10–23 | ported with deviation | Keeps WCAG-compliant `received #14724A` (ref `#1D8348` fails on `#F5F5F7`) and `textSecondary #62666D` (ref `#6E6E73` fails on `#E8E8ED`), plus `scrim #661D1D1F` (existing 40% ink). |
| `lib/ui/tokens/colors.dart` — `KColors.light.glassFillTop/Bottom` (`78% → 60%`) | `src/index.css` L15 | ported with deviation | Kept previous Light tuning (`60%` bottom vs ref `50%`). |
| `lib/ui/tokens/colors.dart` — `KColors.dark.glassFillTop/Bottom` (`rgba(60,60,64,.7) → rgba(30,30,32,.5)`) | `src/index.css` L29 | ported 1:1 | Passes worst-case `ink >= 9.55:1` and `ink on navBead >= 6.25:1` over `{#000, #2C2C2E, #48484A, ambient1}`. |
| `lib/ui/tokens/colors.dart` — `glassSheetFillTop/Bottom` (dark `90.2% #2C2C2E → 88.2% #1C1C1E`; light `90.2% → 88.2%` white) | `src/index.css` L15, L29, `src/sheets.tsx` L474 | ported with deviation | Source dark glass fails `textSecondary` (`3.63:1`) and `destructive` (`3.68:1`) over `#48484A`. Raised to keep `textSecondary >= 4.68:1` and `destructive >= 4.75:1`. |
| `lib/ui/tokens/colors.dart` — `canvasSticky` (`92%` canvas, no blur) | `src/screens.tsx` L930 | ported with deviation | Source `bg-canvas/60 backdrop-blur-xl` drops `textSecondary` to `2.13:1` (dark) / `2.17:1` (light) over `ink`. `92%` opaque keeps `6.47:1` (dark) / `4.55:1` (light) with zero scrolling blur cost. |
| `lib/ui/tokens/colors.dart` — `btnInkTop` (`color-mix(in oklab, ink 86%, white)`) | `src/index.css` L156 | ported with deviation | Approximated in sRGB: light `#3D3D3E`, dark `#F6F6F8`. |
| `lib/ui/tokens/colors.dart` — `categoryHues` (12 light, 12 dark) | `src/ui.tsx` L251–254 | ported with deviation | Reference `CAT_HUE` is name-keyed (requires seeded categories) and has failing hues + pure green/red. Uses 12-hue FNV-1a id-hashed palette (no schema change, no green/red collision, light `>= 3.45:1`, dark `>= 4.73:1` on `surface`). |
| `lib/ui/tokens/geometry.dart` — `cssLinearGradientAlignment`, `cssSaturationColorMatrix` | `src/index.css` L21, L35, L83, L151 | ported 1:1 | Exact CSS angle convention + Rec.709 saturation matrix. |
| `lib/ui/tokens/glass.dart` — `KGlassMetrics` (`standardSigma: 14, saturate: 1.8`, `tabBarSigma: 15, saturate: 2.0`, `heroGradientDegrees: 150`, `tabBarGap: 10`, `tabBarInnerPad: 6`, `tabIconSize: 22`) | `src/index.css` L21, L83, L151; `src/ui.tsx` L498–516 | ported 1:1 | CSS `blur(Npx)` mapped to Flutter `sigma = N / 2`. |
| `lib/ui/tokens/radius.dart` — `KRadius` (`tile: 14`, `input: 16`, `card: 22`, `sheet: 32`, `pill: 999`), `KStroke.thin = 0.5` | `src/index.css` L152, `src/ui.tsx` L358, L386, L474, `figma_design_system.md` L31 | ported 1:1 | Exact literal radii. |
| `lib/ui/tokens/size.dart` — `KSize` (`txTile: 44`, `txRowMin: 68`, `iconCircle: 40`, `tabBar: 60`, `addFab: 60`, `button: 52`, `input: 56`) | `src/ui.tsx` L314, L358, L385–386, L507, L515, L554 | ported 1:1 | All on 4-pt grid. |
| `lib/ui/tokens/text.dart` — `KText` (`Geist` + `InstrumentSerif` bundled, `tabLabel: 13 w600`, `emptyTitle: 18 w600`, `title: 34/40 w600 -2.5%`) | `src/index.css` L6, L51–52, `src/ui.tsx` L404, L499, `src/screens.tsx` L918 | ported with deviation | Bundled TTFs only (no Google Fonts `@import`). `serifHeroComparison` (`64/68`) debug-only until owner decides; production money stays `Geist` (`48/56`). Minimum text size `12`. |
| `lib/ui/tokens/motion.dart` — `KMotion` (`apple`, `snap`, `pop`, `ambientDrift: 14s`, `ambientResumeDelay: 1s`) | `src/index.css` L102, L112, L144–145, L165, L176 | ported with deviation | Tiered ceilings enforced (`micro <= 300 ms`, `screen/sheet <= 500 ms`, `showpiece <= 900 ms`, exits `60–75%`). Source `0.9s` / `1.4s` draws and `0.55s` `iconPop` shortened into approved tiers; `riseIn` `blur(4px) -> 0` omitted. |
| `lib/ui/components/k_glass.dart` — `KGlass` (`standard`, `tabBar`) | `src/index.css` L81–87, L151–154 | ported 1:1 | Single `BackdropFilter` (`blur` + `saturate`) in `ClipRRect` + `RepaintBoundary` + `KInsetHighlight`; solid fallback when `highContrast` or `KEffects.glass` off. |
| `lib/ui/components/k_surfaces.dart` — `KInsetHighlight`, `kCardShadows`, `KInkSurface`, `KHeroSurface` | `src/index.css` L19, L33, L156–159 | ported 1:1 | Static inset highlights painted via foreground `CustomPainter`; `150deg` hero gradient + `radial-gradient(60% 55% at 85% -5%)` spotlight. |
| `lib/ui/components/k_ambient_glow.dart` — `KAmbientGlow` (app-wide) | `src/index.css` L147–150, L175–176; `src/App.tsx` L1137 | ported with deviation | Exact 3 elliptical radial gradients + `14 s` `-14 dp` float in `RepaintBoundary`. Added pause-on-scroll (`~1 s` idle resume), pause-while-sheet-open, `KEffects.ambient`, `KEffects.ambientDrift`, `TickerMode`, and reduce-motion guards. |

## Shared Components

| Flutter file + widget | Source (file, lines) | Status | Deviation / Notes |
|---|---|---|---|
| `lib/ui/components/k_button.dart` — `KButton` | `src/ui.tsx` L306–319 | ported with deviation | Primary enabled uses `KInkSurface` (`.btn-ink`). Destructive text uses `p.onInk` (`#000` on dark `#FF6961` = `7.45:1`; source `text-white` fails `2.82:1`). Disabled uses `textSecondary` for AA contrast. |
| `lib/ui/components/k_chip.dart` — `KChip` | `src/ui.tsx` L321–328 | ported with deviation | `40 dp` visual pill inside `48×48` hit target (`S11`). Animated fill/text, sparkle pop, selection haptic. |
| `lib/ui/components/k_segmented_control.dart` — `KSegmentedControl` | `src/ui.tsx` L330–342 | ported with deviation | Exact thumb shadows (`thumbShadow`, `thumbRing`). Content-sized segments + automatic vertical stacked fallback at narrow/200% text scale so words never break mid-word. |
| `lib/ui/components/k_card.dart` — `KCard` | `src/ui.tsx` L352–354; `src/index.css` L19, L33 | ported 1:1 | Opaque `p.surface`, `KRadius.card = 22`, exact `kCardShadows(p)`. |
| `lib/ui/components/k_list_row.dart` — `KListRow` | `src/ui.tsx` L380–398 | ported with deviation | Merged TalkBack semantics, `KCategoryTile` rounded-square icon, 2-line wrap (never single-line truncate). |
| `lib/ui/components/k_category_tile.dart` — `KCategoryTile` | `src/ui.tsx` L386, L554 | ported 1:1 | `15%` hue tint + full hue icon, `KRadius.tile = 14`, `40 dp` default / `44 dp` in Activity `TxRow`; neutral `surfaceMuted` + `ink` for `"Needs category"`. |
| `lib/ui/components/k_floating_tab_bar.dart` — `KFloatingTabBar` | `src/ui.tsx` L490–520; `src/index.css` L151–155, L164–170 | ported with deviation | `.tabbar-glass`, `.tabbar-bead`, `gap 10`, `p 6`, `icon 22`, `tabLabel 13 w600`, `2.3fr:1fr`, `iconPop`, `KInkSurface` `60×60` Add button (`0.90` press scale). Deviations: sequential fade-through labels (`250 ms <= 300 ms`) to prevent overlap; always-labelled fallback at `textScale > 1.3` or narrow widths; `>= 48 dp` targets; `Tooltip`s. |
| `lib/ui/components/k_toast.dart` — `KToast` | `src/ui.tsx` L522–526 | ported with deviation | Keeps `KToast` (`4 s` / `6 s` with `48 dp` Undo action, TalkBack announced) rather than source `1.8 s` non-undo toast. |
| `lib/ui/components/k_empty_state.dart` — `KEmptyState` | `src/ui.tsx` L400–409 | ported 1:1 | `56 dp` icon circle, `24 dp` icon, `18 w600` title, `15` body. |
| `lib/ui/components/k_skeleton.dart` — `KSkeletonBox`, `KSkeletonRow` | `src/ui.tsx` L411–417; `src/index.css` L99, L103 | ported with deviation | Static `surfaceMuted` shapes; no pulse/shimmer (guideline M9). |
| `lib/ui/components/k_text_field.dart` — `KTextField` | `src/ui.tsx` L356–363 | ported with deviation | Always shows visible label above input + blur/submit validation + icon/text error state (U4); `56 dp` height. |
| `lib/ui/components/k_amount_text.dart` — `KAmountText` | `src/ui.tsx` L373–378 | ported 1:1 | Tabular figures, integer-paise `Money` strings, true minus `−` (`U+2212`), `+` received, never truncated. |
| `lib/ui/components/k_amount_keypad.dart` — `KAmountKeypad` | `src/sheets.tsx` L631–637 | ported with deviation | `>= 48 dp` keys (`52 dp`), `8 dp` gaps, semantic labels per key, collapses cleanly when keyboard opens. |
| `lib/ui/components/k_count_up.dart` — `KCountUp` | `src/ui.tsx` L287–303 | ported with deviation | Home totals only (`M13`), integer-paise interpolation via `Money`, `900 ms`, immediate final `Semantics`, gated by `KEffects.countUp` & reduce-motion. |
| `lib/ui/components/k_sparkline.dart` — `KSparkline` | `src/screens.tsx` L814–832 | ported with deviation | `900 ms` draw (shortened from `1.4 s`), static vertical gradient fill, live endpoint ping gated by `KEffects.ambient`, `TickerMode`, and reduce-motion. |
| `lib/ui/components/k_stagger.dart` — `KStaggerItem` | `src/index.css` L119–126, L173–174 | ported with deviation | Opacity + `12 dp` translate within `KMotion.screenIn (400 ms)` tier; CSS `blur(4px) -> 0` omitted. |
| `lib/ui/components/k_figma_primitives.dart` — `KToggle`, `KAvatar`, `KBackBar`, `KMonthSwitcher`, `KDailyBars`, `KCategoryBar` | `src/ui.tsx` L344–350, L365–371, L419–463, L528–534 | ported 1:1 | Shared primitives ready for Phase 3/4/6 screens (`>= 48 dp` targets, integer-paise `Money` on bars/categories). |

## Screens & Sheets

| Flutter file + widget | Source (file, lines) | Status | Deviation / Notes |
|---|---|---|---|
| `lib/features/transactions/activity_screen.dart` — `ActivityScreen` | `src/screens.tsx` L909–938 | ported with deviation | Uses `KSegmentedControl` (`All`/`Spent`/`Received` — Transfer arrives in Phase 4), Period/Category chips, SQL-backed search/paging (`builtRows=5` on 5,000 rows), `92%` `canvasSticky` pinned headers (no blur), `kCardShadows` opaque groups, `44 dp` `KRadius.tile` tiles, `0.5px` inset dividers, inline transfer swap icon, static 6-row skeleton, non-tappable rows until detail step. |
| `lib/features/transactions/add_transaction_sheet.dart` — `AddTransactionSheet` | `src/sheets.tsx` L572–688 | ported with deviation | Figma order (handle → title/close → segmented → hero → keypad → chips → description → category → pinned Save); `silver` zero amount; `KGlass` sheet fills. Deviations: no `Transfer` mode yet (Phase 4), platform date picker (not 3-day cycle), dirty-discard sheet (`U5`), no seeded categories / no `"Other"`, `rejectedCategoryId` feedback, automatic compact fallback at `320×640 @ 2.0×`. |
| `lib/features/transactions/category_picker_sheets.dart` — `showAllCategoriesPickerSheet`, `showCategoryNameSheet` | `src/sheets.tsx` L543–564 | ported 1:1 | `KGlass` sheet fills, `40 dp` `KCategoryTile` icons, search input, empty state, duplicate-reuse check. |
| `lib/features/more/more_screen.dart` — `MoreScreen` | `src/screens.tsx` L1009–1037 | ported with deviation | Profile `KAvatar` card, grouped opaque `KCard`s with `0.5px` inset dividers, real persisted `Appearance` (`Dark` default / `Light` / `System`) picker, debug-only `Developer` group. Unbuilt items (`Categories`, `App lock`) show honest `"Coming soon"` with no fake actions/toasts. |
| `lib/dev/shared/showpiece_screen.dart` — `ShowpieceScreen` | `src/screens.tsx` L814–856 | ported with deviation | Debug-only visual review screen adding `KHeroSurface` preview alongside hero font comparison, `KCountUp`, `KAmbientGlow`, and `KSparkline`. |
| `Splash`, `Onboarding`, `Profile`, `Home`, `Detail`, `Insights`, `Review`, `Categories` | `src/screens.tsx` L734–875, L877–906, L940–1006, L1039–1054 | not ported | Scheduled for later roadmap phases (Phases 3, 4, 6); shared primitives ported above. |
| `DeleteSheet` | `src/sheets.tsx` L690–703 | not ported | Rejected defect: deletes are immediate soft-deletes with `6 s` Undo toast (no confirmation dialog). |
| Prototype frame, fake status bar, side panel, fit-to-display scaling | `src/App.tsx` L1089–1137 | not ported | Real app uses edge-to-edge `SafeArea` and real device insets. |
