# Koshya Native Design System Specification

## 1. Principles & Design Rationale
Derived from reference studies (`ref-1` through `ref-6`), Koshya is an exceptionally refined, calm, dense dark personal finance app engineered for instant legibility and tactile fluidity.

1. **One Focal Amount per Screen**: Every top-level surface anchors the eye on one primary numerical truth (Net Worth on Home, Total Spend on Spending, Total Holdings on Portfolio, Spent vs Invested on Insights).
2. **Tactile Restraint**: Zero glow effects, zero colored drop shadows, zero neon outlines, zero iridescent or mesh gradients. Depth is established purely via subtle surface luminance steps and hairline (1px) borders at 7% opacity.
3. **Intentional Accent**: Lime (`#c8f542`) is strictly reserved for primary actions, active navigation states, and the current-period temporal highlight. It is never used as decoration or background fill.
4. **Information Density with Breathability**: Built on a strict 4px grid. Lists are grouped on continuous surfaces with hairline dividers rather than floating individual cards. Cards are permitted only for hero anchors, sheets, and popovers.
5. **Decoupled Decimal Precision**: Currency amounts present the rupee symbol (`₹`) at 70% scale, whole rupees at full weight/scale, and paise at 55% scale in muted tone. Tabular numerals (`tabular-nums`) guarantee numbers never wobble during updates.
6. **Local Temporal Grounding**: Time is strictly anchored to the device's local calendar day. Midnight crossovers in any time zone (e.g. Asia/Kolkata UTC+5:30) correctly group transactions into Today without UTC slippage.

---

## 2. Color & Surface Architecture

### 2.1 Surfaces (Dark Theme Foundation)
| Token | Hex / Value | Usage |
|---|---|---|
| `canvas` | `#0d0e0f` | App background, root screen canvas |
| `s1` (Surface 1) | `#131415` | Grouped list backgrounds, primary card surface |
| `s2` (Surface 2) | `#1a1b1d` | Elevated containers, segmented control tracks, input fields |
| `s3` (Surface 3) | `#222325` | Active chips, hover/pressed state, floating tooltips |
| `hairline` | `rgba(255, 255, 255, 0.07)` | 1px border dividers, subtle component borders |
| `hairlineFocus` | `rgba(255, 255, 255, 0.16)` | Selected outline or focused input boundary |

*Hero Surfaces*: A singular subtle vertical gradient from `#141618` to `#101113` (< 4% luminance variance) is allowed on hero cards to provide soft grounding without visual noise.

### 2.2 Text Hierarchy (Contrast >= 4.5:1 on all surfaces)
| Token | Hex / Value | Purpose |
|---|---|---|
| `textPrimary` | `#f2f2f0` | Titles, hero amounts, merchant names, primary labels |
| `textSecondary` | `#a1a3a6` | Category names, subtitles, timestamps, field labels |
| `textTertiary` | `#7c7f83` | Payment methods (UPI/Cash), currency symbols, helper captions |
| `textMuted` | `rgba(255, 255, 255, 0.32)` | Paise decimals, inactive track lines, unselected dates |

### 2.3 Semantic Accents & Deltas
| Token | Hex | Rule |
|---|---|---|
| `accent` | `#c8f542` | Primary buttons, active tab indicator, selected bar highlight |
| `accentSubtle` | `rgba(200, 245, 66, 0.12)` | Active tab pill badge, highlighted state tint |
| `positive` | `#6fe3a1` | Positive returns, under-budget delta chips ONLY |
| `negative` | `#ff7a6b` | Negative returns, over-budget delta chips, delete action ONLY |

### 2.4 Category Palette (10 Hues, Equal OKLCH Lightness ~0.76, Chroma ~0.09)
Colors are deliberately tuned to be distinct yet uniform in perceived brightness and saturation, preventing any category from visually competing with the accent:
- Food & Dining: `#e8a87c`
- Shopping: `#85c1e9`
- Housing & Rent: `#bb8fce`
- Transportation: `#76d7c4`
- Entertainment: `#f7b7a3`
- Utilities & Bills: `#99a3a4`
- Health & Fitness: `#82e0aa`
- Travel: `#f8c471`
- Investments: `#7fb3d5`
- Personal & Misc: `#d7bde2`

*Asset-Type Colors*: Equity (`#7fb3d5`), Mutual Funds (`#85c1e9` - never lime), Gold (`#f8c471`), Crypto (`#bb8fce`).

---

## 3. Typography & Numerical Layout

- **Font Family**: `Geist` (`Geist-Regular`, `Geist-Medium`, `Geist-SemiBold`).
- **Amounts**:
  - `fontVariant: ['tabular-nums']` across all currencies, percentages, and counters.
  - Weight: 500-600 with -0.02em tracking.
  - Currency symbol: `₹` rendered at 70% of base font size, baseline-aligned.
  - Decimals: Paise formatted at ~55% font size with `textTertiary` or `textMuted`.
- **Labels & Lists**:
  - Sentence case exclusively (no ALL-CAPS tracked headers, no `·` bullet joined strings).
  - List rows: Two lines maximum. Primary line: Merchant / Title; Secondary line: Category indicator (dot + name). Right side: Amount on top, payment method (`UPI` or `Cash`) as small tertiary text below.
- **Merchant Monograms**:
  - Squircle tile (border radius 8px, 36x36px).
  - Background: Low-chroma 12% opacity tint of category hue.
  - Foreground: First uppercase letter of merchant in matching category hue.

---

## 4. Icon Inventory (Strict Maximum 13 SVGs)
All icons are custom hand-drawn SVG vectors on a **24x24** pixel grid with a **2px safe boundary**, drawn with a consistent **1.75px** stroke width, round caps, and round joins. Decorative icons are forbidden.

| # | Icon Identifier | Justification & Custom Detail |
|---|---|---|
| 1 | `tab-home` | Bottom navigation: Root net worth view. Custom detail: Single continuous roof-to-foundation geometric line; filled variant on active. |
| 2 | `tab-spending` | Bottom navigation: Cashflow & expense tracking. Custom detail: Segmented receipt slit outline; filled bar on active. |
| 3 | `tab-portfolio` | Bottom navigation: Wealth allocation & holdings. Custom detail: Stepped staircase pie-wedge silhouette; solid fill on active. |
| 4 | `tab-insights` | Bottom navigation: Financial trajectory & intelligence. Custom detail: Angled spark vector with round focal dot; filled on active. |
| 5 | `add` | Universal primary action: Open numeric add expense sheet. Custom detail: Inset crosshair with optical center alignment. |
| 6 | `close` | Sheet and modal dismissal. Custom detail: 45° offset cross with rounded terminals. |
| 7 | `back` | Navigation stack retreat. Custom detail: Asymmetric arrow head with tapered tail. |
| 8 | `chevron` | Month stepper & row interaction prompt. Custom detail: Subtle 90° arc chevron with balanced optical weight. |
| 9 | `eye` | Net worth balance visibility reveal. Custom detail: Open almond pupil with center iris dot. |
| 10 | `eye-off` | Net worth balance concealment mask. Custom detail: Precise diagonal strike-through bar with severed pupil outline. |
| 11 | `delete` | Destructive expense removal in swipe action. Custom detail: Angled trash bin lid with dual internal slot vents. |
| 12 | `check` | Category selection and undo toast confirmation. Custom detail: Asymmetric 45° checkmark with weighted vertex. |
| 13 | `lock` | Security & locked page previews for features under development. Custom detail: Arched shackle with centered keyhole slot; solid fill variant on active. |

---

## 5. Screen Layouts & Interaction Architecture

### 5.1 Add Expense Sheet (In-Sheet Numeric Keypad)
- Amount displayed heroically at sheet top (`₹ 0.00`) with blinking cursor.
- Direct in-sheet numeric keypad (0-9, decimal, backspace) prevents intrusive OS software keyboard popup.
- Key taps emit tactile haptic feedback (`Haptics.impactAsync(Light)`).
- Category horizontal selector chip row: dynamically pre-selects guess based on note or historical patterns.
- Date segmented chip: `Today`, `Yesterday`, or date selector.
- Payment method segmented toggle: `UPI` vs `Cash`.
- Optional note input: Only tapping note activates OS keyboard without disrupting amount entry.
- Dual submission buttons: Primary "Add expense" and secondary "Add another".

### 5.2 Header & Navigation
- Top navigation bar: Profile squircle monogram avatar on the left, screen title, balance eye toggle on the right. Collapses smoothly into a compact header on scroll.
- Floating bottom tab bar: Floating pill container with one continuous sliding highlight indicator beneath the active tab. Content never bleeds through; solid surface with hairline border. Attached circular `+` button on Home, Spending, and Portfolio.

### 5.3 Home Screen
- Hero: Net worth hero card with eye toggle to mask sensitive amounts (`₹ ••••••`).
- Visual allocation bar with legend for Equity, Mutual Funds, Gold, and Crypto with accurate pluralization.
- Stat row: "Spent this month" and "Invested this month" separated by a clean 1px hairline.
- Single dismissible insight banner with actionable context.
- Recent transactions list grouped with day headers and merchant monograms.

### 5.4 Spending Screen
- Month navigation: Prev/Next arrow stepper and horizontal swipe gesture on hero card.
- Hero amount with budget progress ring and MoM delta chip.
- Interactive scrubbable trend chart: Vertical guide line follows touch immediately; pill tooltip displays cumulative day spend; dashed limit line represents monthly budget target.
- "Small spends" metric card: Count and cumulative total of all transactions <= ₹100.
- Category breakdown rows: Color dot, category name, total spent, and thin proportional share bar.
- Transactions grouped by local day with right-aligned daily total. Swipe left to delete with a 4-second undo toast.

### 5.5 Portfolio Screen
- Hero portfolio valuation and total unrealized returns.
- Allocation distribution bar.
- Holdings grouped by asset class with multi-line word wrapping for asset names (zero truncation) and gain chips.
- Pull-to-refresh with timestamp ("Updated just now") and simulated retry banner on error.

### 5.6 Insights Screen
- Spent-vs-Invested high-level summary cards.
- 3-4 structured insight cards with dedicated micro-visuals.
- Category movement comparison (dot, name, thin bar, +/- % change vs same elapsed days).
- Stat tiles: "Priciest day" and "Small spends".

### 5.7 Developer Menu (Profile > Developer)
- **Simulate loading**: Toggles skeleton shimmer state for all screens.
- **Load 2,000 transactions**: Stress-tests FlatList virtualization and frame stability.
- **Icon Sheet**: Renders all 12 custom SVG icons at 1x and 3x scale.
- **Reduce effects**: Forces accessibility reduced-motion mode.
- **Reset demo data**: Restores default mock records.
- **Clear demo data**: Swipe-to-confirm gesture for complete in-memory wipe.

---

## 6. Motion Specification (`motion.ts`)

| Transition | Duration | Easing / Spring | Description |
|---|---|---|---|
| **Hero Roll / Count** | 700ms | `Easing.out(Easing.cubic)` | Hero amounts count up on mount or value mutation |
| **Chart Path Draw** | 700ms | `Easing.out(Easing.cubic)` | Dashed budget line fades (200ms), solid line animates strokeDashoffset |
| **Scrub Guide Tracking**| 0ms | Direct UI-thread worklet | Pointer guide tracks gesture coordinates with zero lag |
| **Pill Indicator Slide**| 240ms | `damping: 18, stiffness: 220` | Segmented & tab pill indicator with slight stretch |
| **List Entry / Exit** | 300ms / 250ms | `Easing.bezier(0.25, 1, 0.5, 1)` | Expand & fade in; collapse height & fade out on removal |
| **Undo Toast** | 200ms enter | 4000ms timer | Bottom floating toast with hairline timer progress indicator |
| **Month Transition** | 200ms | `Easing.out(Easing.quad)` | In-place fade with subtle 4px vertical displacement |

**Accessibility & Reduced Motion**:
When `AccessibilityInfo.isReduceMotionEnabled()` is active, all numeric counting, chart stroke drawing, and spatial transitions are suppressed in favor of immediate updates or instantaneous 150ms cross-fades.

---

## 7. Performance & Fluency Directives

1. **Workletization**: All pan, drag, and scrub gestures are handled exclusively on the UI thread via `react-native-reanimated` worklets. No `runOnJS` inside active touch frames; zero `setState` per move event.
2. **Virtualization**:
   - Lists use `FlatList` or `SectionList` with fixed-height rows and exact `getItemLayout`.
   - `initialNumToRender` constrained to viewport capacity + 2.
   - `windowSize` locked at 5.
   - All row items wrapped in `React.memo` with shallow prop comparison.
3. **Blur Minimization**: Maximum 2 blurred views mounted across the entire visual tree (the floating tab bar and active sheet backdrop). All other elements use solid surface tokens.
4. **Zero Overhead**: In-memory state only. No disk persistence lag or network serialization overhead.
