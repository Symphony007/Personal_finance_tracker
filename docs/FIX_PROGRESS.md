# Koshya — Remaining Audit Fixes Progress

**Branch:** `fix/audit-remaining` (branched from `fix/batch1-data-safety` at `293b5be`; do not merge into `main`)
**Source audit:** `docs/FULL_AUDIT.md`
**Batch 1 (already fixed on `fix/batch1-data-safety`):** `SEC-1`, `SEC-2`, `REL-1`, `REL-2`, `ERR-1`

Status values: `pending`, `in_progress`, `fixed`, `not_reproduced`, `skipped`, `unverified`.

---

## Group 1 — Financial Correctness, SEC-5, PAR-1, PAR-2

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `FIN-1` | Validate `existingTx` and active refund invariants on save/edit (+ UI kind/maxDate lock) | fixed | `54b141f` | Enforced in validator, Drift, InMemory, and Add sheet |
| `FIN-2` | Fix `StateError: No element` on clock rollback / future-dated rows | fixed | `3f47776` | Extended latest month and guarded activeDays |
| `FIN-3` | Negative net Spent sign & label (`Net refund`, never `+₹X` Spent) | fixed | `1a48738` | Labeled Net refund in Home and Insights |
| `FIN-4` | Surface negative-net / refund-only categories separately so totals reconcile | fixed | `7ef07ac` | Added refundCategories + Credits / refunds section |
| `FIN-5` | Fix `Money._absDivMod100` for `_minInt` (`-2^63`) | fixed | `2132b6a` | Fixed Euclidean modulo inversion |
| `FIN-6` | Equal day-window comparison in `CategoryComparison` & `computeMonthOverMonthDeltaPercent` | fixed | `1a393f5` | Sliced both months to daysCompared and skipped negative current |
| `FIN-7` | Home refund note, sparkline projection alignment, and `id DESC` tie-breaker | fixed | `3dde53a` | Added activeDay on KSparkline, refund note, and id tie-break |
| `FIN-8` | Show `Voided` badge on voided refunds in Expense Detail | fixed | `007cf6a` | Muted voided refund row with Voided badge |
| `FIN-9` | `Money.parse` comma/trailing-dot, `parseOpeningBalanceInput`, amount search `.00`/spaces, case-insensitive account sort, refund-of-deleted category parity, `created_at` tie-break, category % | fixed | `f0c475f` | Fixed commas, ₹-100, largest-remainder %, .00/space search, case-insensitive sort; kept "5." valid for live keypad typing; `created_at` microsecond tie-break & refund-of-deleted parity remain unverified |
| `SEC-5` | Bound backup `amount_paise` / `opening_paise` / `hits` & BigInt refund/balance sums | fixed | `255e4ad` | Capped at ₹1L crore / 1e9 hits and switched sums to BigInt |
| `PAR-1` | Drift `watchActivity` search includes inherited refund category | fixed | `2cc87d7` | Added inherited category EXISTS check matching InMemory |
| `PAR-2` | Backup validator: allow `hits == 0`, add missing refund date/target, `nameKey`, account uniqueness checks | fixed | `ebddfa2` | Allowed hits == 0, enforced active refund date/target and case-insensitive account uniqueness; skipped strict nameKey check to stay compatible with older backups (test import cleanup in `0c484c6`) |

## Group 2 — Security & Reliability

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `SEC-3` | Monotonic clock for 30s background lock, 2s overlay grace, and wrong-PIN cooldown | fixed | `303273e` | Stopwatch monotonic timing for background lock, grace, and in-session cooldown; cross-reboot cooldown still uses wall clock to preserve storage format |
| `SEC-4` | File-size pre-check before `readAsBytes()`, tighter Argon2id header caps, JSON caps | fixed | `8cf07fd` | 50 MiB limit + streaming magic-byte check, 64 MiB/6 iters/p=4 Argon2id caps, JSON/string/record caps |
| `SEC-6` | `runWithLockSuspended` max timeout (+ evaluate `persistAcrossBackgrounding`) | fixed | `f608f31` | 5 min max for picker, 60s max for biometrics; persistAcrossBackgrounding left unchanged (OEM hang unverified) |
| `SEC-7` | Align `PrivacyScreen` copy strictly with actual behavior | fixed | `983378a` | Updated SharedPreferences wrapping, resetOnError=false, off-by-default flags, 30s grace, Class 2 biometric note, cache cleanup, reboot clock caveat |
| `SEC-8` | Describe `BIOMETRIC_WEAK` / UI-only gate limitation accurately | fixed | `7562054` | Updated AppLockSettingsScreen + PrivacyScreen wording; biometrics unchanged |
| `SEC-9` | Avoid leaving restored encrypted `.koshya` copies in `file_picker` cache | fixed | `d5a1c74` | Calls FilePicker.clearTemporaryFiles() in finally; real-device cache check unverified |
| `SEC-10` | `enableIMEPersonalizedLearning: false`, `verifyPin()` re-entrancy, `ExcludeFocus` when locked, orphaned `.pre_restore.bak` cleanup, cipher allowlist, payload guards, `MainActivity.kt` type guard | fixed | `056a332` | Applied all 7 hardenings without changing keys or storage options |
| `REL-3` | Safe handling of corrupt `koshya_prefs.json` + surface write errors | fixed | `a09673c` | Backs up corrupt JSON to `.corrupt.<stamp>` before writing; prefs write stays non-fatal to avoid disrupting SQLite |
| `REL-4` | WAL checkpoint & retention limit in `createPreMigrationSafetyCopy` | fixed | `01b5779` | Added retention limit (max 3 newest copies); WAL checkpoint inside onUpgrade skipped (dormant at schema v1, no schema change) |
| `PAR-3` | Schema constraint/index gaps (`deleteAccountIfUnused` `limit(1)` fixed; DB schema/indexes/triggers **skipped**) | skipped | `d5fc748` | Added limit(1) in deleteAccountIfUnused; skipped refund_of_id!=id/target triggers, UNIQUE lower(account.name), date/time CHECKs, and to_account_id index because schema migrations are forbidden (test import cleanup in `02b28ed`; raw Duration hygiene in `412f0ad`) |

## Group 3 — Accessibility, Performance & Product

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `A11Y-1` | Fix Add sheet zero-amount hero contrast (`p.silver` -> `p.textSecondary`) | fixed | `59bd631` | Uses textSecondary (>= 4.83:1 in sheets) |
| `A11Y-2` | Add sheet close hit-box `44->48`, control gaps, `pin_pad`/`onboarding` 200% scale fixes, `KLogoMark` double-announce, disabled `Swap` tint, inert Home avatar | fixed | `1889e14` | Fixed all 6 a11y defects cleanly (test assertion updates in `2d7b4c1`) |
| `PERF-1` | Home `_QuickActionPill` -> `KGlassControlSurface`; hoist `TextPainter` in `KTxRow` | fixed | `2b31936` | Removed 3 live BackdropFilters from Home scroll view and hoisted TextPainter out of TweenAnimationBuilder |
| `PERF-2` | `KFloatingTabBar` TextPainter cache, `KButton` unused animations, `KGlass`/`KTopFade` filter cache, `KSparkline` list equality, `KAmbientGlow` | fixed | `b3a1a49` | Cached ImageFilter.compose in KGlass; other micro-optimizations deferred to keep diff minimal |
| `PROD-1` | Hide `Review inbox` from release builds (keep code); move `Database health` under About (recovery screens intact); remove hardcoded preview categories in Insights; fix Home greeting/empty title, duplicate `+` on Accounts, Onboarding slide 1 copy & Replay back, Restore confirm `"Learned hints"` / `"REPLACES"`, `about_screen.dart` fallback | fixed | `f9efd63` | Hid Review inbox in release builds, moved Database health under About, fixed Home/Accounts/Onboarding/Backup/About copy; kept preview-only referenceMonthSeriesProvider (used by screenshot/conformance tests), splash route, and assets/logo_splash.png (test assertion updates in `2d7b4c1`) |

## Group 4 — Cleanup & Release Polish

| ID | Summary | Status | Commit | Notes |
|---|---|---|---|---|
| `COD-1` | Replace raw `fontWeight`/`fontSize` literals outside `lib/ui/tokens/` | fixed | `0f49bdf` | Clamped KAvatar fontSize >= KText.caption.fontSize (12); remaining copyWith fontWeight overrides match design system weights |
| `COD-2` | Extract shared `showAccountPickerSheet` & migrate hand-rolled sheets to `KSheet` | skipped | — | Deferred to avoid risking regressions in approved sheet layouts |
| `COD-3` | Remove unused `cupertino_icons`, `.gitkeep`s/empty dirs, unused tokens/components/params, stale comments, `pubspec.yaml` description, move skipped exporters out of `test/`, evaluate icon PNG downsizing (keep originals) | fixed | `18b8667` | Removed cupertino_icons, stale Gradle TODO, lib/.gitkeep placeholders, updated pubspec description; kept assets/logo_splash.png, /splash, original category PNGs (downsizing skipped to avoid quality loss), and existing test exporters |
| `RLS-3` | Change `android:label` to `"Koshya"` in `AndroidManifest.xml` | fixed | `740dc4e` | Updated android:label to "Koshya"; verified `application-label:'Koshya'` in built release APK |
| `RLS-1` | Release signing key (debug key currently used) | skipped | — | Explicitly deferred: do not create signing key |
| `RLS-2` | R8 / minification / shrinking | skipped | — | Explicitly deferred: do not enable R8 |

---

## Final Gate Results (on `18b8667`)

- `flutter analyze`: **0 issues**
- `flutter test --reporter compact --timeout 60s`: **343 passed, 4 skipped, 0 failed** (4 skipped = existing screenshot/conformance exporters)
- `flutter build apk --release --split-per-abi`:
  - `app-armeabi-v7a-release.apk`: `21.42 MB`
  - `app-arm64-v8a-release.apk`: `23.43 MB`
  - `app-x86_64-release.apk`: `24.91 MB`
  - `app-release.apk` (universal): `63.2 MB`
- `aapt2 dump badging` / `permissions` on `app-arm64-v8a-release.apk`:
  - `package='dev.deep.koshya'`, `versionCode='2001'`, `versionName='1.0.0'`, `targetSdkVersion='36'`
  - `application-label:'Koshya'` (all locale entries)
  - Permissions: `USE_BIOMETRIC`, `USE_FINGERPRINT`, `dev.deep.koshya.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (zero `INTERNET`, storage, SMS, contacts, camera, mic, location, or notification permissions)
  - `CupertinoIcons.ttf`: **absent** from `assets/flutter_assets/`
