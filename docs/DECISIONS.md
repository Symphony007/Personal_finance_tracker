# Koshya — Decisions Log

This file records owner-confirmed decisions, rule clarifications, and permanent project choices.

---

## 2026-12-17 — Permanent Android Application ID & Confirmed HLD Items

- **Android Application ID (`dev.deep.koshya`):** Confirmed permanent for Koshya (`--org dev.deep --project-name koshya`). Must not be changed once builds are distributed, as Android requires the same application ID (and signing key) for in-place updates.
- **HLD D11 — Default accounts (Confirmed):** Every profile starts with two accounts, **Cash** and **UPI**, which the user can rename and add to. Every transaction belongs to an account.
- **HLD D12 — Refund treatment (Confirmed):** Refunds reduce net **Spent** in the month the refund arrives (attributed to the original expense's category) and never count as **Received**. The daily chart shows gross expenses with a separate "Refunds" line explaining the difference.
- **HLD D13 — Android Auto Backup disabled (Confirmed):** `android:allowBackup="false"` is set in `android/app/src/main/AndroidManifest.xml` so Android does not copy app data to Google cloud backup. Moving to a new device relies on the user's own encrypted `.koshya` backup file.

## 2026-12-17 — Design System & Guidelines Resolutions

- **Component size tokens (`KSize`):** Fixed component dimensions use named tokens on a 4 pt grid in `lib/ui/tokens/size.dart` (`S1`/`S2`).
- **Transaction delete UX (`U3`):** Soft-deleting a transaction uses an immediate **Undo** toast (6 s) without a confirmation sheet; confirmation sheets are reserved for destructive/irreversible actions such as deleting a category with transactions, restoring a backup, or erasing all data.
- **Typography (`hero`):** `48 / 56` (`height: 56 / 48`), capped at **130%** text scaling (`T4`); all other text styles scale up to 200%.
- **Money formatting (`F3`):** Indian digit grouping with `₹` and true minus (`U+2212`); paise shown only when non-zero (`₹450`, `₹450.50`) and never rounded away.
- **Surfaces:** Bottom sheets use fully opaque `surface`; the floating tab bar uses `surfaceFloating` (`#FFFFFF` at 92% opacity).
- **Centre Add button (`I3`):** Icon-only (`Add transaction` accessibility label), recorded as a documented exception to `I3`.
- **Analyzer rule (`X2`):** `deprecated_member_use: error` enforced in `analysis_options.yaml` from Phase 1, Step 1.
- **Typography — Instrument Serif glyph scope (Option 1):** Keep `InstrumentSerif` (`assets/fonts/InstrumentSerif-Regular.ttf`) for the splash wordmark, onboarding headlines, and the month title only; it is **never** used for amounts or any text that contains money (`Geist` passes `fontTools` checks for `U+20B9`, `U+2212`, and `tnum`, whereas `InstrumentSerif-Regular` lacks `U+20B9`). Set `fontFamilyFallback: ['Geist']` on `KText.serifDisplay` and `KText.serifMonth`.
- **Icons (`lucide_icons_flutter: 4.0.5`):** Approved and pinned at `4.0.5` (MIT package, upstream Lucide icons ISC; 160/160 pub points; published `2026-11-27`). Use `LucideIcons300` (`stroke-width="1.55"`, closest available weight to `1.75` vs `400`'s `2.0`), with `LucideIcons.forceCompileTimeTreeShaking()` in `main.dart` so release builds subset unused icon fonts.
- **Step 4 dependencies (pinned):** `go_router: 18.2.1` (BSD-3-Clause, 150/160 pub points, published `2026-12-14`), `flutter_riverpod: 3.5.0` (MIT, 140/160 pub points, published `2026-11-06`).
- **Chrome preview frame (`D19`, Option A):** Removed `device_preview: 3.0.0` because its `PreviewPlatformDispatcher` fails to compile on Flutter `3.50.2` (missing `PlatformDispatcher.resetInternalState`). Replaced with a small self-contained `393 × 852` rounded-rectangle frame in `lib/main_preview.dart` injecting `MediaQuery` padding (`59` top, `34` bottom) with the `Fresh install / Lived-in` switch outside the frame and no extra dependencies.

## 2026-12-18 — Phase 1 Step 5a: Encrypted Database Spike (`spike/encrypted-db`)

- **`sqlite3mc` chosen over `sqlcipher4` (`D3`):** `sqlcipher_flutter_libs` (`0.7.0+eol`, published `2026-02-15`) is an empty end-of-life stub. Current Drift (`2.36.0`) encryption documentation recommends `package:sqlite3` (`3.9.3`) build hooks with `hooks: user_defines: sqlite3: source: sqlite3mc` (SQLite3 Multiple Ciphers, MIT licence, self-contained without OpenSSL), instead of `sqlcipher4` (which links OpenSSL on Android/Windows).
- **Build-time binary download accepted (zero runtime network use):** `sqlite3` `3.9.3`'s build hook downloads precompiled native `.so`/`.dll` libraries from GitHub releases (`simolus3/sqlite3.dart/releases`) at **build time** (verified by SHA-256 hashes in `sqlite3/lib/src/hook/asset_hashes.dart` and cached in `.dart_tool/hooks_runner/shared/sqlite3/build/download-<8hex>/`). The built Android APK makes zero runtime network requests.
- **Step 5a pinned packages (spike branch `spike/encrypted-db`):**
  - `drift: 2.36.0` (MIT, `160/160` points, published `2026-12-09`)
  - `sqlite3: 3.9.3` (MIT, `150/160` points, published `2026-12-06`)
  - `flutter_secure_storage: 11.2.0` (BSD-3-Clause, `160/160` points, published `2026-09-16`)
  - `path: 1.9.1` (BSD-3-Clause, `160/160` points, published `2024-10-17`)
  - `path_provider: 2.1.6` (BSD-3-Clause, published `2026-06-15`)
  - Dev-only: `drift_dev: 2.36.0` (MIT, `130/160` points, published `2026-12-09`), `build_runner: 2.17.2` (BSD-3-Clause, `160/160` points, published `2026-12-16`). Excluded `sqlcipher_flutter_libs` and `drift_flutter`.
- **Cipher, raw key format, and data safety:** Explicitly sets `PRAGMA cipher = 'chacha20'` (SQLite3 Multiple Ciphers' compiled default, ChaCha20-Poly1305 AEAD), applies the `Random.secure()` 256-bit key in raw SQLCipher hex-blob syntax (`PRAGMA key = "x'<64-hex>'"`, bypassing slow passphrase KDF), runs a hard runtime `PRAGMA cipher` check (not `assert`-only) so plain SQLite is always refused, and refuses to regenerate keys or touch an existing DB file if the stored key is missing or unreadable (`"Cannot open your data"`).
- **Post-spike integration & preview architecture (confirmed 2026-12-18):**
  - Merged `spike/encrypted-db` into `main` keeping history; moved `DatabaseCheckScreen` and throwaway spike DB files into `lib/dev/` (debug-only; removed in Step 7).
  - Removed web stubs (`spike_database_opener_stub.dart`) and dev-screen imports from `router.dart` and screens. Debug-only tools (`KoshyaDevTool`) are registered solely by the entry point that needs them (`lib/main.dart` in `kDebugMode` for Gallery + Database check; `lib/main_preview.dart` in `kDebugMode` for Gallery only) so `lib/main_preview.dart` never imports `drift`, `dart:io`, `lib/dev/`, or native plugins.
  - Chrome preview (`flutter run -d chrome -t lib/main_preview.dart`) is optional/best-effort and no longer rebuilt on every step; running the demo entry on the phone (`flutter run -t lib/main_preview.dart -d U8RWHEV8MRHAR465`) is primary and supported cleanly.

## 2026-12-18 — Phase 1 Step 6 & Step 7a: Money & Data Foundation

- **`Money` cap and arithmetic overflow (`lib/domain/money.dart`):**
  - `Money.parse` caps user input at `₹99,99,99,999.99` (`maxParsePaise = 99999999999`) so typed amounts stay within 9 integer + 2 decimal digits (`maxKeypadLength = 12`) and aggregates stay well inside signed 64-bit integer range.
  - Arithmetic (`add`, `subtract`, `negate`, `abs`, `Money.sum`, `Money.fromRupees`) throws `MoneyOverflowException` on signed 64-bit (53-bit on JS) overflow/underflow rather than silently wrapping, while `Money.parse` returns a sealed `MoneyParseResult` (`MoneyParseSuccess` / `MoneyParseFailure`) and never throws for user text.
- **Step 7a data model & repository choices (`lib/domain/` & `lib/data/`):**
  - **Date-only calendar values (`LocalDate`, `YearMonth`, `LocalTime`):** `Transaction.occurredOn` uses `LocalDate` (`YYYY-MM-DD`) rather than `DateTime` so time zone offsets can never shift a record across calendar months; timestamps (`createdAt`, `updatedAt`, `deletedAt`, `archivedAt`) are UTC `DateTime`.
  - **Pure UUID v4 & `Clock`:** Generated RFC 4122 v4 UUIDs with `Random.secure()` inside `RandomUuidGenerator` without adding a `uuid` dependency, alongside `Clock` (`SystemClock` / `FixedClock`).
  - **Category `nameKey` normalisation:** Lowercases, trims, strips apostrophes (`'` / `’`), converts `&` to `and`, strips remaining punctuation to spaces, and collapses whitespace; unique per `CategoryKind` (`expense` vs `income`).
  - **No separate category creation or hard transaction delete:** `CategoryRepository` has no `create` method (categories are created/reused solely inside `TransactionRepository.saveTransaction`), and `TransactionRepository` exposes only `softDelete` / `undoDelete`. `CategoryFilter` (`AllCategoriesFilter`, `NeedsCategoryFilter`, `SpecificCategoryFilter`) separates "no filter" from `categoryId == null` ("Needs category").
  - **Riverpod wiring:** Repository providers in `lib/app/providers.dart` throw `UnimplementedError` until Step 7b attaches Drift; `lib/main_preview.dart` overrides them with deterministic `buildFreshInstallRepositories` / `buildLivedInRepositories` datasets driven by the `Fresh install / Lived-in` switch.

## 2026-12-18 — Phase 1 Step 7b: Encrypted Drift Database

- **Drift schema v1 (`lib/data/drift/tables.dart`, `schemas/drift_schema_v1.json`):**
  - Named the transactions table `transactions` (avoiding SQL's `TRANSACTION` keyword) with `@DataClassName('*Row')` classes so SQL rows never collide with pure Dart domain models.
  - Enforced `CHECK` constraints (`amount_paise > 0`, enum domains for `type`, `status`, `source`, `kind`, `direction`, `state`, transfer destination & null-category invariants, refund reference invariants), `UNIQUE (kind, name_key)` on `category`, foreign keys (`PRAGMA foreign_keys = ON` enforced and checked on every open), and query indexes (`occurred_on`, `(deleted_at, occurred_on)`, `category_id`, `(deleted_at, category_id)`, `account_id`, `deleted_at`, `refund_of_id`, `(type, status, occurred_on)`).
  - Month filters use half-open/between ISO date bounds (`occurred_on BETWEEN 'YYYY-MM-01' AND 'YYYY-MM-DD'`) rather than `substr(...)` so SQLite uses B-tree index scans (`SEARCH transactions USING INDEX ...`).
- **Key separation, database filenames, & safety copy:**
  - Production key name in Android Keystore is `koshya_db_master_key_v1` (separate from the deleted Step 5a spike key).
  - Release builds open `koshya.sqlite`; debug/profile builds open `koshya_debug.sqlite`. Both `"Add 20,000 test rows"` and `"Reset debug database"` in `lib/dev/database_check_screen.dart` explicitly refuse any file other than `koshya_debug.sqlite`.
  - `onCreate` creates all tables and default `Cash` / `UPI` accounts in one transaction; `onUpgrade` invokes `createPreMigrationSafetyCopy` before schema changes.
- **Error state on startup (`lib/main.dart`):**
  - If opening fails (`DatabaseOpenException`), `DatabaseErrorApp` shows `"Cannot open your data"` using design-system components with no destructive wipe or reset button. `lib/main_preview.dart` stays strictly isolated on in-memory repositories.
- **Profile-mode startup & DB open check (`RMX5061`, 2026-12-18):**
  - Measured in `flutter build apk --profile` across two cold launches with existing `koshya_debug.sqlite` (no optimization needed since both are well under the 150 ms threshold):
    - Launch 1: whole DB open **79 ms** (path `0 ms`, Android Keystore read `60 ms`, background isolate + setup `15 ms` [cipher check `3 ms`, key + verify `1 ms`], schema `0 ms`, FK check `2 ms`, cipher query `18 ms`); app start to first rendered Home frame **176 ms** (`SystemChrome` `89 ms`).
    - Launch 2: whole DB open **59 ms** (path `1 ms`, Keystore read `47 ms`, background isolate + setup `8 ms` [cipher check `2 ms`, key + verify `1 ms`], schema `0 ms`, FK check `1 ms`, cipher query `9 ms`); app start to first rendered Home frame **172 ms** (`SystemChrome` `102 ms`).

## 2026-12-18 — Phase 2 Step 1: Add Transaction (Spent & Received)

- **Temporary `ActivityScreen` list (`lib/features/transactions/activity_screen.dart`):**
  - Displays the most recent 50 active transactions from `watchRecent(limit: 50)` using `KListRow` (`title` = note or `"Spent"` / `"Received"`, `subtitle` = account, category or `"Needs category"`, and relative date, trailing signed `Money` amount and tone).
  - **Temporary status:** This is a stopgap list solely so newly saved transactions and Undo soft-deletes can be verified immediately; the full searchable, filterable Activity screen replaces it later in Phase 2.
- **Keypad typography token (`KText.keypadKey` in `lib/ui/tokens/text.dart`):**
  - Added `KText.keypadKey` (`22 / 28`, medium 500, tabular figures) for `KAmountKeypad` without using raw font sizes outside `lib/ui/tokens/`.
- **Add flow scoping (`lib/features/transactions/add_transaction_logic.dart`):**
  - Restricted to `Spent` (`TransactionType.expense`) and `Received` (`TransactionType.income`) with `categoryId = null` ("Needs category"); `Transfer` and category suggester chips wait for their dedicated roadmap steps.
  - Date bounds allow `2000-01-01` through `clock.today()`; future dates are disallowed in both the date picker and `AddTransactionLogic`.

## 2026-12-18 — Phase 2 Step 2: Category Suggester v1

- **Pure-Dart suggester & shared tokeniser (`lib/domain/suggester/`):**
  - `normalizeDescription` and `extractHintTokens` share one single implementation: lowercasing, removing apostrophes, stripping punctuation/emojis via Unicode regex, dropping stop-words (while explicitly keeping `bill`), stemming regular plurals, and enforcing minimum 3-character meaningful tokens.
  - `SuggesterConfig` holds all scoring thresholds in one place (`learnedHintMinScore = 1.15` so 3 saves `ln(4) ≈ 1.386` beats vocabulary cleanly, `clearPreselectThreshold = 0.75`, edit distance `<= 1` for `>= 5`-letter words, and runner-up margin checks).
- **Starter vocabulary & domain icon keys (`assets/data/vocabulary.json`, `lib/domain/suggester/category_icons.dart`):**
  - Starter vocabulary contains 17 expense and 4 income entries with Indian context (`sabzi`, `kirana`, `chai`, `auto`, `bijli`, `kiraya`, `dawai`, `shagun`, brands) and zero `"Other"` entry. Every keyword maps to a single suggested name, and every `iconKey` is validated against `kCategoryIconKeys` and mapped in `lib/ui/components/category_icon.dart`.
- **Atomic rejection learning (`saveTransaction(..., rejectedCategoryId: ...)`):**
  - Extended `TransactionRepository.saveTransaction` with optional `rejectedCategoryId` (fallback to `draft.rejectedCategoryId`). Both `InMemoryTransactionRepository` and `DriftTransactionRepository` decrement rejected token hits by 1 (deleting the row at 0, never negative) even when the user saves without a new category ("Needs category"), inside the same database/in-memory transaction.
- **Playground isolation (`lib/dev/shared/`):**
  - Placed `SuggesterPlaygroundScreen` in `lib/dev/shared/` using only Riverpod, repositories, and design-system tokens (no `drift`, `dart:io`, or native plugin imports) so both `lib/main.dart` and `lib/main_preview.dart` register it under `kDebugMode` without violating preview isolation.

## 2026-12-19 — Phase 2 Step 3: Category Row in Add Transaction Sheet (Part B)

- **`CategorySuggester` interface extraction (`lib/domain/suggester/category_suggester.dart`):**
  - Extracted `abstract interface class CategorySuggester` (`suggest` and `findExistingMatch`) and renamed the concrete keyword implementation to `KeywordCategorySuggester implements CategorySuggester`. `categorySuggesterProvider` exposes `FutureProvider<CategorySuggester>`.
- **Debounce & chip selection overrides (`add_transaction_controller.dart`, `k_chip.dart`, `k_interactive_surface.dart`):**
  - Debounced description-driven suggestion lookups with `Timer(KMotion.fastIn, ...)` (reusing the 150 ms motion token with zero raw `Duration` literals) and a stale-request counter.
  - Added optional `onLongPress` on `KInteractiveSurface` / `KChip` (used alongside a tappable `48×48` edit-pencil button for `NewCategorySuggestion` chips so renaming is never gesture-only) and optional `selected` override on `KChip` so unclear `ExistingCategorySuggestion` chips render with the sparkle icon and `"Suggested: ..."` cue while staying unselected.
- **Responsive sheet layout (`add_transaction_sheet.dart`):**
  - On compact/high-scale sheets (`baseAvailableHeight < 560` or `textScale > 1.5 && baseAvailableHeight < 660`), kept `KAmountKeypad` inside the `SingleChildScrollView` regardless of note focus so tapping Description never moves the keypad out mid-collapse. On very tight viewports (`availableSheetHeight < 420`, e.g. `320×640` with keyboard open), the title/close header row scrolls inside the `SingleChildScrollView` (with a `ValueKey` on the form body to preserve focus) so `Save` stays pinned and form content stays reachable above the keyboard.
- **Temporary `ActivityScreen` `"Needs category"` badge:**
  - Categorised rows show `iconForCategoryKey(category.iconKey)` and `category.name`. Uncategorised rows show exactly one `"Needs category"` badge: as `trailingBadge` on normal rows, or once inside the subtitle on voided/refund rows where `trailingBadge` already carries `"Voided"` / `"Refund"`.
- **Discard prompt & pending selection (`add_transaction_logic.dart`):**
  - `hasUnsavedChanges` also turns `true` when the user manually selects or creates a pending category (not just amount or note), so closing does not silently lose a manual category choice.

## 2026-12-19 — Pluggable Category Suggester (Part C)

- Category suggestion is pluggable. The keyword suggester is a placeholder; an AI categorizer may replace or supplement it later (needs owner approval: network permission, cost, privacy).
- Verified via `test/part_c_suggester_boundary_test.dart` that `lib/features/transactions/` references only the `CategorySuggester` interface and never `KeywordCategorySuggester` or `vocabulary.json`; `lib/app/providers.dart` is the single wiring point.

## 2026-12-19 — Phase 2 Step 4: Real Activity Screen

- **Query shape & paging (`transaction_filters.dart`, `transaction_repository.dart`):**
  - Added `watchActivity(ActivityQuery query, {required int limit})` returning `Stream<ActivityPage>` (`items` + `hasMore`). `hasMore` is computed by querying `limit + 1` rows and slicing to `limit`, avoiding a separate `COUNT(*)` query.
  - `ActivityQuery` holds `kind` (`all` / `spent` = `expense` / `received` = `income`; transfers and refunds appear under `all`), `CategoryFilter` (`AllCategoriesFilter` / `NeedsCategoryFilter` / `SpecificCategoryFilter`), inclusive `DateRange`, and `searchText`.
  - Ordering is strictly `occurred_on DESC`, `occurred_time DESC NULLS LAST`, `created_at DESC`, `id DESC`. Soft-deleted rows are excluded; voided and refund rows remain visible.
  - Page size starts at `50` (`kActivityPageSize = 50`) and grows by `50` when scrolling within `300 px` of the bottom or tapping `"Load more"`.
- **Search matching parity (`transaction_search.dart`):**
  - Case-insensitive, trimmed substring match across `note` (description), category `name`, and integer-paise canonical decimal amount text (whole rupees without `.00`, non-zero paise with two digits: `"450"` matches `₹450` and `₹450.50`; `"450.5"` matches `₹450.50` only). Formatting strips `₹`, commas, spaces, and leading sign tokens for amount queries, and Drift executes the same logic in integer-only SQL (`CASE`/`CAST`/`substr`, zero `REAL`/`double`).
- **Index decision (no schema v2 bump):**
  - Measured on 20,000 encrypted `sqlite3mc` rows on Windows: filtered `watchActivity(50)` ran in `2 ms` and unfiltered `watchRecent(20)` ran in `10 ms` (`EXPLAIN QUERY PLAN`: `SEARCH transactions USING INDEX idx_transactions_deleted_at (deleted_at=?) | USE TEMP B-TREE FOR ORDER BY` for unfiltered, `SEARCH transactions USING INDEX idx_transactions_active_occurred_on (deleted_at=? AND occurred_on>? AND occurred_on<?) | USE TEMP B-TREE FOR LAST 3 TERMS OF ORDER BY` for date-bounded queries). Because both are well under a 16 ms frame budget, `schemaVersion` remains `1` with no extra composite index write overhead.
- **UI & interaction scope (`activity_controller.dart`, `activity_screen.dart`):**
  - Filter/search state lives in a non-autoDispose `NotifierProvider` so it survives tab switches and resets on app restart; search debounces with `KMotion.fastIn` (`150 ms`).
  - Date group headers show dates only (`"Today"`, `"Yesterday"`, `"Mon, 14 Dec"`, adding year for prior years) with **no totals**.
  - Rows are intentionally **not tappable** (no ripple, no press highlight, no `button` semantics, no swipe actions) until Step 5 introduces the transaction detail screen.
  - Because `KListRow(onTap: null)` renders as disabled grey, Activity uses a dedicated non-interactive row that uses `LayoutBuilder` to stack large amounts cleanly below the description on tight/high-scale screens so amounts never truncate or overflow.
  - Account name is shown only when more than one account exists.
  - Reused `showAllCategoriesPickerSheet` extended with optional nullable `kind` (showing both expense and income categories with `"Spent"`/`"Received"` subtitles) and `"All categories"` option.
- **Preview `"Heavy (5,000)"` preset (`demo_data.dart`, `main_preview.dart`):**
  - Added deterministic `buildHeavyRepositories` generating 5,000 active transactions across ~12 months relative to `Clock.today()`, built lazily only when the preset is selected so initial preview startup stays instant.

## 2026-12-19 — Design Refresh v2 (Owner Approval)

Owner approved adopting the Figma reference (`docs/design_reference/`) in both look and UX where it does not create a functional/accessibility/integrity defect, superseding the earlier `(a)`–`(e)` refresh proposal. Costly effects are gated behind `KEffects` (`glass`, `ambient`, `countUp`, release defaults ON) with automatic OS fallbacks (`highContrast` → solid; `disableAnimations` → static/instant).

- **Hero font remains undecided:** Instrument Serif lacks the rupee glyph (`U+20B9`). Money stays `Geist` until Part 2 builds a side-by-side comparison screen.
- **Resolution of all 24 conflicts from `docs/DESIGN_REFRESH_PLAN.md` Section 4:**
  1. Network `@import` Google Fonts → **Rejected** (bundled `Geist` / `InstrumentSerif` TTFs only).
  2. Durations > 300 ms / delays → **Resolved via tiered M1** (`micro ≤ 300 ms`, `screen/sheet/tab ≤ 500 ms`, `Home showpiece ≤ 900 ms`). Fake `2600 ms` splash timer still **rejected**.
  3. Exit ratio mismatches → **Enforced** (`60–75%` of entry via `KMotion` pairs).
  4. Infinite/ambient loops → **Allowed with guard** (`ambient` glow & live dot only as transform/opacity loops inside `RepaintBoundary`, `TickerMode`-paused, off for reduce-motion, behind `KEffects.ambient`). Skeleton stays **static**.
  5. Spring overshoot / animated blur → **Overshoot allowed micro-only** (`KMotion.pop`, `≤ 300 ms`); animated blur radius, shadow radius, and gradients remain **banned**.
  6. Animating layout properties → **One-time exception** for tab bar expanding active label (`RepaintBoundary`, `≤ 300 ms`); banned everywhere else.
  7. `CountUp` numbers → **Allowed on Home totals only** (`Spent` / `Received` / `Net`, first appearance + month change, `≤ 900 ms`, integer paise via `Money`, immediate final `Semantics`, behind `KEffects.countUp`, off for reduce-motion).
  8. Live blur (`BackdropFilter`) → **Allowed via `KGlass` only** (tab bar, detached Add button, bottom sheets, future Home hero & quick actions; `RepaintBoundary`, never in lists, never nested, never on Activity header; solid fallback on `highContrast` / switch off). Worst-case contrast raised fill opacity to `95% → 92%`.
  9. Ambient glow / gradients → **Ambient glow allowed** behind `KEffects.ambient` on non-scrolling canvases; dark hero gradient still **deferred/unused** (matches Home JSX). Static sparkline area fill allowed.
  10. `Instrument Serif` on hero amount → **Deferred to Part 2 comparison**; money stays `Geist` until owner judges by eye.
  11. Off-scale type / uppercase tracked `"CATEGORY"` → **Tab titles updated to `34/40` w600 `-2.5%` tracking (`T8` amended to 28+)**; small labels stay sentence case and closed `KText` scale (`≥ 12`).
  12. `TxRow` 1-line truncate / tab weight shift → **Kept 2-line wrap**; tab bar active icon stroke `2` vs inactive `1.6` explicitly allowed (`I1` amended).
  13. Off-grid spacing/fake device frame → **Kept closed 4 pt tokens** (`tabBar` & `addFab` = `60`, multiple of 4; `glassBlur` = `20`), real edge-to-edge `SafeArea`.
  14. Touch targets `< 48` / gaps `< 8` → **Non-negotiable**: every target `≥ 48×48 dp` with `≥ 8 dp` gaps (visuals may be smaller).
  15. Tab bar hidden inactive labels + detached Add button → **Approved** (`60` dp `KGlass` pill + detached `60` dp Add button), with automatic fallback to always-labelled equal-width layout when text scale `> 1.3` or narrow width.
  16. `DeleteSheet` confirmation → **Rejected** (immediate soft delete + `6 s` Undo toast, no confirmation dialog).
  17. `1800 ms` plain toast → **Kept `KToast`** (`4 s` / `6 s` with Undo, TalkBack announced).
  18. Seeded categories / `"Other"` → **Rejected** (categories start empty; no `"Other"`).
  19. Missing dirty-discard / placeholder-as-label / JS float money / 3-date cycle → **Rejected** (keep `U5`, visible labels, integer paise `Money`, platform date picker).
  20. Home `Net` & signed aggregate totals → **Deferred to Part 2** (keep totals unsigned when built in Phase 3; confirm `Net` wording then).
  21. Duplicate `"Needs category"` text → **Rejected** (exactly one badge per row).
  22. Contrast failures (`#1D8348` on `#F5F5F7` `4.39:1`, `#6E6E73` on `#E8E8ED` `4.15:1`, white-on-silver `1.51:1`, 6/14 `CAT_HUE`) → **Rejected failing hexes**; keep `KColors.received #14724A`, `KColors.textSecondary #62666D`, and `textSecondary` on disabled controls. Monochrome icons kept in Part 1.
  23. Dark mode / fake loading / fake Export toasts / Phases 3–6 screens → **Out of scope** for Part 1; no fake delays or actions; tokens remain role-named for future dark mode.
  24. Internal Figma `Card` discrepancy → **Resolved** via `KCard` (`KRadius.card = 24`, hairline, optional static shadow in Phase 3).

## 2026-12-19 — Design Refresh v2, Part 2

- **Tab-switch overlap fix (`826af22`):** Root causes were **(a)** `_ExpandingTabItem` swapping labels immediately on frame 0 and **(b)** `GoRouter` keeping the outgoing page at opacity `1.0` underneath while the incoming page faded in (`CustomTransitionPage` ignored `secondaryAnimation`). Fixed with `NoTransitionPage` + sequential `_TabFadeThrough` (`baseOut 160 ms` → unmount → `baseIn 220 ms`) in `lib/app/shell.dart`, and sequential `fastOut 100 ms` → `fastIn 150 ms` (`250 ms` total `≤ 300 ms`) inside `ClipRect` in `KFloatingTabBar`. Instant swap under reduce-motion.
- **Glass tuning (`9801398`):** Evaluated against the realistic light-theme backdrop set `{#808080 mid-grey, #FFFFFF white, #F5F5F7 canvas}` (no pure black).
  - Floating chrome (`glassFillTop` `#C7FFFFFF` 78% → `glassFillBottom` `#99FFFFFF` 60% white): worst-case `ink` is `10.50:1` (`mid-grey` bottom) and `ink` on `navBead` is `9.13:1`.
  - Modal sheets (`glassSheetFillTop` `#E6FFFFFF` 90.2% → `glassSheetFillBottom` `#E1FFFFFF` 88.2% white): worst-case over `#808080` is `ink` `14.78:1`, `received` `5.21:1`, `textSecondary` `5.06:1`, `destructive` `4.73:1`. `highContrast` and `KEffects.glass = false` still fall back to solid `surfaceFloating` / `surface`.
- **Add sheet order (`e5e4dd0`):** Default is Figma order (handle → title + close → segmented → hero → keypad → chips → description → category → pinned Save); keypad collapses on Description focus/keyboard open. Automatic fallback to compact order (chips/description/category before keypad inside scroll view) when `baseAvailableHeight < 560 || (textScale > 1.5 && baseAvailableHeight < 660)` (covers `320×640` at `2.0×`).
- **12-hue category tiles (`0ee1a2b`):** `KCategoryTile` uses `40 dp` rounded-square tiles (`KRadius.tile = 12.0`, concentric with `KRadius.card = 24` minus `KSpace.md = 12` row padding per `S8`), `15%` tint (`KColors.categoryTileFillAlpha`) + full-hue icon from a deterministic 32-bit FNV-1a hash of `category.id` (no schema change). All 12 hues pass `≥ 3.73:1` on `surface` / `≥ 3.45:1` on `canvas` with zero pure green/red collision. `"Needs category"` and null IDs render neutral `surfaceMuted` + `ink` icon. **Phase 4 category management will let users pick the hue.**
- **Activity visual refresh (`d31f886`):** Kind filter switched to `KSegmentedControl<ActivityKindFilter>` (`All` / `Spent` / `Received`); Period & Category stay `KChip`s. Date headers use `SliverMainAxisGroup` + `SliverPersistentHeader(pinned: true)` with `KColors.canvasSticky` (`#EBF5F5F7`, ~92% canvas, **no blur**). Groups sit inside `DecoratedSliver` hairline cards; transfer amounts render an inline `LucideIcons300.arrowLeftRight` icon. Lazy list stays minimal (`builtRows = 5` on 5,000 rows).
- **Showpiece widgets & gallery (`27cb557`):** Added `KCountUp`, `KAmbientGlow`, `KSparkline` in `lib/ui/components/`, loop tokens `KMotion.ambientDrift` (`12 s`) and `KMotion.liveDotPing` (`1800 ms`) excluded from `KMotion.durations`, `KColors.ambient1..3` (ref `--amb1..3`), debug-only `KText.serifHeroComparison` (`Instrument Serif 64` w/ `Geist` fallback), and `More → Showpiece` registered in both `lib/main.dart` and `lib/main_preview.dart`. **Hero font (`Instrument Serif 64` vs `Geist 48/56`) remains undecided** pending owner visual check on device.

## 2026-12-19 — Design Refresh v3 (Dark-First Faithful Port)

Supersedes the light-first Part 1–2 direction. Ported directly from `docs/design_reference/figma_frontend_code.md` and `docs/design_reference/figma_design_system.md` with traceability in `docs/design_reference/PORT_MAP.md`.

- **Dark-first default & Appearance setting (`f62a75f`, `80c7be4`):**
  - Converted `lib/ui/tokens/colors.dart` into `KPalette extends ThemeExtension<KPalette>` (`context.kColors`) with `KColors.dark` (default) and `KColors.light`.
  - Added `KAppearanceMode` (`dark` default, `light`, `system`) via `AppearanceRepository` (`FileAppearanceRepository` persists atomically to `koshya_prefs.json` using temp-then-rename and preserves unknown keys; `InMemoryAppearanceRepository` for `lib/main_preview.dart`, kept across preset switches). Loaded **before** `runApp` so there is no light flash in Dark mode.
  - Set native Android launch background (`styles.xml` / `launch_background.xml`) to dark (`Theme.Black.NoTitleBar` + `@android:color/black`). Residual trade-off: users who switch to Light mode see one brief dark native frame before Flutter draws its first Light frame.
- **App-wide ambient glow & pause rules (`85ba0a2`):**
  - Moved `KAmbientGlow` (exact 3 CSS elliptical radial gradients, `KMotion.ambientDrift = 14 s`, `-14 dp` ease-in-out float inside `RepaintBoundary`) to the root of `KoshyaShell` behind all tabs and removed opaque bottom `canvas` slabs so `KGlass` blurs real glow and scrolled rows.
  - Added `ambientDrift` switch to `KEffectsConfig` (default `true`; static glow remains visible if only drift is off/paused). Automatically pauses during scrolling (resuming after `KMotion.ambientResumeDelay = 1000 ms`) and while modal sheets/popups are open (`KPopupRouteObserver`).
- **Glass, gradients, surfaces & shared primitives (`4b71f09`, `2990ce0`, `4ba1fd0`):**
  - Added `lib/ui/tokens/geometry.dart` (`cssLinearGradientAlignment`, `cssSaturationColorMatrix`), `lib/ui/tokens/glass.dart` (`KGlassMetrics`: `standardSigma: 14 / sat 1.8`, `tabBarSigma: 15 / sat 2.0`, `heroGradientDegrees: 150`, `tabBarGap: 10`, `tabBarInnerPad: 6`, `tabIconSize: 22`), `KStroke.thin = 0.5`, `KRadius.tile = 14`, `KRadius.card = 22`, `KSize.txTile = 44`, `KSize.txRowMin = 68`, `KText.tabLabel`, `KText.emptyTitle`, and `KMotion.snap`.
  - Added `KInsetHighlight`, `kCardShadows`, `KInkSurface` (`.btn-ink`), `KHeroSurface`, `KStaggerItem` (no blur animation), and shared primitives (`KToggle`, `KAvatar`, `KBackBar`, `KMonthSwitcher`, `KDailyBars`, `KCategoryBar`).
  - Re-skinned `KFloatingTabBar`, `KButton`, `KCard`, `KSegmentedControl`, `KEmptyState`, `ActivityScreen`, `AddTransactionSheet`, `category_picker_sheets.dart`, `MoreScreen`, and `ShowpieceScreen`.
- **Intentional deviations & unspecified choices made:**
  - `KColors.dark.borderStrong = #636366` (reuses source `--thumb`; source `--silver #48484A` is `2.30:1 < 3:1` on `#000`).
  - Dark chrome glass kept exact source (`#B33C3C40 → #801E1E20`, `ink >= 9.55:1`, `navBead >= 6.25:1`). Dark modal sheet glass raised to `#E62C2C2E → #E11C1C1E` because source failed `textSecondary` (`3.63:1`) and `destructive` (`3.68:1`) over `#48484A`; raised fills pass `>= 4.68:1` and `>= 4.75:1`.
  - `canvasSticky` kept `92%` opaque with zero blur (`6.47:1` dark / `4.55:1` light) because source `bg-canvas/60` dropped `textSecondary` to `2.13:1` / `2.17:1` over `ink`.
  - Dark destructive button text uses `p.onInk` (`#000`, `7.45:1` on `#FF6961`; source `text-white` fails `2.82:1`).
  - `btnInkTop` approximates CSS `color-mix(in oklab, ink 86%, white)` in sRGB (`#3D3D3E` light / `#F6F6F8` dark).
  - Light glass fills (`78% → 60%`) and Light `received` / `textSecondary` WCAG fixes retained.
  - 12 dark-tuned `categoryHues` (`>= 4.73:1` on `#1C1C1E`) with FNV-1a id hash (no schema change, no seeded categories, no `"Other"`).
  - `KSize.txRowMin = 68` added for Activity rows; `riseIn` `blur(4px) -> 0` omitted; `DeleteSheet` rejected in favour of immediate soft-delete + `6 s` Undo toast.
  - Hero font (`Instrument Serif 64` vs `Geist 48/56`) remains **undecided** pending owner visual check.
- **Mandatory `PORT_MAP.md` rule:** Any future Figma-derived screen or component must add or update its row in `docs/design_reference/PORT_MAP.md` (`ported 1:1`, `ported with deviation`, or `not ported`).

## 2026-12-19 — Design Refresh v4 (Rendered Ground Truth Parity)

Ground truth generated locally (Option B approved) from `docs/design_reference/figma_make_original/` into `docs/design_reference/render/` (`README.md`, 28 `png/*.png`, 28 `spec/*.json`, `393×852 @ 2.75x`, dark & light) via `docs/design_reference/tools/capture_render.cjs` outside the repository (`%TEMP%\koshya_render\project`). Zero `node_modules` committed; `png/` and `spec/` are never regenerated.

- **Owner v4 overrides:**
  - **Placeholder-only text fields** are approved for Activity search (`"Search transactions"`), Add sheet description (`"What was this for?"`), and Category picker search (`"Search categories"`), provided each keeps a `Semantics` label and meets `>= 4.5:1` placeholder contrast (`#98989F` dark on `#2C2C2E`, `#62666D` light on `#E8E8ED`); visible labels above those fields are removed.
  - **Activity `Filters` sheet:** Period (`This month` / `Last month`) and `Category` filters sit behind a trailing filter icon button in the search bar (with active indicator dot) opening a `KGlass` sheet.
  - **4-way Activity kind filter:** Added `ActivityKindFilter.transfer` (`All / Spent / Received / Transfers`) in both in-memory and Drift repositories (no schema change).
- **Corrections from rendered ground truth:**
  - **Flat `Card` layout:** TSX `Card` (`src/ui.tsx:171`) is a transparent `<div>` with zero fill, border, or shadow; both `Activity` and `More` now render flat directly on the canvas + ambient glow separated by `0.5 px` hairlines.
  - **Tab bar:** `bottom: 30 dp` (`max(30, bottomInset + 16)`), `Activity` uses `list` icon (not `arrowUpDown`), Add button `plus` icon `24 dp`, `13/19.5 w600` label.
  - **Add sheet & keypad:** Exact `88%` height, `32 dp` handle bar, `44×44` visual close circle inside `48×48` hit target, two-span signed hero (`−₹0` dimmed `silver`, `−₹450` `ink`, `48/72 w600 ls=-1.2 tnum`), borderless transparent keypad (`48 dp` height, `12 dp` X-gap, `4 dp` Y-gap), edge-to-edge scrolling category chips, dashed `1 px` `silver` `"Needs category"` chip (`foregroundPainter`) + helper in State C, pinned `Save` (`y=765`, `bottom=34`, `Semantics.hint` keeps `"Enter an amount"`).
  - **Category picker:** `70%` height, `"All categories"` title (`20/30 w600`), placeholder-only search, `56 dp` rows with `40 dp` `silver/60` icon circles and check icons.
  - **Conformance verification:** Added `test/conformance_report_test.dart` (`RUN_CONFORMANCE=true`, pinned `2026-11-14`, bundled fonts) and `buildFigmaReferenceRepositories()` preset in `lib/data/memory/demo_data.dart` (`main_preview.dart`). All 12 compared dark/light screens in `docs/design_reference/CONFORMANCE_REPORT.md` achieved `0` unexplained mismatches.
- **Unchanged hard constraints:** `Transfer` mode in Add sheet remains deferred to Phase 4; zero seeded categories / no `"Other"`; D11 `Cash`/`UPI` defaults; immediate soft-delete + `6 s` Undo toast (no `DeleteSheet`); contrast-safe light `textSecondary` (`#62666D`), light `received` (`#14724A`), and disabled `Save` text; `>= 48 dp` hit targets; `lib/main_preview.dart` stays free of `drift`/`sqlite3`/`dart:io`/native plugins.

## 2026-12-23 — Koshya v5: Newest TSX Export Port (Supersedes v4 & v4.1)

- **Single source of truth:** `docs/design_reference/figma_export.txt` (split unedited into `docs/design_reference/figma_src/{App.tsx,index.css,screens.tsx,sheets.tsx,ui.tsx}`, commit `543dedf`). `docs/design_reference/figma_make_original/` is an older download and must not be ported from.
- **Flat layout confirmed (v4.1 card restoration CANCELLED):** `Card` in the newest TSX is an unstyled `<div>` (`px: 0` rows, `.hairline-in` at `left: 58px`, `0.5 px`). Neither Activity day groups nor More groups use cards.
- **Icons (`KIcon` replaces `lucide_icons_flutter`):** All 40 rounded-stroke SVG paths from `figma_src/ui.tsx` ported verbatim as a zero-dependency `CustomPainter` (`lib/ui/components/k_icon.dart`) with optional `duo` fill on the active tab icon (`1.9` active / `1.5` inactive). `lucide_icons_flutter` removed from `pubspec.yaml` and `pubspec.lock`. Category hues (`CAT_HUE`) and icons (`CAT_ICON`) are looked up by category name first (exact TSX hexes in Dark, all `>= 4.21:1` on `#000`; contrast-safe darkened equivalents in Light) with deterministic FNV-1a fallback; visual lookup only, never seeds categories.
- **Global atmosphere & transitions:** Added `KPaperGrain` (cached `160×160` noise tile, screen dark / multiply light, zero per-frame work), `KTopFade` (static `58 dp` blurred top mask), and `KScreenTransition` (simultaneous View-Transition-style outgoing + incoming animation while `KFloatingTabBar` stays anchored outside, replacing sequential fade-through).
- **Screens ported:** Home (flat editorial `InstrumentSerif 76` hero w/ `Geist` fallback for `₹`, capped `130%`, delta chip, per-day rate, `KSparkline` with dotted projection & scrub & live ping, Received/Net `KCountUp`, quick actions, conditional `"N to review"`, flat `Recent`), Activity (flat `KTxRow`, sticky `"12 Nov"` headers with no weekday, tappable to Detail), Transaction Detail (`Money.formatSigned()` without `.00`, immediate soft-delete + `6 s` Undo toast, no `DeleteSheet`), More (flat groups, footer `"Koshya · Private, local-first"` with no version, live `Dark mode` toggle + `Appearance` picker for `System`, honest `"Soon"` / `"Cash & UPI"` labels), Insights (live integer-paise `MonthlySummary`, `KMonthSwitcher`, `KDailyBars`, `KCategoryBar`, small spends `< ₹50`, comparison card), Review inbox (honestly empty in real app), Categories (honestly empty until first saved transaction), and Splash / Onboarding / Profile (standalone routes `/splash`, `/onboarding`, `/profile`; not forced on cold start per `R6`).
- **Motion tier shortenings & intentional Flutter differences:** Recorded line-by-line in `docs/design_reference/PORT_MAP.md` (`screen 0.5 s -> 0.4 s / 0.28 s`, `sheet 0.5 s -> 0.42 s / 0.28 s`, `tabExpand 0.5 s -> 0.3 s`, `tabIconPop 0.55 s -> 0.3 s`, `segmentSlide 0.5 s -> 0.3 s`, `sparklineDraw 1.4 s -> 0.9 s`, `logoDraw 1.1 s + 0.25 s -> 0.9 s`, `onboardingSlide 0.7 s -> 0.5 s`, `onboardingDot 0.5 s -> 0.3 s`, `SkeletonRow` static per M9, `Toast` `4 s / 6 s` Undo per U3, `DeleteSheet` omitted per U3, `Detail` omits `.00` per F3, AA-safe light `textSecondary` / `received` / `borderStrong`, dark sheet glass `90.2%->88.2%`, dark destructive `onInk` text).
- **Superseded docs:** `docs/DESIGN_REFRESH_PLAN.md` marked superseded; `KOSHYA_DESIGN_SYSTEM.md`, `KOSHYA_DESIGN_GUIDELINES.md`, `KOSHYA_HLD.md`, `KOSHYA_ROADMAP.md`, `KOSHYA_PROJECT_BRIEF.md`, and `AGENTS.md` updated in place to align with v5.

## 2026-12-23 — v5 Merge & Phase 2 Step 5: Transaction Detail (`feat/phase2-step5-transaction-detail`)

- **v5 merged into `main` (`9d02d6e`, local only):** Owner visually approved v5; `flutter analyze` (0 issues) and `flutter test` (`316` passed, `2` flag-gated skipped) passed cleanly on `v5/figma-port` before merging.
- **Detail loading & skeleton (`transactionByIdProvider`):** `TransactionDetailScreen` watches `transactionByIdProvider(id)` (derived from `watchTransactions()`, excluding soft-deleted rows) so edits, soft deletes, and Undo restores update live and loading shows static `KSkeletonRow`s instead of flashing `"Transaction not found"`.
- **Edit reuses `AddTransactionSheet` via scoped seed:** Passed optional `editingTransaction` / `editingCategory` through `addTransactionSeedProvider` inside `showAddTransactionSheet`'s `ProviderScope` override (zero global state, zero caller breakage). Edit mode compares all editable fields against `AddTransactionEditBaseline` for the dirty-discard prompt, clears category when switching `Spent ↔ Received`, shows `"Saved"` toast without Undo-to-delete, and keeps `createdAt`, `occurredTime`, `source`, and `status`.
- **Hint update semantics on edit (Drift & InMemory parity):** On insert, existing behavior stays unchanged. On edit, when `categoryId` changes (or is cleared), both repositories decrement the old category's hints using the old note's tokens (removing at 0) and increment the new category's hints using the new note's tokens inside the same atomic transaction. Editing amount/date/account without changing category no longer double-increments hint hits.
- **Unbuilt Phase 4 controls hidden:** `Edit` button and editable `Category` chip are hidden on `transfer`, `refund`, and `voided` records; no refund/void/transfer action buttons exist. No schema change (`schemaVersion` remains `1`) and no new dependency added.

## 2026-12-23 — Phase 2 Step 7 & Persisted Prefs (`feat/phase2-step7-reporting-and-prefs`)

- **Step 5 merged into `main` (`331f880`, local only):** Owner verified Transaction detail on phone; `flutter analyze` and `flutter test` (`321` passed) passed before merging.
- **Single pure-Dart reporting module (`lib/domain/reporting/monthly_summary.dart`):** Removed inline `netPaise`, `perDayPaise`, and `deltaPercent` math from `HomeScreen` and `InsightsScreen`. Added `MonthlySummary.fromDailySeries` (preview reference only), `dailyRefundsPaise` (keeping `dailySpentPaise` gross per HLD D12 while `spentThroughDay` nets refunds apples-to-apples), cross-month `refundOfId` category attribution, exact integer half-away-from-zero rounding (zero `double` anywhere), `dailyAverage` returning `null` when undefined or `spentPaise <= 0`, `computeMonthOverMonthDeltaPercent` returning `null` when prior same-day net spent `<= 0` or absent, `computeProjectedMonthEndPaise` returning `null` on day 1 / last day / non-positive spend, and `canNavigatePreviousMonth` / `canNavigateNextMonth`.
- **Insights Refunds line & Home empty/refund honesty:** `InsightsScreen` displays a `"Refunds"` line beneath the 3 stat tiles whenever `refundsPaise > 0`; `HomeScreen` hides `"a day"` when `dailyAverage == null` and hides the `% vs <Month>` pill when a prior month has zero/negative net spent. `KSparkline` hides its dotted projection line on day 1, empty months, last day, or non-positive totals.
- **Profile name & onboarding persistence (`koshya_prefs.json`, zero DB schema change):** Added pure-Dart `AppPrefs`, `AppPrefsRepository`, `FileAppPrefsRepository` (atomic `.tmp` + `rename`, preserves unknown keys, safe defaults on missing/corrupt JSON, never throws or touches SQLite), `AppearanceFromAppPrefsRepository`, and `InMemoryAppPrefsRepository`. Loaded before `runApp` in `lib/main.dart`; if `!onboardingCompleted` and `watchRecent(limit: 1)` finds existing transactions, persists `onboardingCompleted: true` and skips onboarding immediately so existing installs never see intro slides again.

## 2026-12-23 — Phase 2 Approved, Prefs Hardening & Phase 3 Insights (`feat/phase3-insights`)

- **Phase 2 merged & approved (`97e23c9` / `a5aa8a8`):** Owner verified on phone; merged `feat/phase2-step7-reporting-and-prefs` into `main` locally and marked Phase 2 approved in `docs/KOSHYA_ROADMAP.md`.
- **Serialized prefs writes & More profile name editor:** Queued `_update` operations in `FileAppPrefsRepository` (`_writeQueue`, error-isolated) so concurrent saves cannot race on `.tmp` or lose keys. Extracted `resolveInitialAppPrefs(...)` and tested existing-install onboarding skip. Made the profile row on `MoreScreen` tappable to open a `KSheet` editor (`KAvatar` + `KTextField` + `KButton`) persisting to `koshya_prefs.json`.
- **Single-pass `InsightsSnapshot` (`lib/domain/reporting/monthly_summary.dart`):** Added `kSmallSpendThresholdPaise = 5000`, `receivedCategories`, `CategoryComparison`, `formatMonthTitle(month, today)`, and `buildInsightsSnapshot(...)` exposed via memoized `insightsSnapshotProvider`. Tapping daily bars or toggling Spent / Received no longer re-scans all transactions; `5,000` records aggregate smoothly in a single pass.
- **Exact filter-sum parity (zero DB schema change):** Extended `ActivityQuery` (default values unchanged) with `confirmedOnly`, `maxAmountPaiseExclusive`, and `includeLinkedRefunds`. Both `InMemoryTransactionRepository` and `DriftTransactionRepository` (type-safe `alias` + `existsQuery`, no raw SQL string interpolation) return the exact rows behind Insights category bars (including cross-month refunds linked via `refundOfId`) and the `Small spends` card. Activity displays removable filter chips (`Under ₹50`, month, category / `Needs category`) directly under the segmented control.
- **Accessibility, neutral copy & 200% scale safety:** `KDailyBars` announces formatted amounts (or `upcoming`) and renders `2 dp` faint dashes for future zero days. `KCategoryBar` gained tap support and stacks cleanly above `1.3×` text scale; `InsightsScreen` stacks `Spent` / `Received` / `Net` vertically above `1.3×` text scale so `₹99,99,99,999.99` never truncates or overflows. Comparison card uses exact integer same-day math (`pctChange != 0`, neutral wording, hidden on `Received` or insufficient data). No schema change (`schemaVersion = 1`) and no new dependency added.

## 2026-12-23 — Phase 3 Approved & Encrypted Backup/Restore (`feat/phase4-backup-restore`)

- **Phase 3 merged & approved (`160e997` / `096f902`):** Owner tested and approved Insights on phone; merged `feat/phase3-insights` into `main` locally and branched `feat/phase4-backup-restore`.
- **Dependencies pinned & audited:** Added `file_picker: 13.6.3` (MIT; `android_file_picker: 2.4.1` MIT, SAF `<queries>` only, zero `<uses-permission>`) and `cryptography: 2.9.0` (Apache-2.0). Disclosed transitive `dbus: 0.8.1` (MPL-2.0, Linux-only via `file_picker_linux`, not compiled into Android APK). Verified merged release APK (`59.52 MB`) has zero `INTERNET` and zero storage permissions, with `android:allowBackup="false"`.
- **Encrypted `.koshya` envelope (v1):** `KSHYBK01` (8 B) + big-endian uint32 header length + UTF-8 JSON header (`format_version: 1`, `kdf: argon2id`, `19456` KiB, `2` iterations, `p=1`, `16-byte` salt, `cipher: aes-256-gcm`, `12-byte` nonce) + ciphertext + `16-byte` GCM tag. Full header prefix is bound as AES-256-GCM AAD so any header or ciphertext tampering fails auth. Runs off UI thread via `Isolate.run(...)`. Measured on Windows dev VM: `413 ms` small export; `440 ms` encrypt / `407 ms` decrypt for `5,000` records (`1.72 MB`). Zero unencrypted temp files created; OS save dialog writes bytes directly via SAF.
- **Lossless payload & atomic restore (zero DB schema change):** Exports all 5 tables (including soft-deleted & voided transactions, refund links, hints, pending detections) plus `prefs` (`appearance`, `profile_name`, `onboarding_completed`), explicitly rejecting any `db_key` field. Reuses existing Android Keystore master key when building `<db>.restore.staging`, checks `PRAGMA cipher`, `integrity_check`, `foreign_key_check`, and row counts, then swaps (`live -> .pre_restore.bak`, `staging -> live`) with startup recovery `recoverInterruptedRestoreIfNeeded`. Last successful backup date saved in `koshya_prefs.json` (`last_backup_at`).
- **Windows Gradle workaround:** Added `kotlin.incremental=false` to `android/gradle.properties` to resolve Kotlin 2.x BuildTools API incremental-cache close error on `:android_file_picker:compileReleaseKotlin` across `C:`/`D:` drives.

## 2026-12-23 — Backup Approved & Phase 4 Step 1: Accounts & Transfers (`feat/phase4-step1-accounts-transfers`)

- **Backup merged & approved (`e84fa05` / `3c02288`):** Owner verified backup export and restore after clearing app data on phone; merged `feat/phase4-backup-restore` into `main` locally and branched `feat/phase4-step1-accounts-transfers`.
- **Pure-Dart account balances (`lib/domain/reporting/account_balances.dart`):** `balance = opening + income - expenses + refunds + transfers_in - transfers_out`, excluding voided and soft-deleted rows while counting all linked rows (`transactionCount`) for safe deletion. Negative balances display honestly with true minus `U+2212`; `parseOpeningBalanceInput` accepts `0`, positive, and negative values via `Money.parse`. Total sums active accounts; archived accounts remain visible with their historical balances.
- **Account lifecycle rules (Drift & InMemory parity):** `createAccount`, `updateAccount` (rename & opening balance; kind stays fixed `cash` or `upi`), `archiveAccount` (refuses archiving the last active account), `unarchiveAccount`, and `deleteAccountIfUnused` (refuses deleting any account referenced by any transaction row, including soft-deleted and voided rows).
- **Transfers & smart Cash/UPI picker (zero DB schema change):** Added `AddTransactionKind.transfer` (`Spent / Received / Transfer` segmented control), wired Home `Transfer` quick action, added `From`/`To` account chips with swap button (category row hidden, suggester & hints never run), kept fast `Cash` / `UPI` chips for Spent/Received showing an account picker sheet only when a kind has `> 1` active account, and enabled `Edit` on confirmed transfers in `TransactionDetailScreen` alongside soft delete + 6 s Undo. Verified backup/restore round-trips multiple accounts, negative opening balances, archived accounts, and transfers identically.

## 2026-12-23 — Phase 4 Step 1 Approved, Account Delete Fix & Step 2: Refunds & Failed Payments (`feat/phase4-step2-refunds-voiding`)

- **Step 1 merged & approved (`589384a` / `0bebb68`):** Ran `flutter analyze` (0 issues) and full `flutter test` (`345` passed, `2` skipped, `0` failed); merged `feat/phase4-step1-accounts-transfers` into `main` locally and branched `feat/phase4-step2-refunds-voiding`.
- **Part B — Account deletion safety fix (`lib/app/providers.dart`):** Added `allTransactionsIncludingDeletedProvider` (wrapping `watchAllIncludingDeleted()`) so `accountsOverviewProvider` counts soft-deleted and voided rows in `transactionCount` (`canDelete`), while `computeAccountBalances` continues excluding them from live balances. Accounts whose only records are soft-deleted or voided no longer offer `"Delete unused account"`.
- **Refund & voiding transactional invariants (Drift & InMemory parity, zero DB schema change):**
  - Added typed `TransactionValidationError` cases: `refundDateBeforeExpense`, `cannotDeleteExpenseWithActiveRefunds`, `cannotVoidExpenseWithActiveRefunds`, and `expenseAmountBelowRefundedTotal`.
  - Enforced inside the atomic transaction on both `DriftTransactionRepository` and `InMemoryTransactionRepository`: refunds cannot be dated before the original expense; multiple partial refunds are allowed up to the expense amount; shrinking an expense below its active refunded total is rejected; deleting or voiding an expense with active refunds is refused with a plain-word reason; voiding adjusts `keyword_hints` down (and unvoiding restores them) so voided rows never pollute category suggestions.
- **UI & two-way links (`lib/features/transactions/refund_sheet.dart`, `transaction_detail_screen.dart`):** Expense Detail lists linked refunds, shows `"Refunded ₹X"`, opens `showRefundSheet` (amount defaulted to unrefunded remainder, date floored at `expense.occurredOn`, receiving account defaulted to original, Cash/UPI + multi-account picker), and disables Delete / `"Mark as failed / reversed"` with plain `disabledReason` text while active refunds exist. Refund Detail renders green `+₹X`, `"Refund"` badge, tappable `"Linked to"` expense row, `Edit`, and `Delete` (soft delete + 6 s Undo toast). Voided records display `"Failed / reversed"`, hide `Edit`/`Add refund`, and offer `"Undo failed / reversed"`.
- **Contract test fixture updated (`test/repository_contract_suite.dart`):** Moved `txRefund` from `2026-12-17` to `2026-12-18 12:00` (same day as `txMorning`, which it refunds) and adjusted `page1` `limit` from `4` to `5` so the new `refundDateBeforeExpense` rule passes while keeping all time-ordering, null-time-last, and `createdAt` tie-breaking assertions intact.

## 2026-12-23 — Dark-Only App (Permanent Owner Decision)

- **Light mode and appearance picker permanently removed:** Removed `KColors.light`, `KPalette.isDark`, `KoshyaTheme.light`, `KGlassMetrics.paperGrainOpacityLight`, `KAppearanceMode`, `AppearanceRepository` / `FileAppearanceRepository` / `InMemoryAppearanceRepository`, appearance Riverpod providers, and the **Dark mode** row + `_AppearancePickerSheet` from `MoreScreen`. Only dark mode (`KColors.dark` / `KoshyaTheme.dark` / `ThemeMode.dark` / light system bar icons) exists.
- **Utility token:** Added `KColors.pureWhite` (`#FFFFFF`) in `lib/ui/tokens/colors.dart` for `KLogoMark` top highlight and `KPaperGrain` screen-blend overlay so zero raw colours exist outside `lib/ui/tokens/`.
- **Backwards compatibility for prefs & backups:** Existing `koshya_prefs.json` ignores (and preserves as an unknown key) any legacy `"appearance"` value. Existing `.koshya` v1 backups stay restorable without a format bump: `encodeBackupPayload` emits `"appearance": "dark"` and `decodeBackupPayload` accepts and ignores any string `"appearance"` value on restore.
- **Historical reference untouched:** `docs/design_reference/` remains unmodified as historical ground truth.

## 2026-12-24 — Manual Categories, 15 Spent Presets & Custom PNG Icons (`feat/manual-categories-and-custom-icons`)

- **Part A — Phase 4 Step 2 & dark-only merged into `main` locally (`35e94ec`):** Owner tested Step 2 on phone; merged `feat/phase4-step2-refunds-voiding` (`3875359` + `4c6e499`) into `main` locally without pushing. Phase 4 Step 3 (category rename/archive/merge/safe delete) was **not** built yet, so this work branched directly from `main`.
- **Part B — Category suggestions & hint learning permanently removed (overrides brief 3.2/3.5/5 & HLD D8/7.3):**
  - Removed `lib/domain/suggester/`, `lib/data/assets/vocabulary_loader.dart`, `assets/data/vocabulary.json`, `lib/dev/shared/suggester_playground_screen.dart`, `vocabularyProvider`, `categorySuggesterProvider`, and all `applyHintUpdates` calls in `DriftTransactionRepository` and `InMemoryTransactionRepository`.
  - Kept the `keyword_hint` DB table (`schemaVersion = 1`), `KeywordHint` model, and backup payload `keyword_hints` section unchanged so older `.koshya` v1 backups restore cleanly.
  - Add/Edit category choice is strictly manual (no sparkle, no preselection, no automatic text-based category). Unselected stays `"Needs category"`. `watchUsage` orders by most recent first (`last_used_on DESC`), then frequent (`use_count DESC`), then alphabetical.
  - Added 15 **Spent-only** ready-made choices in `lib/domain/category_presets.dart` (never seeded, never contains `"Other"`, written to DB only on Save, duplicate-suppressed against existing exact/alias expense categories).
- **Part C — 15 custom monochrome PNG category icons:**
  - Untouched originals archived in `docs/design_reference/icon_originals/`; normalized filenames `repairs.png -> repairs_services.png` and `socials.png -> social.png` in `assets/category_icons/`.
  - Trimmed, uniformly aspect-preserved, centered with `~45 px` padding at `512×512` RGBA via an external Pillow script (zero project dependency), registered in `pubspec.yaml`, decoded at display size (`cacheWidth`/`cacheHeight`), and tinted with `BlendMode.srcIn` inside `KIcon`.
  - Icon precedence updated: user's stored `icon_key` always wins; otherwise matches preset name or clear equivalent alias without renaming user data; otherwise legacy fallback or `'tag'`. Added `showCategoryIconPickerSheet` (15 custom icons first, then design vector icons; custom categories default to `'tag'`) wired into `+ New`.
  - **Dark-only note:** Exported `docs/design_reference/compare/icons.png` in dark mode only because light mode was permanently removed in `4c6e499`.

## 2026-12-24 — Circular Glass Monochrome Category Icons (Overrides TSX)

- **Single shared container (`KCategoryTile`):** Every category icon container across rows (`KTxRow`, `KListRow`), picker rows, icon picker grid, Category name sheet, Categories screen, Insights bars (`KCategoryBar`), and Transaction Detail is now a **circle** (`BorderRadius.circular(size / 2)`), using the floating tab bar's glass tokens (`glassFillTop -> glassFillBottom`, `glassBorder` `0.5 dp`, `tabBarInsetTop` / `tabBarInsetBottom` via `KInsetHighlight`) with **zero `BackdropFilter` / live blur** inside lists or grids. Solid `surfaceMuted` fallback under `highContrast` or `KEffects.glass = false`.
- **Plain white monochrome icons; hues deleted:** Removed `categoryHues`, `namedCategoryHues`, and `categoryTileFillAlpha` from `lib/ui/tokens/colors.dart` and deleted all FNV-1a / preset hue lookup functions from `k_category_tile.dart`. Every icon renders in primary `ink` (`#F5F5F7`); `"Needs category"` and disabled states use muted `textSecondary` (`#98989F`). Amount colours (`received` green) and `48 dp` touch targets remain unchanged.
- **Larger proportional icon ratio:** Set `KGlassMetrics.categoryIconBoxRatio = 28.0 / 44.0` (`28 dp` icon box in `44 dp` circle, `25.5 dp` in `40 dp`, `30.5 dp` in `48 dp`) and vector stroke `1.05` inside `KCategoryTile` so existing vector icons match the custom monochrome PNG weight without clipping. `KIcon` decodes PNGs dynamically at `size * devicePixelRatio`.
- **Selected state without colour alone:** Picker rows show a `2 dp` `ink` ring on the circle plus the trailing check icon; the icon picker grid shows a `2 dp` `ink` ring plus an `18 dp` check badge (`p.ink` circle, `p.onInk` check).

## 2026-12-24 — Quick Category Chips & Category Management (`feat/phase4-step3-categories`)

- **Circular icons branch merged & pushed (`28047ed`):** Owner approved circular glass monochrome category icons on phone. Verified zero tracked secret/database/backup files, `flutter analyze` (0 issues), and full `flutter test` (`258` passed, `3` skipped, `0` failed); merged `feat/manual-categories-and-custom-icons` into `main` and pushed `main` plus all local branches to `origin` (`feat/manual-categories-and-custom-icons`, `feat/phase4-backup-restore`, `feat/phase4-step1-accounts-transfers` created on remote).
- **Part B — Wrapping quick category chips (`buildQuickCategoryChips`):** Replaced the horizontal chip scroller in `AddTransactionSheet` with a wrapping `Wrap` (`<= 5` category chips ordered recent/frequent first, followed by `"All categories"` and `"New"`). On a fresh install (or while `< 4` active Spent categories exist), Spent fills up to 4 chips from ready-made choices not matching any existing or archived expense category; Received shows user-owned categories only. Picking a category from `"All categories"` replaces the 5th slot if needed so the selected chip stays visible within the 5-chip cap; tapping a selected chip clears it back to `"Needs category"`.
- **Part C — Category management (`CategoriesScreen`, `CategoryRepository`, zero schema change):**
  - Added `countAllTransactions`, `renameCategory` (updates `name` & `nameKey` only; never changes `iconKey` or `archivedAt`; detects both active and archived `nameKey` collisions and offers merge), `updateCategoryIcon`, `archiveCategory`, `unarchiveCategory`, `mergeCategories`, and `deleteCategory` to `CategoryRepository`, implemented atomically in both `DriftCategoryRepository` and `InMemoryCategoryRepository` with full rollback verification via `beforeCommitHookForTesting`.
  - Both `mergeCategories` and `deleteCategory` reassign ALL transactions referencing the source category — including **soft-deleted, voided, and refund** rows — and delete/cascade any legacy `keyword_hint` rows in the same atomic transaction (`ON DELETE CASCADE` in Drift, explicit removal in InMemory).
  - Updated `availableSpentPresets` to exclude archived expense categories, `showAllCategoriesPickerSheet` to include an `"Archived"` section, `AddTransactionLogic` to warn when a custom name matches an archived category, and added `allCategoriesStreamProvider` so Home, Activity, Insights, and Transaction Detail preserve archived category names and icons on historical records.
  - Dismissed any active non-actionable `KToast` (`KToast.dismissImmediately()`) when opening a category management sheet so a prior `"Merged..."` toast never blocks buttons in the next sheet.

## 2026-12-24 — Swipeable Tabs, First-Switch Lag Fix & App Lock (`feat/phase4-step5-tabs-and-app-lock`)

- **Phase 4 Step 3 merged & pushed (`fd263f7`):** Owner tested category management on phone; verified `flutter analyze` (0 issues) and full `flutter test` (`272` passed, `3` skipped, `0` failed), merged `feat/phase4-step3-categories` into `main`, pushed `origin/main`, and branched `feat/phase4-step5-tabs-and-app-lock`.
- **Part B — Persistent swipeable tabs & lag fix (`lib/app/shell.dart`, `lib/app/router.dart`, `lib/ui/components/k_floating_tab_bar.dart`):**
  - Replaced `GoRouter` full-screen teardown/rebuild + `Opacity` `saveLayer` transitions with a persistent horizontal 4-slot pager (`PageScrollPhysics(parent: ClampingScrollPhysics())`) warmed up one tab per post-frame after frame 1 so cold start pays zero extra delay. Non-visible tabs stay `Offstage` (preserving scroll offsets and filters while avoiding hit-testing, semantics, and test duplication), and the `ShellRoute` `Navigator` (`widget.child`) stays mounted `Offstage` on root tabs so `go_router` back navigation works cleanly.
  - Wrapped `KSparkline` and `KDailyBars` in horizontal `GestureDetector`s so scrubbing charts wins the gesture arena over tab swiping; swiping is disabled while any modal sheet or sub-route (`/home/review`, `/activity/detail/*`, `/more/categories`, `/more/accounts`, `/more/app-lock`) is open.
  - Synced `KFloatingTabBar` 1:1 with `swipePage` drag offset (using `[0.45, 0.55]` dead-zone so old/new labels never overlap during swipe).
  - Measured on phone `RMX5061` (`1264x2780 @ 560 dpi`, `--profile`, frames ≥ `12 ms`): cold start `441 ms` → `444 ms`; total first-switch jank frames dropped `65` → `9` (`-86%`); peak `1st -> Activity` `26.9 ms` → `13.6 ms`, `1st -> Insights` `24.2 ms` → `12.5 ms`, `1st -> More` `24.6 ms` → `14.9 ms`, `1st -> Home` `20.4 ms` → `13.7 ms`; swipe Home → Activity `0` frames ≥ `12 ms`.
- **Part C — App lock (`local_auth: 3.0.4`, BSD-3-Clause; zero DB schema change):**
  - Only approved dependency added: `local_auth: 3.0.4` (resolved `local_auth_android: 2.4.0`, `local_auth_darwin: 2.2.0`, `local_auth_platform_interface: 1.1.0`, `local_auth_windows: 2.0.2`, `flutter_plugin_android_lifecycle: 2.0.35` — all verified BSD-3-Clause). Switched Android `MainActivity` to `FlutterFragmentActivity` (required by `local_auth_android`) and added `MethodChannel('dev.deep.koshya/privacy')` toggling `WindowManager.LayoutParams.FLAG_SECURE`. Release APK (`62.34 MB`, `allowBackup=false`) adds only `USE_BIOMETRIC` and `USE_FINGERPRINT` (no `INTERNET`, no storage permissions).
  - Off by default; 6-digit PIN entered twice, stored solely as a salted Argon2id hash (`19456` KiB, `2` iterations, `p=1`, off UI thread via `Isolate.run`) in `flutter_secure_storage` (`koshya_app_lock_config_v1` / `koshya_app_lock_attempts_v1`, separate from the DB key, never logged, never in `.koshya` backups).
  - Locks on cold start (loaded before `runApp()` so financial screens stay `Offstage` with zero flash) and after `30 s` in background (`paused`/`hidden` → `resumed`), suppressed during SAF file picker and biometric dialogs (`runWithLockSuspended` + `2 s` grace).
  - Increasing wrong-PIN delays (`0/0/0/30s/1m/5m/15m/30m` capped) persisted across app restarts; never auto-erases data. Changing or disabling requires current PIN. Pre-enable sheet explains forgotten-PIN recovery and offers `"Export backup first"`. Restoring a backup keeps device-local app lock and `hide_in_recents` untouched.
  - Pure-Dart policy uses integer seconds (no `Duration(` literals outside `lib/ui/tokens/`); `AndroidScreenPrivacyClient` lives under `lib/features/app_lock/` so `lib/data/` stays free of Flutter UI imports.

## 2026-12-24 — Phase 4 Step 5 Approved & Privacy / About Screens (`feat/phase4-step7-privacy-about`)

- **Phase 4 Step 5 merged & pushed (`1c76a35`):** Owner tested tab swiping, lag fix, and app lock on phone; verified `flutter analyze` (0 issues) and full `flutter test` (`278` passed, `3` skipped, `0` failed), merged `feat/phase4-step5-tabs-and-app-lock` into `main`, pushed `origin/main`, and branched `feat/phase4-step7-privacy-about`.
- **Privacy & honest limits (`lib/features/about/privacy_screen.dart`, `/more/privacy`):** Short plain-language statements verified against the codebase and release APK manifest: encrypted SQLite (`chacha20` / `SQLite3 Multiple Ciphers`, key in Android Keystore), plain-JSON `koshya_prefs.json` for non-financial settings, `allowBackup="false"` (noting no Android 12+ device-transfer exclusion XML yet), `USE_BIOMETRIC` + legacy `USE_FINGERPRINT` only, no `INTERNET` or storage permissions in release, backup contents & unrecoverable passphrase, app lock / `FLAG_SECURE` limits (rooted/compromised/already unlocked phone), and data deletion / forgotten-PIN recovery.
- **About & real version (`lib/features/about/about_screen.dart`, `/more/about`):** Displays app name, origin from Sanskrit *Kosha*, and real OS-reported `versionName` / `longVersionCode` via a read-only `MethodChannel('dev.deep.koshya/app_info')` in `MainActivity.kt` (no hardcoded duplicate, no new dependency; falls back to `"Version unavailable in preview"` outside Android).
- **Font licences bundled & registered:** Added `assets/fonts/licenses/` to `pubspec.yaml` and registered `Geist-OFL.txt` and `InstrumentSerif-OFL.txt` in Flutter's `LicenseRegistry` (`lib/app/app_licenses.dart`), opened via `showLicensePage`.
- **Removed `"Coming soon"` placeholder:** Replaced the disabled `"Optional · Coming soon"` app-lock toggle on onboarding's `ProfileScreen` with a plain note pointing to `More → App lock`.
