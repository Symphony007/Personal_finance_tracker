# Koshya — End-to-End Read-Only Audit

**Date:** 2026-12-25  
**Audited revision:** `feat/geist-only-typography` at `5c42c1e` (with `assets/logo_splash.png` untracked on disk)  
**Mode:** Strictly read-only — no code changed, nothing deleted, nothing merged, no phone data touched, no secrets recorded.

This audit was performed against **source code, git history, pub-cache dependency source, and freshly built split-per-ABI release APKs** — not earlier phase reports or documentation claims.

---

## Executive Summary & Baseline Checks

| Check | Command / Source | Result |
|---|---|---|
| Static analysis | `flutter analyze` | **0 issues** |
| Automated tests | `flutter test --reporter compact --timeout 60s` | **295 passed, 4 skipped, 0 failed** (4 skipped files are screenshot/conformance exporters living in `test/`) |
| Outdated packages | `flutter pub outdated` | 3 direct (`cupertino_icons 1.0.9 -> 2.0.0`, `path_provider 2.1.6 -> 2.1.7`, `sqlite3 3.9.3 -> 3.9.4`); 4 transitive (`cross_file`, `material_color_utilities`, `test_api`, `vector_math`); dev deps all up to date |
| Git history secret scan | Full `git log --all -p` regex scan over `lib/`, `android/`, `assets/`, `docs/DECISIONS.md`, `pubspec.yaml` + filename scan for `*.jks`, `*.keystore`, `key.properties`, `.env`, `*.koshya`, `*.db`, `*.sqlite*` | **0 secret hits; 0 tracked secret/DB/backup files** |
| Release APK build | `flutter build apk --release --split-per-abi` | `armeabi-v7a`: **22,394,005 B** (`21.4 MB`), `arm64-v8a`: **24,574,389 B** (`23.4 MB`), `x86_64`: **26,051,421 B** (`24.8 MB`), universal `app-release.apk`: **66,273,685 B** |
| Release APK manifest | `aapt2 dump badging` / `xmltree AndroidManifest.xml` | `package=dev.deep.koshya`, `versionCode=2001` (split ABI offset + `1`), `versionName=1.0.0`, `minSdk=24`, `targetSdk=36`, `compileSdk=36`, **`application-label='koshya'` (lowercase)** |
| Release APK permissions | `aapt2 dump permissions` + `xmltree` | **Only** `USE_BIOMETRIC`, `USE_FINGERPRINT`, and signature-level `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. **Zero** `INTERNET`, storage, SMS, contacts, camera, mic, location, or notification permissions |
| Compiled backup exclusions | `aapt2 dump xmltree` on `res/Qq.xml` (`backup_rules`) and `res/4j.xml` (`data_extraction_rules`) | **Verified** `allowBackup=false`; both `cloud-backup` and `device-transfer` (and `full-backup-content`) exclude all 9 domains (`root`, `file`, `database`, `sharedpref`, `external`, `device_root`, `device_file`, `device_database`, `device_sharedpref`) |
| Release APK signing | `apksigner verify --print-certs` | **BLOCKER: `Signer #1 certificate DN: C=US, O=Android, CN=Android Debug`** (SHA-256 `8b5fa77b…`) |
| Release `libapp.so` binary check | String scan of `lib/arm64-v8a/libapp.so` | `kFigmaReferenceReviewItems`, `DatabaseCheckScreen`, `ShowpieceScreen`, `DesignSystemGalleryScreen`, `dbus_client`, `org.freedesktop.DBus`, `InstrumentSerif`, `logo_splash` — **all `False`** |
| Release `assets/flutter_assets/` | Zip listing (29 files, **2,426,134 B** raw) | Contains `Geist` (3 weights + OFL), `logo_icon.png` (35 KB), 15 `category_icons/*.png` (**1,828,482 B**), `MaterialIcons-Regular.otf` (1,868 B), **unused `CupertinoIcons.ttf` (848 B)**, shaders. **No `InstrumentSerif`, no `logo_splash.png`.** |
| Licences (128 resolved packages) | Pub cache `LICENSE` scan | All runtime Android packages permissive (MIT / BSD-3 / Apache-2.0). Only non-permissive package is Linux-only `dbus 0.8.1` (`MPL-2.0`, confirmed absent from `libapp.so`). Bundled font licence `Geist-OFL.txt` present and registered. |

---

## Top Findings by Severity

### Critical (5)

| ID | Area | Finding | Evidence | Real-World Impact | Proposed Fix | Effort / Risk | Status |
|---|---|---|---|---|---|---|---|
| **SEC-1** | Security / Data loss | `FlutterSecureStorage` defaults to `resetOnError: true` and shares one namespace across DB key & app lock | `lib/data/drift/database_safety.dart:48`, `lib/data/platform/secure_app_lock_store.dart:13`, pub-cache `flutter_secure_storage-11.2.0` (`AndroidOptions:49`, `FlutterSecureStorage.java:1043-1045, 1060-1062, 1324-1344`, `FlutterSecureStoragePlugin.java:275-278`) | A transient Keystore/storage error on startup (even while loading app lock config) calls `deleteAll()`, silently wiping `koshya_db_master_key_v1` (permanent lockout without a `.koshya` backup), disabling app lock, and clearing PIN cooldowns. Contradicts `"never auto-erases your data"`. | Set `AndroidOptions(resetOnError: false)` on both stores; isolate app lock in its own `storageNamespace` (keep DB key in current default namespace so existing installs stay readable). Fail closed with recovery UI instead of wiping keys. | Low / Low | **Verified** |
| **FIN-1** | Financial / Integrity | Editing an expense or calling `saveTransaction` bypasses refund invariants (**UI-reachable**) | `lib/domain/rules/transaction_validator.dart:152-218`, `lib/data/drift/drift_transaction_repository.dart:23-187`, `lib/data/memory/in_memory_transaction_repository.dart:19-62`, `lib/features/transactions/add_transaction_sheet.dart:548` | Users can edit an expense that has active refunds and (1) switch it to **Received** or **Transfer**, or (2) move its date *after* its refund — breaking HLD invariants and making future `.koshya` backups **unrestorable** (`backup_payload.dart:387`). Direct repo calls can also void an expense with active refunds, overwrite it into a self-referencing refund, or edit soft-deleted rows. | Load `existingTx` and active refund summary (count, earliest date, confirmed sum) inside the save transaction and pass into `validateForSave`. Reject type change away from `expense`, voiding with active refunds, `occurredOn > earliestRefundDate`, `id == refundOfId`, and edits to soft-deleted rows. Disable kind switch and cap `maxDate` in `AddTransactionSheet`. | Medium / Low | **Verified** |
| **FIN-2** | Reliability / Crash | Home & Insights throw `StateError: No element` if all active records are dated after `today` | `lib/domain/reporting/monthly_summary.dart:307-314, 391-396`, `lib/features/home/home_screen.dart:70-75` | If the device clock rolls back across a month boundary (or a backup with future-dated records is restored), `availableMonths()` returns `[]` and both `Home` and `Insights` crash on `months.last`. Within the same month, future-dated rows also skew `dailyAveragePaise` and projection. | Ensure `_monthsFromRange` always includes at least `[currentMonth]` (extend `latestMonth = max(currentMonth, latestTxMonth)` or clamp earliest to `currentMonth`). Guard `activeDays` / `spentThroughDay` against future-dated rows. | Small / Low | **Verified** |
| **REL-1** | Reliability / Data loss | `swapEncryptedDatabaseAtomically` swallows `wal_checkpoint(TRUNCATE)` failure before deleting `-wal`/`-shm`/`-journal` | `lib/data/drift/drift_backup_service.dart:468-479, 521` | If checkpoint fails (busy reader / IO error / low disk), uncheckpointed recent commits in `-wal` are deleted before renaming `dbFile` to `.pre_restore.bak`. `reopenOld()` at line 521 is also unguarded on rollback. | Abort the swap (leaving live DB + WAL untouched) if `wal_checkpoint(TRUNCATE)` fails or returns `busy != 0`. Move sidecars aside with `bakFile` instead of deleting until reopen succeeds; wrap `reopenOld()` in `try/catch`. | Small / Low | **Verified** |
| **RLS-1** | Release / Security | Release APKs are signed with the **Android Debug** key | `android/app/build.gradle.kts:32-39`; verified via `apksigner verify --print-certs` (`CN=Android Debug`, SHA-256 `8b5fa77b…`) | Anyone holding the standard debug key can sign an update replacing the app if sideloaded. Switching to a real keystore later breaks in-place upgrades (requiring uninstall + backup restore). | Generate a private release keystore stored **outside git**, configure signing via `key.properties` / environment variables, and back up the keystore securely before giving APKs to friends. | Low / High if changed after friends install | **Verified** |

### High (11)

| ID | Area | Finding | Evidence | Real-World Impact | Proposed Fix | Effort / Risk | Status |
|---|---|---|---|---|---|---|---|
| **SEC-2** | Security | `SecureAppLockStore.loadConfig()` and `loadAttempts()` **fail OPEN** on error | `lib/data/platform/secure_app_lock_store.dart:51-53, 91-93`, `lib/main.dart:53-54` | Any Keystore exception or corrupted JSON returns `AppLockConfig.disabled` or `AppLockAttemptState.clean`, silently removing the PIN lock or wiping a 30-minute cooldown. | Distinguish absent (`raw == null`) from read/parse error. On error, fail closed to an explicit locked/error state (matching `DatabaseErrorApp`). | Low–Med / Medium | **Verified** |
| **SEC-3** | Security | Wall clock (`DateTime.now().toUtc()`) drives 30s background lock, 2s grace window, and wrong-PIN cooldown | `lib/domain/app_lock/app_lock_policy.dart:61-68, 78-92`, `lib/features/app_lock/app_lock_controller.dart:168-194, 245-295`, `lib/domain/clock.dart:15` | Advancing the device clock bypasses the 30-min wrong-PIN cooldown (weakening brute-force defense on a 6-digit PIN). Moving the clock back prevents the 30s auto-lock and extends the 2s overlay grace window indefinitely (`< 2000` is true for negative deltas). | Use monotonic time (`Stopwatch` / Android `SystemClock.elapsedRealtime()` + boot counter via existing `MainActivity` channel); persist remaining cooldown seconds across reboots and treat negative elapsed deltas as expired/lock. | Medium / Low–Med | **Verified** |
| **SEC-4** | Security / DoS | Backup restore reads entire picked file unboundedly and allows untrusted Argon2id params up to `256 MiB × 20 iters` | `lib/domain/backup/backup_crypto.dart:18-20, 155-166, 219-227`, `lib/data/platform/file_picker_backup_io.dart:29-34`, `lib/domain/backup/backup_payload.dart:91` | Picking a large non-backup file causes OOM before magic-byte inspection (`readAsBytes()` with `FileType.any`); crafted `.koshya` header with max KDF params (~135× default cost in pure-Dart `DartArgon2id`) can hang or OOM budget phones. No JSON size/count/length caps. | Check file size before reading (e.g., cap 50–100 MiB or inspect header first). Lower untrusted header Argon2id caps (e.g., max 64 MiB, 6 iters, p=4) and add sensible record-count and string-length limits. | Low–Med / Low | **Verified** |
| **SEC-5** | Security / Integrity | Unbounded `amount_paise` / `opening_paise` / `hits` in backup payload allows 64-bit signed int wrap bypassing refund cap | `lib/domain/backup/backup_payload.dart:196, 297, 396-397, 426, 466`, `lib/domain/reporting/account_balances.dart:69-88, 104`, `lib/domain/integrity/database_health_checks.dart:106, 179-193` | Two confirmed refunds of `5e18` against a `6e18` expense wrap signed int64 to `-8446744073709551616 <= 6e18`, passing validation and corrupting balances/reporting. | Cap `amount_paise` and `abs(opening_paise)` at `Money.maxParsePaise` (or safe bound e.g. `10^14`), cap `hits`, and use `Money.add` / `BigInt` for refund/balance sums. | Low / Low | **Verified** |
| **REL-2** | Reliability / Key loss | `recoverFromUnreadableDatabase` overwrites Keystore master key on transient `readKey()` exception and skips row-count check | `lib/data/drift/drift_backup_service.dart:562-572, 662-684, 711-714, 750-754` | If Keystore throws transiently while the original valid key still exists, recovery generates and writes a new key, permanently destroying access to `.unreadable.bak.<stamp>`. Also omits `applyRestore`'s row-count check and has an empty `if (wroteNewKey)` block (`:732-735`). | Only generate/write a new key when `readKey()` cleanly returns `null` or confirmed malformed data — abort if `readKey()` throws. Extract shared `_populateAndVerifyStagingDb(...)` helper with row-count check. | Small / Low | **Verified** |
| **FIN-3** | Financial | `Insights` flips the sign of net `"Spent"` to `+₹X` when monthly refunds exceed expenses | `lib/features/insights/insights_screen.dart:287, 310` vs `lib/features/home/home_screen.dart:168, 286` | `Money.fromPaise(-spentPaise).formatSigned()` turns `-40000` (net ₹400 refund) into **`+₹400`** labeled `"Spent"`, contradicting Home (`−₹400`) and HLD 7.1 (totals carry no sign). | Align sign rule between Home, Insights, and HLD 7.1; label `"Net refund"` when `spentPaise < 0`. | XS / Low | **Verified** |
| **FIN-4** | Financial | Negative-net categories are silently dropped from `"By category"` breakdown | `lib/domain/reporting/monthly_summary.dart:293-305` | With `Food = ₹1,000` expense and `Shopping = ₹600` cross-month refund, total Spent shows `₹400` while `"By category"` shows only `Food: ₹1,000 (100%)`, silently disagreeing by `₹600`. | Surface negative-net categories in a separate `"Credits / refunds"` group (or badge) and reconcile positive spend minus refunds = net Spent. | Medium / Low | **Verified** |
| **FIN-5** | Financial | `Money.format()` corrupts `int64 min` (`-9223372036854775808`) into `".-92"` | `lib/domain/money.dart:252-258` | Dart `%` is Euclidean modulo (`0 <= r < 100`), so `-(signedPaise % 100)` produces `-92` (VM) / `-9` (JS), rendering `−₹9,22,33,72,03,68,54,77,58.-92`. | `final rem = signedPaise % 100; final r = rem == 0 ? 0 : 100 - rem;` | XS / Low | **Verified** |
| **ERR-1** | Reliability / UX | Missing `try/catch` on writes in `TransactionDetailScreen`, `ReviewScreen`, and `BackupSheets.applyRestore` | `lib/features/transactions/transaction_detail_screen.dart:241, 261, 270`, `lib/features/review/review_screen.dart:36`, `lib/features/backup/backup_sheets.dart:113`, `lib/features/app_lock/app_lock_controller.dart` | Disk-full / Keystore / SQLite failures raise unhandled async exceptions; `applyRestore` also shows no busy state (allows double-tap). | Wrap with `try/catch` + `describeStorageWriteError` + `KToast`; add busy guard/spinner on `applyRestore`. | Small / Low | **Verified** |
| **A11Y-1** | Accessibility | Add sheet zero-amount hero (`−₹0`) fails contrast (`~1.53:1`) | `lib/features/transactions/add_transaction_sheet.dart:674-675` | `p.silver` (`#48484A`) on `glassSheetFillTop` (`#2C2C2E` @ 90.2%) yields ~**1.53:1** (~1.88:1 over black bottom), far below WCAG `3.0:1` large text. | Replace `p.silver` with `p.textSecondary` (`#A6A6AE`, `>= 4.83:1` in sheets). | XS / Low | **Verified** |
| **PERF-1** | Performance / Design | Home `_QuickActionPill` still uses live `KGlass` (`BackdropFilter`) inside scrolling view; `KTxRow` runs `TextPainter.layout()` inside `TweenAnimationBuilder` | `lib/features/home/home_screen.dart:837`, `lib/ui/components/k_tx_row.dart:80-108` | **3 live `BackdropFilter`s** inside `SingleChildScrollView` + `KTopFade` + `KFloatingTabBar` = **5 simultaneous `BackdropFilter`s on Home idle** (contradicting non-blurred control rule and hurting GPU cost); `KTxRow` allocates/lays out `TextPainter` on every animation frame during press/scroll. | Swap `_QuickActionPill` to `KGlassControlSurface(pressed: state.pressed, focused: state.focused)`; hoist & memoize `TextPainter` measurement outside `TweenAnimationBuilder` in `KTxRow`. | Small / Low | **Verified** |

*(Also notable High release polish: **`android:label="koshya"`** is lowercase in `AndroidManifest.xml:3` and verified in the built APK badging — change to `"Koshya"`. And **`pin_pad.dart:153`** fixed `32 dp` error height / **`onboarding_screens.dart:368`** fixed `120 dp` button width / non-scrolling picker & filter sheets risk clipping at `200%` text scale — see Section 8.)*

### Medium (17)

1. **SEC-6 (`runWithLockSuspended` indefinite bypass + `local_auth` sticky-auth bug):** `lib/features/app_lock/app_lock_controller.dart:155-194, 319-322, 361-365`, `lib/data/platform/local_auth_biometric_client.dart:30`, `local_auth_android-2.4.0/.../AuthenticationHelper.kt:132-137`. Leaving SAF picker/biometric prompt backgrounded suppresses auto-lock indefinitely; upstream `persistAcrossBackgrounding: true` has a known `TODO(stuartmorgan)` bug on resume. *Fix:* add max suspension timeout (e.g., 2–5 min picker, 60s biometrics) and test `persistAcrossBackgrounding: false`. **Verified** (hang on OEMs **Suspected**).
2. **SEC-7 (PrivacyScreen & AppLockSettingsScreen inaccuracies/omissions):** See full line-by-line table below. **Verified**.
3. **SEC-8 (`BIOMETRIC_WEAK` Class 2 acceptance, UI-only boolean gate):** `lib/data/platform/local_auth_biometric_client.dart:24-31`, `local_auth_android-2.4.0/.../AuthenticationHelper.kt:47-48`. `local_auth` hardcodes `BIOMETRIC_WEAK or BIOMETRIC_STRONG`; `authenticate()` returns `bool`, not a Keystore `CryptoObject`. *Fix:* document clearly on `AppLockSettingsScreen` and `PrivacyScreen` (custom strong-only channel if desired later). **Verified**.
4. **SEC-9 (`file_picker` copies restored `.koshya` into `cacheDir/file_picker/` and never deletes it):** `lib/data/platform/file_picker_backup_io.dart:29-34`, `android_file_picker-2.4.1/.../SafOptions.kt:23, FileUtils.kt:735-775`. Encrypted and app-private (low privacy risk), but duplicates large backups on disk. *Fix:* pass `copyToCache: false` or clear `file_picker` cache in `finally`. **Verified**.
5. **FIN-6 (Cross-month unequal day-window comparisons):** `lib/domain/reporting/monthly_summary.dart:196-205, 414-439`, `lib/features/insights/insights_screen.dart:164-169`. `CategoryComparison` reports `daysCompared = 28` on March 30 vs Feb 28 yet compares all **30** days of March! `computeMonthOverMonthDeltaPercent` similarly compares 29–31 days against 28/30 and can emit `"Down 700% vs Nov"` when net Spent is negative. *Fix:* slice current-month spend to `daysCompared` and handle negative `spentPaise`. **Verified**.
6. **FIN-7 (Home hero net vs sparkline gross & projection slope mismatch):** `lib/features/home/home_screen.dart:168-182, 344-352`, `lib/ui/components/k_sparkline.dart:192-199, 387-390`. Hero displays net Spent with no Refunds note, while sparkline plots gross expenses and projects from `_lastActiveIndex()` instead of `effectiveSummary.activeDays` (so visual slope disagrees with TalkBack summary!). Also `_selectTopFiveRecent` omits `id DESC` tie-breaker. **Verified**.
7. **FIN-8 (Voided refunds on Expense Detail render green `+₹X` with no `"Voided"` badge):** `lib/features/transactions/transaction_detail_screen.dart:538-550`. Misleadingly looks active beside `Refunded ₹...`. **Verified**.
8. **PAR-1 (Drift vs InMemory `watchActivity` search omits inherited refund category):** `lib/data/drift/drift_transaction_repository.dart:294-301` vs `in_memory_transaction_repository.dart:202-227`. Searching `"Food"` in an Insights drill-down returns linked refunds in preview/InMemory, but drops them on Android SQLite. **Verified**.
9. **PAR-2 (Backup validator gaps & `hits == 0` round-trip break):** `lib/domain/backup/backup_payload.dart:153-162, 384-403, 433`. Rejects `hits == 0` even though SQLite allows `CHECK (hits >= 0)`; omits `refund.occurredOn >= target.occurredOn`, active-refund-on-deleted/voided target check, `category.nameKey` consistency, and case-insensitive `account.name` uniqueness. **Verified**.
10. **PAR-3 (SQLite schema constraint & index gaps):** `lib/data/drift/tables.dart:9-19, 23-47, 71-106`. No DB-level `refund_of_id != id`, target-is-expense trigger, `UNIQUE` case-insensitive `account.name`, date/time format `CHECK`, or index on `transactions.to_account_id`; `deleteAccountIfUnused` calls `.get()` without `limit(1)`; two full-table live streams (`watchTransactions` + `allTransactionsIncludingDeletedProvider`) run simultaneously; `step7b_drift_database_test.dart:445-555` checks names only and prints `EXPLAIN QUERY PLAN` without asserting no `SCAN`. **Verified** (temp B-tree sort at 5k+ rows **Suspected**).
11. **REL-3 (`koshya_prefs.json` corruption silently overwrites file & swallows write errors):** `lib/data/local/file_app_prefs_repository.dart:33-43, 55-64`. Any single-key save after corruption wipes `profile_name`, `onboarding_completed`, and legacy keys; failed writes leave UI out of sync with disk. **Verified**.
12. **REL-4 (`createPreMigrationSafetyCopy` lacks WAL checkpoint & retention limit):** `lib/data/drift/koshya_database.dart:104-114`, `database_safety.dart:166-195`. Dormant at `schemaVersion == 1`, but on v2+ copies `dbFile` inside `onUpgrade` without checkpointing WAL and leaves unbounded `.bak` copies on crash loops; `_SimulatedV2Database` overrides `onUpgrade` so real `KoshyaDatabase.onUpgrade` is untested. **Verified**.
13. **RLS-2 (R8/minification/shrinking not configured & no `proguard-rules.pro`):** `android/app/build.gradle.kts:33-40`. Confirm consumer rules for `local_auth`, `sqlite3`/`sqlite3mc` FFI symbols, `cryptography`, and `flutter_secure_storage` before enabling R8, then smoke-test `--release` on device. **Verified (config) / Suspected (rules needed if R8 enabled)**.
14. **RLS-3 (`android:label="koshya"` lowercase in manifest & built APK):** `android/app/src/main/AndroidManifest.xml:3`. Change to `"Koshya"`. **Verified**.
15. **COD-1 (Raw `fontWeight:` / `fontSize:` literals outside `lib/ui/tokens/`):** 21 hits (`home_screen.dart`, `transaction_detail_screen.dart`, `k_figma_primitives.dart`, `k_floating_tab_bar.dart`, `onboarding_screens.dart`, `backup_sheets.dart`), including `KAvatar` `fontSize: size * 0.42` which drops `< 12` if `size < 28.6`. **Verified**.
16. **COD-2 (Duplicated `AccountPickerSheet` & hand-rolled `showModalBottomSheet` bypassing `KSheet`):** `add_transaction_sheet.dart:54, 323, 1186, 1308`, `refund_sheet.dart:381`, `activity_screen.dart:100, 618`, `category_picker_sheets.dart:64, 133, 194, 294, 571`. Duplicates boilerplate and drops `KSheet`'s drag-to-dismiss + accessible tap-to-close drag handle. **Verified**.
17. **A11Y-2 / PERF-2 (Additional unrecorded a11y & perf defects):** Add sheet close button hit-box clipped to `44×44` (`add_transaction_sheet.dart:484-496`), 0 dp gaps between adjacent controls (`From`/`Swap`/`To`, `Clear`/`Filters`, `Prev`/`Next`, picker rows), non-text `silver` (`2.30:1`) and `surfaceMuted` (`1.48:1`) contrast, inert `"Profile"` avatar on Home, `KTextField` outer `Semantics(textField: true)` (**Suspected** duplicate TalkBack node), stacked `BackdropFilter`s (up to 6–8 across chained sheets), `KFloatingTabBar` laying out 4 `TextPainter`s every build, `KButton` running 3 nested `TweenAnimationBuilder`s with unused outputs, and `_BlendedStickyHeaderBackdrop` `localToGlobal` + `saveLayer` per pinned header. **Verified** except where marked Suspected.

### Low / Informational (Summary)

- **SEC-10:** `swapEncryptedDatabaseAtomically` never cleans orphaned `.pre_restore.bak` when `dbFile` exists; `parseAndValidateBackupPayload` lacks string length/control-char caps, allows non-UTC timestamps, concatenates `'$token:$categoryId'`, silently defaults missing `pending_detections`, requires `appearance` to be a `String`, and accepts weak header KDF minimums (`mem >= 64, iters >= 1`); `KTextField` omits `enableIMEPersonalizedLearning: !widget.obscureText`; `AppLockController.verifyPin()` lacks internal re-entrancy guard; `DatabaseErrorApp` doesn't gate restore behind PIN (reasonable emergency recovery UX); `hideInRecents` (`FLAG_SECURE`) defaults to `false`; locked `Offstage` lacks `ExcludeFocus`; `configureEncryptedSqlite` interpolates `$cipher` without allowlist (constant `'chacha20'` today); `applyRestoredPrefs` hardcodes `onboardingCompleted: true`; no weak-PIN blocklist (`000000`, `123456`); Dart `String` passphrases/PINs cannot be zeroized; `MainActivity.kt:18` lacks explicit type guard on `enabled` arg (caught on Dart side). **Verified** (`ExcludeFocus` behavior **Suspected**).
- **FIN-9:** `Money.parse` accepts malformed comma grouping (`"1,2,3"`) and trailing decimal (`"5."`); `parseOpeningBalanceInput` rejects `"₹-100"`; category % rounds independently (can sum to `101%`); `Drift` vs `InMemory` Unicode `lower()`, account sort case-sensitivity (`"HDFC"` vs `"axis"`), `created_at` microsecond tie-break (`'Z' > '0'`), and refund-of-deleted-expense category resolution; amount search misses `"450.00"` and collapses `"1 2"` to `"12"`. **Verified**.
- **COD-3:** Unused `cupertino_icons`, unused `assets/logo_splash.png`, 20 `.gitkeep` files (incl. empty `lib/domain/suggester/`, `lib/domain/lock/`, `lib/domain/backup_crypto/`), heavy 512×512 category PNGs (`1.83 MB` across 15 files — downsizing to 192–256 grayscale+alpha saves ~70–85%), unused tokens (`segmentedVisualHeight`, `tileIconSize`, `chipToggle`, `dailyBarStep`, `sparklineScrub`, `splashWordmarkDelay`, `splashTaglineDelay`, `liveDotDelay`, `glassBlur`, `thumbRing`, `canvasSticky`, `thumb`), zero-prod-use UI components (`KTabPageScaffold`, `KCard`, `KHeroSurface`, `KListRow`), unused exported functions/params (`router.dart:149` `tabIdx` + mutable `lastKind`), outdated doc comments, `pubspec.yaml:2` `"A new Flutter project."`, 25 files `>= 500` lines, 4 skipped exporter scripts living in `test/`, `avoid_print` ignores in tests, `KGlass`/`KTopFade` reallocating `ImageFilter` every build, `KSparkline` reference equality on `values`, `KDailyBars` 31 `TweenAnimationBuilder`s, `KAmbientGlow` copying `KPalette` every paint, `KLogoMark` double-announcing `"Koshya"` on About, disabled `Swap` icon staying white, `KDailyBars` ~10.3 dp bar tap width, `app_lock_settings_screen.dart:262` imprecise Keystore wording, `about_screen.dart:39` `"Version unavailable in preview"` fallback in release, `build.gradle.kts:18` stale `// TODO:`. **Verified**.

---

## Line-by-Line Audit of `PrivacyScreen` (`lib/features/about/privacy_screen.dart`)

| Line | Claim Summary | Verdict |
|---:|---|---|
| 49 | Encrypted SQLite (`SQLite3 Multiple Ciphers`, `chacha20`), on phone only | **Mostly accurate** (omits `keyword_hint`/`pending_detection` tables and leftover `.bak` encrypted files). |
| 50 | Random 256-bit key "stored in Android Keystore via secure storage", separate from PIN | **Imprecise** — AES-256-GCM ciphertext stored in `SharedPreferences`, key-wrapped by Android Keystore RSA-OAEP; shares namespace with app lock (`resetOnError: true` links them — SEC-1). |
| 51 | No accounts, servers, analytics, crash-reporting, ads, no `INTERNET` in release; bundled assets | **Verified**. |
| 52 | Profile name, onboarding, last backup date, Hide in recent apps stored as plain JSON | **Verified** (preserves unknown keys like legacy `appearance`). |
| 53 | Cloud backup & D2D transfer disabled (`allowBackup=false`, extraction & backup rules) | **Verified in compiled APK** (`res/Qq.xml`, `res/4j.xml`). |
| 61 | `USE_BIOMETRIC` + `USE_FINGERPRINT` only; Koshya never receives biometric data | **Verified**. |
| 62 | No broad storage permission; SAF grants only the single chosen file | **Verified** (nuance: restore copies encrypted file to `cacheDir/file_picker/` — SEC-9). |
| 63 | No `INTERNET` in release; debug/profile only for Flutter tools | **Verified**. |
| 64 | No SMS, contacts, camera, mic, location, or notification permissions | **Verified**. |
| 72 | `.koshya` contents (incl. deleted/voided, refund links, legacy hints, pending, name, onboarding) | **Verified** (minor: also includes hardcoded `'appearance': 'dark'`; restore forces `onboardingCompleted: true`). |
| 73 | Never contains DB key, PIN, PIN hash, or Hide in recent apps | **Verified**. |
| 74 | Argon2id + AES-256-GCM; forgotten passphrase unrecoverable | **Verified**. |
| 75 | Saved file sits where user chose; destination rules apply | **Accurate**. |
| 83 | App lock & Hide in recent apps behavior | **Omission** — doesn't mention `Hide in recent apps` is **off by default**, 30s grace window, or `BIOMETRIC_WEAK` acceptance. |
| 84 | Limits against rooted/compromised phones, malware, unlocked shoulder-surfing | **Accurate**. |
| 85 | PIN hash "in Android Keystore", delays "survive restarts", "never auto-erases" | **Overclaimed / inaccurate** — hash is in `SharedPreferences` wrapped by Keystore; clock change bypasses delay (SEC-3); `resetOnError: true` can auto-erase keys (SEC-1); `loadConfig()` fails open (SEC-2). |
| 93–94 | Clearing data / uninstall & forgotten PIN recovery | **Verified**. |

---

## Compliance (Licences, Advisories, Android 2026 Rules & India DPDP)

1. **Dependencies & Licences (`128` resolved packages checked):**
   - Runtime Android dependencies are all permissive (`MIT`, `BSD-3-Clause`, `Apache-2.0`).
   - Only non-permissive package: **`dbus 0.8.1` (`MPL-2.0`)**, transitive via `file_picker_linux` — **verified NOT compiled into `libapp.so`**.
   - Bundled font: `Geist` (`SIL OFL 1.1`), licence bundled at `assets/fonts/licenses/Geist-OFL.txt` and registered in `LicenseRegistry`. `InstrumentSerif` fully removed.
   - Custom icons: owner-supplied PNGs in `assets/category_icons/` and `assets/logo_icon.png` (confirm owner holds full usage/redistribution rights before sharing publicly).
2. **Known Advisories & Outdated Packages:**
   - **CVE-2026-38093 (`file_picker <= 10.3.10` path traversal):** **Not affected / patched.** Verified directly in `android_file_picker-2.4.1/android/src/main/kotlin/.../PickerPaths.kt` (`uniqueCachedFile` enforces canonical path containment + throws `SecurityException`). `URLConnection` in `FileUtils.kt:337` is strictly offline magic-number MIME sniffing (`guessContentTypeFromStream`).
   - **CVE-2026-27704 (Dart `< 3.11.0` / Flutter `< 3.41.0` pub Zip-Slip):** Current dev machine runs Flutter `3.50.2` / Dart `^3.14.2` — patched.
   - **`sqlite3 3.9.3` -> `3.9.4` available** (bundles `sqlite3mc 2.7.0`, updated SQLCipher `4.21.0`). Check `3.9.4` changelog periodically for upstream SQLite fixes; `HttpClient` hit in `sqlite3` is strictly inside build-time `lib/src/hook/compile/description.dart`.
   - **`cryptography 2.9.0`:** Pure-Dart Argon2id fallback (`DartArgon2id`) runs inside `Isolate.run` — works offline with zero extra native dependency, though slower than native C Argon2id (and more sensitive to DoS if header params aren't tightened — SEC-4).
3. **Android 2026 Target SDK & Sideloading Rules:**
   - **Target API level:** Verified `targetSdk=36` (Android 16) in the built release APK — **meets** Google Play's August 31, 2026 requirement (`API 36+`).
   - **Android Developer Verification (2026–2027):** Pilot enforcement started **September 30, 2026** (Brazil, Indonesia, Singapore, Thailand) and expands **globally in 2027**. Sideloading remains allowed, but unverified developer APKs hit a friction-heavy "advanced flow" warning (or block on participating stores). To share smoothly with friends in 2027+, plan to register signing identity in the Android Developer Console (Google offers limited-distribution options for hobbyists/students sharing with a small number of devices). *Flagged to verify exact console tier/fees closer to distribution.*
4. **India Data Protection (DPDP Act 2023 & DPDP Rules 2025 — *flag for legal check, NOT legal advice*):**
   - Section 3(c)(i) exempts processing by an individual for *personal or domestic* purposes. **Distributing APKs to friends/others** may move outside strictly domestic/personal use — even though Koshya is 100% offline/local-only with no server, the Act has **no blanket local-only exemption** if deemed non-personal/public/commercial distribution (full enforcement phasing extends into May 2027). If you ever expand beyond casual personal sharing (or publish on Play), get quick Indian legal advice covering notice/consent, reasonable security safeguards (fixing SEC-1/2/3/RLS-1!), and grievance/erasure wording.

---

## Concrete Breaking Test Cases (Traced from Source)

1. `Money.fromPaise(-9223372036854775808).format()` → returns `'−₹9,22,33,72,03,68,54,77,58.-92'` instead of `'.08'` (**FIN-5**).
2. `Money.parse('1,2,3')` → succeeds as `₹123` despite docstring saying malformed commas fail (**FIN-9**).
3. `parseOpeningBalanceInput('₹-100')` → fails with `negativeNotAllowed` (`'-₹100'` succeeds) (**FIN-9**).
4. Backup JSON with expense `6e18`p + two confirmed refunds `5e18`p → `parseAndValidateBackupPayload` returns **Success** due to int64 wrap (**SEC-5**).
5. One expense on `2026-12-25` with `today = 2026-11-30` → Home & Insights throw **`StateError: No element`** (**FIN-2**).
6. Nov expense `₹1,000`, Dec refund `₹600` (no Dec expense) → Home shows `−₹600`, Insights shows **`+₹600`** labeled `"Spent"` (**FIN-3**).
7. Dec `Food` `₹1,000` + Dec `Shopping` refund `₹600` (of Nov purchase) → Spent = `₹400`, `"By category"` shows only `Food: ₹1,000 (100%)` (**FIN-4**).
8. Three expenses `[₹100, ₹100, ₹400]` → category percentages `17 + 17 + 67 = 101%` (**FIN-9**).
9. March 30 (`Food = ₹1,000`, `₹200` on Mar 29–30) vs Feb 28 (`₹500`) → UI says `"Days 1–28: ₹1,000 compared with ₹500 in February"` (**FIN-6**).
10. Expense `E` (`₹500`, Dec 5) + refund `R` (`₹200`, Dec 6) → Edit `E` via UI to `Income`/`Transfer` or `Dec 10` → **succeeds**, corrupting DB and breaking backup restore (**FIN-1**).
11. `saveTransaction(id: E.id, type: refund, refundOfId: E.id, amount: ₹100)` → overwrites `E` into a **self-referencing refund** (**FIN-1**).
12. `watchActivity(kind: spent, includeLinkedRefunds: true, searchText: 'food')` → InMemory returns `[E, R]`; Drift returns `[E]` only (**PAR-1**).
13. Legacy `keyword_hint` with `hits = 0` (allowed by SQLite `CHECK (hits >= 0)`) → exported `.koshya` fails restore (**PAR-2**).
14. Accounts `'axis'` and `'HDFC'` (both `upi`) → Drift returns `['HDFC', 'axis']`; InMemory returns `['axis', 'HDFC']` (**FIN-9**).
15. Expense `₹450` + search `'450.00'` → returns empty in both Drift and InMemory (**FIN-9**).

---

## Product Recommendations & Removal Candidates

| Item | Recommendation | Reason |
|---|---|---|
| **Home** | **Keep (Simplify)** | Dynamic greeting by hour (not hardcoded `"Good evening"`), make top-right avatar open name editor (or remove `"Profile"` semantics), change empty title from `"Home"` to `"No transactions yet"`, swap `_QuickActionPill` to `KGlassControlSurface`, add Refunds note + align sparkline projection. |
| **Activity** | **Keep (Polish)** | Core daily screen; migrate Filters sheet to `KSheet` + `SingleChildScrollView`, add `8 dp` gap between Clear and Filters. |
| **Insights** | **Keep (Simplify)** | Remove/isolate hardcoded preview `refMatch` fake categories inside `insights_screen.dart:120-137, 397`; fix FIN-3/FIN-4/FIN-6. |
| **More** | **Keep (Simplify)** | Hide unfinished **`Review inbox`**; tuck **`Database health`** under About/Troubleshooting or `kDebugMode`. |
| **Review inbox** (`/home/review`) | **Remove / hide until Phase 6** | Permanently empty in release builds with misleading `"Found on this phone"` copy and missing error guards. |
| **Accounts** (`/more/accounts`) | **Simplify** | Remove duplicate `+` (keep full-width bottom `Add account` button, drop header icon). |
| **Transaction Detail** | **Keep (Fix)** | Add `try/catch` to delete/void/unvoid; show `Voided` badge on voided refunds; guard large-text `Edit`/`Delete`. |
| **Add / Edit & Refund sheets** | **Keep (Fix)** | Extract shared scrollable `showAccountPickerSheet`, fix `−₹0` contrast, close hit-box (`44→48`), `Swap` icon tint & gaps, and `FIN-1` edit guards. |
| **Backup / Restore sheets** | **Keep (Simplify)** | Remove **`Learned hints: N`** row from Restore confirm (keep in JSON for v1 compat), replace ALL-CAPS `"REPLACES"`, add passphrase visibility toggle + busy indicator + error guard. |
| **App lock & Settings** | **Keep (Polish)** | Fix SEC-1/2/3/6, fixed `32 dp` error height, and `"Export backup first"` resume flow. |
| **Splash** (`/splash`) | **Remove (or dev-only)** | Never opened on cold start or from any button in UI. |
| **Onboarding** | **Keep (Fix)** | Fix false slide 1 copy **`"Categories follow quietly."`**, return to `More` when replayed, remove fixed `120 dp` button width. |
| **About & Privacy** | **Keep (Polish)** | Fix `'Version unavailable in preview'` release fallback; align Privacy claims with SEC-1/2/3/8/9; simplify jargon. |
| **Dead code / assets / deps** | **Remove** | `cupertino_icons` (`pubspec.yaml:36`, bundled `848 B` font), `assets/logo_splash.png` (confirm archive vs delete), 20 `.gitkeep` files + empty `suggester/`/`lock/`/`backup_crypto/` dirs, `KTabPageScaffold` (plus evaluate `KCard`/`KHeroSurface`/`KListRow`), unused tokens, dead `tabIdx`/`lastKind` in `router.dart`, move 4 skipped exporter scripts out of `test/`. |

---

## Oversized Files (`>= 500` lines under `lib/`)

`koshya_database.g.dart` (4704, generated), `design_system_gallery_screen.dart` (1399, debug), `add_transaction_sheet.dart` (1391), `categories_screen.dart` (1271), `activity_screen.dart` (1081), `add_transaction_logic.dart` (1061), `demo_data.dart` (950, preview/test), `home_screen.dart` (867), `category_picker_sheets.dart` (861), `k_floating_tab_bar.dart` (809), `onboarding_screens.dart` (783), `drift_backup_service.dart` (770), `app_lock_settings_screen.dart` (689), `k_figma_primitives.dart` (648), `drift_transaction_repository.dart` (646), `transaction_detail_screen.dart` (636), `accounts_screen.dart` (627), `backup_payload.dart` (591), `k_sparkline.dart` (576), `main.dart` (558), `monthly_summary.dart` (551), `insights_screen.dart` (545), `backup_sheets.dart` (540), `more_screen.dart` (536), `k_segmented_control.dart` (503).

---

## What Was NOT Audited / Could Not Be Checked

1. **On-device runtime behavior:** Real `logcat` output from the Flutter engine/plugins, actual `FLAG_SECURE` rendering across OEM launchers, hardware-backed Keystore (TEE vs StrongBox) behavior on `RMX5061`, `local_auth` `persistAcrossBackgrounding` hang on physical devices, `file_picker` cache residue on Android 10–16, real TalkBack navigation across `KTextField` / `KDailyBars`, and real grayscale/sunlight checks.
2. **Release APK native binary internals:** Did not disassemble/audit `libsqlite3mc.so` C source, `libflutter.so`, or `libdartjni.so`, nor test an R8-minified release build (since R8 is not currently enabled).
3. **Full transitive dependency source:** Targeted inspections only for `flutter_secure_storage-11.2.0`, `android_file_picker-2.4.1`, `local_auth_android-2.4.0`, `cryptography-2.9.0`, and regex scans for network/licence across the 128 resolved packages; did not manually audit `drift`, `sqlite3`, `jni`, `go_router`, or `flutter_riverpod` internals.
4. **Upgrade-install test on real device:** Did not install `5c42c1e` over an older database build with real user data (per read-only rule — do not touch owner's phone).
5. **External legal/policy certainty:** India DPDP Act 2023/Rules 2025 scope for informal friend-sharing and final 2027 Google Developer Verification fee/tier rules require checking official portals or legal advice closer to public release.
6. **Live phone profiling after recent UI commits:** CPU/FPS was not re-measured on `RMX5061` after the unified glass and Geist commits.

---

## Recommended Fix Order (Small, Safe, High-Impact Batches)

1. **Batch 1 — Data-loss & Keystore safety (before adding any more users/data):**
   - `SEC-1`: `AndroidOptions(resetOnError: false)` + separate app lock namespace (safely preserving DB key namespace).
   - `SEC-2`: Fail closed in `SecureAppLockStore.loadConfig()` / `loadAttempts()`.
   - `REL-1` & `REL-2`: Fix `wal_checkpoint` swallow + guard `reopenOld()` + stop `recoverFromUnreadableDatabase()` from overwriting Keystore key on thrown error + share staging-DB verification helper with row-count check.
   - `ERR-1`: Add `try/catch` + busy state to `TransactionDetailScreen` delete/void/unvoid, `ReviewScreen`, and `applyRestore`.
2. **Batch 2 — Financial & invariant correctness:**
   - `FIN-1`: Validate `existingTx` and active refund invariants on edit / `saveTransaction` (and lock kind switch / `maxDate` in `AddTransactionSheet`).
   - `FIN-2`: Fix empty-month `StateError` crash on clock rollback / future-dated rows.
   - `FIN-3`, `FIN-4`, `FIN-5`, `FIN-6`, `FIN-7`, `FIN-8`: Fix Insights negative Spent sign, negative category reconciliation, `Money._minInt` modulo, March/Feb comparison window, Home sparkline projection & refund note, voided refund badge.
   - `SEC-5` & `PAR-2`: Bound backup `amount_paise`/`opening_paise`/`hits`, allow `hits == 0`, add missing refund date/target checks.
3. **Batch 3 — Security & reliability hardening:**
   - `SEC-3` & `SEC-6`: Monotonic clock for background lock & PIN cooldown; max timeout for `runWithLockSuspended`.
   - `SEC-4` & `SEC-9`: File-size pre-check + tighter Argon2id header caps + clear `file_picker` cache after restore.
   - `REL-3`, `REL-4`, `PAR-1`, `PAR-3`: Safe corrupt `koshya_prefs.json` backup, WAL-safe pre-migration copy + retention cap, Drift refund-category search parity, missing `to_account_id` index.
   - `SEC-10`: `enableIMEPersonalizedLearning: false`, `verifyPin()` re-entrancy guard, `ExcludeFocus` when locked.
4. **Batch 4 — Friend-facing product, a11y, perf & cleanup:**
   - Hide `Review inbox`, remove `"Learned hints"` from Restore confirm, fix Onboarding slide 1 copy & Replay `Skip`, fix `Home` greeting/avatar/empty title, remove duplicate `+` on `Accounts`, update `PrivacyScreen` copy for 100% accuracy.
   - Fix `−₹0` contrast (`A11Y-1`), replace `KGlass` on Home `_QuickActionPill` with `KGlassControlSurface` (`PERF-1`), hoist `TextPainter` in `KTxRow`, fix Add sheet `44→48` close hit-box & `0→8 dp` gaps, migrate sheets to `KSheet` + shared scrollable `showAccountPickerSheet`, fix `200%` text risks (`pin_pad`, `onboarding`, `accounts`).
   - Remove unused `cupertino_icons` (with approval), `.gitkeep`s, empty dirs, `KTabPageScaffold`, downsize 512×512 category PNGs, move 4 skipped exporters out of `test/`.
5. **Batch 5 — Release build for friends:**
   - Change `android:label="Koshya"`, update `pubspec.yaml` description & remove stale Gradle TODO, create private release keystore **outside git**, configure signing, test R8/ProGuard if enabled, build `--split-per-abi` APKs, verify upgrade-in-place + backup/restore on real phone, and review Android Developer Verification requirements before 2027 sideloading rollout.
