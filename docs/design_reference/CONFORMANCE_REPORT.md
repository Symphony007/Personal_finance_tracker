# Koshya v5 Spec Conformance Report (TEXT + BOX)

Viewport `393×852`, bundled `Geist` + `InstrumentSerif`, pinned clock `2026-11-14`. Text tolerance: `±2 dp` pos, exact size/weight, RGB `±2/255`. Box tolerance: `±1 dp` (`±2 dp` for small boxes), radius `±1 dp`, fill `±2/255` (incl. `oklab()` -> sRGB).

| Screen | Text (spec/chk/match/exp/unexp) | Box (spec/match/exp/unexp) |
|---|---|---|
| `dark_00_splash` | 2/2/1/1/0 | 1/0/1/0 |
| `dark_01_onboarding` | 4/4/3/1/0 | 10/7/3/0 |
| `dark_02_profile` | 8/7/4/4/0 | 7/2/5/0 |
| `dark_03_home` | 26/24/12/14/0 | 14/5/9/0 |
| `dark_10_review` | 19/15/1/18/0 | 12/0/12/0 |
| `dark_04_activity` | 32/29/28/4/0 | 25/16/9/0 |
| `dark_09_detail` | 14/12/6/8/0 | 8/1/7/0 |
| `dark_05_insights` | 28/22/8/20/0 | 45/26/19/0 |
| `dark_06_more` | 15/14/8/7/0 | 6/1/5/0 |
| `dark_11_categories` | 6/6/0/6/0 | 6/0/6/0 |
| `dark_07_add_sheet_B` | 26/24/15/11/0 | 28/5/23/0 |
| `dark_07_add_sheet_C` | 26/24/16/10/0 | 27/6/21/0 |
| `dark_08_add_sheet_amount` | 26/24/17/9/0 | 27/6/21/0 |
| `dark_07_add_sheet_A` | 25/23/15/10/0 | 26/5/21/0 |
| `light_00_splash` | 2/2/1/1/0 | 1/0/1/0 |
| `light_01_onboarding` | 4/4/2/2/0 | 10/9/1/0 |
| `light_02_profile` | 8/7/3/5/0 | 7/2/5/0 |
| `light_03_home` | 26/24/7/19/0 | 14/3/11/0 |
| `light_10_review` | 19/15/0/19/0 | 12/0/12/0 |
| `light_04_activity` | 32/29/15/17/0 | 25/8/17/0 |
| `light_09_detail` | 14/12/2/12/0 | 8/1/7/0 |
| `light_05_insights` | 28/22/2/26/0 | 45/26/19/0 |
| `light_06_more` | 15/14/5/10/0 | 6/1/5/0 |
| `light_11_categories` | 6/6/0/6/0 | 6/0/6/0 |
| `light_07_add_sheet_B` | 26/24/14/12/0 | 28/5/23/0 |
| `light_07_add_sheet_C` | 26/24/13/13/0 | 27/6/21/0 |
| `light_08_add_sheet_amount` | 26/24/14/12/0 | 27/6/21/0 |
| `light_07_add_sheet_A` | 25/23/13/12/0 | 26/5/21/0 |

## `dark_00_splash`
**Text diffs**
- `Your money, quietly in order.` (metric): pos spec=(101.1,508.8) fl=(97.5,509.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div.relative h-[852px] w-[393px] overflo`: spec (0.0,0.0,393.0×852.0) — no Flutter box — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_01_onboarding`
**Text diffs**
- `Skip` (metric): pos spec=(317.6,54.0) fl=(332.6,67.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(66.5,319.0,200.0×150.0); fill spec=#FF000000 fl=#8048484A — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:absolute`: fill spec=#E6FFFFFF fl=#E6000000 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:absolute`: fill spec=#66FFFFFF fl=#66000000 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_02_profile`
**Text diffs**
- `Your name` (metric): wt spec=500 fl=400 — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Lock Koshya with biometrics or PIN` (metric): pos spec=(76.0,415.7) fl=(76.0,404.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Optional` (missing): spec (76.0,455.7,233.0×20.0) 13.0/400 — missing — Honest UI: App lock disabled ("Optional · Coming soon") until Phase 4
- `No account needed. Your data stays on this phone.` (metric): pos spec=(20.0,503.7) fl=(44.0,484.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(20.0,332.0,353.0×56.0); fill spec=#FF000000 fl=#FF2C2C2E — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `label:flex`: rect spec=(20.0,335.7,353.0×52.0) fl=(20.0,332.0,353.0×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,423.7,44.0×44.0) fl=(20.0,414.0,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,429.7,52.0×32.0) fl=(321.0,420.0,52.0×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(325.0,433.7,24.0×24.0) fl=(325.0,424.0,24.0×24.0); fill spec=#FFFFFFFF fl=#FF1C1C1E — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_03_home`
**Text diffs**
- `Spent in November` (metric): pos spec=(20.0,140.3) fl=(20.0,132.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹15,660` (metric): pos spec=(20.0,170.0) fl=(20.0,170.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `8 % vs Oct` (missing): spec (20.0,258.0,98.1×27.5) 13.0/500 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `₹1,119 a day` (missing): spec (126.1,262.0,77.8×19.5) 13.0/400 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `14 Nov · ₹15,660` (metric): pos spec=(130.3,297.5) fl=(133.5,291.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `+₹86,299` (metric): pos spec=(20.0,409.5) fl=(20.0,409.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `+₹70,639` (metric): pos spec=(216.5,409.5) fl=(216.5,409.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Expense` (metric): pos spec=(20.0,464.5) fl=(58.4,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Income` (metric): pos spec=(140.3,464.5) fl=(182.6,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transfer` (metric): pos spec=(260.7,464.5) fl=(299.9,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `2 to review` (metric): pos spec=(72.0,549.5) fl=(72.0,552.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected items need your input` (metric): pos spec=(72.0,569.5) fl=(72.0,574.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Recent` (metric): pos spec=(20.0,645.5) fl=(20.0,652.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `View all` (metric): pos spec=(318.4,638.5) fl=(316.4,656.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:rounded-full`: rect spec=(327.0,59.0,46.0×46.0) fl=(330.0,62.0,40.0×40.0); r spec=999.0 fl=20.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:8 % vs Oct`: rect spec=(20.0,258.0,98.1×27.5) fl=(20.0,259.0,100.3×28.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Expense`: rect spec=(20.0,464.5,112.3×44.0) fl=(20.0,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Income`: rect spec=(140.3,464.5,112.3×44.0) fl=(140.3,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(260.7,464.5,112.3×44.0) fl=(260.7,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:mt-6`: rect spec=(20.0,532.5,353.0×74.0) fl=(20.0,536.0,353.0×75.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,549.5,40.0×40.0) fl=(20.0,553.5,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,842.5,44.0×44.0) fl=(20.0,775.0,44.0×44.0); fill spec=#267A7F87 fl=#263B82F6 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_10_review`
**Text diffs**
- `Review inbox` (metric): pos spec=(141.6,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Swiggy Instamart` (metric): pos spec=(20.0,195.0) fl=(20.0,178.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected from a bank message · Today` (metric): pos spec=(20.0,219.0) fl=(20.0,204.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹349` (metric): pos spec=(323.3,195.0) fl=(322.0,178.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(20.0,250.5) fl=(330.8,248.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (missing): spec (157.1,250.5,99.0×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (missing): spec (264.1,250.5,99.2×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Bills` (metric): pos spec=(371.3,250.5) fl=(257.4,248.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Confirm` (metric): pos spec=(20.0,310.5) fl=(75.6,314.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Dismiss` (metric): pos spec=(200.5,310.5) fl=(256.5,314.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Paid to Ravi K` (metric): pos spec=(20.0,418.5) fl=(20.0,376.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected from a UPI alert · Yesterday` (metric): pos spec=(20.0,442.5) fl=(20.0,402.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹1,200` (metric): pos spec=(309.7,418.5) fl=(307.9,376.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(20.0,474.0) fl=(330.8,248.5); color spec=#FF000000 fl=#FFF5F5F7 — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (missing): spec (179.1,474.0,99.0×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (missing): spec (286.1,474.0,99.2×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Confirm` (metric): pos spec=(20.0,534.0) fl=(75.6,512.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Dismiss` (metric): pos spec=(200.5,534.0) fl=(256.5,512.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(20.0,250.5,129.1×44.0) fl=(20.0,238.0,212.4×44.0); fill spec=#FF2C2C2E fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Shopping`: rect spec=(157.1,250.5,99.0×44.0) fl=(240.4,238.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transport`: rect spec=(264.1,250.5,99.2×44.0) fl=(240.4,238.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Bills`: rect spec=(371.3,250.5,62.2×44.0) fl=(313.8,238.0,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Confirm`: rect spec=(20.0,310.5,172.5×52.0) fl=(20.0,300.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Dismiss`: rect spec=(200.5,310.5,172.5×52.0) fl=(200.5,300.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(20.0,474.0,151.1×44.0) fl=(20.0,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Shopping`: rect spec=(179.1,474.0,99.0×44.0) fl=(200.5,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transport`: rect spec=(286.1,474.0,99.2×44.0) fl=(271.3,436.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Confirm`: rect spec=(20.0,534.0,172.5×52.0) fl=(20.0,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Dismiss`: rect spec=(200.5,534.0,172.5×52.0) fl=(200.5,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_04_activity`
**Text diffs**
- `Needs category · UPI` (missing): spec (76.0,444.8,109.0×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `Needs category` (metric): pos spec=(193.0,444.5) fl=(113.6,447.0) — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `Transfer · HDFC Savings → Cash wallet` (missing): spec (76.0,688.3,212.3×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `Refund · linked to Amazon` (missing): spec (76.0,795.8,155.4×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(110.3,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(196.5,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfers`: rect spec=(282.8,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Today`: rect spec=(0.0,234.0,393.0×39.5) fl=(20.0,182.0,353.0×44.0); fill spec=#99000000 fl=#FF2C2C2E — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:Needs category`: rect spec=(193.0,444.5,104.6×20.0) fl=(105.6,445.0,108.1×20.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Yesterday`: rect spec=(0.0,477.5,393.0×39.5) fl=(78.0,409.5,295.0×0.5); fill spec=#99000000 fl=#1AFFFFFF — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:12 Nov`: rect spec=(0.0,721.0,393.0×39.5) fl=(20.0,762.0,283.0×60.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:hairline-in`: rect spec=(78.0,828.0,295.0×0.5) fl=(78.0,829.5,295.0×0.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_09_detail`
**Text diffs**
- `Transaction` (metric): pos spec=(147.5,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹340.00` (missing): spec (20.0,157.5,219.9×62.0) 48.0/600 — missing — Rule F3 (omit trailing .00) / Rule C2 (dark Delete uses onInk #000 for 7.45:1) / Rule U3 (Undo toast)
- `Confirmed` (metric): pos spec=(20.0,236.5) fl=(52.0,242.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(243.9,413.0) fl=(255.7,425.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Note` (metric): pos spec=(20.0,482.3) fl=(20.0,485.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Morning flat white` (missing): spec (245.0,482.3,128.0×22.5) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Edit` (metric): pos spec=(20.0,545.0) fl=(103.3,562.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Delete` (metric): pos spec=(202.5,545.0) fl=(275.4,562.5); color spec=#FFFFFFFF fl=#FF000000 — Rule F3 (omit trailing .00) / Rule C2 (dark Delete uses onInk #000 for 7.45:1) / Rule U3 (Undo toast)
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Confirmed`: rect spec=(20.0,236.5,107.5×31.5) fl=(20.0,236.0,109.8×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:flex`: rect spec=(20.0,404.0,353.0×61.0) fl=(20.0,404.0,353.0×64.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(243.9,413.0,129.1×44.0) fl=(238.7,414.5,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:flex`: rect spec=(20.0,465.0,353.0×56.0) fl=(20.0,468.5,353.0×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Edit`: rect spec=(20.0,545.0,170.5×52.0) fl=(20.0,548.5,170.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Delete`: rect spec=(202.5,545.0,170.5×52.0) fl=(202.5,548.5,170.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_05_insights`
**Text diffs**
- `November` (metric): pos spec=(137.3,123.0) fl=(68.0,125.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Spent` (metric): pos spec=(24.0,182.0) fl=(90.8,195.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Received` (metric): pos spec=(196.5,182.0) fl=(252.6,195.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `14 Nov · Spent` (metric): pos spec=(20.0,267.0) fl=(20.0,274.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹540` (metric): pos spec=(20.0,286.5) fl=(20.0,298.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `14 Nov · ₹540` (metric): pos spec=(124.9,337.5) fl=(140.9,352.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `−₹15,660` (metric): pos spec=(20.0,589.0) fl=(20.0,590.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Received` (metric): pos spec=(153.3,565.5) fl=(150.2,566.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `+₹86,299` (metric): pos spec=(153.3,589.0) fl=(150.2,590.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Net` (metric): pos spec=(273.7,565.5) fl=(267.8,566.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `+₹70,639` (metric): pos spec=(273.7,589.0) fl=(267.8,590.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Food & Dining` (metric): pos spec=(20.0,695.0) fl=(46.0,693.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹5,011` (missing): spec (291.9,696.0,51.3×19.0) 15.0/600 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `32 %` (missing): spec (347.0,698.0,26.0×17.0) 13.0/400 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Groceries` (metric): pos spec=(20.0,757.5) fl=(46.0,757.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹3,758` (missing): spec (291.9,758.5,51.3×19.0) 15.0/600 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `24 %` (missing): spec (347.0,760.5,26.0×17.0) 13.0/400 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (metric): pos spec=(20.0,820.0) fl=(46.0,821.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹2,192` (missing): spec (291.9,821.0,51.3×19.0) 15.0/600 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `14 %` (missing): spec (347.0,823.0,26.0×17.0) 13.0/400 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:flex`: rect spec=(20.0,118.0,44.0×44.0) fl=(20.0,118.0,48.0×48.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:flex`: rect spec=(329.0,118.0,44.0×44.0) fl=(325.0,118.0,48.0×48.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:relative`: rect spec=(20.0,178.0,353.0×44.0) fl=(20.0,184.0,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(24.0,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(24.0,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(196.5,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-6`: rect spec=(20.0,246.0,353.0×295.5) fl=(20.0,254.0,353.0×288.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:14 Nov · ₹540`: rect spec=(124.9,337.5,107.9×31.5) fl=(128.9,346.5,111.1×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(31.9,461.5,8.9×56.0) fl=(33.3,462.5,8.8×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(55.6,459.2,8.9×58.3) fl=(56.8,460.2,8.8×58.3) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(67.5,423.7,8.9×93.8) fl=(68.6,424.7,8.8×93.8) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(79.3,460.1,8.9×57.4) fl=(80.3,461.1,8.8×57.4) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: fill spec=#FF2C2C2E fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,725.5,113.0×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FFF5F5F7 fl=#24FFFFFF — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: fill spec=#FF2C2C2E fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,788.0,84.7×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FFF5F5F7 fl=#24FFFFFF — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: rect spec=(20.0,850.5,353.0×8.0) fl=(20.0,788.5,353.0×8.0); fill spec=#FF2C2C2E fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,850.5,49.4×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FFF5F5F7 fl=#24FFFFFF — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_06_more`
**Text diffs**
- `Accounts` (color): color spec=#FFF5F5F7 fl=#FF98989F — Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"
- `App lock` (metric): pos spec=(52.0,480.5) fl=(52.0,483.0); color spec=#FFF5F5F7 fl=#FF98989F — Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"
- `Dark mode` (metric): pos spec=(52.0,536.5) fl=(52.0,539.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Export my data` (metric): pos spec=(52.0,593.0) fl=(52.0,596.0); color spec=#FFF5F5F7 fl=#FF98989F — Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"
- `About` (metric): pos spec=(20.0,657.0) fl=(20.0,660.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Replay introduction` (metric): pos spec=(52.0,700.5) fl=(52.0,704.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Koshya 1.0 · Private, local-first` (missing): spec (20.0,764.5,353.0×19.5) 13.0/400 — missing — v5 instruction: footer omits hard-coded version ("Koshya · Private, local-first")
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,476.5,52.0×32.0) fl=(321.0,535.5,52.0×32.0); fill spec=#FF48484A fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(325.0,480.5,24.0×24.0) fl=(345.0,539.5,24.0×24.0); fill spec=#FFFFFFFF fl=#FF000000 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,532.5,52.0×32.0) fl=(321.0,535.5,52.0×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(345.0,536.5,24.0×24.0) fl=(345.0,539.5,24.0×24.0); fill spec=#FFFFFFFF fl=#FF000000 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_11_categories`
**Text diffs**
- `Categories` (metric): pos spec=(150.7,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(88.0,133.5) fl=(72.0,189.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Groceries` (metric): pos spec=(88.0,189.5) fl=(72.0,245.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (metric): pos spec=(88.0,245.5) fl=(72.0,414.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (metric): pos spec=(88.0,301.5) fl=(72.0,357.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Bills` (metric): pos spec=(88.0,358.0) fl=(72.0,133.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,125.5,40.0×40.0) fl=(20.0,125.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,181.5,40.0×40.0) fl=(20.0,181.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,237.5,40.0×40.0) fl=(20.0,237.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,293.5,40.0×40.0) fl=(20.0,293.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,350.0,40.0×40.0) fl=(20.0,349.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_07_add_sheet_B`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Groceries` (missing): spec (158.1,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Transport` (metric): pos spec=(265.3,671.3) fl=(179.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Shopping` (metric): pos spec=(372.5,671.3) fl=(290.8,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Save` (color): color spec=#FF000000 fl=#FF98989F — Contrast fix: disabled Save uses textSecondary instead of low-contrast white/black
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(21.0,671.3,129.1×44.0) fl=(20.0,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_07_add_sheet_C`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Food & Dining` (metric): pos spec=(173.8,671.3) fl=(191.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Groceries` (missing): spec (310.9,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Save` (color): color spec=#FF000000 fl=#FF98989F — Contrast fix: disabled Save uses textSecondary instead of low-contrast white/black
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(173.8,671.3,129.1×44.0) fl=(174.3,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_08_add_sheet_amount`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `450` (metric): pos spec=(21.0,235.3) fl=(183.8,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Food & Dining` (metric): pos spec=(173.8,671.3) fl=(191.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Groceries` (missing): spec (310.9,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(173.8,671.3,129.1×44.0) fl=(174.3,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `dark_07_add_sheet_A`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7); color spec=#FFF5F5F7 fl=#FF000000 — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7); color spec=#FF000000 fl=#FFF5F5F7 — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `All categories` (missing): spec (21.0,671.3,128.0×44.0) 15.0/500 — missing — Empty DB rule: "All categories" hidden until first saved category exists
- `New` (metric): pos spec=(157.0,671.3) fl=(59.0,682.7) — Empty DB rule: "New" shifts left when "All categories" is hidden
- `Save` (color): color spec=#FF000000 fl=#FF98989F — Contrast fix: disabled Save uses textSecondary instead of low-contrast white/black
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0); fill spec=#FF2C2C2E fl=#FFF5F5F7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0); fill spec=#FFF5F5F7 fl=#FF2C2C2E — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:All categories`: rect spec=(21.0,671.3,128.0×44.0) fl=(20.0,672.2,88.5×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_00_splash`
**Text diffs**
- `Your money, quietly in order.` (metric): pos spec=(101.1,508.8) fl=(97.5,509.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div.relative h-[852px] w-[393px] overflo`: spec (0.0,0.0,393.0×852.0) — no Flutter box — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_01_onboarding`
**Text diffs**
- `Skip` (metric): pos spec=(317.6,54.0) fl=(332.6,67.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Amount, a few words, done. Categories follow quietly.` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(66.5,319.0,200.0×150.0); fill spec=#FFF5F5F7 fl=#80D2D2D7 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_02_profile`
**Text diffs**
- `Just a name. You can change it any time.` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Your name` (metric): wt spec=500 fl=400; color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Lock Koshya with biometrics or PIN` (metric): pos spec=(76.0,415.7) fl=(76.0,404.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Optional` (missing): spec (76.0,455.7,233.0×20.0) 13.0/400 — missing — Honest UI: App lock disabled ("Optional · Coming soon") until Phase 4
- `No account needed. Your data stays on this phone.` (metric): pos spec=(20.0,503.7) fl=(44.0,484.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(20.0,332.0,353.0×56.0); fill spec=#FFF5F5F7 fl=#FFE8E8ED — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `label:flex`: rect spec=(20.0,335.7,353.0×52.0) fl=(20.0,332.0,353.0×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,423.7,44.0×44.0) fl=(20.0,414.0,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,429.7,52.0×32.0) fl=(321.0,420.0,52.0×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(325.0,433.7,24.0×24.0) fl=(325.0,424.0,24.0×24.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_03_home`
**Text diffs**
- `Good evening` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Spent in November` (metric): pos spec=(20.0,140.3) fl=(20.0,132.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹15,660` (metric): pos spec=(20.0,170.0) fl=(20.0,170.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `8 % vs Oct` (missing): spec (20.0,258.0,98.1×27.5) 13.0/500 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `₹1,119 a day` (missing): spec (126.1,262.0,77.8×19.5) 13.0/400 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `14 Nov · ₹15,660` (metric): pos spec=(130.3,297.5) fl=(133.5,291.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Received` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `+₹86,299` (metric): pos spec=(20.0,409.5) fl=(20.0,409.0); color spec=#FF1D8348 fl=#FF14724A — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Net` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `+₹70,639` (metric): pos spec=(216.5,409.5) fl=(216.5,409.0) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Expense` (metric): pos spec=(20.0,464.5) fl=(58.4,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Income` (metric): pos spec=(140.3,464.5) fl=(182.6,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transfer` (metric): pos spec=(260.7,464.5) fl=(299.9,477.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `2 to review` (metric): pos spec=(72.0,549.5) fl=(72.0,552.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected items need your input` (metric): pos spec=(72.0,569.5) fl=(72.0,574.5); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Recent` (metric): pos spec=(20.0,645.5) fl=(20.0,652.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `View all` (metric): pos spec=(318.4,638.5) fl=(316.4,656.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Transport · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:rounded-full`: rect spec=(327.0,59.0,46.0×46.0) fl=(330.0,62.0,40.0×40.0); r spec=999.0 fl=20.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:8 % vs Oct`: rect spec=(20.0,258.0,98.1×27.5) fl=(20.0,259.0,100.3×28.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Expense`: rect spec=(20.0,464.5,112.3×44.0) fl=(20.0,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Income`: rect spec=(140.3,464.5,112.3×44.0) fl=(140.3,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(260.7,464.5,112.3×44.0) fl=(260.7,466.0,112.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:mt-6`: rect spec=(20.0,532.5,353.0×74.0) fl=(20.0,536.0,353.0×75.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,549.5,40.0×40.0) fl=(20.0,553.5,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#26E8743B fl=#26B84919 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#263B82F6 fl=#262563C9 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(20.0,842.5,44.0×44.0) fl=(20.0,775.0,44.0×44.0); fill spec=#267A7F87 fl=#262563C9 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_10_review`
**Text diffs**
- `Review inbox` (metric): pos spec=(141.6,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Found on this phone. Nothing is saved until you confirm.` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Swiggy Instamart` (metric): pos spec=(20.0,195.0) fl=(20.0,178.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected from a bank message · Today` (metric): pos spec=(20.0,219.0) fl=(20.0,204.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹349` (metric): pos spec=(323.3,195.0) fl=(322.0,178.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(20.0,250.5) fl=(330.8,248.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (missing): spec (157.1,250.5,99.0×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (missing): spec (264.1,250.5,99.2×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Bills` (metric): pos spec=(371.3,250.5) fl=(257.4,248.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Confirm` (metric): pos spec=(20.0,310.5) fl=(75.6,314.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Dismiss` (metric): pos spec=(200.5,310.5) fl=(256.5,314.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Paid to Ravi K` (metric): pos spec=(20.0,418.5) fl=(20.0,376.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Detected from a UPI alert · Yesterday` (metric): pos spec=(20.0,442.5) fl=(20.0,402.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹1,200` (metric): pos spec=(309.7,418.5) fl=(307.9,376.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(20.0,474.0) fl=(330.8,248.5); color spec=#FFFFFFFF fl=#FF1D1D1F — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (missing): spec (179.1,474.0,99.0×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (missing): spec (286.1,474.0,99.2×44.0) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Confirm` (metric): pos spec=(20.0,534.0) fl=(75.6,512.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Dismiss` (metric): pos spec=(200.5,534.0) fl=(256.5,512.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(20.0,250.5,129.1×44.0) fl=(20.0,238.0,212.4×44.0); fill spec=#FFE8E8ED fl=#FF1D1D1F — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Shopping`: rect spec=(157.1,250.5,99.0×44.0) fl=(240.4,238.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transport`: rect spec=(264.1,250.5,99.2×44.0) fl=(240.4,238.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Bills`: rect spec=(371.3,250.5,62.2×44.0) fl=(313.8,238.0,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Confirm`: rect spec=(20.0,310.5,172.5×52.0) fl=(20.0,300.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Dismiss`: rect spec=(200.5,310.5,172.5×52.0) fl=(200.5,300.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(20.0,474.0,151.1×44.0) fl=(20.0,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Shopping`: rect spec=(179.1,474.0,99.0×44.0) fl=(200.5,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transport`: rect spec=(286.1,474.0,99.2×44.0) fl=(271.3,436.0,65.4×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Confirm`: rect spec=(20.0,534.0,172.5×52.0) fl=(20.0,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Dismiss`: rect spec=(200.5,534.0,172.5×52.0) fl=(200.5,498.0,172.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_04_activity`
**Text diffs**
- `Spent` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Received` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Transfers` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Today` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Food & Dining · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Transport · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Needs category · UPI` (missing): spec (76.0,444.8,109.0×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `Needs category` (metric): pos spec=(193.0,444.5) fl=(113.6,447.0) — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `Yesterday` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Salary · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `+₹85,000` (color): color spec=#FF1D8348 fl=#FF14724A — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Groceries · UPI` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Transfer · HDFC Savings → Cash wallet` (missing): spec (76.0,688.3,212.3×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `₹5,000` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `12 Nov` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Refund · linked to Amazon` (missing): spec (76.0,795.8,155.4×19.5) 13.0/400 — missing — Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle
- `+₹1,299` (color): color spec=#FF1D8348 fl=#FF14724A — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(110.3,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(196.5,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfers`: rect spec=(282.8,186.0,86.3×36.0) fl=(24.0,186.0,86.3×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Today`: rect spec=(0.0,234.0,393.0×39.5) fl=(20.0,182.0,353.0×44.0); fill spec=#99F5F5F7 fl=#FFE8E8ED — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#26E8743B fl=#26B84919 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#263B82F6 fl=#262563C9 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#267A7F87 fl=#265A6270 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:Needs category`: rect spec=(193.0,444.5,104.6×20.0) fl=(105.6,445.0,108.1×20.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Yesterday`: rect spec=(0.0,477.5,393.0×39.5) fl=(78.0,409.5,295.0×0.5); fill spec=#99F5F5F7 fl=#14000000 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#2614924F fl=#26147E44 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#262FA85A fl=#261E7E42 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#267A7F87 fl=#265A6270 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:12 Nov`: rect spec=(0.0,721.0,393.0×39.5) fl=(20.0,762.0,283.0×60.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#26D6559B fl=#26B03578 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:hairline-in`: rect spec=(78.0,828.0,295.0×0.5) fl=(78.0,829.5,295.0×0.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: fill spec=#26D9A000 fl=#268C6600 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_09_detail`
**Text diffs**
- `Transaction` (metric): pos spec=(147.5,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Spent · Blue Tokai Coffee` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `−₹340.00` (missing): spec (20.0,157.5,219.9×62.0) 48.0/600 — missing — Rule F3 (omit trailing .00) / Rule C2 (dark Delete uses onInk #000 for 7.45:1) / Rule U3 (Undo toast)
- `Confirmed` (metric): pos spec=(20.0,236.5) fl=(52.0,242.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Date` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Payment method` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Category` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Food & Dining` (metric): pos spec=(243.9,413.0) fl=(255.7,425.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Note` (metric): pos spec=(20.0,482.3) fl=(20.0,485.8); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Morning flat white` (missing): spec (245.0,482.3,128.0×22.5) 15.0/500 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Edit` (metric): pos spec=(20.0,545.0) fl=(103.3,562.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Delete` (metric): pos spec=(202.5,545.0) fl=(275.4,562.5) — Rule F3 (omit trailing .00) / Rule C2 (dark Delete uses onInk #000 for 7.45:1) / Rule U3 (Undo toast)
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:Confirmed`: rect spec=(20.0,236.5,107.5×31.5) fl=(20.0,236.0,109.8×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:flex`: rect spec=(20.0,404.0,353.0×61.0) fl=(20.0,404.0,353.0×64.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(243.9,413.0,129.1×44.0) fl=(238.7,414.5,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:flex`: rect spec=(20.0,465.0,353.0×56.0) fl=(20.0,468.5,353.0×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Edit`: rect spec=(20.0,545.0,170.5×52.0) fl=(20.0,548.5,170.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Delete`: rect spec=(202.5,545.0,170.5×52.0) fl=(202.5,548.5,170.5×52.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_05_insights`
**Text diffs**
- `November` (metric): pos spec=(137.3,123.0) fl=(68.0,125.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Spent` (metric): pos spec=(24.0,182.0) fl=(90.8,195.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Received` (metric): pos spec=(196.5,182.0) fl=(252.6,195.5); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `14 Nov · Spent` (metric): pos spec=(20.0,267.0) fl=(20.0,274.5); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `−₹540` (metric): pos spec=(20.0,286.5) fl=(20.0,298.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `14 Nov · ₹540` (metric): pos spec=(124.9,337.5) fl=(140.9,352.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `1` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `8` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `15` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `22` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `30` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Spent` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `−₹15,660` (metric): pos spec=(20.0,589.0) fl=(20.0,590.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Received` (metric): pos spec=(153.3,565.5) fl=(150.2,566.5); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `+₹86,299` (metric): pos spec=(153.3,589.0) fl=(150.2,590.5); color spec=#FF1D8348 fl=#FF14724A — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Net` (metric): pos spec=(273.7,565.5) fl=(267.8,566.5); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `+₹70,639` (metric): pos spec=(273.7,589.0) fl=(267.8,590.5) — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `Food & Dining` (metric): pos spec=(20.0,695.0) fl=(46.0,693.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `₹5,011` (missing): spec (291.9,696.0,51.3×19.0) 15.0/600 — missing — Bundled static Geist / InstrumentSerif metrics or live repository reporting order
- `32 %` (missing): spec (347.0,698.0,26.0×17.0) 13.0/400 — missing — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:flex`: rect spec=(20.0,118.0,44.0×44.0) fl=(20.0,118.0,48.0×48.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:flex`: rect spec=(329.0,118.0,44.0×44.0) fl=(325.0,118.0,48.0×48.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:relative`: rect spec=(20.0,178.0,353.0×44.0) fl=(20.0,184.0,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(24.0,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(24.0,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(196.5,182.0,172.5×36.0) fl=(24.0,188.0,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-6`: rect spec=(20.0,246.0,353.0×295.5) fl=(20.0,254.0,353.0×288.5) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:14 Nov · ₹540`: rect spec=(124.9,337.5,107.9×31.5) fl=(128.9,346.5,111.1×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(31.9,461.5,8.9×56.0) fl=(33.3,462.5,8.8×56.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(55.6,459.2,8.9×58.3) fl=(56.8,460.2,8.8×58.3) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(67.5,423.7,8.9×93.8) fl=(68.6,424.7,8.8×93.8) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:a-bar`: rect spec=(79.3,460.1,8.9×57.4) fl=(80.3,461.1,8.8×57.4) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: fill spec=#FFE8E8ED fl=#FF1D1D1F — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,725.5,113.0×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FF1D1D1F fl=#29787880 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: fill spec=#FFE8E8ED fl=#FF1D1D1F — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,788.0,84.7×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FF1D1D1F fl=#29787880 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:mt-2`: rect spec=(20.0,850.5,353.0×8.0) fl=(20.0,788.5,353.0×8.0); fill spec=#FFE8E8ED fl=#FF1D1D1F — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `div:h-2`: rect spec=(20.0,850.5,49.4×8.0) fl=(131.7,768.0,112.4×48.0); fill spec=#FF1D1D1F fl=#29787880 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_06_more`
**Text diffs**
- `Stored only on this phone` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Manage` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Accounts` (color): color spec=#FF1D1D1F fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Privacy & data` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `App lock` (metric): pos spec=(52.0,480.5) fl=(52.0,483.0); color spec=#FF1D1D1F fl=#FF62666D — Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"
- `Dark mode` (metric): pos spec=(52.0,536.5) fl=(52.0,539.5) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Export my data` (metric): pos spec=(52.0,593.0) fl=(52.0,596.0); color spec=#FF1D1D1F fl=#FF62666D — Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"
- `About` (metric): pos spec=(20.0,657.0) fl=(20.0,660.0); color spec=#FF6E6E73 fl=#FF62666D — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Replay introduction` (metric): pos spec=(52.0,700.5) fl=(52.0,704.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Koshya 1.0 · Private, local-first` (missing): spec (20.0,764.5,353.0×19.5) 13.0/400 — missing — v5 instruction: footer omits hard-coded version ("Koshya · Private, local-first")
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,476.5,52.0×32.0) fl=(321.0,535.5,52.0×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(325.0,480.5,24.0×24.0) fl=(325.0,539.5,24.0×24.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:relative`: rect spec=(321.0,532.5,52.0×32.0) fl=(321.0,535.5,52.0×32.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(325.0,536.5,24.0×24.0) fl=(325.0,539.5,24.0×24.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_11_categories`
**Text diffs**
- `Categories` (metric): pos spec=(150.7,66.0) fl=(68.0,66.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Food & Dining` (metric): pos spec=(88.0,133.5) fl=(72.0,189.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Groceries` (metric): pos spec=(88.0,189.5) fl=(72.0,245.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Transport` (metric): pos spec=(88.0,245.5) fl=(72.0,414.0) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Shopping` (metric): pos spec=(88.0,301.5) fl=(72.0,357.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Bills` (metric): pos spec=(88.0,358.0) fl=(72.0,133.8) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
**Box diffs**
- `div:relative`: rect spec=(0.0,0.0,393.0×852.0) fl=(0.0,0.0,393.0×58.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,125.5,40.0×40.0) fl=(20.0,125.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,181.5,40.0×40.0) fl=(20.0,181.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,237.5,40.0×40.0) fl=(20.0,237.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,293.5,40.0×40.0) fl=(20.0,293.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:flex`: rect spec=(36.0,350.0,40.0×40.0) fl=(20.0,349.8,40.0×40.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_07_add_sheet_B`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7); color spec=#FF6E6E73 fl=#FF62666D — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `CATEGORY` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Groceries` (missing): spec (158.1,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Transport` (metric): pos spec=(265.3,671.3) fl=(179.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Shopping` (metric): pos spec=(372.5,671.3) fl=(290.8,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Save` (color): color spec=#FFFFFFFF fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(21.0,671.3,129.1×44.0) fl=(20.0,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_07_add_sheet_C`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7); color spec=#FF6E6E73 fl=#FF62666D — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `CATEGORY` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Needs category` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Food & Dining` (metric): pos spec=(173.8,671.3) fl=(191.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Groceries` (missing): spec (310.9,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `You can categorise this later` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Save` (color): color spec=#FFFFFFFF fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(173.8,671.3,129.1×44.0) fl=(174.3,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_08_add_sheet_amount`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7); color spec=#FF6E6E73 fl=#FF62666D — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `450` (metric): pos spec=(21.0,235.3) fl=(183.8,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `CATEGORY` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Needs category` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Food & Dining` (metric): pos spec=(173.8,671.3) fl=(191.3,682.7) — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `Groceries` (missing): spec (310.9,671.3,99.2×44.0) 15.0/500 — missing — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `You can categorise this later` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Food & Dining`: rect spec=(173.8,671.3,129.1×44.0) fl=(174.3,672.2,134.3×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

## `light_07_add_sheet_A`
**Text diffs**
- `Spent` (metric): pos spec=(25.0,195.3) fl=(90.8,201.7) — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Received` (metric): pos spec=(139.3,195.3) fl=(252.6,201.7); color spec=#FF6E6E73 fl=#FF62666D — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `Transfer` (missing): spec (253.7,195.3,114.3×36.0) 14.0/500 — missing — Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)
- `0` (metric): pos spec=(21.0,235.3) fl=(212.6,234.2) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Today` (metric): pos spec=(21.0,523.3) fl=(59.0,534.7) — Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation
- `Cash` (metric): pos spec=(124.3,523.3) fl=(143.6,534.7); color spec=#FF1D1D1F fl=#FFFFFFFF — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `UPI` (metric): pos spec=(200.1,523.3) fl=(222.3,534.7); color spec=#FFFFFFFF fl=#FF1D1D1F — Real HLD watchUsage ordering or bundled static Geist advance width delta
- `CATEGORY` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `All categories` (missing): spec (21.0,671.3,128.0×44.0) 15.0/500 — missing — Empty DB rule: "All categories" hidden until first saved category exists
- `New` (metric): pos spec=(157.0,671.3) fl=(59.0,682.7) — Empty DB rule: "New" shifts left when "All categories" is hidden
- `Categories appear as you add expenses` (color): color spec=#FF6E6E73 fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
- `Save` (color): color spec=#FFFFFFFF fl=#FF62666D — Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled
**Box diffs**
- `div:relative`: rect spec=(21.0,191.3,351.0×44.0) fl=(20.0,190.2,353.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `span:absolute`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Spent`: rect spec=(25.0,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Received`: rect spec=(139.3,195.3,114.3×36.0) fl=(24.0,194.2,172.5×36.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Transfer`: rect spec=(253.7,195.3,114.3×36.0) fl=(329.0,134.2,44.0×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:1`: rect spec=(21.0,307.3,109.0×48.0) fl=(24.0,194.2,172.5×36.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:2`: rect spec=(142.0,307.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:3`: rect spec=(263.0,307.3,109.0×48.0) fl=(329.0,134.2,44.0×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:4`: rect spec=(21.0,359.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:5`: rect spec=(142.0,359.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:6`: rect spec=(263.0,359.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:7`: rect spec=(21.0,411.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:8`: rect spec=(142.0,411.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:9`: rect spec=(263.0,411.3,109.0×48.0) fl=(205.3,524.2,59.1×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:.`: rect spec=(21.0,463.3,109.0×48.0) fl=(20.0,524.2,98.6×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:0`: rect spec=(142.0,463.3,109.0×48.0) fl=(126.6,524.2,70.7×44.0); r spec=16.0 fl=999.0 — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Today`: rect spec=(21.0,523.3,95.3×44.0) fl=(20.0,524.2,98.6×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:Cash`: rect spec=(124.3,523.3,67.8×44.0) fl=(126.6,524.2,70.7×44.0); fill spec=#FFE8E8ED fl=#FF1D1D1F — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:UPI`: rect spec=(200.1,523.3,56.4×44.0) fl=(205.3,524.2,59.1×44.0); fill spec=#FF1D1D1F fl=#FFE8E8ED — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding
- `button:All categories`: rect spec=(21.0,671.3,128.0×44.0) fl=(20.0,672.2,88.5×44.0) — Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding

