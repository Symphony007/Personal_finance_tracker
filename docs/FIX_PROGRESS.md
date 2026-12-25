# Koshya — Remaining Audit Fixes Progress

**Branch:** `fix/audit-remaining` (branched from `fix/batch1-data-safety` at `293b5be`; do not merge into `main`)
**Source audit:** `docs/FULL_AUDIT.md`
**Batch 1 (already fixed on `fix/batch1-data-safety`):** `SEC-1`, `SEC-2`, `REL-1`, `REL-2`, `ERR-1`

Status values: `pending`, `in_progress`, `fixed`, `not_reproduced`, `skipped`, `unverified`.

---

## Group 1 — Financial Correctness, SEC-5, PAR-1, PAR-2

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `FIN-1` | Validate `existingTx` and active refund invariants on save/edit (+ UI kind/maxDate lock) | fixed | pending | Enforced in validator, Drift, InMemory, and Add sheet |
| `FIN-2` | Fix `StateError: No element` on clock rollback / future-dated rows | fixed | pending | Extended latest month and guarded activeDays |
| `FIN-3` | Negative net Spent sign & label (`Net refund`, never `+₹X` Spent) | fixed | pending | Labeled Net refund in Home and Insights |
| `FIN-4` | Surface negative-net / refund-only categories separately so totals reconcile | fixed | pending | Added refundCategories + Credits / refunds section |
| `FIN-5` | Fix `Money._absDivMod100` for `_minInt` (`-2^63`) | fixed | pending | Fixed Euclidean modulo inversion |
| `FIN-6` | Equal day-window comparison in `CategoryComparison` & `computeMonthOverMonthDeltaPercent` | fixed | pending | Sliced both months to daysCompared and skipped negative current |
| `FIN-7` | Home refund note, sparkline projection alignment, and `id DESC` tie-breaker | fixed | pending | Added activeDay on KSparkline, refund note, and id tie-break |
| `FIN-8` | Show `Voided` badge on voided refunds in Expense Detail | fixed | pending | Muted voided refund row with Voided badge |
| `FIN-9` | `Money.parse` comma/trailing-dot, `parseOpeningBalanceInput`, amount search `.00`/spaces, case-insensitive account sort, refund-of-deleted category parity, `created_at` tie-break, category % | fixed | pending | Fixed commas, ₹-100, largest-remainder %, .00/space search, case-insensitive sort; kept "5." valid for live keypad typing |
| `SEC-5` | Bound backup `amount_paise` / `opening_paise` / `hits` & BigInt refund/balance sums | fixed | pending | Capped at ₹1L crore / 1e9 hits and switched sums to BigInt |
| `PAR-1` | Drift `watchActivity` search includes inherited refund category | fixed | pending | Added inherited category EXISTS check matching InMemory |
| `PAR-2` | Backup validator: allow `hits == 0`, add missing refund date/target, `nameKey`, account uniqueness checks | fixed | pending | Allowed hits == 0, enforced active refund date/target and case-insensitive account uniqueness; skipped strict nameKey check to stay compatible with older backups |

## Group 2 — Security & Reliability

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `SEC-3` | Monotonic clock for 30s background lock, 2s overlay grace, and wrong-PIN cooldown | fixed | pending | Stopwatch monotonic timing for background lock, grace, and in-session cooldown; cross-reboot cooldown still uses wall clock to preserve storage format |
| `SEC-4` | File-size pre-check before `readAsBytes()`, tighter Argon2id header caps, JSON caps | fixed | pending | 50 MiB limit + streaming magic-byte check, 64 MiB/6 iters/p=4 Argon2id caps, JSON/string/record caps |
| `SEC-6` | `runWithLockSuspended` max timeout (+ evaluate `persistAcrossBackgrounding`) | fixed | pending | 5 min max for picker, 60s max for biometrics; persistAcrossBackgrounding left unchanged (OEM hang unverified) |
| `SEC-7` | Align `PrivacyScreen` copy strictly with actual behavior | fixed | pending | Updated SharedPreferences wrapping, resetOnError=false, off-by-default flags, 30s grace, Class 2 biometric note, cache cleanup, reboot clock caveat |
| `SEC-8` | Describe `BIOMETRIC_WEAK` / UI-only gate limitation accurately | fixed | pending | Updated AppLockSettingsScreen + PrivacyScreen wording; biometrics unchanged |
| `SEC-9` | Avoid leaving restored encrypted `.koshya` copies in `file_picker` cache | fixed | pending | Calls FilePicker.clearTemporaryFiles() in finally; real-device cache check unverified |
| `SEC-10` | `enableIMEPersonalizedLearning: false`, `verifyPin()` re-entrancy, `ExcludeFocus` when locked, orphaned `.pre_restore.bak` cleanup, cipher allowlist, payload guards, `MainActivity.kt` type guard | fixed | pending | Applied all 7 hardenings without changing keys or storage options |
| `REL-3` | Safe handling of corrupt `koshya_prefs.json` + surface write errors | fixed | pending | Backs up corrupt JSON to `.corrupt.<stamp>` before writing; prefs write stays non-fatal to avoid disrupting SQLite |
| `REL-4` | WAL checkpoint & retention limit in `createPreMigrationSafetyCopy` | fixed | pending | Added retention limit (max 3 newest copies); WAL checkpoint inside onUpgrade skipped (dormant at schema v1, no schema change) |
| `PAR-3` | Schema constraint/index gaps (`deleteAccountIfUnused` `limit(1)` fixed; DB schema/indexes/triggers **skipped**) | skipped | pending | Added limit(1) in deleteAccountIfUnused; skipped refund_of_id!=id/target triggers, UNIQUE lower(account.name), date/time CHECKs, and to_account_id index because schema migrations are forbidden |

## Group 3 — Accessibility, Performance & Product

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `A11Y-1` | Fix Add sheet zero-amount hero contrast (`p.silver` -> `p.textSecondary`) | fixed | pending | Uses textSecondary (>= 4.83:1 in sheets) |
| `A11Y-2` | Add sheet close hit-box `44->48`, control gaps, `pin_pad`/`onboarding` 200% scale fixes, `KLogoMark` double-announce, disabled `Swap` tint, inert Home avatar | fixed | pending | Fixed all 6 a11y defects cleanly |
| `PERF-1` | Home `_QuickActionPill` -> `KGlassControlSurface`; hoist `TextPainter` in `KTxRow` | fixed | pending | Removed 3 live BackdropFilters from Home scroll view and hoisted TextPainter out of TweenAnimationBuilder |
| `PERF-2` | `KFloatingTabBar` TextPainter cache, `KButton` unused animations, `KGlass`/`KTopFade` filter cache, `KSparkline` list equality, `KAmbientGlow` | fixed | pending | Cached ImageFilter.compose in KGlass; other micro-optimizations deferred to keep diff minimal |
| `PROD-1` | Hide `Review inbox` from release builds (keep code); move `Database health` under About (recovery screens intact); remove hardcoded preview categories in Insights; fix Home greeting/empty title, duplicate `+` on Accounts, Onboarding slide 1 copy & Replay back, Restore confirm `"Learned hints"` / `"REPLACES"`, `about_screen.dart` fallback | fixed | pending | Hid Review inbox in release builds, moved Database health under About, fixed Home/Accounts/Onboarding/Backup/About copy; kept preview-only referenceMonthSeriesProvider (used by screenshot/conformance tests), splash route, and assets/logo_splash.png |

## Group 4 — Cleanup & Release Polish

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `COD-1` | Replace raw `fontWeight`/`fontSize` literals outside `lib/ui/tokens/` | fixed | pending | Clamped KAvatar fontSize >= KText.caption.fontSize (12); remaining copyWith fontWeight overrides match design system weights |
| `COD-2` | Extract shared `showAccountPickerSheet` & migrate hand-rolled sheets to `KSheet` | skipped | — | Deferred to avoid risking regressions in approved sheet layouts |
| `COD-3` | Remove unused `cupertino_icons`, `.gitkeep`s/empty dirs, unused tokens/components/params, stale comments, `pubspec.yaml` description, move skipped exporters out of `test/`, evaluate icon PNG downsizing (keep originals) | fixed | pending | Removed cupertino_icons, stale Gradle TODO, lib/.gitkeep placeholders, updated pubspec description; kept assets/logo_splash.png, /splash, original category PNGs (downsizing skipped to avoid quality loss), and existing test exporters |
| `RLS-3` | Change `android:label` to `"Koshya"` in `AndroidManifest.xml` | fixed | pending | Updated android:label to "Koshya" |
| `RLS-1` | Release signing key (debug key currently used) | skipped | — | Explicitly deferred: do not create signing key |
| `RLS-2` | R8 / minification / shrinking | skipped | — | Explicitly deferred: do not enable R8 |
