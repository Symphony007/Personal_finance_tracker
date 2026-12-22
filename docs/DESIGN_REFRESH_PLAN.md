> **SUPERSEDED by the v5 port (2026-12-23).** Retained for historical context only. The single source of truth for the design is `docs/design_reference/figma_export.txt` (split into `docs/design_reference/figma_src/`), `docs/design_reference/render/`, `docs/design_reference/ANIMATION_SPEC.md`, `docs/design_reference/PORT_MAP.md`, and the updated `docs/KOSHYA_DESIGN_SYSTEM.md` and `docs/KOSHYA_DESIGN_GUIDELINES.md`.

# Koshya — Design Refresh Plan (Analysis Only)

**Status:** Proposal for owner review. No code under `lib/`, `assets/`, or `pubspec` has been changed.  
**Sources reviewed:**
- Reference: `docs/design_reference/figma_design_system.md` (39 lines), `docs/design_reference/figma_frontend_code.md` (1,164 lines: `src/index.css`, `src/ui.tsx`, `src/sheets.tsx`, `src/screens.tsx`, `src/App.tsx`). No screenshots exist under `docs/design_reference/screens/`.
- Binding rules & specs: `AGENTS.md`, `docs/KOSHYA_DESIGN_GUIDELINES.md` (v1.0), `docs/KOSHYA_DESIGN_SYSTEM.md` (v1.1), `docs/KOSHYA_HLD.md`, and current code in `lib/ui/tokens/`, `lib/ui/components/`, `lib/app/theme.dart`, and `lib/features/`.

**Priority rule:** When the Figma reference disagrees with our documents, `AGENTS.md`, HLD, and `KOSHYA_DESIGN_GUIDELINES.md` MUST rules win.

---

## 1. Visual inventory (reference vs current Flutter)

| Screen / surface | Figma reference look (concrete values) | Current Flutter implementation | Gap / action |
|---|---|---|---|
| **Home** *(Phase 3; placeholder today)* | Greeting header (`"Good evening"` `13`, name in `Instrument Serif 32/33.6`, right `40` avatar in `3 px` ringed frame). Hero `"Spent in {month}"` (`13` secondary) + `32×32` month arrows, **`76` serif** amount on canvas *(note: `.hero` dark-gradient CSS exists in `index.css` but is unused in `Home` JSX)*, `313×56` cumulative sparkline with `1.5 px` stroke + gradient fill + pulsing `r=9` dot, `"Received"` (`18` medium green `+`) & `"Net"` (`18` medium `+/−`) row. Three `44` high pill quick actions (`Expense`, `Income`, `Transfer`) with `.tabbar-glass`. Optional `"n to review"` banner (`border-y`, `40` icon circle). `"Recent"` (`20` semibold) + `"View all"` (`h-11`), 5 `TxRow`s (`68` min height, `44` `14 px`-radius tinted category tile, `20` icon). Scroll pad `pb-[140px]`, side pad `20`. | Placeholder in `lib/features/home/home_screen.dart`: `KTabPageScaffold(title: 'Home')` with a single `KCard` + `KEmptyState("No transactions yet. Your first record will appear here.")`. | Keep placeholder until Phase 3. When built, adopt the calmer open-canvas spacing, greeting serif name, ringed avatar, equal-width pill quick actions (flat `surface` + hairline + soft static `cardShadow`, `48 dp` target), static-fill sparkline (`<=300 ms` single draw, no ping), **Geist `48/56` hero** (capped `130%`), and no signs on aggregate totals. |
| **Activity** *(implemented in Phase 2 Step 4)* | Fixed top block (`pt-[54px] px-5`): `"Activity"` (`34` semibold, tracking `-0.025em`), `TextInput` (`52` high, radius `16`, `bg-surface-2`, placeholder only), 4-option `Segmented` (`All` / `Spent` / `Received` / `Transfers`, `44` high, sliding white thumb). Scrolling area (`pb-[140px]`): **sticky** date headers (`bg-canvas/60 backdrop-blur-xl`, `13` medium, `py-2.5`), `TxRow`s (`68` min, `44` `14 px`-radius tinted icon tile, 1-line truncated title, `Needs category` pill beside duplicate subtitle text, `Transfer` swap icon inline with amount). Fake `700 ms` loading skeleton with `a-pulse`. | `lib/features/transactions/activity_screen.dart`: scrolling `CustomScrollView` + lazy `SliverList.builder` (`builtRows=6` on 5,000 rows). Title `KText.title` (`28/34`), `KTextField` (`56` min, visible `"Search"` label, `48×48` clear button), horizontally scrollable `KChip` row (Kind `All`/`Spent`/`Received`, Period `This month`/`Last month`, Category picker + clear `×`, `"Clear filters"`). Plain date headers (`12/16`, no totals, no blur), non-tappable white grouped rows (`KRadius.card` `24`, `40` `surfaceMuted` circle, 2-line title wrap, single badge, `LayoutBuilder` stacks wide amounts at `200%`). Bottom `32` fade + `120` pad. | Keep our superior functionality (SQL search, pagination, Period/Category pickers, visible labels, non-tappable until Step 5, 2-line wrap, single badge, adaptive `200%` stacking). Visually refresh tokens (`canvas`, `ink`, `surfaceMuted`, `silver`, `destructive`), row spacing/radius options (decide on `44` rounded-square `12/16` tile vs `40` circle; decide on `CAT_HUE` vs neutral), and optional opaque `surface`/`canvas` sticky header if desired. |
| **Add transaction sheet** *(implemented in Phase 2 Steps 1–3)* | `.glass` sheet (`height="88%"`, top radius `32`, `4×40` silver drag handle). Order: title (`20` semibold) + `44×44` close button → `Segmented` (`Spent`/`Received`/`Transfer`, `44` high, sliding thumb) → **`48` Geist** hero amount (`72` high, `−₹`/`+₹` prefix, `silver` when 0) → **keypad `3×4`** (`48` high keys, `24` text, transparent bg, `active:bg-surface-2`) → chip row (`Today`, `Cash`, `UPI`, `h-11`) → `TextInput` (`"What was this for?"`, no label) → uppercase `CATEGORY` (`12`) → horizontal chip row (**A:** empty helper text `"Categories appear as you add expenses"`; **B:** saved chips + `"All categories"` + `"+ New"`; **C:** dashed muted `"Needs category"` chip + `"You can categorise this later"` or `"Suggested: X"` sparkle chip) → pinned `Save` (`52` high, gradient `.btn-ink`, disabled `silver` with white text). | `lib/features/transactions/add_transaction_sheet.dart`: opaque `KColors.surface`, top radius `32`, `4×40` handle, `48×48` close button. Order per Design System §8: header → `KSegmentedControl` (`Spent`/`Received`) → `KText.hero` (`48/56`, `130%` cap) → Date (`showDatePicker`) + Account chips → `KTextField` (`"Description"` label) → Category row (States A/B/C with edit-pencil `48×48` + long press, duplicate reuse, atomic create on Save, `rejectedCategoryId`) → pinned `Save` (`52`, disabled reason `"Enter an amount"`) → collapsible `KAmountKeypad` (`52` keys, `22/28`, `surfaceMuted` fill, radius `16`) below Save. Dirty discard prompt (`U5`), 6 s Undo toast (`U3`). | Keep our compliant order (keypad below form, visible label, `48 dp` targets, dirty-discard check, `Spent`/`Received` only until Phase 4, no seeded categories, disabled reason). Optionally align visual polish: subtle `KCard`/thumb styling on `KSegmentedControl`, calmer button/keypad styling (`surfaceMuted` vs flat transparent keypad keys — owner question), and `Needs category` muted dashed cue if desired. |
| **Category picker sheet** *(implemented in Step 3 & Step 4)* | `.glass` sheet (`height="70%"`), `"All categories"` (`20` semibold), `TextInput` (`52`, search icon, no label), `56` high rows separated by `hairline`, `40` `bg-silver/60` circle icon, trailing `check` icon when selected. Empty text: `"No categories yet. They appear as you add expenses."` | `lib/features/transactions/category_picker_sheets.dart`: opaque `surface` sheet (`85%` max height), `"Choose category"` (`20/26`), `KTextField` (`"Search categories"` label), `KListRow`s (`64` min) with `"All categories"` (optional), `"Needs category"`, and non-archived categories showing `"Selected"` text badge. | Apply token refresh automatically. Consider adding a `check` icon alongside `"Selected"` for instant scanability while keeping text cue (`C3`). |
| **Floating tab bar** *(implemented in Phase 1 Step 4)* | Detached layout `inset-x-5 bottom-[30px]` (`20` sides, `30` bottom, `gap-2.5` = `10` between pill and FAB): `60` high `.tabbar-glass` pill (`p-[6px]`) holding 4 tabs via expanding CSS grid (`2.3fr 1fr 1fr 1fr`); active tab shows `tabbar-bead` pill, `22` icon (stroke `2`), **`13` semibold label visible**; inactive tabs show icon only (stroke `1.6`, label hidden `max-w-0 opacity-0`). Right side detached `60×60` `.btn-ink` circle `+` FAB (`24` icon). | `lib/ui/components/k_floating_tab_bar.dart`: single `64` min-height pill (`12` sides, `16` above bottom inset), `KColors.surfaceFloating` (92% white), `1 px` hairline, single `KColors.shadow` (`0, 8, blur 24`), 4 equal tabs with **always-visible `12/16` labels** + `24` icons + `surfaceMuted` active pill, **centre `52×52` ink circle `+` button** (`"Add transaction"`). | Keep `surfaceFloating` (92%, zero `BackdropFilter`), always-visible labels (guideline §8), uniform icon stroke weight (`I1`), and `>=48` targets + `>=8` gaps. Decide with owner: keep **centre `52` Add button** (current spec) or move Add to a **detached right `56` button** (closest to reference; requires updating Design System §4/§7/§8 + `S2`). |
| **Splash & Onboarding** *(not built yet; Phase 5+)* | Splash: centered `Instrument Serif 64` `"Koshya"`, `48×1` silver rule, `"Your money, quietly in order."` (`15` secondary), `2600 ms` auto-advance. Onboarding: 3 swipe slides (`w-[393px]`) with layered `28 px`-radius `silver`/`ink` rectangles, `Instrument Serif 44` headline, `16` body, `Skip` (`h-11`), dots (`w-2` / `w-6`), `Next`/`Continue` (`w-[120px]`). | Not implemented yet (Android static system splash only; no onboarding screens in `lib/features/onboarding/`). | Out of scope for this refresh. Document look for later; when built, skip the `2600 ms` fake splash timer (use Android static splash + `<=300 ms` optional fade only on first launch) and make all motions `<=300 ms`. |
| **More** *(placeholder today)* | `"More"` (`34` semibold), profile row (`52` avatar, `18` name, `"Stored only on this phone"`), grouped `56`-high rows (`Manage`: Review inbox, Categories, Accounts; `Privacy & data`: App lock toggle, Dark mode toggle, Export my data; `About`: Replay introduction), footer `"Koshya 1.0 · Private, local-first"`. | `lib/features/more/more_screen.dart`: `KTabPageScaffold(title: 'More')`, `KCard` + `KEmptyState`, debug-only dev tool buttons (`kDebugMode`). | Keep placeholder until Phase 4/5 (no fake Account/Export toasts, no Dark mode toggle, no Review inbox). Visual tokens refresh automatically. |

*(Future screens seen in reference — noted for later phases only, NOT built now: `Detail` [Phase 2 Step 5, omitting `DeleteSheet` in favour of immediate soft-delete + 6 s Undo toast], `Insights` [Phase 3], `Categories` [Phase 4], `Profile` [Phase 5], `Review inbox` [Phase 6].)*

---

## 2. Token diff & WCAG contrast audit

### 2.1 Colour tokens (`lib/ui/tokens/colors.dart`)

| Reference token (Light) | Reference Dark *(reserved only)* | Matching `KColors` token | Current value | Action | Proposed light value & reason |
|---|---|---|---|---|---|
| `--canvas: #f5f5f7` | `#000000` | `KColors.canvas` | `#F3F3F1` | **Change value** | `#F5F5F7` — cooler Apple-like light canvas matching reference. |
| `--surface: #ffffff` | `#1c1c1e` | `KColors.surface` | `#FFFFFF` | **Keep** | `#FFFFFF` (identical). |
| `--glass-bg` (78%→50% white) | `60,60,64 @ 70%→30,30,32 @ 50%` | `KColors.surfaceFloating` | `#EBFFFFFF` (92% white) | **Keep** | `#EBFFFFFF` — no `BackdropFilter`, stays 92% opaque per Design System §1 & guideline D5. |
| `--surface-2: #e8e8ed` | `#2c2c2e` | `KColors.surfaceMuted` | `#E9E9E7` | **Change value** | `#E8E8ED` — pairs with cooler `#F5F5F7` canvas. |
| `--silver: #d2d2d7` | `#48484a` | `KColors.silver` | `#C9CCD1` | **Change value** | `#D2D2D7` — slightly lighter decorative neutral (never text/sole boundary). |
| *(none in ref)* | *(reserve)* | `KColors.borderStrong` | `#888C93` | **Keep** | `#888C93` — passes `3.10:1` on `#F5F5F7` (required for control outlines/focus). |
| `--hairline: rgba(0,0,0,.08)` | `rgba(255,255,255,.10)` | `KColors.hairline` | `#140B0B0C` (8% ink) | **Change value** | `#141D1D1F` (8% new `ink`) — keeps role linked to `ink`. |
| `--ink: #1d1d1f` | `#f5f5f7` | `KColors.ink` | `#0B0B0C` | **Change value** | `#1D1D1F` — softer near-black matching reference. |
| `--on-ink: #ffffff` | `#000000` | `KColors.onInk` | `#FFFFFF` | **Keep** | `#FFFFFF` (identical). |
| `--text-secondary: #6e6e73` | `#98989f` | `KColors.textSecondary` | `#62666D` | **Keep (reject ref hex)** | Keep `#62666D` — ref `#6E6E73` **fails** WCAG AA on `#E8E8ED` (`4.15:1` < `4.5:1`). `#62666D` passes on all three neutrals. |
| `--received: #1d8348` | `#30d158` | `KColors.received` | `#14724A` | **Keep (reject ref hex)** | Keep `#14724A` — ref `#1D8348` **fails** WCAG AA on `#F5F5F7` (`4.39:1` < `4.5:1`). `#14724A` passes on both canvas (`5.46:1`) and surface (`5.94:1`). |
| `--destructive: #d70015` | `#ff6961` | `KColors.destructive` | `#C23B2E` | **Change value** | `#D70015` — crisp reference red; passes `5.38:1` on surface and `4.94:1` on canvas. |
| `--scrim: rgba(0,0,0,.35)` | `rgba(0,0,0,.60)` | `KColors.scrim` | `#660B0B0C` (40% ink) | **Change value (optional)** | `#591D1D1F` (35% ink) or keep 40% (`#661D1D1F`). Recommend keeping 40% for stronger focus separation on opaque sheets (`D7`). |
| `--card-shadow` *(0 12 32 -12 rgba(30,40,70,.12))* | `0 0 0 .5px rgba(255,255,255,.07)` | `new` (`KColors.cardShadow`) | *(none)* | **Add (pending owner OK)** | `Color(0x141E2846)` (8–12% cool slate, single soft `BoxShadow`) for Home hero/quick-action flat cards per owner prompt; update `D3` justification if adopted. |
| `--thumb: #ffffff` | `#636366` | `KColors.surface` | `#FFFFFF` | **Keep alias** | Reuse `KColors.surface` (reserve separate `thumb` role only when dark mode lands). |
| `--bead-bg: rgba(120,120,128,.16)` | `rgba(255,255,255,.14)` | `KColors.surfaceMuted` or `new` (`KColors.navBead`) | *(uses `surfaceMuted`)* | **Add (optional)** | `#29787880` (`16%`) inside `KFloatingTabBar` active pill for reference feel — `ink` contrast is `13.84:1`. |
| `--glass-border`, `--glass-shadow`, `--hero-bg`, `--amb1..3`, `--page` | — | *(not added)* | — | **Drop** | No live glass, no dark hero gradient, no ambient glows, no web backdrop page. |
| `CAT_HUE` (14 hex hues) | — | *(not added yet)* | monochrome `ink` | **Defer / redesign** | 6 of 14 fail `3.0:1` icon contrast on 15% tint; also risk colliding with `received`/`destructive` (`C4`). See Section 6 Q2. |

*Dark-theme readiness:* Keep every token in `KColors` named by role (e.g. `canvas`, `surface`, `ink`, `onInk`, `surfaceMuted`, `received`, `destructive`) so a future `KColorsDark` / `ThemeExtension<KPalette>` can swap values without touching screens. Reference dark values recorded above pass WCAG AA (`ink` on `canvas` `19.29:1`, `textSecondary` on `surface` `5.94:1`, `received` on `surface` `8.42:1`, `destructive` on `surface` `6.03:1`, `onInk` on `destructive` `7.45:1`, `onInk` on `received` `10.39:1`).

### 2.2 WCAG 2.1 contrast measurements (exact sRGB formula from `test/contrast_test.dart`)

| Pair | FG | BG | Ratio | Min | Result |
|---|---|---|---:|---:|---|
| Ref `ink` on ref `canvas` | `#1D1D1F` | `#F5F5F7` | **15.46:1** | 4.5 | PASS |
| Ref `ink` on `surface` | `#1D1D1F` | `#FFFFFF` | **16.83:1** | 4.5 | PASS |
| Ref `ink` on ref `surfaceMuted` | `#1D1D1F` | `#E8E8ED` | **13.78:1** | 4.5 | PASS |
| `onInk` on ref `ink` | `#FFFFFF` | `#1D1D1F` | **16.83:1** | 4.5 | PASS |
| Ref `text-secondary` on ref `canvas` | `#6E6E73` | `#F5F5F7` | **4.66:1** | 4.5 | PASS |
| Ref `text-secondary` on `surface` | `#6E6E73` | `#FFFFFF` | **5.07:1** | 4.5 | PASS |
| **Ref `text-secondary` on ref `surface-2`** | `#6E6E73` | `#E8E8ED` | **4.15:1** | 4.5 | **FAIL** |
| **Ref `text-secondary` on cur `surfaceMuted`** | `#6E6E73` | `#E9E9E7` | **4.17:1** | 4.5 | **FAIL** |
| Kept `textSecondary` on ref `canvas` | `#62666D` | `#F5F5F7` | **5.30:1** | 4.5 | PASS |
| Kept `textSecondary` on `surface` | `#62666D` | `#FFFFFF` | **5.77:1** | 4.5 | PASS |
| Kept `textSecondary` on ref `surfaceMuted` | `#62666D` | `#E8E8ED` | **4.72:1** | 4.5 | PASS |
| Ref `received` on `surface` | `#1D8348` | `#FFFFFF` | **4.78:1** | 4.5 | PASS |
| **Ref `received` on ref `canvas`** | `#1D8348` | `#F5F5F7` | **4.39:1** | 4.5 | **FAIL** |
| Kept `received` on ref `canvas` | `#14724A` | `#F5F5F7` | **5.46:1** | 4.5 | PASS |
| Kept `received` on `surface` | `#14724A` | `#FFFFFF` | **5.94:1** | 4.5 | PASS |
| Ref `destructive` on `surface` | `#D70015` | `#FFFFFF` | **5.38:1** | 4.5 | PASS |
| Ref `destructive` on ref `canvas` | `#D70015` | `#F5F5F7` | **4.94:1** | 4.5 | PASS |
| `onInk` on ref `destructive` | `#FFFFFF` | `#D70015` | **5.38:1** | 4.5 | PASS |
| `borderStrong` on ref `canvas` | `#888C93` | `#F5F5F7` | **3.10:1** | 3.0 | PASS |
| Ref `ink` on `surfaceFloating` (92% over `#F5F5F7`) | `#1D1D1F` | `#FEFEFE` | **16.72:1** | 4.5 | PASS |
| Kept `textSecondary` on `surfaceFloating` (92% over `#F5F5F7`) | `#62666D` | `#FEFEFE` | **5.73:1** | 4.5 | PASS *(ref `#6E6E73` is 5.04:1)* |
| Ref `ink` on `bead-bg` (16% over `surfaceFloating`) | `#1D1D1F` | blended | **13.84:1** | 4.5 | PASS |
| **Ref `text-secondary` on `bead-bg` (16%)** | `#6E6E73` | blended | **4.17:1** | 4.5 | **FAIL** *(do not use for inactive text)* |
| **Ref disabled button (`onInk` on `silver`)** | `#FFFFFF` | `#D2D2D7` | **1.51:1** | 4.5 | **FAIL** |
| Kept `textSecondary` on ref `silver` (disabled btn) | `#62666D` | `#D2D2D7` | **3.83:1** | 4.5 | Exempt (disabled), note below |
| Baseline `textSecondary` on cur `silver` (disabled) | `#62666D` | `#C9CCD1` | **3.58:1** | 4.5 | Exempt (disabled), note below |

*Note on disabled buttons:* WCAG 2.1 SC 1.4.3 exempts inactive UI components, so our existing `textSecondary` (`#62666D`) on `silver` (`#D2D2D7`, `3.83:1`) is legally exempt — and much clearer than the reference's white-on-silver (`1.51:1`). If the owner wants disabled buttons to also pass `4.5:1`, use `KColors.ink` or darken `silver` (see Question 6).

**`CAT_HUE` icon contrast on 15%-tinted white tile (guideline C2 min `3.0:1`):**

| Category | Hex | On 15% tint | On white | Status (`>=3.0:1`) |
|---|---|---:|---:|---|
| Food & Dining | `#E8743B` | **2.57:1** | 3.00:1 | **FAIL** |
| Groceries | `#2FA85A` | **2.62:1** | 3.06:1 | **FAIL** |
| Transport | `#3B82F6` | 3.10:1 | 3.68:1 | PASS |
| Shopping | `#D6559B` | 3.12:1 | 3.73:1 | PASS |
| Bills | `#D9A000` | **2.07:1** | 2.34:1 | **FAIL** |
| Health | `#EE4B4B` | 3.02:1 | 3.66:1 | PASS |
| Entertainment | `#8B5CF6` | 3.51:1 | 4.23:1 | PASS |
| Travel | `#0EA5B7` | **2.53:1** | 2.96:1 | **FAIL** |
| Education | `#6366F1` | 3.70:1 | 4.47:1 | PASS |
| Gifts | `#EC4899` | **2.93:1** | 3.53:1 | **FAIL** |
| Salary / Refund | `#14924F` | 3.32:1 | 4.00:1 | PASS |
| Interest | `#0EA5B7` | **2.53:1** | 2.96:1 | **FAIL** |
| Other *(not allowed)* | `#7A7F87` | 3.40:1 | 4.03:1 | PASS |

### 2.3 Typography tokens (`lib/ui/tokens/text.dart`)

| Reference style | Matching `KText` token | Current value | Action |
|---|---|---|---|
| `font-serif text-[76px]` (Home hero) | `KText.hero` | Geist `48/56`, w600, `-0.72`, tabular, `heroMaxScale=1.3` | **Keep Geist `48/56`** (serif lacks `₹`, `T1`/`T4`/`T6`, owner rule). |
| `font-serif text-[64px]` (Splash), `44px` (Onboarding) | `KText.serifDisplay` | Instrument Serif `40/44`, fallback `Geist` | **Keep `40/44`** (or confirm slight bump for splash only; closed scale `T2`). |
| `font-serif text-[34px]` (Month), `32px` (Greeting name) | `KText.serifMonth` | Instrument Serif `30/34`, fallback `Geist` | **Keep `30/34`** (reuse for greeting name on Home; no money ever). |
| `text-[34px] font-semibold tracking-[-0.025em]` (Tab titles) | `KText.title` | Geist `28/34`, w600, no tracking | **Keep `28/34`** or optionally add `letterSpacing: -0.7` (`-2.5%`, allowed at 28–32? Note `T8`: tighten only `32+` — keep `0` unless owner approves `32` title). |
| `text-[20px] font-semibold` (Sections, sheet headers) | `KText.sectionTitle` | Geist `20/26`, w600 | **Keep** (exact match). |
| `text-[16px] font-medium` (Row titles, buttons) | `KText.rowTitle` | Geist `16/22`, w500 | **Keep** (exact match). |
| `text-[16px] font-semibold tnum` (Row amounts) | `KText.rowAmount` | Geist `16/22`, w600, tabular | **Keep** (exact match). |
| `text-[24px] font-medium` (Keypad keys) | `KText.keypadKey` | Geist `22/28`, w500, tabular | **Keep `22/28`** (Design System §7). |
| `text-[15px]` (Body, inputs, chips) | `KText.body` | Geist `15/22`, w400 | **Keep**. |
| `text-[13px]` (Subtitles, labels, segmented active) | `KText.secondary` | Geist `13/18`, w400 | **Keep** (note ref uses `14` on segmented & quick actions — `T2` closed scale keeps `13` or `15`). |
| `text-xs` (`12px`, badges, axes, tab labels) | `KText.caption` | Geist `12/16`, w500 | **Keep** (minimum size `T3`). |

### 2.4 Spacing, radii, sizes, shadows, and motion tokens

| Reference value | Matching token | Current value | Action |
|---|---|---|---|
| `px-5` (`20`) side margin | `KSpace.xl` | `20.0` | **Keep** (exact match). |
| `gap-1` (`4`), `gap-2` (`8`), `gap-3` (`12`), `gap-4` (`16`), `gap-6` (`24`), `mt-8` (`32`), `48` | `KSpace.*` | `4, 8, 12, 16, 20, 24, 32, 48` | **Keep closed 4 pt grid (`S2`)**; snap off-grid `3, 6, 10, 14, 28, 30, 34, 44, 54, 60, 68, 72, 112, 140` to tokens. |
| Input `rounded-[16px]` | `KRadius.input` | `16.0` | **Keep**. |
| Card `rounded-[22px]` *(doc)* / icon tile `14px` / onboarding `28px` | `KRadius.card` | `24.0` | **Keep `24.0`** (multiple of 4, matches Design System §3; `D1`). Use `KRadius.input` (`16`) inside `24` card with `8` padding for concentric corners (`S8`) if square icon tiles are ever adopted. |
| Sheet `rounded-t-[32px]` | `KRadius.sheet` | `32.0` | **Keep**. |
| Pills / buttons / chips / avatar | `KRadius.pill` | `999.0` | **Keep**. |
| `0.5px` / `1px` borders | `KStroke.hairline` | `1.0` | **Keep `1.0`** (renders crisply on 2x–3x Android densities without sub-pixel flicker). |
| Component sizes (`44`, `52`, `60`, `68`, `72`) | `KSize.*` | `touchMin=48`, `button=52`, `input=56`, `keypadKey=52`, `listRowMin=64`, `iconCircle=40`, `tabBar=64`, `tabBarOffset=16`, `handle=40×4`, `barTrack=8`, `scrollBottomPad=120`, `fadeHeight=32` | **Keep closed `KSize` list** (all multiples of 4, `>=48` tap target). Only add/adjust if owner chooses detached `56` Add button (see Q1). |
| `--card-shadow` *(single static shadow)* | `new` (`KShadows.card` or `KColors.cardShadow`) | *(none on cards)* | **Add** single soft static `BoxShadow` for Home hero/quick-action surfaces only (or keep hairline-only per `D3` — see Q4). |
| Floating shadow (`tabBar`, `toast`) | `KColors.shadow` | `#1A0B0B0C` (`0, 8, blur 24`) | **Change colour base** to `#1A1D1D1F` (10% new `ink`). |
| `cubic-bezier(.32,.72,0,1)`, `cubic-bezier(.34,1.56,.64,1)`, `0.3s–1.4s`, `infinite` | `KMotion.*` | `fast 150/100`, `base 220/160`, `sheet 280/200`, `reduceMotion 100`; `enter`, `exit`, `standard` | **Keep `KMotion` unchanged.** Never add `.34,1.56` spring overshoot or `>300 ms` values. |

---

## 3. Component diff

| Component | Current implementation | Reference difference | Proposed change |
|---|---|---|---|
| **`KButton`** | `52` pill, flat `ink`/`surfaceMuted`/`transparent`/`destructive`, disabled `silver`+`textSecondary`+reason, press scale `0.98` (`150/100 ms`). | `.btn-ink` top-to-bottom gradient + inset shadow; disabled white-on-silver (`1.51:1`); no disabled reason. | **Visual:** keep flat `ink` (no gradient/shadow per `D6`/`U1`), keep `textSecondary` disabled + reason (`U2`). Update automatically via `KColors` token swap (`#1D1D1F`, `#E8E8ED`, `#D2D2D7`, `#D70015`). |
| **`KChip`** | `40` visual pill in `48×48` target, `13` text, `surfaceMuted` / `ink` / `suggested` (sparkle + `"Suggested: "`), haptic click, `0.97` press. | `h-11` (`44`), `15` text, dashed muted border for `"Needs category"`, `hover:brightness-95`. | **Minor:** keep `48×48` target (`S11`) and `KText.secondary` (`13`). Optionally add `KChipVariant.muted` (dashed `borderStrong` outline, `surfaceMuted` fill, `ink` text) solely for the passive `"Needs category"` state C cue if owner likes that look. |
| **`KSegmentedControl`** | Content-sized segments + stacked fallback (`T13`), `48` min height, sliding `surface` pill with `1 px` hairline (`baseIn` `220 ms`, `standard` curve), weight never shifts. | Equal-width `calc((100%-8px)/N)`, `44` high, sliding white `--thumb` with soft shadow (`0 2 8 rgba(0,0,0,.12)`), `500 ms` slide. | **Minor polish:** keep content-sized + stacked fallback (`T13`), `48` min height (`S11`), `baseIn` `220 ms` + `standard` curve (`M1`/`M6`). Add the reference's subtle single static `BoxShadow` on the sliding `surface` thumb (no blur animation, optional token). |
| **`KCard`** | `surface`, `KRadius.card` (`24`), `1 px` hairline, zero shadow. | Empty `div` in TSX; `figma_design_system.md` specifies `radius 22, hairline ring shadow`. | **Keep `KRadius.card` (`24`) + hairline** as default (`D3`). Add optional `elevated: false` (or `KCardVariant.hero` / `quickAction`) applying the single soft static `cardShadow` for Home hero & quick-action pills only (zero blur). |
| **`KListRow`** | `64` min, `40` `surfaceMuted` circle, 2-line title, subtitle, `KAmountText`, single badge, `onTap: null` renders disabled grey (`Activity` uses its own non-tappable row). | `68` min, `44` `14 px`-radius 15%-tinted `CAT_HUE` tile, 1-line truncated title, inline swap icon on transfer, duplicate `"Needs category"` text. | **Keep** `64` min, 2-line wrap (`T12`), single badge, right-aligned `KAmountText`. Optionally add an explicit `interactive: false` mode on `KListRow` (so non-tappable rows aren't greyed out, letting `Activity` reuse it when convenient later). Defer tinted `CAT_HUE` tiles until contrast/colour decision (Q2). |
| **`KFloatingTabBar`** | `64` high single pill (`12` sides, `16` bottom offset), `surfaceFloating` (92%), hairline, `shadow`, always-visible `12` labels, uniform Lucide stroke, **centre `52` Add circle**. | Detached `60` glass pill + right `60` `+` FAB (`gap-2.5`); expanding `grid-template-columns`, inactive labels hidden, mixed stroke weights (`2` / `1.6`), `iconPop` spring. | **Keep** `surfaceFloating` (92%, zero blur), always-visible labels (`§8`), uniform stroke (`I1`), `48 dp` targets (`S11`). Optional subtle `navBead` pill tint. **Pending Q1:** keep centre Add button vs move to right-side detached `56` button. |
| **`KToast`** | Ink pill, `onInk` text, optional `48×48` `Undo` (`6 s`, default `4 s`), `fastIn`/`fastOut`, `SemanticsService.sendAnnouncement`. | Check icon + message only, `1800 ms`, no Undo, spring pop `0.35s`. | **Keep our `KToast`** (strictly more compliant per `U3`/`A3`/`A5`). Optional leading `check` icon when no Undo action is present. |
| **`KSkeleton`** | Static `surfaceMuted` shapes, zero pulse/shimmer (`M9`). | `SkeletonRow` with `a-pulse` (`1.4s infinite`). | **Keep static** (`M9`, Design System §7). |
| **`KAmountKeypad`** | `3×4`, `52` high keys, `22/28` tabular, `surfaceMuted` fill, radius `16`, `8` gaps, `fastIn`/`fastOut` press, semantics per key. | `3×4`, `48` high transparent keys, `24` text, `active:bg-surface-2`, `gap-x-3 gap-y-1` (`12`/`4`). | **Keep `52` high, `22/28`, `8` gaps** (`S12`/`KSize`). Token swap refreshes colours; owner may choose whether keys stay filled `surfaceMuted` (current) or minimal flat transparent (`Q5`). |
| **Modal sheets** *(Add, Pickers, Discard)* | `.glass` (blur 28px + gradient + shadow), `4×40` drag handle, `rounded-t-[32px]`, hardcoded `230 ms` close timer, no dirty check, `DeleteSheet` confirmation. | Opaque `surface`, `KColors.scrim`, `4×40` handle, `rounded-t-[32px]`, `sheetIn 280` / `sheetOut 200`, dirty-discard prompt, focus return, no `DeleteSheet`. | **Keep opaque & compliant** (`D5`/`D7`/`M2`/`U3`/`U5`/`A3`). Update scrim/surface tokens only. |
| **Future components** *(not built yet)* | `MonthSwitcher` (`44` buttons), `Toggle` (`52×32`), `Avatar` (`40`/`52`/`88`), `DailyBars`, `CategoryBar`, `BackBar`. | Not built yet. | Note geometry for Phases 3–5; enforce `48×48` hit targets (even if arrows look `32`/`40`), `KMotion.baseIn/Out` (`<=300 ms`), zero-baseline flat bars, direct text alternatives (`A4`). |

---

## 4. Rule conflicts & compliant equivalents

Every conflict found in `figma_design_system.md` and `figma_frontend_code.md`:

| # | Reference element (location) | Rule(s) broken | Compliant equivalent |
|---|---|---|---|
| 1 | `@import url('https://fonts.googleapis.com/...')` (`index.css:6`) | `AGENTS.md` offline constraint, **T1** | Bundled `Geist` & `InstrumentSerif` TTFs in `assets/fonts/` only. Zero network requests. |
| 2 | Durations `0.32s–1.4s`, delays `0.02s–1.2s`, `Splash` `2600 ms`, `CategoryBar` `700 ms`, `DailyBars` `i*12ms` + `550ms` (`index.css`, `ui.tsx`, `screens.tsx`) | **M1** (<=300 ms incl. delays), **M3**, **M4**, **M14**, **M24**, **R6** | Use `KMotion` pairs (`150/100`, `220/160`, `280/200`, reduce `100`). Stagger `<=30 ms`, max 5 items, total `<=300 ms`. Sparkline draws once in `<=280 ms` (`sheetIn`/`baseIn`); Android system splash only. |
| 3 | Exit ratio mismatches: `.a-sheet` `500`/`240` = 48%, `.a-fade` `900`/`240` = 27%, `Toast` instant unmount | **M2** (exit 60–75% of entry) | Keep `KMotion` pairs (67%, 73%, 71%). |
| 4 | Infinite/ambient loops: `.a-pulse` (`SkeletonRow`), `.a-ping` (sparkline dot), `.ambient` (`float 14s infinite`) | **M9**, **R5**, Design System §7 | Static `KSkeleton`, static sparkline endpoint dot, no drifting ambient background. |
| 5 | Overshoot spring `cubic-bezier(.34,1.56,.64,1)`, `.a-icon` `scale(0.7→1.18→1)`, `.a-pop` `scale(0.7→1.06→1)`, `.fab` `scale(1.04 / 0.9)`, `riseIn` `filter: blur(4px→0)` | **M6**, **M7**, **M11**, **M12**, **R5** | Use `KMotion.enter/exit/standard` only; press scale `0.97–0.98`; never animate blur radius, shadow radius, or gradients. |
| 6 | Animating layout: `TabBar` `grid-template-columns` & `max-w`, `CategoryBar` `width`, `Toggle` `left` (`transition-all`) | **M11**, **M23** | Transform & opacity only (e.g., `FractionallySizedBox`/`ScaleTransition` or `SlideTransition` for toggles/thumbs; fixed tab widths with `FadeTransition`). |
| 7 | `CountUp` (`900 ms` `requestAnimationFrame`) on Home `Spent`, `Received`, `Net` | **M13** | Plain instant value swap or `<=150 ms` cross-fade (`KAmountText`). |
| 8 | Live blur: `.glass` (`blur(28px)`), `.tabbar-glass` (`blur(30px)`), Activity sticky header (`backdrop-blur-xl`), 5-layer stacked tab-bar shadow | **D2**, **D3**, **D5**, **D7**, **R5** | Zero `BackdropFilter`. Tab bar uses `KColors.surfaceFloating` (92%); sheets fully opaque `surface`; Activity header opaque `canvas`/`surface` (if sticky). Single soft `BoxShadow` only. |
| 9 | Ambient radial glows (`.ambient`), dark hero gradient (`.hero` + `::before` spotlight), `.btn-ink` gradient | **D6**, **P1**, **P2** | Flat `canvas` / `surface` surfaces + hairline + optional single soft static `cardShadow`. Static subtle vertical fill under sparkline is allowed. |
| 10 | `Instrument Serif` on Home hero (`76px`) | **T1**, **T4**, **T6**, `DECISIONS.md` (no `₹` glyph) | `Geist` `KText.hero` (`48/56`, tabular, capped at `130%` scale). `Instrument Serif` only for splash wordmark, onboarding headlines, month title, and greeting name. |
| 11 | Off-scale type (`14, 18, 24, 32, 34, 44, 64, 76`), `Avatar` `size * 0.42`, uppercase tracked `"CATEGORY"` | **T2**, **T8**, **T10**, **X1** | Closed `KText` tokens only (`>=12`); sentence case `"Category"`; no wide tracking on small text. |
| 12 | `TxRow` 1-line `truncate`; selection changes tab weight/stroke | **T12**, **T13**, **I1** | Wrap titles to 2 lines before ellipsis; selection changes pill/colour only (same font weight & icon stroke weight). |
| 13 | Off-grid spacing/radii/sizes (`3, 6, 10, 14, 22, 28, 30, 34, 44, 54, 60, 68, 72, 112, 140`) & fixed `393×852` / fake status bar (`pt-[54px] pb-[34px]`) | **S1**, **S2**, **S14**, **S17** | Closed 4 pt `KSpace`, `KRadius`, `KSize` tokens only; real edge-to-edge `SafeArea` / `MediaQuery.viewPadding`. |
| 14 | Touch targets `< 48`: month arrows (`32`), back/close/chips/segmented/quick-actions/view-all/skip (`44`), prototype sidebar (`36`), tab gaps (`4`) | **S11**, **S12** | Visual may be `32`–`40` (e.g. month arrows), hit box is always `>=48×48` with `>=8` gap between adjacent targets. |
| 15 | Tab bar hides inactive labels & shifts layout; FAB moved right | **Section 8**, **I3** | Keep labels always visible on all 4 tabs; keep documented centre `52` Add button unless owner explicitly approves moving it (see Q1). |
| 16 | `DeleteSheet` confirmation (`"This cannot be undone."`) | **U3**, HLD D15 | Immediate soft delete with `6 s` Undo toast, zero confirmation dialog. |
| 17 | `Toast` `1800 ms`, no Undo, no announcement | **U3**, **A3**, **A5** | `4 s` plain / `6 s` with `Undo` (`KToast`), announced via `SemanticsService.sendAnnouncement`. |
| 18 | Seeded `DEFAULT_SAVED`, `ALL_SPENT`, `RECEIVED_CATS`, and `"Other"` category | `AGENTS.md` Categories hard rule | Category table starts EMPTY; zero seeded categories; zero `"Other"`; create only on Save. |
| 19 | `AddSheet` skips dirty-discard check; `TextInput` placeholder-as-label; JS floating-point `Number()` money; fake 3-date cycle chip | **U5**, **Section 8**, `AGENTS.md` Financial integrity | Keep dirty-discard sheet (`U5`), visible labels above inputs, integer paise `Money`, and platform `showDatePicker`. |
| 20 | `Home` `"Net"` + signed aggregate totals (`+`/`−` on `Received` / `Net` / `Insights` tiles) | **F1**, **F2**, Design System §1 | Aggregate totals carry **no sign**. Confirm whether `Net` stays on Home (Q3). |
| 21 | Duplicate `"Needs category"` text + badge on `TxRow` | Design System §12 item 4 | Show `"Needs category"` exactly **once** per row. |
| 22 | Contrast failures: ref `received` on `canvas` (`4.39:1`), ref `text-secondary` on `surface-2` (`4.15:1`), ref disabled `onInk` on `silver` (`1.51:1`), 6/14 `CAT_HUE` icons `<3.0:1` on 15% tint; green/red decorative hues | **C2**, **C3**, **C4** | Keep `KColors.received` `#14724A`, `KColors.textSecondary` `#62666D`, and disabled `textSecondary` text; keep monochrome icons until accessible `CAT_HUE` set is approved (Q2). |
| 23 | Dark mode toggle, fake `700 ms` Activity loading, fake `Export`/`Accounts` toasts, `Review`/`Insights`/`Profile`/`Onboarding` in scope | **M10**, **P5**, scope constraint | Do not build dark mode or Phases 3–6 now; no fake delays or fake actions; keep tokens role-named for future dark mode. |
| 24 | Internal ref discrepancy: `figma_design_system.md` says `Card: radius 22, hairline ring shadow`, while `src/ui.tsx` renders `Card` as an unstyled `<div>` | **P4** | Follow explicit `KCard` spec (`KRadius.card` `24`, hairline, optional static `cardShadow`). |

---

## 5. Proposed implementation order (after approval)

Each step is independently shippable, testable on `RMX5061` + `main_preview.dart`, keeps `200%` text scaling working, and leaves all **259** tests passing (updating only assertions tied to old visual values).

| Step | Scope | Size | Files touched | Tests to update / add | Phone check |
|---|---|---|---|---|---|
| **(a) Tokens only** | Update `KColors` (`canvas`, `surfaceMuted`, `silver`, `hairline`, `ink`, `destructive`, `shadow`, optional `cardShadow` & `navBead`), keep `received` & `textSecondary` for WCAG AA. | **Tiny** (~15 lines) | `lib/ui/tokens/colors.dart`, `docs/KOSHYA_DESIGN_SYSTEM.md` (if owner wants synced) | Update `test/contrast_test.dart` (add `textSecondary` on `surfaceMuted`, `ink` on `surfaceMuted`, `destructive` on `canvas`); run all 259 tests. | Visual tint shift across entire app (Gallery, Activity, Add sheet). |
| **(b) Shared components** | Add subtle static thumb shadow to `KSegmentedControl`; optional `KCard(elevated: true)` for static `cardShadow`; optional `KChipVariant.muted` (dashed border); optional `check` icon on plain `KToast`; keep `KButton`/`KAmountKeypad` flat & clean (or apply owner Q5 answer). | **Small** (~100 lines) | `k_segmented_control.dart`, `k_card.dart`, `k_chip.dart`, `k_toast.dart`, optionally `k_list_row.dart` (`interactive: false`), gallery | Update/extend `ui_kit_part1_test.dart`, `ui_kit_part2_test.dart`, `theme_and_gallery_test.dart`. Verify `200%` scale in Gallery. | Open **More → Design system gallery** at `100%` & `200%`; feel segmented slide & chip toggles. |
| **(c) Tab bar & shell** | Apply `navBead` active pill tint (if approved) and any owner decision from Q1 (keep centre `52` Add button OR refactor to detached right `56` Add button). No `BackdropFilter`, labels stay visible. | **Small** (~40–90 lines) | `k_floating_tab_bar.dart` (+ `k_tab_page_scaffold.dart` / `activity_screen.dart` clearance only if height changes) | Update `step4_navigation_test.dart` only if Q1 changes button position/size (`>=48` target & `>=8` gap assertions remain). | Check floating tab bar legibility scrolling over `Heavy (5,000)` in `main_preview.dart`. |
| **(d) Add sheet polish** | Apply `KChipVariant.muted` to passive `"Needs category"` cue in State C/A if approved; add `check` icon beside `"Selected"` in `category_picker_sheets.dart`; optional keypad restyle per Q5. Keep sheet opaque & form order intact. | **Small** (~40 lines) | `add_transaction_sheet.dart`, `category_picker_sheets.dart` | Verify `step8_add_transaction_test.dart` & `part_b_category_row_test.dart` (incl. `320×640 2.0×` kb open/closed matrix). | Test States A/B/C & picker at `100%` and `200%` text scale on `RMX5061`. |
| **(e) Activity visual polish** | Optionally adopt `KCard`-style rounded-square icon tile (`40×40`, `KRadius.input`? or keep circle) and opaque sticky date header if owner wants; apply approved icon colour rule (Q2). Keep lazy `SliverList.builder`, non-tappable until Step 5. | **Small–Medium** (~60 lines) | `activity_screen.dart` | Verify `step10_activity_screen_test.dart` (matrix, `−₹99,99,999.99`, `builtRows < 25`, keyboard dismissal, semantics). | Scroll `"Heavy (5,000)"` in profile mode (`flutter run --profile`) on `RMX5061`. |
| **(f) Home (when Phase 3 builds it)** | Build real Home using the refreshed tokens: greeting + serif name, `48/56` Geist hero + `48` hit-area month arrows, single-draw `<=280 ms` sparkline with static fill & static dot (`RepaintBoundary`), flat shadowed quick actions (`48` min), `Recent` 5 rows. | **Medium** *(part of Phase 3)* | `lib/features/home/` | New Phase 3 unit/widget/a11y/profile tests. | Full phone check + profile-mode frame timing check. |

---

## 6. Risks, performance concerns, and questions for the owner

**Risks & performance**
- **Scroll performance (`R1`, `R5`):** Keeping `BackdropFilter` out of the tab bar, sheets, and Activity sticky headers guarantees zero GPU save-layer blur overhead on low-end Android phones. Adding `cardShadow` **only** on static Home hero/quick-action surfaces (never on scrolling `Activity` rows) preserves 60/120 Hz scrolling.
- **Colour-contrast regressions (`C2`):** Switching blindly to ref `#1D8348` (`received`) or `#6E6E73` (`text-secondary`) would silently break WCAG AA on `#F5F5F7` and `#E8E8ED`. Keeping `#14724A` and `#62666D` preserves the same look while staying strictly compliant.
- **Disabled-button contrast:** Existing `textSecondary` on `silver` is `3.58:1` (`3.83:1` with ref `#D2D2D7`); acceptable under WCAG 2.1's disabled-control exemption, and far more legible than the reference's `1.51:1`.
- **Sparkline `RepaintBoundary` (Phase 3):** Drawing the sparkline path inside a `CustomPaint` wrapped in `RepaintBoundary` (`M23`), animating stroke progress once (`<=280 ms`), avoids repainting the rest of Home.
- **Mid-word wrapping regression:** Do not revert `KSegmentedControl` to equal-width CSS thirds — that caused the `"Receive" / "d"` wrap bug fixed in Step 3a.

**Questions for the owner before implementing**
1. **Tab bar Add button position:** Keep our current **single pill with centre `52` Add button**, or switch to the reference's **detached right `56` Add button** (still always showing all 4 tab labels, zero blur)? *(Changing requires updating Design System §4/§7/§8.)*
2. **Category icon tiles (`CAT_HUE`):** Keep **monochrome `ink` icons in `surfaceMuted` circles** (calm, zero meaning-colour collision, always `>13:1`), or adopt **tinted rounded-square category tiles** with a **darkened, WCAG-verified** palette (fixing the 6 hues that fail `3.0:1`, and choosing non-green/non-red hues so they don't look like `received`/`destructive`)?
3. **Home `"Net"` total & signs:** The reference shows `Received` and `Net` beneath `Spent` with `+`/`−` signs. Confirm whether `Home` (Phase 3) should show `Net` at all (never merging Spent and Received into one ambiguous number, `F1`), and confirm **no signs** on aggregate totals (`F2`).
4. **Card shadow (`D3`):** Confirm whether `KCard` on Home hero & quick actions should use the single soft static `cardShadow` (as requested, adding a documented `SHOULD` exception to `D3`), while scrolling list cards stay hairline-only.
5. **Keypad & chip style:** Keep `KAmountKeypad` keys filled with `surfaceMuted` + radius `16` (current) or switch to the reference's flat transparent keys? And keep `KChip` pill height `40` (current) + add dashed `muted` variant for passive `"Needs category"`?
6. **Palette & disabled button:** Confirm adopting the hybrid light palette (ref `canvas #F5F5F7`, `surfaceMuted #E8E8ED`, `silver #D2D2D7`, `ink #1D1D1F`, `destructive #D70015`, **keeping** `received #14724A` and `textSecondary #62666D` for WCAG AA), and confirm whether disabled button text stays `textSecondary` (`3.83:1`, exempt) or darkens to `ink`.
7. **Activity header & icons:** Keep Activity date headers **plain** (current) or make them **opaque sticky** (`canvas` background, zero blur)? Keep circle icon tiles (`40`) or rounded squares (`40`, radius `12`–`16`)?
8. **Add sheet keypad position:** Confirm keeping our Design System §8 order (keypad **below** the form & `Save`, collapsing when the system keyboard opens) rather than the reference's keypad-above-chips order.
