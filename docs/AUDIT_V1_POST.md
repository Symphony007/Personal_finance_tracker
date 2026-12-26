# Koshya — Post-v1.0.1 Fresh-Eyes Audit

**Date:** 2026-12-27  
**Audited revision:** `main` at `30d6baf` (`v1.0.1+2`)  
**Mode:** Strictly read-only — zero production files modified or deleted; temporary reproduction test (`test/_audit_repro_tmp_test.dart`) was executed and removed cleanly before completion. Phone, `android/key.properties`, and keystores were not touched, and no secrets are recorded here.

---

## Executive Summary & Baseline Verification

| Check | Command / Source | Result |
|---|---|---|
| Static analysis | `flutter analyze` | **0 issues** (`58.6s`) |
| Automated tests | `flutter test --reporter compact --timeout 60s` | **365 passed, 0 failed** (`0` skipped — 4 exporter scripts moved to `tools/design_export/`) |
| Temporary repro suite | `flutter test test/_audit_repro_tmp_test.dart` (then deleted) | **12 bugs reproduced live**; `BytesBuilder.toBytes()` suspicion disproved; `Money._minInt` fix confirmed |
| Tracked/history sensitive files | `git ls-files` & `git log --all --name-only` | **0** `.jks`, `.keystore`, `.db`, `.sqlite*`, `.koshya`, `.env`, `.apk`, `key.properties`, or `local.properties` |
| Git history secret regex scan | `git log --all -p -- lib android assets pubspec.yaml docs/DECISIONS.md README.md` | **2 hits**, both verified as `keystoreProperties` references in Gradle (0 secrets) |
| Logs & network in `lib/` | Regex scan for `print`/`debugPrint`/`log(` and `HttpClient`/`WebSocket`/`package:http`/`google_fonts` | **0 hits** |
| Release APK (`releases/Koshya-1.0.1-arm64.apk`) | `aapt2 dump badging`, `permissions`, `xmltree` | `dev.deep.koshya`, `versionCode=2002`, `versionName=1.0.1`, `compileSdk=36`, `targetSdk=36`, `application-label='Koshya'`, `allowBackup=false`, `fullBackupContent` & `dataExtractionRules` set |
| Release APK permissions | `aapt2 dump permissions` | `USE_BIOMETRIC`, `USE_FINGERPRINT`, `ACCESS_NETWORK_STATE`, `WAKE_LOCK` (Media3/`video_player`), `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. **Zero** `INTERNET`, storage, SMS, contacts, camera, mic, location, or notification permissions |
| Release APK signing | `apksigner verify --print-certs` | Signed with owner's release certificate (NOT `CN=Android Debug`) |
| Release APK bundled assets | Zip inspection of `assets/flutter_assets/` | `Geist` (3 weights + OFL), `splash_intro.mp4` (`342 KB`), `logo_icon.png` (`35 KB`), 21 `category_icons/*.png` (`~2.25 MB` raw). **No** `logo_splash.png`, **no** `CupertinoIcons.ttf`, **no** `InstrumentSerif` |

### Summary of New & Remaining Findings

- **Bugs & glitches:** 2 High, 11 Medium, 8 Low
- **Security & privacy:** 1 High, 4 Medium, 2 Low
- **Redundant / dead code:** 11 proven items (+ 1 non-dead PNG size optimization note) (dead 156-line SQL query path, unused repo wiring, dead `StatefulWidget`, dead router params, empty `setState` warmup loop, unused tokens/helpers, untracked-in-pubspec asset, duplicated picker sheet, 1 `.gitkeep`)

---

## 1. Bugs & Glitches

### High

#### BUG-1 — Tapping a tab from a sub-route leaves the old tab page visible while the bar and route switch
- **Severity:** High · **Status:** **Confirmed** (reproduced by temp widget test `REPRO 6`)
- **Location:** [shell.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/shell.dart#L215-L230), [shell.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/shell.dart#L253-L258)
- **How to reproduce:**
  1. Go to **More** (tab index 3).
  2. Open **Accounts** (`/more/accounts`, so `isSubRoute == true`).
  3. Tap **Home** in the floating tab bar.
  4. `_selectTab` sets `_lastTab = KoshyaTab.home`, calls `context.go('/home')`, and skips `_syncPagerToTab(tab, animate: true)` because `isSubRoute` is `true` (line 228). On the next build, `selectedTab != _lastTab` (line 253) is `false`, so `_syncPagerToTab` never runs. Result: route is `/home`, tab bar highlights **Home**, `PopScope` acts as Home, yet `PageView.controller.page` stays stuck at `3.0` (**More**).
- **User impact:** Screen content completely disagrees with the active tab bar highlight and back-button behavior after switching tabs from any sub-route (Accounts, Categories, App lock, About, Privacy, Database health, Transaction Detail opened from Home).
- **Proposed fix:** Call `_syncPagerToTab(tab, animate: false)` inside a post-frame callback when leaving a sub-route (or track `_lastSyncedPagerTab` separately from `_lastTab`, jumping whenever `PageView` becomes visible again and `controller.page` differs from `selectedTab.index`).
- **Effort:** Small · **Risk:** Low

#### BUG-2 — Editing a transaction from an archived account silently moves it to an active account
- **Severity:** High · **Status:** **Confirmed** (reproduced by temp unit test `REPRO 1`)
- **Location:** [add_transaction_logic.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_logic.dart#L604-L645), [add_transaction_controller.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_controller.dart#L55-L75)
- **How to reproduce:**
  1. Create an account `"Old Bank"`, record an expense (or transfer) on it, then archive `"Old Bank"`.
  2. Open Edit on that transaction (`editingTransaction` keeps `accountId = oldBank.id`, `userPickedAccount = true`).
  3. Whenever `accountsStreamProvider` (active accounts only) or `recentTransactionsProvider(1)` emits while the sheet is open, `applyContextDefaults` checks `eligibleIds.contains(_state.selectedAccountId)` → `false` (because archived IDs are excluded from `eligibleIds`), and silently overwrites `selectedAccountId` (and `toAccountId` on transfers) to `"Cash"` or `"UPI"`.
- **User impact:** Silent modification of financial records and historical account balances when a user edits only the note or amount of an old transaction on an archived account.
- **Proposed fix:** In `applyContextDefaults`, when `_state.isEditing` is `true`, never replace `_state.selectedAccountId` or `_state.toAccountId` if they already match the baseline (or exist in `allAccounts`).
- **Effort:** Small · **Risk:** Low

### Medium

#### BUG-3 — `"+ New"` matching an archived category promises `"(will restore on Save)"`, then leaves it archived
- **Severity:** Medium · **Status:** **Confirmed** (reproduced by temp unit test `REPRO 2`)
- **Location:** [add_transaction_logic.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_logic.dart#L860-L879), [add_transaction_logic.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_logic.dart#L938-L945), [drift_transaction_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/drift/drift_transaction_repository.dart#L118-L138), [in_memory_transaction_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/memory/in_memory_transaction_repository.dart#L94-L115)
- **How to reproduce:** Archive category `"Gym"`. In **Add transaction**, tap **New**, enter `"Gym"` (UI displays `"Matches archived 'Gym' (will restore on Save)"`), tap **Use existing**, then tap **Save**. `buildValidatedDraft` sends `categoryId: existing.id, newCategory: null`, and both repositories only unarchive when `newCategory != null`. `"Gym"` remains archived.
- **User impact:** Misleading UI promise; category stays hidden from quick chips after save.
- **Proposed fix:** Either send `newCategory: NewCategoryInput(name: existing.name, iconKey: existing.iconKey)` when saving a user-confirmed restore of an archived match (with an explicit restore flag), or change the notice to say the category stays archived unless restored in Categories.
- **Effort:** Small · **Risk:** Low

#### BUG-4 — Biometric prompt fires immediately on cold start on top of the playing intro video
- **Severity:** Medium · **Status:** **Confirmed** (reproduced by temp widget test `REPRO 7`)
- **Location:** [app.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/app.dart#L345-L378), [app_lock_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_screen.dart#L34-L42)
- **How to reproduce:** Enable app lock with biometrics, cold-start with `playIntroOnStart: true`. `AppLockScreen` mounts underneath `IntroVideoOverlay`, so `initState()` schedules `addPostFrameCallback` → `_maybePromptBiometricOnce()`, firing Android's biometric dialog while `IntroVideoOverlay` is still covering the screen (which also pauses the app and triggers `_completeImmediately()` on the video).
- **User impact:** Jarring cold-start UX; video cuts off abruptly or biometric prompt competes with the intro video; `_triedAutoBiometric` is already consumed.
- **Proposed fix:** Pass `autoPromptBiometric: !_showingIntro` to `AppLockScreen` (or delay mounting `AppLockScreen` until intro finishes, keeping the real content `Offstage` while locked and during intro).
- **Effort:** Small · **Risk:** Low

#### BUG-5 — Non-scrolling sheets inside `KSheet` overflow when content exceeds viewport height
- **Severity:** Medium · **Status:** **Confirmed** (reproduced for `_RefundAccountPickerSheet` by temp widget test `REPRO 8`)
- **Location:**
  - [k_sheet.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_sheet.dart#L130) (`Flexible` caps height but does not scroll non-scrolling children)
  - [refund_sheet.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/refund_sheet.dart#L381-L479) (`_RefundAccountPickerSheet` — raw `Column`)
  - [add_transaction_sheet.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_sheet.dart#L1299-L1395) (`_AccountPickerSheet` — raw `Column`)
  - [activity_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/activity_screen.dart#L618-L745) (`_ActivityFiltersSheet` — raw `Column`, not even `KSheet`)
  - [app_lock_settings_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_settings_screen.dart#L459-L510) (`_EnableBiometricPromptSheet` — raw `Column`)
  - [add_transaction_sheet.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/add_transaction_sheet.dart#L1399-L1455) (`_DiscardEntrySheet` — raw `Column`, not `KSheet`)
- **How to reproduce:** Create 19 UPI accounts, open **Add refund** on `393×640`, tap **UPI** → `RenderFlex overflowed`. Similarly, `_ActivityFiltersSheet` and `_EnableBiometricPromptSheet` lack scroll wrappers at high text scale / landscape.
- **User impact:** Yellow/black overflow stripes (debug) and unreachable/clipped rows or buttons (release).
- **Proposed fix:** Extract a shared scrollable `showAccountPickerSheet` (also fixes `COD-2`), and wrap `_ActivityFiltersSheet`, `_EnableBiometricPromptSheet`, and `_DiscardEntrySheet` in `KSheet` + `SingleChildScrollView`.
- **Effort:** Small–Medium · **Risk:** Low

#### BUG-6 — Home Recent and Activity display `"Account"` instead of archived account names
- **Severity:** Medium · **Status:** **Confirmed** (reproduced on Home by temp widget test `REPRO 12`)
- **Location:** [home_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/home/home_screen.dart#L122), [activity_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/activity_screen.dart#L131)
- **How to reproduce:** Create `"Old HDFC"`, add an expense or transfer, archive `"Old HDFC"`. Both Home Recent and Activity watch `accountsStreamProvider` (active-only) instead of `allAccountsStreamProvider`, so subtitles render `"Food · Account"` / `"Transfer · Account → Cash"` (unlike Transaction Detail, which uses `allAccountsStreamProvider`).
- **User impact:** Historical transactions lose their account label after archiving an account. Also in Activity, `showAccount` (`accounts.length > 1`) can falsely hide the account name when only 1 active + 1 archived account exist.
- **Proposed fix:** Watch `allAccountsStreamProvider` for display name lookups (while keeping `accountsStreamProvider` for pickers and `showAccount` counting active accounts or distinct accounts used).
- **Effort:** Small · **Risk:** Low

#### BUG-7 — `"Backup restored"` toast is silently swallowed on the real Android app
- **Severity:** Medium · **Status:** **Confirmed** (code trace; in-memory tests miss host `ProviderScope` rebuild)
- **Location:** [main.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/main.dart#L218-L250), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L118-L135), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L420-L433)
- **How to reproduce:** On Android (`lib/main.dart`), restore a valid `.koshya` backup from **More** or **Profile**. `_swapDatabase` calls `setState(() { _openedDb = nextOpened; ... })`, which changes `ProviderScope(key: ValueKey(db))` immediately while `_RestoreConfirmSheet` is still awaiting `onConfirm()`. That unmounts the sheet and caller, so `if (!mounted) return;` exits before popping or showing `KToast.show(context, message: 'Backup restored')`.
- **User impact:** App jumps silently to Home with no confirmation message that restore succeeded.
- **Proposed fix:** Set a `_showRestoredToastPending = true` flag in `_KoshyaDbHostState` and show the toast once via a post-frame callback after the rebuilt `KoshyaApp` mounts (or return the result before triggering the key swap).
- **Effort:** Small · **Risk:** Low

#### BUG-8 — `swapEncryptedDatabaseAtomically` rollback runs with `reopened` still open if cleanup or prefs update throws
- **Severity:** Medium · **Status:** **Confirmed** (code inspection)
- **Location:** [drift_backup_service.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/drift/drift_backup_service.dart#L593-L635)
- **How to reproduce:** In `swapEncryptedDatabaseAtomically`, if `openEncryptedKoshyaDatabaseAtFile` (line 593) and the `SELECT count(*)` check succeed, and then `bakFile.delete()` (line 607) or `sidecarBak.delete()` throws (IO error / locked file), the `catch (_)` block runs **without closing `reopened`**, calls `_deleteDbAndSidecars(dbFile)` on the live open SQLite database, renames `bakFile` over it, and tries to reopen old.
- **User impact:** Rare IO failure during post-swap cleanup could corrupt/leak handles on the newly restored database or trigger an unnecessary rollback to the pre-restore DB.
- **Proposed fix:** Move `bakFile.delete()` and `sidecarBak.delete()` outside the rollback `try/catch` (wrap cleanup in its own non-fatal `try/catch` after marking swap committed), and close `reopened` in `catch` if rollback actually triggers before swap commits.
- **Effort:** Small · **Risk:** Low

#### BUG-9 — `CategoriesScreen` lacks `try/catch` around `updateCategoryIcon`, `archive`/`unarchive`, and `countAllTransactions`
- **Severity:** Medium · **Status:** **Confirmed** (code inspection)
- **Location:** [categories_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/categories/categories_screen.dart#L371), [categories_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/categories/categories_screen.dart#L431-L432), [categories_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/categories/categories_screen.dart#L448), [categories_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/categories/categories_screen.dart#L862)
- **How to reproduce:** Trigger a storage/busy exception during icon update, archive/unarchive, or opening the delete/merge sheet. Unlike `rename`/`merge`/`delete`, these 4 calls lack `try/catch`, so unhandled async exceptions escape and `_changeIcon` / `_toggleArchive` leave `_busy = true` permanently (freezing the sheet buttons).
- **User impact:** Frozen sheet controls and silent failure on disk-full or `SQLITE_BUSY`.
- **Proposed fix:** Wrap all 4 calls in `try/catch`, reset `_busy = false`, and show `describeStorageWriteError`.
- **Effort:** Small · **Risk:** Low

#### BUG-10 — `TransactionDetailScreen` silently drops Undo-after-delete error toast
- **Severity:** Medium · **Status:** **Confirmed** (code inspection)
- **Location:** [transaction_detail_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/transactions/transaction_detail_screen.dart#L271-L290)
- **How to reproduce:** Delete a transaction on Detail (`_goBack(context)` pops the screen). Tap **Undo** on the toast 1–5 seconds later while `undoDelete` returns failure or throws (e.g., `SQLITE_BUSY`). The callback checks `when context.mounted`, which is `false` because Detail was already popped. Also `add_transaction_sheet.dart:93` and `refund_sheet.dart:55` call `unawaited(txRepo.softDelete(...))` with zero `try/catch` or failure feedback.
- **User impact:** User taps Undo, thinks the action succeeded or reverted, and gets no error message when it fails.
- **Proposed fix:** Capture the root `OverlayState` / `NavigatorState.context` before popping (or pass a mounted root context helper to `KToast.show`), and handle `TransactionActionFailure` / exceptions in post-save Undo callbacks too.
- **Effort:** Small · **Risk:** Low

#### BUG-11 — Unreadable (non-UTF8) `koshya_prefs.json` is silently overwritten without `.corrupt.*` backup, and write errors are still swallowed
- **Severity:** Medium · **Status:** **Confirmed** (reproduced by temp unit test `REPRO 11`)
- **Location:** [file_app_prefs_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/local/file_app_prefs_repository.dart#L38-L59), [file_app_prefs_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/local/file_app_prefs_repository.dart#L80-L82)
- **How to reproduce:** Write invalid UTF-8 bytes (`[0xFF, 0xFE, 0x00, 0x01]`) to `koshya_prefs.json`, then call `saveProfileName('Aarav')`. `file.readAsString()` throws before reaching the `backupIfCorrupt` block; the outer `catch (_)` returns `{}`, and `_performUpdate` overwrites `koshya_prefs.json` with no `.corrupt.*` copy, wiping `onboarding_completed`, `last_backup_at`, `hide_in_recents`, and unknown keys. Write failures at line 80 are also still silently swallowed.
- **User impact:** Rare file corruption loses local prefs without preserving the bad file; disk-full prefs changes (such as `Hide in recent apps`) appear toggled in memory while failing to persist.
- **Proposed fix:** Catch `readAsString()` separately and copy the raw bytes to `.corrupt.<stamp>` when `backupIfCorrupt` is `true` before returning `{}`; surface write failure for `hideInRecents` / `profileName` or revert UI state when persistence fails.
- **Effort:** Small · **Risk:** Low

#### BUG-12 — `computeAccountBalances` still uses plain `int` (wraps int64 on extreme direct/test values)
- **Severity:** Medium (Low on realistic amounts, High on JS with huge backups) · **Status:** **Confirmed** (reproduced by temp unit test `REPRO 5`)
- **Location:** [account_balances.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/domain/reporting/account_balances.dart#L50-L106)
- **How to reproduce:** Pass two `5e18` paise income transactions into `computeAccountBalances` → `balancePaise` wraps negative. (Backup validation caps individual amounts at `1e14`, so native 64-bit Android would need ~92,234 max-value rows to wrap, whereas Chrome/JS `2^53` wraps at ~90 rows.) `FIX_PROGRESS.md` `SEC-5` claimed balance sums switched to `BigInt`, which was only done in `database_health_checks.dart`, not `account_balances.dart`.
- **User impact:** Discrepancy against `BigInt` health check or wrapped totals if extreme values enter via direct calls or JS preview.
- **Proposed fix:** Accumulate balances and `totalActive` using `BigInt` (converting back only when within safe range, or saturating/throwing cleanly).
- **Effort:** Small · **Risk:** Low

#### BUG-13 — `Drift` vs `InMemory` `watchActivity` parity mismatch & SQLite `created_at` tie-break (`'Z'` vs `'.500Z'`)
- **Severity:** Medium · **Status:** **Confirmed** (reproduced by temp unit tests `REPRO 4` and `REPRO 9`)
- **Location:** [drift_transaction_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/drift/drift_transaction_repository.dart#L284-L285), [in_memory_transaction_repository.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/memory/in_memory_transaction_repository.dart#L230-L249)
- **How to reproduce:**
  1. Call `watchActivity(ActivityQuery(kind: all, includeLinkedRefunds: true, searchText: 'food'))`: `InMemory` returns `[expense, refund]` (2 rows) while `Drift` returns `[expense]` (1 row) because Drift restricts `resolveRefundCat` to `kind == spent`.
  2. Insert two same-date transactions where the older has `created_at = '2026-12-27T10:00:00Z'` (e.g. from backup/JSON) and the newer has `'2026-12-27T10:00:00.500Z'`: SQLite `ORDER BY created_at DESC` puts the older row first because ASCII `'Z' (90) > '.' (46)`.
- **User impact:** Wrong ordering on imported timestamps without fractional seconds; parity discrepancy for `watchActivity` callers (note: production Activity currently bypasses `watchActivity` via `filterActivityPage`, see Section 3).
- **Proposed fix:** Canonicalize `created_at` to fixed fractional-second UTC format on backup restore/insert (and delete dead `watchActivity` or align `resolveRefundCat`).
- **Effort:** Small · **Risk:** Low

### Low

- **BUG-14 — `_AccountEditorSheet` shows account-name errors under `"Opening balance"`:** [accounts_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/accounts/accounts_screen.dart#L519). Empty/duplicate name errors attach to `_openingController`'s `errorText` instead of `_nameController`. *Confirmed (inspection).*
- **BUG-15 — No re-entrancy guard on `showExportBackupFlow`, `showRestoreBackupFlow`, or `AppLockErrorApp` Retry; no `PopScope(canPop: !_busy)` on `_ExportBackupSheet` / `_RestorePassphraseSheet`:** [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L31), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L78), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L204), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L322), [main.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/main.dart#L332). Double-tapping opens duplicate sheets/SAF pickers or races `_bootstrap()`; backing out during Argon2id cancels mid-flight. *Confirmed (inspection).*
- **BUG-16 — `Insights` shows `Small spends` and `Refunds:` note even when `Received` tab is active, and mixes signed `Spent` (`−₹400`) vs Home unsigned (`₹400`):** [insights_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/insights/insights_screen.dart#L276-L310), [insights_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/insights/insights_screen.dart#L381-L417). *Confirmed (inspection).*
- **BUG-17 — `KSparkline` uses list reference equality (`oldWidget.values != widget.values`) and projects gross expenses while TalkBack reads net projection:** [k_sparkline.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_sparkline.dart#L152-L155), [k_sparkline.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_sparkline.dart#L387-L395). Any transaction save replays the 900 ms draw + 3 pulses on Home even for unrelated months, and refunds skew the dotted projection vs spoken summary. *Confirmed (inspection).*
- **BUG-18 — `KButton` single-word labels cannot wrap (`softWrap: false, overflow: TextOverflow.clip`), `_SummaryRow` label lacks `Flexible`, and `populateAndVerifyStagingDb` loads all rows into RAM just to count them:** [k_button.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_button.dart#L140-L150), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L565-L580), [drift_backup_service.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/drift/drift_backup_service.dart#L224-L234). At `320×640 @ 2.0×`, single-word half-width buttons (`Edit` / `Delete` / `Cancel`) can clip; staging restore allocates full object lists instead of `SELECT COUNT(*)`. *Confirmed (inspection); clipping severity Suspected on real font metrics.*
- **BUG-19 — `KoshyaShell` `_warmedTabs` causes 3 empty `setState` rebuilds on cold start without actually pre-warming tabs 1–3; `KButton` runs 2 unused `ColorTween` animations on non-destructive variants; `KSparkline` has unused `pingValue`/`showPing` fields:** [shell.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/shell.dart#L43-L84), [k_button.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_button.dart#L109-L125), [k_sparkline.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/ui/components/k_sparkline.dart#L336-L337). *Confirmed (inspection).*
- **BUG-20 — `accountsOverviewProvider` briefly falls back to non-deleted-only `transactionsStreamProvider` while `allTransactionsIncludingDeletedProvider` loads:** [providers.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/providers.dart#L81-L86). Briefly shows `"Delete unused account"` on an account whose only records are soft-deleted (repo still blocks unsafe delete safely). *Confirmed (inspection).*
- **BUG-21 — `changePin` runs Argon2id verification twice, and `enableLock` has partial state if `saveAttempts` throws after `saveConfig` succeeds:** [app_lock_controller.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_controller.dart#L283-L295), [app_lock_controller.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_controller.dart#L460-L472), [app_lock_settings_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_settings_screen.dart#L135-L155). *Confirmed (inspection).*

---

## 2. Security & Privacy

### Verified Strong Controls (Do Not Regress)
- `FlutterSecureStorage` `AndroidOptions(resetOnError: false)` verified in both [database_safety.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/drift/database_safety.dart#L48) and [secure_app_lock_store.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/platform/secure_app_lock_store.dart#L30), and confirmed in `flutter_secure_storage-11.2.0` Java source (`FlutterSecureStorage.java:1044-1067, 1333-1344`).
- `SecureAppLockStore.loadConfig()` and `loadAttempts()` fail closed with `AppLockStorageException` → `AppLockErrorApp`.
- `KTextField` sets `enableIMEPersonalizedLearning: !widget.obscureText`, `enableSuggestions: !widget.obscureText`, `autocorrect: !widget.obscureText`.
- `configureEncryptedSqlite` enforces cipher allowlist (`'chacha20'`), verifies `PRAGMA cipher` & `PRAGMA foreign_keys = ON`, validates 64-hex key, disables double-quoted string literals.
- Release APK `Koshya-1.0.1-arm64.apk`: real release certificate, `allowBackup=false`, all 9 backup/transfer domains excluded, zero `INTERNET` / storage / SMS / contacts / camera / mic / location / notification permissions, zero sensitive files or secrets in git history, zero `print`/`debugPrint` calls in `lib/`.
- Sample mode uses a standalone root `ProviderContainer` with **no parent** ([app.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/app.dart#L143)), overrides all storage/prefs/lock/backup/health providers with in-memory fakes ([sample_mode.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/app/sample_mode.dart#L49-L90)), and keeps the real `AppLockScreen` mounted in the outer `ProviderScope` on top of sample content when locked. **Zero sample-mode leak into real data found.**

### Findings

#### SEC-POST-1 — Incomplete DoS/size caps in `parseAndValidateBackupPayload`
- **Severity:** High (hostile `.koshya` file crafted with valid passphrase or user-shared backup) · **Status:** **Confirmed** (reproduced by temp unit tests `REPRO 3` and `REPRO 13`)
- **Location:** [backup_payload.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/domain/backup/backup_payload.dart#L178-L189), [backup_payload.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/domain/backup/backup_payload.dart#L275-L297), [backup_payload.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/domain/backup/backup_payload.dart#L480-L565)
- **How to reproduce:**
  - `REPRO 3`: Pass a JSON payload containing 50,000-char strings in `prefs.profile_name`, `categories[].icon_key`, `pending_detections[].counterparty`, and `pending_detections[].reference` → accepted (`kMaxBackupStringLength = 10000` is enforced on `_nonEmptyString` and `note`, but missed on those 4 fields).
  - `REPRO 13`: Pass a JSON payload with **500,001** `keyword_hints` entries → accepted (`kMaxBackupRecordsPerSection = 500000` is checked on `accounts`, `categories`, and `transactions`, but **not** on `keyword_hints` or `pending_detections`).
- **User impact:** Hostile/corrupted backup within the 50 MiB JSON cap can bypass section-count and string-length limits, causing excessive DB bloat, UI stalls, or OOM during restore.
- **Proposed fix:** Enforce `length <= kMaxBackupRecordsPerSection` on `rawHints` and `rawPending`, and `length <= kMaxBackupStringLength` on `profile_name`, `icon_key`, `counterparty`, and `reference`.
- **Effort:** XS · **Risk:** Low

#### SEC-POST-2 — Cross-reboot wrong-PIN cooldown still uses wall clock
- **Severity:** Medium · **Status:** **Confirmed** (inherent residual gap acknowledged in `FIX_PROGRESS.md` & `PrivacyScreen`)
- **Location:** [app_lock_policy.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/domain/app_lock/app_lock_policy.dart#L60-L68), [app_lock_controller.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_controller.dart#L152-L160)
- **How to reproduce:** Trigger 4+ wrong PINs (30s–30m cooldown), kill the app (or reboot), advance Android's date/time past `lockedUntilUtc`, reopen Koshya → cooldown resets to `0`. (In-session jumps are blocked by the `Stopwatch` monotonic anchor.)
- **User impact:** Someone with physical access who can change the device clock and restart the app can bypass the 30-minute brute-force delay against a 6-digit PIN.
- **Proposed fix:** Persist remaining cooldown + `SystemClock.elapsedRealtime()` + `Settings.Global.BOOT_COUNT` via `MainActivity.kt`, treating any clock discontinuity or boot-count mismatch without elapsed-time proof conservatively (re-arm remaining wait).
- **Effort:** Medium · **Risk:** Low–Medium

#### SEC-POST-3 — `unlockWithBiometrics()` can race with in-flight `verifyPin()` and bypass PIN cooldown
- **Severity:** Medium · **Status:** **Confirmed** (code inspection; cooldown bypass by owner's enrolled biometric may be intentional)
- **Location:** [app_lock_controller.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_controller.dart#L437-L452)
- **How to reproduce:** Tap biometrics while `verifyPin()` is awaiting Argon2id (`state.isVerifying == true`). If biometric succeeds first, the in-flight `verifyPin()` later finishes and writes `failedAttempts = 1` over the cleared attempt state (or vice versa).
- **User impact:** Confusing cooldown state after simultaneous biometric + PIN unlock attempt.
- **Proposed fix:** Guard `unlockWithBiometrics()` with `if (state.isVerifying) return BiometricAuthOutcome.canceled;` and ignore stale `verifyPin` writes if unlocked while awaiting.
- **Effort:** XS · **Risk:** Low

#### SEC-POST-4 — `NativeBackupFilePicker.pickEncryptedFile` buffers up to 40+ MiB if first stream chunk is huge, and `file_picker` still copies backups into `cacheDir`
- **Severity:** Medium · **Status:** **Confirmed** (verified in `android_file_picker-2.4.1`: `SafOptions.kt:43`, `FilePickerDelegate.kt:124`)
- **Location:** [file_picker_backup_io.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/platform/file_picker_backup_io.dart#L30-L72)
- **How to reproduce:** Pick a non-backup file whose first streamed chunk exceeds 8 bytes (e.g. multi-MB chunk); `builder.add(chunk)` and `builder.toBytes()` copy the whole chunk just to inspect 8 magic bytes. Also `FilePicker.saveFile` writes replace-mode temp copies into `cacheDir/file_picker_save/`, which `clearTemporaryFiles()` intentionally does not delete (per plugin comment `FilePickerDelegate.kt:119`). Note: files are encrypted and app-private.
- **User impact:** Unnecessary peak RAM on large non-backup files; residual encrypted temp copy in private cache on replace-save.
- **Proposed fix:** Check the first 8 bytes directly from incoming chunks before calling `builder.add(chunk)` (and consider `copyToCache: false` if supported cleanly on Android 7–16).
- **Effort:** Small · **Risk:** Low

#### SEC-POST-5 — `local_auth` still uses `BIOMETRIC_WEAK` + `persistAcrossBackgrounding: true` (`TODO(stuartmorgan)` bug)
- **Severity:** Medium · **Status:** **Confirmed** in plugin source (`AuthenticationHelper.kt:47-48, 134`); OEM resume hang **Suspected**
- **Location:** [local_auth_biometric_client.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/data/platform/local_auth_biometric_client.dart#L29-L31)
- **How to reproduce:** Background the app during a biometric prompt on certain OEM Android skins with `persistAcrossBackgrounding: true`. `AuthenticationHelper.kt:134` still carries upstream's unfixed `TODO(stuartmorgan)`. `BIOMETRIC_WEAK` is already honestly disclosed in `PrivacyScreen` and `AppLockSettingsScreen`.
- **User impact:** Potential stuck/dropped biometric prompt after backgrounding; Class 2 biometrics accepted alongside PIN fallback (disclosed).
- **Proposed fix:** Test `persistAcrossBackgrounding: false` on physical devices; keep disclosure accurate.
- **Effort:** Small · **Risk:** Low–Medium

#### SEC-POST-6 — Minor wording mismatch on `AppLockSettingsScreen` and `README.md` + missing passphrase visibility toggle
- **Severity:** Low · **Status:** **Confirmed**
- **Location:** [app_lock_settings_screen.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/app_lock/app_lock_settings_screen.dart#L343), [README.md](file:///d:/Side%20project/Dev%20folders/Personal_finance/README.md#L54), [backup_sheets.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/features/backup/backup_sheets.dart#L253-L265)
- **Details:** `PrivacyScreen` accurately states the PIN hash is *"wrapped by Android Keystore inside SharedPreferences"*, while `AppLockSettingsScreen:343` and `README.md:54` still say *"in Android Keystore"*. Backup export/unlock passphrase fields also lack a show/hide toggle, increasing typo risk on unrecoverable exports.
- **Proposed fix:** Align copy with `PrivacyScreen` and add an obscured-text eye toggle on backup passphrase fields.
- **Effort:** Small · **Risk:** Low

#### SEC-POST-7 — Minor hardenings remaining from `FULL_AUDIT.md`
- **Severity:** Low · **Status:** **Confirmed**
- **Details:**
  - `DatabaseErrorApp` allows unauthenticated backup restore (reasonable emergency recovery UX; old unreadable DB is preserved as `.unreadable.bak.<stamp>`).
  - `hideInRecents` (`FLAG_SECURE`) defaults to `false` (disclosed in `PrivacyScreen`).
  - `_swapDatabase` ([main.dart](file:///d:/Side%20project/Dev%20folders/Personal_finance/lib/main.dart#L214)) sets `keepUnlocked = !_appLockSnapshot.config.enabled` if `appLockStore.loadConfig()` throws right after restore (cannot tell if lock was enabled externally, though unlikely mid-restore).
  - `SecureAppLockStore.clearConfig()` performs two separate `delete` calls (non-atomic; partial failure could leave old `failedAttempts` behind).
  - `EditProfileNameSheet` and `ProfileScreen` `KTextField`s lack `maxLength`.
  - Release build has no R8/minification/shrinking configured (`android/app/build.gradle.kts`) — **leave alone** until a dedicated release-testing pass verifies consumer ProGuard rules for `sqlite3mc`, `local_auth`, `cryptography`, and `flutter_secure_storage`.

---

## 3. Redundant & Dead Code (Proven Unused)

Each item below was verified via repo-wide search across `lib/`, `test/`, `pubspec.yaml`, and `docs/`.

| Item | Proof of Non-Use | What Would Break If Removed |
|---|---|---|
| **`TransactionRepository.watchActivity(...)`** (`drift_transaction_repository.dart:240-396` — ~156 lines, `in_memory_transaction_repository.dart:195-260`, `transaction_repository.dart:27`) | Zero callers in `lib/` (production `ActivityScreen` now uses synchronous `filterActivityPage(...)` in `activity_controller.dart:322`) | Only the 12 test files calling `watchActivity(...)` directly (including contract suite). Removing requires migrating those tests to `filterActivityPage` (or keeping only if pagination over >20k SQLite rows is planned later). |
| **`KeywordHintRepository` live wiring & dead helpers** (`drift_keyword_hint_repository.dart`, `in_memory_keyword_hint_repository.dart`, `keywordHintRepositoryProvider`, `applyHintUpdatesInTransaction`, `applyHintUpdates`, `keywordHintFromRow`) | `applyHintUpdatesInTransaction` / `applyHintUpdates` / `keywordHintFromRow` have **0** callers outside their own files (`drift_backup_service.dart` & `drift_health_checker.dart` duplicate `KeywordHint(...)` manually). `getHintsForTokens` / `updateHints` have **0** callers in `lib/` since the suggester was deleted in Dec 2026. | Keep the DB table (`keyword_hint`) & `KeywordHint` model for v1 schema/backup compatibility; removing the unused repository provider/classes would only break 26 test files that pass `keywordHintRepositoryProvider` overrides. |
| **`KoshyaShell._warmedTabs` & `_scheduleNextWarmup`** (`lib/app/shell.dart:43, 60-85, 171, 189, 220, 252, 280`) | Only written to and checked against itself inside `_scheduleNextWarmup`; never gates rendering in `PageView.builder`. | **Nothing** — removes 3 wasted post-frame `setState` rebuilds on cold start. |
| **`KScreenTransition` `StatefulWidget`** (`lib/ui/components/k_screen_transition.dart:74-188`) | Only static helpers `incomingValues` and `outgoingValues` are called (`lib/app/router.dart:167-171`). | Only 1 unit test referencing the widget (`KScreenTransition`). Keep the two static helper functions (or inline them). |
| **`router.dart` `tabIdx` param, `lastTabIdx`, mutable `lastKind`** (`lib/app/router.dart:138-162`) | `tabIdx` is never passed by any route (`isPush: true` on all 8 callers); `lastKind` is always `KNavTransitionKind.forward`. | **Nothing.** |
| **Unused UI tokens** | **0** references in `lib/`: `KRadius.tile`, `KText.detailAmount` (1 test), `KAmountStyle.section`, `kCardShadows` (1 test), `buildCategoryIcon`, `KGlassMetrics.{segmentedVisualHeight, tileIconSize, heroGradientDegrees}`, `KMotion.{chipToggle, dailyBarStep, sparklineScrub, liveDotDelay}`, `KSize.{glassBlur, fadeHeight}`, `KPalette.{thumbRing, heroGradStart, heroGradMid, heroGradEnd, heroSpotlight, heroShadow, heroInsetTop, heroInsetRing, cardRing, cardShadowAmbient, cardShadowDrop, tabBarInsetGlow, tabBarShadowSecondary, canvasSticky}` (`canvasSticky` only in stale doc comment), `cssLinearGradientAlignment` (1 test). | Removing `KText.detailAmount`, `kCardShadows`, `cssLinearGradientAlignment` would break 1 test each; removing the rest breaks **nothing** (note: removing `KPalette` fields touches `lerp`/`copyWith`). |
| **`_SparklinePainter.pingValue` / `showPing`** (`lib/ui/components/k_sparkline.dart:336-337`) | Always hardcoded to `0` and `false` (ping painting moved to `_SparklinePingPainter`). | **Nothing.** |
| **Duplicated `_AccountPickerSheet` & `_RefundAccountPickerSheet`** (`add_transaction_sheet.dart:1299`, `refund_sheet.dart:381`) | Near-identical code; neither scrolls. | **Nothing** when consolidated into one shared scrollable sheet. |
| **Duplicated `_compareNewestFirst` comparator** (`home_screen.dart:21`, `in_memory_transaction_repository.dart:433`) | Same 4-level sort key duplicated in 2 files. | **Nothing** when extracted to a shared domain helper. |
| **`assets/logo_splash.png`** | **0** references in `lib/` or `pubspec.yaml` (not bundled in release APK); referenced only in `docs/`. | **Nothing** in app or APK (confirm with owner whether archived intentionally for README/branding before deleting). |
| **`docs/design/.gitkeep`** | Only remaining `.gitkeep` in repo. | **Nothing.** |
| **Heavy category PNGs (`21` files, `~2.25 MB` raw in APK)** | All 21 **are** used (19 category + 2 system icons), so not dead — **optimization opportunity only** (512×512 PNGs displayed at 28–36 dp; downsizing to 192–256 grayscale+alpha saves ~1.5 MB). | No code breakage; visual sharpness check needed on 4× DPI phones. |

*(Note: `pubspec.yaml` dependencies are **all** used in `lib/` — `go_router`, `flutter_riverpod`, `drift`, `sqlite3`, `flutter_secure_storage`, `path`, `path_provider`, `file_picker`, `cryptography`, `local_auth`, `video_player`, `material_ui`. `cupertino_icons` is completely gone. `lib/dev/`, `SplashScreen`, `DesignSystemGalleryScreen`, `ShowpieceScreen`, `KCard`, `KListRow`, `KHeroSurface`, `KTabPageScaffold`, and the 4 `test/export_*` scripts are all cleanly removed/moved.)*

---

## 4. Verification of Fixes Claimed in `docs/FULL_AUDIT.md` & `docs/FIX_PROGRESS.md`

| ID | Claimed Status | Verified on `main` (`30d6baf`) | Evidence |
|---|---|---|---|
| `SEC-1` | fixed | **Really fixed** | `AndroidOptions(resetOnError: false)` in both stores; confirmed in `flutter_secure_storage-11.2.0` Java source |
| `SEC-2` | fixed | **Really fixed** | `SecureAppLockStore` throws `AppLockStorageException` → `AppLockErrorApp` |
| `REL-1` | fixed | **Partially fixed** | `wal_checkpoint(TRUNCATE)` fails closed (`drift_backup_service.dart:54`), sidecars moved aside. **New gap:** `BUG-8` (cleanup/prefs error inside `try` rolls back with `reopened` still open) |
| `REL-2` | fixed | **Really fixed** | `recoverFromUnreadableDatabase` aborts if `readKey()` throws, shares `populateAndVerifyStagingDb` with row-count check (note minor RAM waste: `BUG-18`) |
| `ERR-1` | fixed | **Partially fixed** | `TransactionDetailScreen` delete/void/unvoid, `ReviewScreen`, and `_RestoreConfirmSheet` have `try/catch` + `_busy`. **Missed:** `CategoriesScreen` (`BUG-9`), Undo failure toast dropped (`BUG-10`), `Backup restored` toast swallowed (`BUG-7`) |
| `FIN-1` | fixed | **Really fixed** | Enforced in `TransactionValidator.validateForSave`, Drift, InMemory, and `AddTransactionSheet` (kind lock + `maxDate` cap) |
| `FIN-2` | fixed | **Really fixed** | `availableMonths` and `buildInsightsSnapshot` extend `latestMonth` to include future records |
| `FIN-3` | fixed | **Partially fixed** | Negative net Spent labeled `"Net refund"` (no `+₹X`). Still shows signed `−₹X` on Insights positive Spent vs unsigned `₹X` on Home (`BUG-16`) |
| `FIN-4` | fixed | **Really fixed** | `refundCategories` rendered under `"Credits / refunds"` in Insights |
| `FIN-5` | fixed | **Really fixed** | Verified via temp test `REPRO 14`: `Money.fromPaise(-9223372036854775808).format()` → `'−₹92,23,37,20,36,85,47,758.08'` |
| `FIN-6` | fixed | **Really fixed** | `buildInsightsSnapshot` slices both months to `daysCompared`; `computeMonthOverMonthDeltaPercent` guards negative current |
| `FIN-7` | fixed | **Partially fixed** | Added Home refund note, `id DESC` tie-break, and `activeDay` prop. `KSparkline` still projects gross while TalkBack reads net (`BUG-17`) |
| `FIN-8` | fixed | **Really fixed** | Voided refunds show `Voided` badge and muted neutral amount on Expense Detail |
| `FIN-9` | fixed (2 noted unverified) | **Matches honest note** | `1,2,3` rejected, `₹-100` accepted, largest-remainder %, `.00`/space search fixed. **Still broken:** `created_at` `'Z'` vs `'.500Z'` tie-break (`BUG-13`) |
| `SEC-5` | fixed | **Partially fixed** | `backup_payload` caps (`1e14` paise, `1e9` hits) & `BigInt` sums in `backup_payload` + `database_health_checks`. **`account_balances.dart` still uses plain `int`** (`BUG-12`, confirmed by `REPRO 5`) |
| `PAR-1` | fixed | **Partially fixed** | Fixed for `kind == spent && includeLinkedRefunds == true`; **still diverges** when `kind == all && includeLinkedRefunds == true` (`BUG-13`, `REPRO 4`) |
| `PAR-2` | fixed | **Really fixed** | Allows `hits == 0`, checks active refund date/target and case-insensitive account uniqueness (nameKey intentionally skipped for compat) |
| `SEC-3` | fixed | **Matches honest note** | In-session `Stopwatch` monotonic timing works; cross-reboot cooldown still wall-clock (`SEC-POST-2`) |
| `SEC-4` | fixed | **Partially fixed** | 50 MiB limit + streaming magic-byte check + 64 MiB/6 iters/p=4 Argon2id caps work. **Missed:** `keyword_hints`/`pending_detections` section count caps and `profile_name`/`icon_key`/`counterparty`/`reference` string-length caps (`SEC-POST-1`, `REPRO 3` & `REPRO 13`) |
| `SEC-6` | fixed | **Matches honest note** | 5 min picker / 60 s biometric suspension timeouts enforced; `persistAcrossBackgrounding: true` OEM hang still unverified (`SEC-POST-5`) |
| `SEC-7` & `SEC-8` | fixed | **Mostly fixed** | `PrivacyScreen` accurately updated. Missed stale `"in Android Keystore"` wording in `AppLockSettingsScreen:343` & `README.md:54` (`SEC-POST-6`) |
| `SEC-9` | fixed | **Mostly fixed** | `clearTemporaryFiles()` runs in `finally` on restore pick; `file_picker_save` temp file on replace-save remains (`SEC-POST-4`) |
| `SEC-10` | fixed | **Really fixed** | `enableIMEPersonalizedLearning: false`, `verifyPin()` re-entrancy guard, `ExcludeFocus` when locked, cipher allowlist, orphaned `.pre_restore.bak` cleanup, `MainActivity.kt` Boolean type guard all verified |
| `REL-3` | fixed | **Partially fixed** | JSON parse corruption writes `.corrupt.<stamp>`. **Missed:** non-UTF8 `readAsString()` error overwrites without backup, and write errors are still swallowed (`BUG-11`, `REPRO 11`) |
| `REL-4` | fixed (checkpoint skipped) | **Matches honest note** | Retention limit (max 3) implemented; WAL checkpoint in `onUpgrade` skipped (still dormant at schema v1) |
| `PAR-3` | skipped (`limit(1)` fixed) | **Really fixed as stated** | `deleteAccountIfUnused` has `.limit(1)`; DB schema/indexes/triggers intentionally unchanged |
| `A11Y-1` | fixed | **Really fixed** | Add sheet zero-amount hero uses `p.textSecondary` (`>= 4.83:1` in glass sheets) |
| `A11Y-2` | fixed | **Really fixed** | Close button `48×48`, disabled `Swap` tint uses `textSecondary`, Home avatar tappable (`Set your name`), `KLogoMark` on About has `semanticLabel: ''`, `pin_pad` error uses `minHeight` |
| `PERF-1` | fixed | **Really fixed** | Home `_QuickActionPill` uses `KGlassControlSurface` (no live blur); `KTxRow` hoisted `TextPainter` outside `TweenAnimationBuilder` |
| `PERF-2` | fixed (narrow) | **Matches honest note** | `KGlass` caches `ImageFilter.compose`; `KButton` / `KSparkline` / `KAmbientGlow` micro-opts remain deferred |
| `PROD-1` | fixed | **Really fixed** | Review inbox `kDebugMode`-only, Database health under About, dynamic Home greeting, honest empty titles, single `+` on Accounts, `ProfileScreen` only, `"Learned hints"` removed, `"Version unavailable"` fixed |
| `COD-1` | fixed | **Really fixed** | `KAvatar` clamped `>= 12`; remaining `fontWeight` overrides match scale |
| `COD-2` | skipped | **Still open** | Duplicated account picker sheets (`BUG-5`) |
| `COD-3` | fixed (narrow) | **Matches honest note** | `cupertino_icons` removed, 4 exporters moved out of `test/`, dead splash/dev screens removed; unused tokens/dead `watchActivity` remain (Section 3) |
| `RLS-3` | fixed | **Really fixed** | `application-label:'Koshya'` verified in `Koshya-1.0.1-arm64.apk` |
| `RLS-1` | skipped (in old doc) | **Fixed in v1.0.1** | `Koshya-1.0.1-arm64.apk` is signed with the owner's release certificate (`build.gradle.kts` refuses fallback to debug) |
| `RLS-2` | skipped | **Still open** | R8/shrinking not enabled |

---

## 5. What Was Not Audited / Could Not Be Verified

- On-device runtime behavior (real Android Keystore TEE/StrongBox, `FLAG_SECURE` rendering, OEM `local_auth` `persistAcrossBackgrounding` behavior, real `file_picker` cache residue, TalkBack focus order on `KTextField` double-node, real FPS/CPU on `RMX5061`).
- Native binary internals (`libsqlite3mc.so`, `libflutter.so`, `libdartjni.so`) and full transitive plugin source beyond targeted checks of `flutter_secure_storage-11.2.0`, `local_auth_android-2.4.0`, and `android_file_picker-2.4.1`.
- In-place upgrade install from `v1.0.0` to `v1.0.1` on real user data (phone untouched per read-only rule).

---

## 6. Recommended Fix Order

### Must Fix Now (next patch — `v1.0.2`)
1. **`BUG-1`** — Fix `KoshyaShell._selectTab` leaving the old tab page visible when switching tabs from a sub-route.
2. **`BUG-2`** — Stop `AddTransactionLogic.applyContextDefaults` from silently overwriting an archived account on edit.
3. **`SEC-POST-1`** — Add `kMaxBackupRecordsPerSection` to `keyword_hints`/`pending_detections` and `kMaxBackupStringLength` to `profile_name`/`icon_key`/`counterparty`/`reference` in `backup_payload.dart`.
4. **`BUG-3`** — Either actually restore archived categories on Save when `"+ New"` says `"(will restore on Save)"`, or fix the misleading notice.
5. **`BUG-4`** — Delay `AppLockScreen` automatic biometric prompt until after `IntroVideoOverlay` finishes.
6. **`BUG-5`** — Make `_AccountPickerSheet`, `_RefundAccountPickerSheet` (shared scrollable picker), `_ActivityFiltersSheet`, `_EnableBiometricPromptSheet`, and `_DiscardEntrySheet` scrollable inside `KSheet`.
7. **`BUG-8`** — Move post-swap `.pre_restore.bak` deletion out of the rollback `try/catch` (and close `reopened` if rollback runs).
8. **`BUG-9`** — Add `try/catch` + `_busy` reset in `CategoriesScreen` (`updateCategoryIcon`, `archive`/`unarchive`, `countAllTransactions`).
9. **`BUG-7` & `BUG-10`** — Show `"Backup restored"` toast after `_KoshyaDbHost` rebuilds, and fix silently dropped Undo failure toasts on `TransactionDetailScreen` / `AddTransactionSheet` / `RefundSheet`.

### Next Update (`v1.1`)
1. **`BUG-6`** — Use `allAccountsStreamProvider` for display names on Home Recent and Activity so archived accounts never turn into `"Account"`.
2. **`BUG-11`** — Handle non-UTF8 `readAsString()` inside `FileAppPrefsRepository` before overwriting `koshya_prefs.json`, and surface critical write errors.
3. **`BUG-12`** — Switch `computeAccountBalances` to `BigInt` internally.
4. **`BUG-13`** — Canonicalize `created_at` UTC timestamps on restore/insert; align or remove dead `watchActivity`.
5. **`SEC-POST-2` & `SEC-POST-3`** — Monotonic cross-reboot cooldown (via `MainActivity.kt` `elapsedRealtime` + `BOOT_COUNT`) and `isVerifying` guard in `unlockWithBiometrics()`.
6. **`SEC-POST-4` & `SEC-POST-5`** — Stream-inspect first 8 magic bytes before buffering large chunks; test `persistAcrossBackgrounding: false`.
7. **`SEC-POST-6` & `BUG-14`–`BUG-18`** — Passphrase show/hide toggle, `PopScope(canPop: !_busy)` & re-entrancy guards on backup flows/retry, fix `AppLockSettingsScreen:343` & `README.md:54` Keystore copy, fix `_AccountEditorSheet` name-error placement, hide `Small spends` on Insights `Received` tab, align `KSparkline` projection & equality, `SELECT COUNT(*)` in `populateAndVerifyStagingDb`, `KButton` single-word wrapping at `200%`.
8. **Safe cleanup (`Section 3`)** — Remove `_warmedTabs` empty rebuilds, dead `router.dart` `tabIdx`/`lastTabIdx`/`lastKind`, unused `_SparklinePainter` params, unused tokens/helpers, `docs/design/.gitkeep`, duplicate `_compareNewestFirst`; consider downsizing the 21 category PNGs (`~2.25 MB` → `~0.5–0.8 MB`) after eye-checking sharpness on device.

### Leave Alone (for now)
- **`RLS-2` (R8 / minification / shrinking):** Defer until a dedicated release pass tests ProGuard consumer rules for `sqlite3mc`, `local_auth`, `cryptography`, and `flutter_secure_storage` on real hardware.
- **`REL-4` (WAL checkpoint inside `onUpgrade`) & `PAR-3` (DB triggers / `UNIQUE lower(account.name)` / `to_account_id` index):** Dormant at `schemaVersion == 1`; bundle into the first real schema migration (`v2`) when approved.
- **`KeywordHint` table / `keyword_hint` backup section:** Must remain for v1 schema and `.koshya` backup compatibility.
- **`assets/logo_splash.png`:** Zero APK impact (not in `pubspec.yaml`); ask owner before deleting in case kept for README/branding.
- **`BUG-19` micro-opts (`KButton` unused tweens) & `DatabaseErrorApp` unauthenticated restore:** Low impact; leave alone unless profiling shows a problem or threat model changes.
- **`BUG-20` & `BUG-21`:** Minor edge races already safely guarded by repo invariants (fix opportunistically when touching those files).
