# Koshya v4 Spec Conformance Report

Tolerance: `±2 dp` position, `±1 dp` size, exact `fontSize`, exact `fontWeight`, RGB `±1/255`. Viewport: `393×852`, bundled `Geist` + `InstrumentSerif`, pinned clock `2026-11-14`.

| Screen | Spec text rows | Checked | Matched | Explained dev | Unexplained |
|---|---:|---:|---:|---:|---:|
| `dark_04_activity` | 33 | 26 | 0 | 3 | 30 |
| `dark_06_more` | 16 | 6 | 0 | 10 | 6 |
| `dark_07_add_sheet_B` | 25 | 23 | 0 | 1 | 24 |
| `dark_07_add_sheet_C` | 25 | 22 | 0 | 1 | 24 |
| `dark_08_add_sheet_amount` | 25 | 22 | 0 | 1 | 24 |
| `dark_07_add_sheet_A` | 24 | 19 | 0 | 1 | 23 |
| `light_04_activity` | 33 | 26 | 0 | 3 | 30 |
| `light_06_more` | 16 | 6 | 0 | 10 | 6 |
| `light_07_add_sheet_B` | 25 | 23 | 0 | 1 | 24 |
| `light_07_add_sheet_C` | 25 | 22 | 0 | 1 | 24 |
| `light_08_add_sheet_amount` | 25 | 22 | 0 | 1 | 24 |
| `light_07_add_sheet_A` | 24 | 19 | 0 | 1 | 23 |

## `dark_04_activity`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Activity` | metric | pos spec=(20.0,54.0) flutter=(20.0,20.0); size spec=(353.0×56.0) flutter=(353.0×40.0) | **UNEXPLAINED** |
| `All` | metric | pos spec=(24.0,186.0) flutter=(60.7,191.0); size spec=(86.3×36.0) flutter=(17.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(110.3,186.0) flutter=(154.7,191.0); size spec=(86.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(196.5,186.0) flutter=(270.6,191.0); size spec=(86.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transfers` | missing | spec (282.8, 186.0, 86.3×36.0) 14.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Today` | metric | pos spec=(0.0,234.0) flutter=(24.0,314.0); size spec=(393.0×39.5) flutter=(34.3×16.0); fontSize spec=13.0 flutter=12.0 | **UNEXPLAINED** |
| `Blue Tokai Coffee` | metric | pos spec=(76.0,286.8) flutter=(92.0,350.0); size spec=(235.3×20.0) flutter=(134.8×22.0) | **UNEXPLAINED** |
| `Food & Dining · UPI` | metric | pos spec=(76.0,308.8) flutter=(92.0,376.0); size spec=(112.5×19.5) flutter=(117.2×18.0) | **UNEXPLAINED** |
| `−₹340` | metric | pos spec=(323.3,295.5) flutter=(306.0,361.0); size spec=(49.7×24.0) flutter=(51.0×22.0) | **UNEXPLAINED** |
| `Uber to office` | metric | pos spec=(76.0,354.8) flutter=(92.0,418.5); size spec=(235.3×20.0) flutter=(106.0×22.0) | **UNEXPLAINED** |
| `Transport · UPI` | metric | pos spec=(76.0,376.8) flutter=(92.0,444.5); size spec=(86.3×19.5) flutter=(90.1×18.0) | **UNEXPLAINED** |
| `−₹218` | metric | pos spec=(323.3,363.5) flutter=(306.0,429.5); size spec=(49.7×24.0) flutter=(51.0×22.0) | **UNEXPLAINED** |
| `Paid to R. Menon` | metric | pos spec=(76.0,422.5) flutter=(92.0,487.0); size spec=(221.7×20.0) flutter=(129.5×22.0) | **UNEXPLAINED** |
| `Needs category · UPI` | missing | spec (76.0, 444.8, 109.0×19.5) 13.0/400 — not found in Flutter | Non-negotiable: duplicate "Needs category" text removed (single pill kept) |
| `Needs category` | metric | pos spec=(193.0,444.5) flutter=(264.9,514.0); size spec=(104.7×20.0) flutter=(92.1×16.0) | **UNEXPLAINED** |
| `−₹1,150` | metric | pos spec=(309.7,431.5) flutter=(291.9,488.0); size spec=(63.3×24.0) flutter=(65.1×22.0) | **UNEXPLAINED** |
| `Yesterday` | metric | pos spec=(0.0,477.5) flutter=(24.0,559.0); size spec=(393.0×39.5) flutter=(57.5×16.0); fontSize spec=13.0 flutter=12.0 | **UNEXPLAINED** |
| `Salary, Acme Pvt Ltd` | metric | pos spec=(76.0,530.3) flutter=(92.0,595.0); size spec=(211.2×20.0) flutter=(159.1×22.0) | **UNEXPLAINED** |
| `Salary · UPI` | metric | pos spec=(76.0,552.3) flutter=(92.0,621.0); size spec=(67.6×19.5) flutter=(70.6×18.0) | **UNEXPLAINED** |
| `+₹85,000` | metric | pos spec=(299.2,539.0) flutter=(281.2,606.0); size spec=(73.8×24.0) flutter=(75.8×22.0) | **UNEXPLAINED** |
| `BigBasket order` | metric | pos spec=(76.0,598.3) flutter=(92.0,663.5); size spec=(198.1×20.0) flutter=(124.2×22.0) | **UNEXPLAINED** |
| `Groceries · UPI` | metric | pos spec=(76.0,620.3) flutter=(92.0,689.5); size spec=(86.4×19.5) flutter=(90.2×18.0) | **UNEXPLAINED** |
| `−₹2,486.50` | metric | pos spec=(286.1,607.0) flutter=(267.6,674.5); size spec=(86.9×24.0) flutter=(89.4×22.0) | **UNEXPLAINED** |
| `Move to cash` | metric | pos spec=(76.0,666.3) flutter=(92.0,732.0); size spec=(212.3×20.0) flutter=(103.2×22.0) | **UNEXPLAINED** |
| `Transfer · HDFC Savings → Cash wallet` | missing | spec (76.0, 688.3, 212.3×19.5) 13.0/400 — not found in Flutter | Data parity deviation: default accounts are Cash and UPI (D11) |
| `₹5,000` | metric | pos spec=(300.3,675.0) flutter=(300.8,733.0); size spec=(72.8×24.0) flutter=(56.2×22.0) | **UNEXPLAINED** |
| `12 Nov` | missing | spec (0.0, 721.0, 393.0×39.5) 13.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Amazon refund` | metric | pos spec=(76.0,773.8) flutter=(92.0,840.0); size spec=(221.2×20.0) flutter=(117.1×22.0) | **UNEXPLAINED** |
| `Refund · linked to Amazon` | missing | spec (76.0, 795.8, 155.4×19.5) 13.0/400 — not found in Flutter | Domain format: refund row shows "Refund · Shopping · UPI" |
| `+₹1,299` | metric | pos spec=(309.2,782.5) flutter=(291.5,841.0); size spec=(63.8×24.0) flutter=(65.5×22.0) | **UNEXPLAINED** |
| `Jio recharge` | missing | spec (76.0, 841.8, 235.3×20.0) 16.0/500 — not found in Flutter | **UNEXPLAINED** |
| `−₹799` | missing | spec (323.3, 850.5, 49.7×24.0) 16.0/600 — not found in Flutter | **UNEXPLAINED** |
| `Activity` | metric | pos spec=(125.2,783.3) flutter=(124.0,798.0); size spec=(48.2×19.5) flutter=(50.2×16.0) | **UNEXPLAINED** |

## `dark_06_more`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `More` | metric | pos spec=(20.0,54.0) flutter=(20.0,20.0); size spec=(353.0×56.0) flutter=(353.0×40.0) | **UNEXPLAINED** |
| `A` | missing | spec (20.0, 130.0, 52.0×52.0) 21.84/500 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Aarav` | missing | spec (84.0, 132.8, 151.4×27.0) 18.0/600 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Stored only on this phone` | metric | pos spec=(84.0,159.8) flutter=(100.0,123.0); size spec=(151.4×19.5) flutter=(157.6×18.0) | **UNEXPLAINED** |
| `Manage` | missing | spec (20.0, 218.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Review inbox` | missing | spec (68.0, 261.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Categories` | metric | pos spec=(68.0,317.0) flutter=(68.0,279.5); size spec=(259.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#F5F5F7 flutter=#98989F | **UNEXPLAINED** |
| `Accounts` | metric | pos spec=(68.0,373.5) flutter=(68.0,336.0); size spec=(259.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#F5F5F7 flutter=#98989F | **UNEXPLAINED** |
| `Privacy & data` | missing | spec (20.0, 437.5, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `App lock` | metric | pos spec=(68.0,480.5) flutter=(68.0,392.5); size spec=(225.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#F5F5F7 flutter=#98989F | **UNEXPLAINED** |
| `Dark mode` | missing | spec (68.0, 536.5, 225.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Export my data` | missing | spec (68.0, 593.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `About` | missing | spec (20.0, 657.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Replay introduction` | missing | spec (68.0, 700.5, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Koshya 1.0 · Private, local-first` | missing | spec (20.0, 764.5, 353.0×19.5) 13.0/400 — not found in Flutter | Copy matches shipped footer "Koshya · Private, local-first" |
| `More` | metric | pos spec=(238.3,783.3) flutter=(238.4,798.0); size spec=(31.8×19.5) flutter=(32.8×16.0) | **UNEXPLAINED** |

## `dark_07_add_sheet_B`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.3×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,203.1); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.4×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.4,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.2,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(21.0,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(158.1,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transport` | metric | pos spec=(265.3,671.3) flutter=(204.7,702.1); size spec=(99.2×44.0) flutter=(58.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Shopping` | metric | pos spec=(372.5,671.3) flutter=(57.0,758.1); size spec=(99.0×44.0) flutter=(58.8×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#000000 flutter=#98989F | **UNEXPLAINED** |

## `dark_07_add_sheet_C`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.3×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,203.1); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.4×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.4,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.2,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Needs category` | metric | pos spec=(21.0,671.3) flutter=(84.1,666.1); size spec=(144.8×44.0) flutter=(92.1×16.0); fontSize spec=15.0 flutter=12.0 | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(173.8,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(311.0,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `You can categorise this later` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#000000 flutter=#98989F | **UNEXPLAINED** |

## `dark_08_add_sheet_amount`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.3×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `450` | metric | pos spec=(21.0,235.3) flutter=(136.2,203.1); size spec=(351.0×72.0) flutter=(120.6×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.4×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.4,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.2,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Needs category` | metric | pos spec=(21.0,671.3) flutter=(84.1,666.1); size spec=(144.8×44.0) flutter=(92.1×16.0); fontSize spec=15.0 flutter=12.0 | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(173.8,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(311.0,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `You can categorise this later` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,799.0); size spec=(351.0×52.0) flutter=(37.9×22.0) | **UNEXPLAINED** |

## `dark_07_add_sheet_A`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,103.0); size spec=(153.3×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,169.0); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,169.0); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,220.0); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,480.0); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,480.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,547.0); size spec=(95.4×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.4,523.3) flutter=(155.1,547.0); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400; color spec=#F5F5F7 flutter=#000000 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.2,523.3) flutter=(248.5,547.0); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400; color spec=#000000 flutter=#F5F5F7 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `All categories` | missing | spec (21.0, 671.3, 128.0×44.0) 15.0/500 — not found in Flutter | **UNEXPLAINED** |
| `New` | missing | spec (157.0, 671.3, 85.7×44.0) 15.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Categories appear as you add expenses` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#000000 flutter=#98989F | **UNEXPLAINED** |

## `light_04_activity`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Activity` | metric | pos spec=(20.0,54.0) flutter=(20.0,20.0); size spec=(353.0×56.0) flutter=(353.0×40.0) | **UNEXPLAINED** |
| `All` | metric | pos spec=(24.0,186.0) flutter=(60.7,191.0); size spec=(86.3×36.0) flutter=(17.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(110.3,186.0) flutter=(154.7,191.0); size spec=(86.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Received` | metric | pos spec=(196.5,186.0) flutter=(270.6,191.0); size spec=(86.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Transfers` | missing | spec (282.8, 186.0, 86.3×36.0) 14.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Today` | metric | pos spec=(0.0,234.0) flutter=(24.0,314.0); size spec=(393.0×39.5) flutter=(34.3×16.0); fontSize spec=13.0 flutter=12.0; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Blue Tokai Coffee` | metric | pos spec=(76.0,286.8) flutter=(92.0,350.0); size spec=(235.3×20.0) flutter=(134.8×22.0) | **UNEXPLAINED** |
| `Food & Dining · UPI` | metric | pos spec=(76.0,308.8) flutter=(92.0,376.0); size spec=(112.5×19.5) flutter=(117.2×18.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `−₹340` | metric | pos spec=(323.3,295.5) flutter=(306.0,361.0); size spec=(49.7×24.0) flutter=(51.0×22.0) | **UNEXPLAINED** |
| `Uber to office` | metric | pos spec=(76.0,354.8) flutter=(92.0,418.5); size spec=(235.3×20.0) flutter=(106.0×22.0) | **UNEXPLAINED** |
| `Transport · UPI` | metric | pos spec=(76.0,376.8) flutter=(92.0,444.5); size spec=(86.3×19.5) flutter=(90.1×18.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `−₹218` | metric | pos spec=(323.3,363.5) flutter=(306.0,429.5); size spec=(49.7×24.0) flutter=(51.0×22.0) | **UNEXPLAINED** |
| `Paid to R. Menon` | metric | pos spec=(76.0,422.5) flutter=(92.0,487.0); size spec=(221.7×20.0) flutter=(129.5×22.0) | **UNEXPLAINED** |
| `Needs category · UPI` | missing | spec (76.0, 444.8, 109.0×19.5) 13.0/400 — not found in Flutter | Non-negotiable: duplicate "Needs category" text removed (single pill kept) |
| `Needs category` | metric | pos spec=(193.0,444.5) flutter=(264.9,514.0); size spec=(104.6×20.0) flutter=(92.1×16.0) | **UNEXPLAINED** |
| `−₹1,150` | metric | pos spec=(309.7,431.5) flutter=(291.9,488.0); size spec=(63.3×24.0) flutter=(65.1×22.0) | **UNEXPLAINED** |
| `Yesterday` | metric | pos spec=(0.0,477.5) flutter=(24.0,559.0); size spec=(393.0×39.5) flutter=(57.5×16.0); fontSize spec=13.0 flutter=12.0; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Salary, Acme Pvt Ltd` | metric | pos spec=(76.0,530.3) flutter=(92.0,595.0); size spec=(211.2×20.0) flutter=(159.1×22.0) | **UNEXPLAINED** |
| `Salary · UPI` | metric | pos spec=(76.0,552.3) flutter=(92.0,621.0); size spec=(67.6×19.5) flutter=(70.6×18.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `+₹85,000` | metric | pos spec=(299.2,539.0) flutter=(281.2,606.0); size spec=(73.8×24.0) flutter=(75.8×22.0); color spec=#1D8348 flutter=#14724A | **UNEXPLAINED** |
| `BigBasket order` | metric | pos spec=(76.0,598.3) flutter=(92.0,663.5); size spec=(198.1×20.0) flutter=(124.2×22.0) | **UNEXPLAINED** |
| `Groceries · UPI` | metric | pos spec=(76.0,620.3) flutter=(92.0,689.5); size spec=(86.4×19.5) flutter=(90.2×18.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `−₹2,486.50` | metric | pos spec=(286.1,607.0) flutter=(267.6,674.5); size spec=(86.9×24.0) flutter=(89.4×22.0) | **UNEXPLAINED** |
| `Move to cash` | metric | pos spec=(76.0,666.3) flutter=(92.0,732.0); size spec=(212.3×20.0) flutter=(103.2×22.0) | **UNEXPLAINED** |
| `Transfer · HDFC Savings → Cash wallet` | missing | spec (76.0, 688.3, 212.3×19.5) 13.0/400 — not found in Flutter | Data parity deviation: default accounts are Cash and UPI (D11) |
| `₹5,000` | metric | pos spec=(300.3,675.0) flutter=(300.8,733.0); size spec=(72.8×24.0) flutter=(56.2×22.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `12 Nov` | missing | spec (0.0, 721.0, 393.0×39.5) 13.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Amazon refund` | metric | pos spec=(76.0,773.8) flutter=(92.0,840.0); size spec=(221.2×20.0) flutter=(117.1×22.0) | **UNEXPLAINED** |
| `Refund · linked to Amazon` | missing | spec (76.0, 795.8, 155.4×19.5) 13.0/400 — not found in Flutter | Domain format: refund row shows "Refund · Shopping · UPI" |
| `+₹1,299` | metric | pos spec=(309.2,782.5) flutter=(291.5,841.0); size spec=(63.8×24.0) flutter=(65.5×22.0); color spec=#1D8348 flutter=#14724A | **UNEXPLAINED** |
| `Jio recharge` | missing | spec (76.0, 841.8, 235.3×20.0) 16.0/500 — not found in Flutter | **UNEXPLAINED** |
| `−₹799` | missing | spec (323.3, 850.5, 49.7×24.0) 16.0/600 — not found in Flutter | **UNEXPLAINED** |
| `Activity` | metric | pos spec=(125.1,783.3) flutter=(124.0,798.0); size spec=(48.2×19.5) flutter=(50.2×16.0) | **UNEXPLAINED** |

## `light_06_more`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `More` | metric | pos spec=(20.0,54.0) flutter=(20.0,20.0); size spec=(353.0×56.0) flutter=(353.0×40.0) | **UNEXPLAINED** |
| `A` | missing | spec (20.0, 130.0, 52.0×52.0) 21.84/500 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Aarav` | missing | spec (84.0, 132.8, 151.4×27.0) 18.0/600 — not found in Flutter | Missing roadmap feature: user profile name arrives in Phase 6 (shows "You") |
| `Stored only on this phone` | metric | pos spec=(84.0,159.8) flutter=(100.0,123.0); size spec=(151.4×19.5) flutter=(157.6×18.0); color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Manage` | missing | spec (20.0, 218.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Review inbox` | missing | spec (68.0, 261.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Categories` | metric | pos spec=(68.0,317.0) flutter=(68.0,279.5); size spec=(259.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#1D1D1F flutter=#62666D | **UNEXPLAINED** |
| `Accounts` | metric | pos spec=(68.0,373.5) flutter=(68.0,336.0); size spec=(259.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#1D1D1F flutter=#62666D | **UNEXPLAINED** |
| `Privacy & data` | missing | spec (20.0, 437.5, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `App lock` | metric | pos spec=(68.0,480.5) flutter=(68.0,392.5); size spec=(225.0×24.0) flutter=(140.5×22.0); weight spec=400 flutter=500; color spec=#1D1D1F flutter=#62666D | **UNEXPLAINED** |
| `Dark mode` | missing | spec (68.0, 536.5, 225.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Export my data` | missing | spec (68.0, 593.0, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `About` | missing | spec (20.0, 657.0, 353.0×19.5) 13.0/500 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Replay introduction` | missing | spec (68.0, 700.5, 259.0×24.0) 16.0/400 — not found in Flutter | Roadmap / honest-UI deviation: More shows only real implemented preferences + honest "Coming soon" rows (no fake toasts/actions) |
| `Koshya 1.0 · Private, local-first` | missing | spec (20.0, 764.5, 353.0×19.5) 13.0/400 — not found in Flutter | Copy matches shipped footer "Koshya · Private, local-first" |
| `More` | metric | pos spec=(238.3,783.3) flutter=(238.4,798.0); size spec=(31.8×19.5) flutter=(32.8×16.0) | **UNEXPLAINED** |

## `light_07_add_sheet_B`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.4×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,203.1); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.3×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.3,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.1,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(21.0,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(158.1,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Transport` | metric | pos spec=(265.3,671.3) flutter=(204.7,702.1); size spec=(99.2×44.0) flutter=(58.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Shopping` | metric | pos spec=(372.5,671.3) flutter=(57.0,758.1); size spec=(99.0×44.0) flutter=(58.8×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#FFFFFF flutter=#62666D | **UNEXPLAINED** |

## `light_07_add_sheet_C`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.4×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,203.1); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.3×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.3,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.1,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Needs category` | metric | pos spec=(21.0,671.3) flutter=(84.1,666.1); size spec=(144.8×44.0) flutter=(92.1×16.0); fontSize spec=15.0 flutter=12.0; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(173.8,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(310.9,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `You can categorise this later` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#FFFFFF flutter=#62666D | **UNEXPLAINED** |

## `light_08_add_sheet_amount`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,86.1); size spec=(153.4×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,152.1); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,152.1); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `450` | metric | pos spec=(21.0,235.3) flutter=(136.2,203.1); size spec=(351.0×72.0) flutter=(120.6×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,283.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,343.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,403.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,463.1); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,463.1); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,530.1); size spec=(95.3×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.3,523.3) flutter=(155.1,530.1); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.1,523.3) flutter=(248.5,530.1); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Needs category` | metric | pos spec=(21.0,671.3) flutter=(84.1,666.1); size spec=(144.8×44.0) flutter=(92.1×16.0); fontSize spec=15.0 flutter=12.0; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Food & Dining` | metric | pos spec=(173.8,671.3) flutter=(57.0,702.1); size spec=(129.1×44.0) flutter=(85.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Groceries` | metric | pos spec=(310.9,671.3) flutter=(177.8,758.1); size spec=(99.2×44.0) flutter=(58.7×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `You can categorise this later` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,799.0); size spec=(351.0×52.0) flutter=(37.9×22.0) | **UNEXPLAINED** |

## `light_07_add_sheet_A`
| Text | Type | Diff | Reason |
|---|---|---|---|
| `Add transaction` | metric | pos spec=(21.0,142.3) flutter=(20.0,103.0); size spec=(153.4×30.0) flutter=(297.0×26.0) | **UNEXPLAINED** |
| `Spent` | metric | pos spec=(25.0,195.3) flutter=(83.4,169.0); size spec=(114.3×36.0) flutter=(40.6×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Received` | metric | pos spec=(139.3,195.3) flutter=(246.8,169.0); size spec=(114.3×36.0) flutter=(62.8×22.0); fontSize spec=14.0 flutter=15.0; weight spec=500 flutter=400; color spec=#6E6E73 flutter=#62666D | **UNEXPLAINED** |
| `Transfer` | missing | spec (253.7, 195.3, 114.3×36.0) 14.0/500 — not found in Flutter | Roadmap feature deferred: Transfer mode arrives in Phase 4 |
| `0` | metric | pos spec=(21.0,235.3) flutter=(165.4,220.0); size spec=(351.0×72.0) flutter=(62.1×56.0) | **UNEXPLAINED** |
| `1` | metric | pos spec=(21.0,307.3) flutter=(69.3,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `2` | metric | pos spec=(142.0,307.3) flutter=(189.6,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `3` | metric | pos spec=(263.0,307.3) flutter=(310.0,300.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `4` | metric | pos spec=(21.0,359.3) flutter=(69.3,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `5` | metric | pos spec=(142.0,359.3) flutter=(189.6,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `6` | metric | pos spec=(263.0,359.3) flutter=(310.0,360.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `7` | metric | pos spec=(21.0,411.3) flutter=(69.3,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `8` | metric | pos spec=(142.0,411.3) flutter=(189.6,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `9` | metric | pos spec=(263.0,411.3) flutter=(310.0,420.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `.` | metric | pos spec=(21.0,463.3) flutter=(73.7,480.0); size spec=(109.0×48.0) flutter=(4.9×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `0` | metric | pos spec=(142.0,463.3) flutter=(189.6,480.0); size spec=(109.0×48.0) flutter=(13.7×28.0); fontSize spec=24.0 flutter=22.0 | **UNEXPLAINED** |
| `Today` | metric | pos spec=(21.0,523.3) flutter=(57.0,547.0); size spec=(95.3×44.0) flutter=(36.1×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400 | **UNEXPLAINED** |
| `Cash` | metric | pos spec=(124.3,523.3) flutter=(155.1,547.0); size spec=(67.8×44.0) flutter=(31.4×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400; color spec=#1D1D1F flutter=#FFFFFF | **UNEXPLAINED** |
| `UPI` | metric | pos spec=(200.1,523.3) flutter=(248.5,547.0); size spec=(56.4×44.0) flutter=(21.6×18.0); fontSize spec=15.0 flutter=13.0; weight spec=500 flutter=400; color spec=#FFFFFF flutter=#1D1D1F | **UNEXPLAINED** |
| `CATEGORY` | missing | spec (21.0, 647.3, 351.0×16.0) 12.0/500 — not found in Flutter | **UNEXPLAINED** |
| `All categories` | missing | spec (21.0, 671.3, 128.0×44.0) 15.0/500 — not found in Flutter | **UNEXPLAINED** |
| `New` | missing | spec (157.0, 671.3, 85.7×44.0) 15.0/500 — not found in Flutter | **UNEXPLAINED** |
| `Categories appear as you add expenses` | missing | spec (21.0, 723.3, 351.0×19.5) 13.0/400 — not found in Flutter | **UNEXPLAINED** |
| `Save` | metric | pos spec=(21.0,765.0) flutter=(177.5,779.0); size spec=(351.0×52.0) flutter=(37.9×22.0); color spec=#FFFFFF flutter=#62666D | **UNEXPLAINED** |

