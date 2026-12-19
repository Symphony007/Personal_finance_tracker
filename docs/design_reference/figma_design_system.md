# Koshya design system

Source map
- `src/index.css`   tokens (light/dark), glass surfaces, keyframes, motion utilities
- `src/ui.tsx`      icons, formatting, data, primitives (Button, Chip, Segmented, Toggle, Card, TextInput, Avatar, Money, TxRow, Empty, SkeletonRow, MonthSwitcher, DailyBars, CategoryBar, Sheet, TabBar, Toast, BackBar, CountUp)
- `src/sheets.tsx`  Add transaction, category picker, delete confirmation
- `src/screens.tsx` Splash, Onboarding, Profile, Home, Detail, Activity, Insights, Review, More, Categories
- `src/App.tsx`     routing, fit-to-display scaling, theme, global state, prototype state switcher

## Tokens (CSS variables; Tailwind names in brackets)
| Token | Light | Dark |
|---|---|---|
| canvas | #f5f5f7 | #000000 |
| surface | #ffffff | #1c1c1e |
| surface-2 | #e8e8ed | #2c2c2e |
| silver | #d2d2d7 | #48484a |
| text-secondary | #6e6e73 | #98989f |
| ink / on-ink | #1d1d1f / #fff | #f5f5f7 / #000 |
| hairline | rgba(0,0,0,.08) | rgba(255,255,255,.1) |
| received | #1d8348 | #30d158 |
| destructive | #d70015 | #ff6961 |

Also: `--glass-*`, `--bead-bg`, `--card-shadow`, `--thumb`, `--amb1..3` (ambient glow behind glass).
Category hues: `CAT_HUE` in ui.tsx (tinted 15% tile + full-hue icon).

## Typography
Geist (UI, 13/15/16/20/34 semibold, tracking -0.025em on titles), Instrument Serif (hero amounts, month and name display). Tabular numerals via `.tnum`. Rupees via `inr()` using en-IN grouping.

## Surfaces
- `.tabbar-glass`: the signature surface (tab bar, Home card, quick actions, sheets use `.glass`)
- `.btn-ink`: primary button / FAB; Card: radius 22, hairline ring shadow
- Money semantics: spent `−` ink, received `+` green, transfer grey with swap icon; transfers never count in totals

## Motion
Easing: `cubic-bezier(.32,.72,0,1)` (standard), spring `cubic-bezier(.34,1.56,.64,1)` (pops).
`a-screen/a-push/a-from-left/right` screen transitions, `stagger` rise-in with blur, `a-sheet` sheets, `a-bar` chart bars, `a-draw` sparkline, `a-icon` tab icon pop, `a-ping` live dot, `CountUp` numbers, sliding Segmented thumb, expanding tab bar (grid-template-columns), press scale on buttons, drifting ambient glow. `prefers-reduced-motion` disables all.

## States
Add transaction A (first expense, no categories) / B (normal) / C (vague description) via side panel; Activity loading skeleton; empty/no-results; Review inbox empty ("All caught up"); first-month bound in Insights; light/dark.
