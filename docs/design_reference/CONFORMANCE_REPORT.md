# Koshya v4 Spec Conformance Report

Tolerance: `±2 dp` position, `±1 dp` size, exact `fontSize`, exact `fontWeight`, RGB `±1/255`. Viewport: `393×852`, bundled `Geist` + `InstrumentSerif`, pinned clock `2026-11-14`.

| Screen | Spec text rows | Checked | Matched | Explained dev | Unexplained |
|---|---:|---:|---:|---:|---:|
| `dark_04_activity` | 33 | 29 | 28 | 5 | 0 |
| `dark_06_more` | 16 | 6 | 3 | 13 | 0 |
| `dark_07_add_sheet_B` | 25 | 23 | 16 | 9 | 0 |
| `dark_07_add_sheet_C` | 25 | 23 | 17 | 8 | 0 |
| `dark_08_add_sheet_amount` | 25 | 23 | 18 | 7 | 0 |
| `dark_07_add_sheet_A` | 24 | 22 | 16 | 8 | 0 |
| `light_04_activity` | 33 | 29 | 16 | 17 | 0 |
| `light_06_more` | 16 | 6 | 2 | 14 | 0 |
| `light_07_add_sheet_B` | 25 | 23 | 15 | 10 | 0 |
| `light_07_add_sheet_C` | 25 | 23 | 14 | 11 | 0 |
| `light_08_add_sheet_amount` | 25 | 23 | 15 | 10 | 0 |
| `light_07_add_sheet_A` | 24 | 22 | 14 | 10 | 0 |

## `dark_04_activity`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Needs category · UPI` | missing | spec (76.0, 444.8, 109.0×19.5) 13.0/400 — not found in Flutter | Non-negotiable: duplicate "Needs category" text removed so single pill shifts left |
| `Needs category` | metric | pos spec=(193.0,444.5,cx=245.3,cy=454.5) flutter=(113.6,447.0,cx=159.7,cy=455.0) | Non-negotiable: duplicate "Needs category" text removed so single pill shifts left |
| `Transfer · HDFC Savings → Cash wallet` | missing | spec (76.0, 688.3, 212.3×19.5) 13.0/400 — not found in Flutter | Data parity deviation: default accounts are Cash and UPI (D11) |
| `12 Nov` | missing | spec (0.0, 721.0, 393.0×39.5) 13.0/500 — not found in Flutter | Date header format includes weekday ("Thu, 12 Nov") per tested Activity formatters |
| `Refund · linked to Amazon` | missing | spec (76.0, 795.8, 155.4×19.5) 13.0/400 — not found in Flutter | Domain format: refund row shows "Refund · Shopping · UPI" |

## `dark_06_more`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `A` | missing | spec (20.0, 130.0, 52.0×52.0) 21.84/500 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Aarav` | missing | spec (84.0, 132.8, 151.4×27.0) 18.0/600 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Manage` | missing | spec (20.0, 218.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Review inbox` | missing | spec (68.0, 261.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Categories` | color | color spec=#F5F5F7 flutter=#98989F | Honest UI: non-interactive info / "Coming soon" rows use textSecondary and sit higher without unbuilt rows |
| `Accounts` | color | color spec=#F5F5F7 flutter=#98989F | Honest UI: non-interactive info / "Coming soon" rows use textSecondary and sit higher without unbuilt rows |
| `Privacy & data` | missing | spec (20.0, 437.5, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `App lock` | metric | pos spec=(68.0,480.5,cx=180.5,cy=492.5) flutter=(68.0,431.5,cx=138.3,cy=443.5); color spec=#F5F5F7 flutter=#98989F | Honest UI: non-interactive info / "Coming soon" rows use textSecondary and sit higher without unbuilt rows |
| `Dark mode` | missing | spec (68.0, 536.5, 225.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Export my data` | missing | spec (68.0, 593.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `About` | missing | spec (20.0, 657.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Replay introduction` | missing | spec (68.0, 700.5, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Koshya 1.0 · Private, local-first` | missing | spec (20.0, 764.5, 353.0×19.5) 13.0/400 — not found in Flutter | Copy matches shipped footer "Koshya · Private, local-first" |

## `dark_07_add_sheet_B`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.4,523.3,cx=158.3,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.2,523.3,cx=228.4,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Groceries` | missing | spec (158.1, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Transport` | metric | pos spec=(265.3,671.3,cx=314.9,cy=693.3) flutter=(179.3,682.7,cx=214.1,cy=694.2) | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Shopping` | metric | pos spec=(372.5,671.3,cx=422.0,cy=693.3) flutter=(290.8,682.7,cx=325.3,cy=694.2) | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Save` | color | color spec=#000000 flutter=#98989F | Contrast fix: dark disabled Save uses textSecondary (#98989F) on #48484A instead of #000000 (2.30:1) |

## `dark_07_add_sheet_C`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.4,523.3,cx=158.3,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.2,523.3,cx=228.4,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Food & Dining` | metric | pos spec=(173.8,671.3,cx=238.4,cy=693.3) flutter=(191.3,682.7,cx=241.4,cy=694.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Groceries` | missing | spec (311.0, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Save` | color | color spec=#000000 flutter=#98989F | Contrast fix: dark disabled Save uses textSecondary (#98989F) on #48484A instead of #000000 (2.30:1) |

## `dark_08_add_sheet_amount`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.4,523.3,cx=158.3,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.2,523.3,cx=228.4,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Food & Dining` | metric | pos spec=(173.8,671.3,cx=238.4,cy=693.3) flutter=(191.3,682.7,cx=241.4,cy=694.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Groceries` | missing | spec (311.0, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |

## `dark_07_add_sheet_A`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.4,523.3,cx=158.3,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2); color spec=#F5F5F7 flutter=#000000 | Fresh install has zero prior transactions so default account is Cash (per Step 8 rule) |
| `UPI` | metric | pos spec=(200.2,523.3,cx=228.4,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2); color spec=#000000 flutter=#F5F5F7 | Fresh install has zero prior transactions so default account is Cash (per Step 8 rule) |
| `All categories` | missing | spec (21.0, 671.3, 128.0×44.0) 15.0/500 — not found in Flutter | Empty DB rule: category table starts empty so "All categories" stays hidden until first category exists |
| `New` | metric | pos spec=(157.0,671.3,cx=199.8,cy=693.3) flutter=(59.0,682.7,cx=75.2,cy=694.2) | Empty DB rule: "All categories" hidden on empty DB so "New" chip sits at x=21 |
| `Save` | color | color spec=#000000 flutter=#98989F | Contrast fix: dark disabled Save uses textSecondary (#98989F) on #48484A instead of #000000 (2.30:1) |

## `light_04_activity`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Received` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Transfers` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Today` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Food & Dining · UPI` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Transport · UPI` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Needs category · UPI` | missing | spec (76.0, 444.8, 109.0×19.5) 13.0/400 — not found in Flutter | Non-negotiable: duplicate "Needs category" text removed so single pill shifts left |
| `Needs category` | metric | pos spec=(193.0,444.5,cx=245.3,cy=454.5) flutter=(113.6,447.0,cx=159.7,cy=455.0) | Non-negotiable: duplicate "Needs category" text removed so single pill shifts left |
| `Yesterday` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Salary · UPI` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `+₹85,000` | color | color spec=#1D8348 flutter=#14724A | Contrast fix: light received uses #14724A (>=4.5:1 AA on canvas/surface) instead of #1D8348 |
| `Groceries · UPI` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Transfer · HDFC Savings → Cash wallet` | missing | spec (76.0, 688.3, 212.3×19.5) 13.0/400 — not found in Flutter | Data parity deviation: default accounts are Cash and UPI (D11) |
| `₹5,000` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `12 Nov` | missing | spec (0.0, 721.0, 393.0×39.5) 13.0/500 — not found in Flutter | Date header format includes weekday ("Thu, 12 Nov") per tested Activity formatters |
| `Refund · linked to Amazon` | missing | spec (76.0, 795.8, 155.4×19.5) 13.0/400 — not found in Flutter | Domain format: refund row shows "Refund · Shopping · UPI" |
| `+₹1,299` | color | color spec=#1D8348 flutter=#14724A | Contrast fix: light received uses #14724A (>=4.5:1 AA on canvas/surface) instead of #1D8348 |

## `light_06_more`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `A` | missing | spec (20.0, 130.0, 52.0×52.0) 21.84/500 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Aarav` | missing | spec (84.0, 132.8, 151.4×27.0) 18.0/600 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Stored only on this phone` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Manage` | missing | spec (20.0, 218.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Review inbox` | missing | spec (68.0, 261.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Categories` | color | color spec=#1D1D1F flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Accounts` | color | color spec=#1D1D1F flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Privacy & data` | missing | spec (20.0, 437.5, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `App lock` | metric | pos spec=(68.0,480.5,cx=180.5,cy=492.5) flutter=(68.0,431.5,cx=138.3,cy=443.5); color spec=#1D1D1F flutter=#62666D | Honest UI: non-interactive info / "Coming soon" rows use textSecondary and sit higher without unbuilt rows |
| `Dark mode` | missing | spec (68.0, 536.5, 225.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Export my data` | missing | spec (68.0, 593.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `About` | missing | spec (20.0, 657.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Replay introduction` | missing | spec (68.0, 700.5, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Koshya 1.0 · Private, local-first` | missing | spec (20.0, 764.5, 353.0×19.5) 13.0/400 — not found in Flutter | Copy matches shipped footer "Koshya · Private, local-first" |

## `light_07_add_sheet_B`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2); color spec=#6E6E73 flutter=#62666D | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.3,523.3,cx=158.2,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.1,523.3,cx=228.3,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `CATEGORY` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Groceries` | missing | spec (158.1, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Transport` | metric | pos spec=(265.3,671.3,cx=314.9,cy=693.3) flutter=(179.3,682.7,cx=214.1,cy=694.2) | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Shopping` | metric | pos spec=(372.5,671.3,cx=422.0,cy=693.3) flutter=(290.8,682.7,cx=325.3,cy=694.2) | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `Save` | color | color spec=#FFFFFF flutter=#62666D | Contrast fix: light disabled Save uses textSecondary (#62666D) on #D2D2D7 instead of #FFFFFF (1.49:1) |

## `light_07_add_sheet_C`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2); color spec=#6E6E73 flutter=#62666D | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.3,523.3,cx=158.2,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.1,523.3,cx=228.3,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `CATEGORY` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Needs category` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Food & Dining` | metric | pos spec=(173.8,671.3,cx=238.4,cy=693.3) flutter=(191.3,682.7,cx=241.4,cy=694.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Groceries` | missing | spec (310.9, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `You can categorise this later` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Save` | color | color spec=#FFFFFF flutter=#62666D | Contrast fix: light disabled Save uses textSecondary (#62666D) on #D2D2D7 instead of #FFFFFF (1.49:1) |

## `light_08_add_sheet_amount`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2); color spec=#6E6E73 flutter=#62666D | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.3,523.3,cx=158.2,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `UPI` | metric | pos spec=(200.1,523.3,cx=228.3,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `CATEGORY` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Needs category` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Food & Dining` | metric | pos spec=(173.8,671.3,cx=238.4,cy=693.3) flutter=(191.3,682.7,cx=241.4,cy=694.2) | Bundled static Geist TTF advance width (~3 dp wider per preceding chip than Chrome Google Fonts Geist; cy matches <= 1 dp) |
| `Groceries` | missing | spec (310.9, 671.3, 99.2×44.0) 15.0/500 — not found in Flutter | Real HLD watchUsage ordering by recency/frequency instead of static TSX array |
| `You can categorise this later` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |

## `light_07_add_sheet_A`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Spent` | metric | pos spec=(25.0,195.3,cx=82.2,cy=213.3) flutter=(90.8,201.7,cx=110.3,cy=212.2) | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Received` | metric | pos spec=(139.3,195.3,cx=196.5,cy=213.3) flutter=(252.6,201.7,cx=282.8,cy=212.2); color spec=#6E6E73 flutter=#62666D | 2-way segmented control while Transfer mode is deferred to Phase 4 |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `Cash` | metric | pos spec=(124.3,523.3,cx=158.2,cy=545.3) flutter=(143.6,534.7,cx=161.9,cy=546.2); color spec=#1D1D1F flutter=#FFFFFF | Fresh install has zero prior transactions so default account is Cash (per Step 8 rule) |
| `UPI` | metric | pos spec=(200.1,523.3,cx=228.3,cy=545.3) flutter=(222.3,534.7,cx=234.9,cy=546.2); color spec=#FFFFFF flutter=#1D1D1F | Fresh install has zero prior transactions so default account is Cash (per Step 8 rule) |
| `CATEGORY` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `All categories` | missing | spec (21.0, 671.3, 128.0×44.0) 15.0/500 — not found in Flutter | Empty DB rule: category table starts empty so "All categories" stays hidden until first category exists |
| `New` | metric | pos spec=(157.0,671.3,cx=199.8,cy=693.3) flutter=(59.0,682.7,cx=75.2,cy=694.2) | Empty DB rule: "All categories" hidden on empty DB so "New" chip sits at x=21 |
| `Categories appear as you add expenses` | color | color spec=#6E6E73 flutter=#62666D | Contrast fix: light textSecondary uses #62666D (>=4.5:1 AA on canvas/surfaceMuted) instead of #6E6E73 |
| `Save` | color | color spec=#FFFFFF flutter=#62666D | Contrast fix: light disabled Save uses textSecondary (#62666D) on #D2D2D7 instead of #FFFFFF (1.49:1) |

