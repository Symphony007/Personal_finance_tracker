# Koshya — Design Guidelines v1.0

**Purpose:** the rulebook every screen, component and animation must obey. It is deliberately **colour-free and animation-free**: it does not say what colours to use or which animation to build. It says what limits and logic any colour, animation, spacing or type choice must respect.

**How it relates to the other documents**
- `KOSHYA_DESIGN_SYSTEM.md` holds the *values* (palette, sizes, specs). This document holds the *rules*.
- If a value in the design system breaks a rule here, this document wins and the design system must be corrected.
- Product and financial rules (HLD, brief) outrank everything here.

**Priority when rules conflict:** (1) financial clarity and correctness, (2) accessibility, (3) performance on low-end phones, (4) consistency, (5) beauty and delight. Never trade a higher item for a lower one.

**Rule levels:** **MUST** = never break without the owner's written approval (record it in `docs/DECISIONS.md`). **SHOULD** = default; deviate only with a stated reason. Rules are numbered so reviews can cite them ("breaks M2").

**Currency of this document:** written December 2026 for Flutter on Android. API and component names change; when unsure whether something is current, check the installed SDK (`flutter analyze`, the SDK docs) instead of relying on memory.

---

## 1. Design principles

- **P1. Numbers first.** On any screen the most important figure is the most prominent element. Decoration never competes with money.
- **P2. Calm.** Few elements, strong hierarchy, generous whitespace. If two things on a screen have the same visual weight, one of them is wrong.
- **P3. Purpose.** Every element, animation and effect must answer: *what does this help the user understand or do?* If there is no answer, remove it.
- **P4. Consistency over novelty.** The same kind of thing looks and behaves the same everywhere. A new pattern needs a reason strong enough to justify a new rule.
- **P5. Honest interface.** No fake urgency, no hidden state, no judgmental wording, no animation that hides latency or exaggerates a change.
- **P6. Modern by default.** Use current platform conventions and components (section 8). Anything that looks or moves like a 2015-era app is a defect.
- **P7. Works for everyone, everywhere.** Large text, TalkBack, one-handed use, bright sunlight, a three-year-old budget phone.

---

## 2. Spacing and layout

**Grid and scale**
- **S1 (MUST).** All spacing (padding, margins, gaps) comes from the spacing tokens on a **4 pt grid**. Fixed component dimensions (heights, icon circles, bar sizes) come from named size tokens, are multiples of 4, and are defined once in the design system. No literal numbers in screens. 8 pt steps are preferred for layout; 4 pt steps are for fine adjustments inside a component.
- **S2 (MUST).** The spacing scale is closed (4, 8, 12, 16, 20, 24, 32, 48) and so is the size-token list. Do not add a step or a size without approval; if a design "needs" 14 or 10, the design is wrong.
- **S3 (MUST).** One screen-side margin for the whole app (token). Content never touches the screen edge except full-bleed elements (dividers, charts that are meant to bleed).

**Proximity and rhythm**
- **S4 (MUST).** The gap *inside* a group is at most half the gap *between* groups. Related things sit close; unrelated things sit apart. This does more for clarity than any border.
- **S5 (SHOULD).** Use a consistent vertical rhythm: one token for gap between sections, one for gap between a section title and its content, one for padding inside cards. Reuse them on every screen.
- **S6 (SHOULD).** Prefer whitespace to lines. Use a divider only when proximity and alignment cannot separate the items.
- **S7 (MUST).** Never create space with empty widgets of arbitrary size. Use token-based gap widgets or padding.

**Shape and alignment**
- **S8 (MUST).** Nested rounded shapes use **concentric radii**: inner radius = outer radius − the padding between them (never below 0). This keeps corners looking intentional.
- **S9 (MUST).** Money columns are right-aligned with tabular numerals so digits line up. Labels are left-aligned. Do not centre-align lists or paragraphs.
- **S10 (SHOULD).** Align icons optically with the text they sit beside (centre on the first line's x-height, not the box).

**Touch and reach**
- **S11 (MUST).** Minimum touch target **48 × 48 dp**. A control may *look* smaller (for example a 36 high chip) but its tappable area must be at least 48.
- **S12 (MUST).** At least **8 dp** between adjacent touch targets.
- **S13 (SHOULD).** Primary actions live in the lower half of the screen (thumb reach). A destructive action is never placed directly next to the primary action; separate them by at least 16 dp and a different visual style.

**Screen structure**
- **S14 (MUST).** Edge-to-edge: content draws behind transparent system bars and respects insets (status bar, gesture/navigation bar, display cutout, keyboard) through `SafeArea` / `MediaQuery`. Never fake a status bar or device frame.
- **S15 (MUST).** When the keyboard is open, the primary action and the field being edited stay visible.
- **S16 (MUST).** Scrolling content has bottom padding so the last item can scroll fully clear of any floating bar, and nothing is ever permanently hidden behind it.
- **S17 (SHOULD).** Layout must flex across phone sizes, split-screen and foldables. Constrain readable content to a maximum width (about 600 dp) and centre it on wide windows. Orientation lock is a product decision for the owner, not a default.
- **S18 (SHOULD).** One primary action per screen region. Two equally loud buttons means the hierarchy is undecided.

---

## 3. Motion and animation

Motion exists to explain change. It must be fast enough to disappear and consistent enough to be learned.

**Time limits**
- **M1 (MUST). Tiered motion limits** *(updated 2026-12-23, v5)*:
  - **Micro-interactions** (press feedback, chips, toggles, toasts, tab icon pop, tab label expansion, segmented slide, onboarding dots): **≤ 300 ms**.
  - **Screen, sheet and tab transitions**: **≤ 500 ms** including any delay/stagger (`screen 400 / 280`, `sheet 420 / 280`).
  - **One-time showpieces** (Home count-up, sparkline draw, logo draw, bar grows): **≤ 900 ms**.
  Anything the user waits on longer than that is a *progress* problem, not an animation problem.
- **M2 (MUST). Entry is slower than exit.** Something appearing takes longer than the same thing leaving. The exit duration is **60–75% of the entry** (for example 280 ms in, 200 ms out). Reason: arrival needs to be understood; departure only needs to get out of the way.
- **M3 (MUST).** Duration tiers are fixed tokens (a short, a medium and a sheet-sized tier, each with an `in` and an `out` value). Screens never invent durations.
- **M4 (SHOULD). Frequency rule:** the more often an action happens, the smaller and shorter its motion. Actions done many times a day (add a transaction, tap a chip, select a day) use the shortest tier or none. Rare moments (first launch) may use the longest tier, never more than 300 ms.
- **M5 (MUST).** A response to touch is visible within **100 ms** of the touch. Never delay feedback to run an animation first.

**Easing**
- **M6 (MUST).** Curve roles come from tokens: **enter = decelerate**, **exit = accelerate**, **standard** for in-place motion, **apple** (`cubic-bezier(0.32, 0.72, 0, 1)`) for smooth sheet/screen/tab transitions, and **pop** (`cubic-bezier(0.34, 1.56, 0.64, 1)`) for micro pops only.
- **M7 (MUST).** No bounce, elastic or overshoot on money values or data controls. **Exception** *(amended 2026-12-19, owner approved)*: `KMotion.pop` overshoot is allowed solely for micro pops ≤ 300 ms (such as the active tab icon pop). Linear easing is allowed only for opacity cross-fades and determinate progress.

**Purpose**
- **M8 (MUST).** Every animation must be justified as exactly one of: **spatial continuity** (where did this come from, where did it go), **state change** (what just changed), or **feedback** (the app received my input). If it is none of these, delete it.
- **M9 (MUST).** No looping, autoplay, pulsing, shaking, wiggling, attention-seeking or purely decorative animation. **Exceptions** *(amended 2026-12-19, v3)*: (1) a progress indicator after ~400 ms of real waiting; (2) the slow app-wide ambient glow (`KAmbientGlow`, `14 s` ease-in-out `-14 dp` drift) and Home sparkline live dot when implemented as transform/opacity-only loops inside a `RepaintBoundary`, automatically off when reduce-motion is on, paused via `TickerMode` when the app/tab is not visible, paused while scrolling (resuming after `~1 s` idle) and while a modal sheet/popup is open, and controllable via `KEffects.ambient` / `KEffects.ambientDrift`.
- **M10 (MUST).** Local operations (reading or writing the on-device database) are instant from the user's point of view. Do not add spinners, fake delays or "loading" animations to hide them. Show a skeleton only if something truly takes longer than about 150 ms.

**What may animate**
- **M11 (MUST).** Continuous motion uses **transform and opacity only**. Do not animate layout properties (width, height, padding, margin) in anything that runs during scrolling or in lists. A small expand or collapse of a single element is allowed if it stays inside the time limits and does not cause other widgets to re-layout every frame. **Exception** *(amended 2026-12-19, owner approved)*: a one-time layout animation is allowed only for the floating tab bar's expanding active label (inside a `RepaintBoundary`, ≤ 300 ms). Never animate blur radius, shadow radius or gradients.
- **M12 (SHOULD).** Keep movement small. In-content translation is at most about **24 dp**; scale changes stay between **0.96 and 1.0** (never from 0 or from zero opacity at full size). Only sheets and full-screen transitions may travel their whole distance.
- **M13 (MUST).** Money values in lists, details, sheets and exports never count up, roll, tick or spin. **Exception** *(amended 2026-12-19, owner approved)*: Home aggregate totals (`Spent`, `Received`, `Net`) may count up once on first appearance and on month change (≤ 900 ms) behind `KEffects.countUp`. Rules: interpolate **integer paise** and format through `Money` (never `double`); the final frame equals the true value exactly; `Semantics` announces the final value immediately; skipped when reduce-motion is on or the value is unchanged.

**Choreography**
- **M14 (SHOULD).** Staggering is allowed only on first appearance of a list or chart, never on scroll, never on revisit. Maximum **30 ms** between items, at most **5** staggered items, and the whole sequence still obeys M1.
- **M15 (MUST).** Direction carries meaning and must be consistent: sheets rise from the bottom and leave downwards; screens deeper in the hierarchy arrive from the side or fade-and-rise as one system-wide choice, and **going back reverses it**. Back transitions are shorter than forward ones (M2).
- **M16 (SHOULD).** Support Android's **predictive back** gesture so the user sees where back will take them. Verify in Phase 1 that the chosen page transitions and sheets cooperate with it.

**Interaction quality**
- **M17 (MUST).** Animations never block input. The user can tap, scroll or navigate during any animation; a new action takes over from the current animated value rather than waiting or jumping.
- **M18 (MUST).** Animations are interruptible and reversible mid-flight (a half-open sheet can be dragged back).
- **M19 (MUST).** Gesture-driven motion (dragging a sheet) tracks the finger 1:1 while held, and on release settles according to the release velocity and position. The settle still obeys M1.
- **M20 (SHOULD).** Haptics are rare and light: a single light tick for a confirmed save or a toggle at most. None on scroll, none on errors that already show text, and never as the only feedback. Respect the system haptics setting.

**Accessibility and performance**
- **M21 (MUST). Reduce motion:** if the system asks for reduced or removed animations (including Android's animator duration scale set to 0), replace every translation, scale and stagger with a cross-fade of at most 100 ms, or with no animation. State changes must still be perceivable.
- **M22 (MUST).** Animations run at the device's refresh rate without dropped frames on the target low-end phone, measured in **profile mode**, not debug mode. If an animation drops frames, simplify the animation; do not accept the jank.
- **M23 (MUST).** Prefer transition widgets that animate a compositor property (`FadeTransition`, `SlideTransition`, `ScaleTransition`) over rebuilding large subtrees every frame. Wrap independently animating regions such as charts in a `RepaintBoundary`. Do not wrap large subtrees in an `Opacity` widget.
- **M24 (MUST).** Every duration and curve comes from the motion tokens. A literal `Duration(milliseconds: …)` outside the tokens file is a review failure.

**Dated motion to avoid (does not belong in a 2026 app)**
Page flips and cubes, fade-through-black screen changes, flying hero images, parallax or scroll-jacking, bouncy springs, shimmer sweeps, oversized custom ripples, confetti and celebration effects, rotating or spinning icons, typewriter text, count-up numbers, and splash screens that animate for more than a brief brand moment. The Android system splash is a static brand mark; do not stack a second long animated splash on top of it. Any in-app brand moment obeys M1 and is skipped on warm starts.

---

## 4. Typography

- **T1 (MUST).** At most **two font families**: one UI sans-serif (`Geist`) and one serif (`InstrumentSerif`, with `Geist` fallback so `₹` always renders crisply) used for display wordmarks, onboarding/profile headlines, month title, greeting name, and the Home hero total *(amended 2026-12-23, v5)*. All fonts are bundled (never downloaded at runtime) and open-licensed.
- **T2 (MUST).** A **closed type scale** of named styles (hero, display, title, section title, row title, body, secondary, caption). Screens use named styles only; no one-off sizes. The scale has no more than about ten styles.
- **T3 (MUST).** Sizes are in logical pixels that **scale with the system font size**. Minimum text size **12**. Body text is 14 or larger, 15–16 preferred.
- **T4 (MUST).** Layouts survive **200% text scaling** without clipped text, overlapping elements or unreachable controls. Test at 100%, 130% and 200%. Large display amounts may be capped at a stated maximum scale (in Koshya: only the hero amount, capped at 130%) so they fit, but body and secondary text are never capped.
- **T5 (MUST).** **Amounts are never truncated or ellipsized.** Layouts give amounts priority; the description beside an amount is what shrinks, wraps or truncates.
- **T6 (MUST).** All money and other aligned numbers use **tabular (monospaced) figures**. Currency symbol, minus sign and digit grouping follow one app-wide formatter. The chosen font must contain the ₹ sign and a true minus (U+2212); verify this in Phase 1 before the font is locked in.
- **T7 (SHOULD).** Use at most **three weights** across the whole app (regular, medium, semibold). Hierarchy comes first from size and position, then weight, then colour.
- **T8 (SHOULD).** Line height: about 1.1–1.25 for large display text, 1.3–1.5 for body and secondary text. Tighten letter-spacing only on large display/title sizes (**28 and above**, *amended 2026-12-19, owner approved*; e.g. `34/40` w600 with `-2.5%` tracking for tab titles); never track out body text.
- **T9 (SHOULD).** Line length for reading text is about 45–75 characters. Do not centre-align paragraphs longer than two lines.
- **T10 (MUST).** Use sentence case for labels, buttons and titles. Do not use ALL CAPS for anything longer than a short badge, and never for amounts or names.
- **T11 (MUST).** No text inside images or icons. Text stays real text so it scales and is read by TalkBack.
- **T12 (SHOULD).** Truncation is a last resort. Prefer wrapping to two lines for descriptions; truncate with an ellipsis only in list rows and always provide the full text on the detail screen.
- **T13 (MUST).** Single-word labels (buttons, chips, segments, tabs) never wrap or break mid-word. Selecting an option never changes the label's font weight or size. If labels do not fit, change the layout (size by content, then stack), never the wrapping.

---

## 5. Shape, depth and surfaces

- **D1 (MUST).** A small closed set of radii (tokens). Controls use one family of radii; do not mix sharp and round corners on the same screen.
- **D2 (MUST).** Depth is communicated with **at most three levels**: the page background, raised surfaces (cards, list groups) and floating overlays (sheets, tab bar, toasts). Do not add intermediate levels.
- **D3 (SHOULD).** Prefer a hairline border or a tonal difference to a shadow. Use shadows only on floating overlays, and keep them soft and single (one shadow, not stacked layers).
- **D4 (MUST).** No card inside a card inside a card. Group with spacing or dividers instead of nesting surfaces more than one level deep.
- **D5 (MUST).** Translucency and real frosted blur are allowed **only** through `KGlass` and the static `KTopFade` edge mask *(amended 2026-12-23, v5)* on: the floating tab bar, quick-action pills, bottom sheets, and the `58 dp` top edge fade. `KGlass` composes blur with saturation (`blur(N/2)` sigma + Rec.709 saturation matrix) inside a single `ClipRRect` and `RepaintBoundary`, never inside scrolling list items, never nested, and never on Activity date headers. Falls back to solid fills when `KEffects.glass` is off or `MediaQuery.highContrast` is true, and passes worst-case WCAG AA contrast (`≥ 4.5:1`) against its theme backdrop set.
- **D6 (MUST).** No random decorative gradients, neon or unapproved glass. **Exceptions** *(amended 2026-12-23, v5)*: static vertical fill gradients inside `KGlass`, primary ink surfaces (`KInkSurface`), static `KTopFade`, static sparkline area fills, and the switchable app-wide `KAmbientGlow` + cached `KPaperGrain` background layer behind the shell (transform/opacity-only drift paused on scroll and modal sheets, never animated blur/shadow/gradient).
- **D7 (MUST).** Overlays that take focus (sheets, dialogs) have a **scrim**, a clear dismiss path and legible content area (`KGlass` with worst-case WCAG AA opacity or solid fallback when `highContrast` / `KEffects.glass` is off).

---

## 6. Colour usage (rules, not values)

- **C1 (MUST).** Colour is used by **role**, through tokens (canvas, surface, text, accent, meaning colours). No screen ever references a raw colour value.
- **C2 (MUST).** **Contrast:** normal text at least **4.5 : 1**, large text (about 24 sp or 19 sp bold) at least **3 : 1**, icons, control boundaries and focus indicators at least **3 : 1** against what they sit on. Check with a tool, not by eye, and record results in the design system.
- **C3 (MUST).** **Colour never carries meaning alone.** Every state shown by colour also has a sign, label, shape or icon (colour-blind users, bright sunlight, grayscale mode).
- **C4 (MUST).** Meaning colours (positive, destructive, warning) are reserved for those meanings. Never reuse a meaning colour for decoration or branding.
- **C5 (SHOULD).** Keep the palette small: neutral surfaces, one dominant text colour, one secondary text colour, one accent idea and a small set of meaning colours. A new colour needs a role first.
- **C6 (MUST).** Do not use Android dynamic colour (Material You wallpaper colours) to restyle the app; the brand palette is fixed. Koshya is **dark-first** *(amended 2026-12-19, v3)* with an explicit Appearance setting (`Dark` default, `Light`, `System`) that swaps the `KPalette` `ThemeExtension` values; widgets never hard-code colours.
- **C7 (MUST).** Chart colours follow the same rules: direct labels or an unambiguous legend, never colour as the only way to tell series apart, and a decorative colour never implies a meaning.

---

## 7. Iconography and imagery

- **I1 (MUST).** Category icons always sit inside the shared circular glass-style `KCategoryTile` (`glassFillTop -> glassFillBottom`, `glassBorder`, `tabBarInsetTop`, zero `BackdropFilter` inside lists/grids) in plain primary `ink` (white) — muted `textSecondary` for `"Needs category"`. No per-category hues or rounded squares *(owner decision 2026-12-24, overrides TSX)*. Icon boxes scale at `28 / 44` with `1.05` vector stroke inside circles to match custom PNG icons. Outside category circles, `KIcon` uses rounded cap/join stroke (`1.75` default; tab bar `1.9` active with `duo` fill vs `1.5` inactive). Never use emoji as interface icons.
- **I2 (MUST).** Icon-only buttons have an accessibility label. An icon that is only decoration is hidden from TalkBack.
- **I3 (SHOULD).** Icons support text; they do not replace it for important actions. Prefer icon plus label for primary navigation. Documented exception: the centre Add button is icon-only with an accessibility label.
- **I4 (MUST).** Provide a proper **Android adaptive app icon** (foreground and background layers) and a **monochrome layer** for Android's themed icons. The launcher icon must read clearly at small sizes.
- **I5 (SHOULD).** Do not use photographs or stock imagery. Illustration is allowed only if it communicates something text cannot, and must follow the same palette and stroke rules.

---

## 8. Components and patterns: modern standards

**Rule of thumb:** use current Material 3-era behaviour and structure as the foundation, styled by our tokens so nothing looks like stock Material. No UI-kit package (HLD decision D6). Build components once in `lib/ui/components` and reuse them.

| Need | Use (modern) | Avoid (outdated) |
|---|---|---|
| Primary navigation | Bottom navigation bar: detached `KGlass` pill with 4 tabs (active tab expands to icon + label on a `navBead` pill; inactive tabs icon-only with `Semantics` label and tooltip; falls back to always-labelled equal-width layout at text scale > 1.3 or narrow width) plus detached Add button *(amended 2026-12-19)* | Hamburger drawers for main navigation, underline tab bars as primary navigation |
| Add-transaction entry | Modal bottom sheet with drag handle, scrim, swipe-to-dismiss, back-gesture support | Full-screen dialogs for short forms, centred pop-up dialogs for forms |
| Buttons | Filled, tonal, outlined, text. Clear hierarchy of one primary per region | Raised/elevated buttons with heavy shadow, gradient buttons, ALL-CAPS buttons, removed legacy button classes |
| Short choice (2–4 options) | Segmented control | Radio lists, dropdown menus |
| Filters and selection | Chips (filter, choice, input) | Checkbox lists, dropdowns for short lists |
| On/off setting | Switch | Checkbox for instant settings |
| Long choice lists | Searchable bottom-sheet picker | Dropdown menu, wheel pickers |
| Dates | Platform-standard date picker plus quick chips (Today, Yesterday) | Hand-rolled calendars, scroll wheels |
| Amount entry | Dedicated on-screen keypad inside the sheet | Default system keyboard for amounts (decimals, commas and layout are unreliable) |
| Text input | Filled rounded field with visible label and helper text (Exception *v4/v5*: placeholder-only approved for search and Add description fields when backed by `Semantics` label and `≥ 4.5:1` placeholder contrast) | Placeholder-as-label without semantics, underline-only legacy fields |
| Confirming success | Floating toast (snackbar) with optional Undo, announced to TalkBack | Blocking success dialogs, system toast messages |
| Destructive actions | **Undo** for reversible deletes; a confirmation sheet only for irreversible or high-impact actions, naming what will happen | Confirmation dialog for every delete |
| Waiting | Nothing for instant local work; determinate or indeterminate progress only after about 400 ms | Full-screen blocking spinners, fake loading |
| Refreshing data | Nothing (local data is always current) | Pull-to-refresh on local data |
| Lists | Lazy lists, inset dividers or spacing, swipe or long-press secondary actions with a visible alternative, sticky section headers | Fully-built long lists, hidden swipe-only actions |
| Empty states | Honest message, one clear action, calm tone | Cartoon illustrations, blame, blank screens |
| Charts | Flat marks, zero baseline for bars, direct labels, a text alternative per mark, simple tap-to-select | 3D, gradients, shadows, animated legends, donuts with many slices, tooltips that need hover |
| Page transitions | The framework's current Android transitions or our own token-based shared-axis transition, with predictive back | Page flips, cube, black fades, hand-rolled hero flights |
| App launch | Android system splash (static brand mark) | A second long animated splash |

**Pattern rules**
- **U1 (MUST).** Every interactive component defines these states and they look different from each other: default, pressed, focused (keyboard and TalkBack focus), disabled, and where relevant selected, loading and error.
- **U2 (MUST).** A disabled control explains *why* it is disabled (helper text or the surrounding context). Do not leave users guessing.
- **U3 (SHOULD).** **Undo over confirmation** for anything reversible. Because deletes are soft deletes, deleting a transaction is Undo-only, with no confirmation. Confirmation sheets are for deleting a category that has transactions, restoring a backup and erasing all data. The Undo toast lasts long enough to be used and read (about 6 seconds when it carries an action) and is announced to screen readers.
- **U4 (MUST).** Forms validate on leaving a field or on submit, not on every keystroke. Error messages say what is wrong and how to fix it, sit next to the field, and use text plus an icon, not colour alone. Entered data is never lost when an error appears.
- **U5 (MUST).** Dismissing a form with unsaved changes (back gesture, scrim tap, swipe down) asks before discarding; dismissing an untouched form does not.
- **U6 (SHOULD).** Amount field has initial focus in the add sheet; the keyboard action button does the obvious next thing; numeric fields use numeric input.
- **U7 (MUST).** Navigation depth stays shallow: any common action is reachable in at most two taps from the first screen.
- **U8 (MUST).** The same action looks and behaves the same everywhere (edit, delete, categorise, undo). Reuse the component; do not rebuild it per screen.
- **U9 (MUST).** Never auto-dismiss something the user needs to read or act on (errors, review items). Auto-dismiss only low-importance confirmations.
- **U10 (MUST).** A gesture is never the only way to do something. Swipe, long-press and drag always have a visible, tappable alternative.

---

## 9. Money, data and financial display

- **F1 (MUST).** Spent and received are always visually and verbally distinct and never merged into one ambiguous figure. Transfers are labelled as transfers and never coloured as spending or income.
- **F2 (MUST).** Signs and labels follow the design system: individual transactions carry a sign, aggregate totals do not. Use a **true minus** character, not a hyphen.
- **F3 (MUST).** One formatter for all money: Indian digit grouping, ₹ symbol, and **paise shown only when non-zero** (₹450, ₹450.50), never rounded away, everywhere including totals. Screens never format money themselves.
- **F4 (MUST).** A figure always says what it is and over what period ("Spent in November"). No unlabeled numbers.
- **F5 (MUST).** Charts and totals use the same numbers from the same source; they can never disagree. A chart with no data shows an honest empty state, not an empty frame.
- **F6 (MUST).** Dates are unambiguous ("14 Nov", "Today", "Yesterday"), with the full date available on the detail screen.
- **F7 (MUST).** Insights state observations, not verdicts, and show the evidence. Never use shaming or alarm language, and never use red or warning styling for ordinary spending.
- **F8 (MUST).** Automatically detected or suggested values are visibly marked as such and can be corrected; they never look identical to confirmed records.

---

## 10. Content and microcopy

- **W1 (MUST).** Plain, calm, specific language. Short sentences. Buttons start with a verb ("Save", "Add expense"). No jargon, no blame, no exclamation marks for ordinary events.
- **W2 (MUST).** Error messages: what happened, why if known, what the user can do. Never expose technical error text to the user.
- **W3 (MUST).** Permission requests are explained in plain language *before* the system dialog appears: what is accessed, why, what is never accessed, and how to turn it off.
- **W4 (SHOULD).** Empty, loading, error and success states each have their own written copy per screen (no generic placeholders).
- **W5 (SHOULD).** Use the same word for the same thing everywhere ("Spent", "Received", "Transfer", "Category"). Keep a short glossary in `docs/` if words drift.

---

## 11. Accessibility

- **A1 (MUST).** Meets the contrast rule (C2), the touch-target rule (S11), the text-scaling rule (T4) and the reduce-motion rule (M21).
- **A2 (MUST).** Every screen is fully operable with **TalkBack**: logical reading order, meaningful labels, one merged semantic node per list row ("Dinner with friends, Food and Dining, Cash, minus 450 rupees, 14 November"), roles for buttons, toggles and headings.
- **A3 (MUST).** Focus is managed: opening a sheet moves focus into it; closing returns focus to the control that opened it. Toasts and errors are announced.
- **A4 (MUST).** Charts have a text alternative (per bar or a summary plus a data list).
- **A5 (MUST).** Nothing depends on a time limit the user cannot extend, except low-importance auto-dismissing confirmations.
- **A6 (SHOULD).** Support system **display size** changes (layouts do not assume one density) and keep working in **grayscale** and with colour-correction modes.
- **A7 (MUST).** Accessibility is checked on a real device before a phase is accepted: TalkBack pass, 200% font pass, grayscale pass.

---

## 12. Performance as a design rule

- **R1 (MUST).** Target frame rate is the device's refresh rate; a dropped frame during scrolling or a transition is a defect. Measure in **profile mode** on the lowest-end device available (ideally a 2–3 GB RAM phone), not on the owner's flagship.
- **R2 (MUST).** Long lists are lazy (builder or sliver based). Never build a thousand rows at once.
- **R3 (MUST).** Rebuild only what changed: use `const` constructors, keep state close to where it is used, listen to the narrowest piece of state, and keep expensive work out of `build`.
- **R4 (MUST).** Database work and heavy calculations (totals, grouping, suggestions) never run on the UI thread in a way that can drop frames; use the database's background isolate and precomputed or indexed queries.
- **R5 (MUST).** Avoid effects that force offscreen rendering over large areas: live blur (`BackdropFilter`) outside the approved `KGlass` surfaces, `ShaderMask`, `Opacity` or clip with save-layer on big subtrees, large shadows on scrolling items. Every `KGlass` and `KEffects.ambient` layer is isolated in a `RepaintBoundary`, gated by `KEffects`, and tested in profile mode on the device.
- **R6 (SHOULD).** Cold start to first usable frame in about one second on the low-end test device. No work at startup that the first screen does not need.
- **R7 (SHOULD).** Keep the release APK small: bundle only the font weights actually used, no unused assets, no unnecessary dependencies.

---

## 13. Flutter implementation rules

- **X1 (MUST).** Tokens only: colours, spacing, radii, durations, curves, text styles live in `lib/ui/tokens/`. Components and screens read them; a raw value elsewhere is a review failure.
- **X2 (MUST).** **Deprecation warnings are errors.** Configure `analysis_options.yaml` so `deprecated_member_use` is an error. Examples of things that must not appear because they are deprecated or removed in current Flutter: `WillPopScope` (use `PopScope`), `Color.withOpacity` (use `withValues(alpha: …)`), `MaterialStateProperty` and friends (use the `WidgetState` equivalents), `textScaleFactor` (use `TextScaler`), `RaisedButton`/`FlatButton`/`OutlineButton`, old text theme names such as `headline1`, `ThemeData.accentColor`. This list is illustrative; the analyzer is the authority for the installed SDK.
- **X3 (MUST).** The app theme enables Material 3 behaviour and overrides it fully with our tokens; the default Material look must not leak through (default purple seed, default elevation tint, default ripple colours, default typography).
- **X4 (MUST).** Reusable components take their look from tokens and expose only variants the design system defines (for example primary, secondary, ghost, destructive). No per-screen styling overrides.
- **X5 (SHOULD).** Provide a development-only gallery screen ("design system") showing every token and component in every state, at 100% and 200% text scale, so regressions are visible at a glance.
- **X6 (MUST).** Every screen runs in the Chrome preview (`main_preview.dart`) with demo data, with the preview-only code kept out of the release build.
- **X7 (MUST).** Accessibility semantics are part of the component, not added screen by screen.

---

## 14. Design review checklist (run before any screen or component is accepted)

**Layout and type**
- [ ] Only spacing, radius and type tokens used; nothing off the 4 pt grid (S1, S2).
- [ ] Related items closer than unrelated groups (S4); concentric radii (S8).
- [ ] Touch targets at least 48 dp with 8 dp between them (S11, S12).
- [ ] Looks right at 100%, 130% and 200% text size; amounts not truncated (T4, T5).
- [ ] Money right-aligned, tabular, formatted by the shared formatter (S9, T6, F3).
- [ ] Edge-to-edge insets and keyboard behave correctly (S14, S15, S16).

**Motion**
- [ ] Duration obeys tiered M1 limits (`micro ≤ 300 ms`, `screen/sheet/tab ≤ 500 ms`, `Home showpiece ≤ 900 ms`).
- [ ] Every exit is 60–75% of its entry (M2).
- [ ] Each animation has one stated purpose (M8); only approved ambient/live-dot loops run, paused on scroll/sheet/hidden tab (M9).
- [ ] Only transform and opacity continuously animated (M11); count-up restricted to Home totals via integer paise (M13).
- [ ] Interruptible, non-blocking, reduce-motion tested (M17, M18, M21).
- [ ] Smooth in profile mode on the low-end phone (M22).

**Components**
- [ ] Uses components from the modern list; none of the dated ones (section 8).
- [ ] All states defined and distinct (U1); disabled controls explain themselves (U2).
- [ ] Undo is used instead of confirmation where reversible (U3); no gesture-only actions (U10).

**Colour and effects**
- [ ] Roles and tokens only (C1); contrast measured in **both** Dark and Light palettes (C2); colour never alone (C3).
- [ ] At most three depth levels; glass, gradients and ambient glow follow D5/D6 (D2, D5, D6).
- [ ] Any Figma-derived UI has a corresponding row in `docs/design_reference/PORT_MAP.md` noting `ported 1:1`, `ported with deviation`, or `not ported`.

**Content and accessibility**
- [ ] Copy is calm, specific and consistent (W1–W5).
- [ ] TalkBack pass, grayscale pass done on a real device (A7).

**Product**
- [ ] Spent, received, transfer and refund are distinguishable and unmerged (F1).
- [ ] Nothing here contradicts the HLD or the brief.

A change that fails any MUST item is not accepted. A SHOULD deviation needs one sentence of justification in the review.

---

## 15. Changing these rules

- These rules change only by the owner's approval; the change is recorded in `docs/DECISIONS.md` with the reason.
- When a rule here is found to be wrong or unworkable in practice, say so and propose a replacement rather than silently working around it.
- Review this document at the end of Phase 1 (after the first real screens exist) and again before the friends' release (Phase 5).
