# Koshya — High-Level Design (HLD)

- **Version:** 1.1 (Flutter edition, for owner review)
- **Date:** 8 December 2026
- **Change from 1.0:** the stack moved from React Native and Expo to **Flutter and Dart** at the owner's decision (long-term goals: native Android access for SMS detection, encrypted storage, pixel-consistent custom design). Product rules and data model are unchanged. *(Updated 2026-12-23 for v5 UI: dark-first flat editorial glass design, custom `KIcon` SVG painter replacing Lucide, simultaneous `KScreenTransition` View-Transition navigation, `KPaperGrain`, `KTopFade`, and `InstrumentSerif` hero with `Geist` fallback for `₹`.)*
- **Inputs:** product brief, owner answers (Android only, all friends on Android, zero cost, dark-first flat editorial glass design — superseded earlier light "paper and silver" direction 2026-12-19 / 2026-12-23), newest TSX prototype (`docs/design_reference/figma_export.txt`).
- **Status tags:** **Decided** (made by the technical partner under the owner's delegation, reversible), **Confirm** (needs the owner's OK because it changes behaviour or privacy), **Future** (not in v1).

---

## 1. Purpose and scope

Koshya helps one person record money spent and money received quickly, and understand it through daily, monthly and category views. v1 is a personal app for one phone per person. Each friend installs their own copy and has a fully separate, private profile on their own phone. There is no server.

**In v1:** local profile, optional app lock, manual transactions (spent, received, transfer), refunds, dynamic user-grown categories, daily spending chart with month navigation, category breakdown, accounts (Cash and UPI), encrypted database, encrypted backup and restore.

**Not in v1 (Future):** Smart Transaction Detection, spending insights beyond basic summaries, cloud sync, budgets, investments, net worth, iOS, desktop, app-store release. *(Dark theme shipped in v3–v5 as the default with Light and System options.)*

## 2. Non-negotiable constraints (from the brief)

1. Zero cost to build and run. No paid APIs, hosting, databases, AI services or subscriptions.
2. Core features work offline. The app makes no network requests.
3. Privacy first. No inbox upload. Minimum data. No tracking.
4. Spent and received are never merged. Transfers, refunds, reversals and fees must not distort reports.
5. No record is invented, silently changed or silently lost.
6. Categories start empty and grow from real use. No default "Other".
7. Premium, minimal, consistent design that stays smooth on low-end phones.

## 3. Decision summary

| ID | Decision | Why | Alternatives rejected | Status |
|---|---|---|---|---|
| D1 | **Flutter and Dart**, Android only | Custom design renders identically on every phone; native Android code (SMS later) lives inside the project with no special build type; 64-bit integers for money; one toolchain with a built-in health check (`flutter doctor`); iOS and desktop stay possible later | React Native with Expo (instant preview in Expo Go, but encrypted storage and SMS would need a custom build anyway); native Kotlin (strong Android fit but slower for a learner, no cross-platform path); PWA (weak offline, no path to SMS) | Decided, owner confirmed |
| D2 | Navigation with **go_router** (tab shell + sub-routes `/home/review`, `/activity/detail/:id`, `/more/categories` + standalone `/splash`, `/onboarding`, `/profile`); simultaneous outgoing/incoming `KScreenTransition` (tab bar stays anchored outside); modal bottom sheets via `KSheet` (`KGlass` + 1:1 vertical drag-to-dismiss) | Flutter-team package, shallow structure; matches newest TSX View Transitions without adding packages | Hand-written Navigator 2 (boilerplate); third-party sheet packages (extra dependency); sequential fade-through (replaced in v5) | Decided |
| D3 | **Drift** (typed SQL on SQLite) with **SQLite3 Multiple Ciphers** (`sqlite3` build hook with `source: sqlite3mc`; the old `sqlcipher_flutter_libs` package is end-of-life), so the database is encrypted from its first creation; the key is a random value kept in Android Keystore via `flutter_secure_storage` | Relational data, real transactions, fast aggregates, migrations, encryption at rest. Drift's docs recommend this combination for new apps | sqflite (no typing, no built-in encryption path); Isar, Hive, ObjectBox (not relational); plain SQLite (no encryption at rest) | Decided, **Phase 1 spike must prove it**; fallback is plain SQLite plus encrypted backups |
| D4 | **Money as integer paise**, in a small `Money` value type | Exact arithmetic; Dart integers are 64-bit on phones | `double` (inexact); decimal packages (unneeded for INR) | Decided |
| D5 | State with **Riverpod**; Drift query streams feed the UI | Testable, works well with streams, no global mutable state | Bloc (more ceremony), setState only (does not scale) | Decided |
| D6 | UI built from our own tokens and widgets over Flutter primitives (`KIcon` custom SVG painter with zero icon package dependency, `KGlass` frosted glass, `KPaperGrain`, `KTopFade`, `KAmbientGlow`); animations use Flutter's built-in animation system; no UI kit package | Exact match to newest TSX design; fewer dependencies (removed `lucide_icons_flutter`); smooth on low-end phones | Material defaults as-is (generic look); animation packages; icon-font packages | Decided |
| D7 | Charts hand-built with `CustomPainter` | A daily bar chart is simple; full control of look and accessibility | Chart packages (heavy, generic styling) | Decided |
| D8 | **Category suggestions are deterministic** (user-learned hints plus a small built-in keyword vocabulary). No language model in v1 | Free, offline, explainable, reliable on low-end phones | On-device language model (heavy, slow, unnecessary for v1) | Decided |
| D9 | **No accounts or login.** One local profile per phone plus optional PIN or biometric lock (`local_auth`) | A login needs a server, which breaks zero cost and privacy | Firebase or Supabase auth (free tiers can change, and data leaves the device) | Decided |
| D10 | Safety net is an **encrypted backup file** the user exports and imports | Free, private, no cloud | Cloud sync (deferred) | Decided |
| D11 | The profile starts with two accounts, **Cash** and **UPI**, which the user can rename and add to. Every transaction belongs to an account; the Cash or UPI chip in the Add sheet picks the account type | Transfers need accounts; accounts are not categories, so the empty-category rule still holds | Cash/UPI as a plain text field (cannot model transfers) | **Confirm** |
| D12 | **Refunds** reduce net Spent in the month the refund arrives (attributed to the original expense's category) and never count as Received. The daily chart shows gross expenses and a separate "Refunds" line explains the difference | Matches how a person experiences cash flow and avoids negative bars | Reduce the original month (rewrites history); count refunds as income (inflates income) | **Confirm** |
| D13 | **Android Auto Backup is disabled** in `AndroidManifest.xml` (`allowBackup` off, plus Android 12+ data-extraction rules that exclude everything) | Otherwise Android may copy app data to the user's Google account, which conflicts with the privacy requirement. Trade-off: moving to a new phone needs the user's own `.koshya` backup file | Leave default (silent upload) | **Confirm** |
| D14 | **Fonts and assets are bundled**; the `google_fonts` runtime download is not used | No network requests | Runtime font download | Decided |
| D15 | Soft delete for transactions (with undo); hard purge only by explicit user action | "Never silently lose a record" | Hard delete | Decided |
| D16 | IDs are UUIDs; dates are local calendar dates stored as `YYYY-MM-DD` text | Stable IDs for backup merge; avoids time zone shifts moving a transaction to another month | Auto-increment IDs; UTC timestamps for the day | Decided |
| D17 | Friends receive a **signed, sideloaded APK** built with `flutter build apk --release`. The signing key (made with `keytool`, part of the JDK) must be backed up: Android only updates an app signed with the same key, and installing a differently signed build forces an uninstall that erases local data | Free of store fees | Play Store (one-time registration fee) and App Store (yearly membership fee) need explicit approval later; current amounts to be checked then | Decided |
| D18 | Testing with `flutter_test`; domain code is pure Dart; database tests run against an in-memory database (how to provide the native SQLite library on Windows is settled in the Phase 1 spike) | Financial logic must be provable | No tests | Decided |
| D19 | **Two entry points:** `lib/main.dart` (real app) and `lib/main_preview.dart` (Chrome with an iPhone device frame, in-memory repositories and demo data). the phone frame is a small hand-drawn widget in `main_preview.dart` (no dependency): `device_preview` 3.0.0 does not compile on Flutter 3.50.2 (decided 2026-12-18) | Fast visual iteration with an iPhone-style frame while developing on Windows | Running only on the phone (slower visual iteration) | Decided |
| D20 | Linting with `flutter_lints`; formatting with `dart format` | Consistency, fewer bugs | None | Decided |

## 4. System context

```mermaid
flowchart LR
    User([User])
    subgraph Phone["Android phone - everything stays on the device"]
        App["Koshya app - Flutter"]
        DB[("Encrypted SQLite database in the app sandbox")]
        SS["Android Keystore via secure storage - database key and PIN hash"]
        BF["Backup files - saved where the user chooses"]
    end
    OS["Android services - biometrics, file picker, share sheet"]
    Fut["Future - optional Kotlin module for SMS or notification access, consent-gated"]
    Net["Internet - not used by the app"]
    User --> App
    App --> DB
    App --> SS
    App --> BF
    App --> OS
    Fut -.-> App
    App -.- Net
```

## 5. Architecture layers

```mermaid
flowchart TB
    User([User])
    subgraph App["Koshya app - Flutter and Dart"]
        subgraph Pres["Presentation"]
            Screens["Screens and go_router routes - thin"]
            Kit["Design system widgets and tokens"]
            Sheet["Add transaction sheet"]
        end
        subgraph Feat["Feature layer - Riverpod providers"]
            FTx["Transactions"]
            FCat["Categories"]
            FIns["Insights"]
            FAcc["Accounts and transfers"]
            FBak["Backup and restore"]
            FLock["App lock"]
            FRev["Review inbox - future"]
        end
        subgraph Dom["Domain - pure Dart, no Flutter imports, unit tested"]
            Money["Money - integer paise"]
            Rules["Transaction rules and validation"]
            Report["Reporting - spent, received, net"]
            Sugg["Category suggester"]
            BCrypto["Backup encryption"]
        end
        subgraph Data["Data"]
            RepoI["Repository interfaces"]
            DriftR["Drift repositories - real app"]
            MemR["In-memory repositories - preview and tests"]
            Mig["Drift migrations"]
            DB[("SQLite with SQLite3 Multiple Ciphers")]
            Sec["flutter_secure_storage - Android Keystore"]
            FS["Files, share and file picker"]
        end
    end
    OS["Android OS - biometrics, files, permissions"]

    User --> Screens
    Screens --> Kit
    Screens --> Sheet
    Screens --> FTx
    Screens --> FCat
    Screens --> FIns
    Screens --> FAcc
    Screens --> FBak
    Screens --> FLock
    Sheet --> FTx
    Sheet --> Sugg
    FTx --> Rules
    FTx --> RepoI
    FCat --> Sugg
    FCat --> RepoI
    FIns --> Report
    FIns --> RepoI
    FAcc --> RepoI
    FBak --> BCrypto
    FBak --> RepoI
    FBak --> FS
    FLock --> Sec
    Rules --> Money
    Report --> Money
    RepoI --> DriftR
    RepoI --> MemR
    DriftR --> DB
    Mig --> DB
    Sec -->|"database key"| DB
    FS --> OS
    FLock --> OS
    FRev -.-> FTx
```

Rules of the layers: screens never run SQL; the domain layer never imports Flutter; repositories are the only code that touches the database; the preview uses the in-memory repositories so every screen can run without native plugins.

## 6. Data model

```mermaid
erDiagram
    ACCOUNT ||--o{ TRANSACTION : "is source of"
    ACCOUNT ||--o{ TRANSACTION : "is destination of transfers"
    CATEGORY ||--o{ TRANSACTION : "classifies"
    TRANSACTION ||--o| TRANSACTION : "is refunded by"
    CATEGORY ||--o{ KEYWORD_HINT : "learned from"
    PENDING_DETECTION |o--o| TRANSACTION : "confirmed as"

    ACCOUNT {
        string id PK
        string name
        string kind "cash or upi"
        int opening_paise
        string archived_at
    }
    CATEGORY {
        string id PK
        string kind "expense or income"
        string name
        string name_key "normalised, unique per kind"
        string icon_key
        string created_at
        string archived_at
    }
    TRANSACTION {
        string id PK
        string type "expense, income, transfer, refund"
        string status "confirmed or voided"
        int amount_paise "greater than 0"
        string occurred_on "YYYY-MM-DD"
        string occurred_time "HH:MM optional"
        string account_id FK
        string to_account_id FK "transfers only"
        string category_id FK "null means Needs category"
        string refund_of_id FK "refunds only"
        string note
        string source "manual or detected"
        string created_at
        string updated_at
        string deleted_at "soft delete"
    }
    KEYWORD_HINT {
        string token PK
        string category_id PK
        int hits
    }
    PENDING_DETECTION {
        string id PK
        int amount_paise
        string direction "debit or credit"
        string occurred_on
        string counterparty
        string reference
        string state "pending, postponed, dismissed"
    }
```

**Constraints enforced in the database (CHECK constraints and foreign keys, foreign keys switched on at every connection):**
- `amount_paise > 0` always. Direction comes from `type`, never from a sign.
- `type = 'transfer'` requires `to_account_id` different from `account_id` and `category_id` NULL.
- `type = 'refund'` requires `refund_of_id` pointing to an `expense`; the sum of refunds for one expense may not exceed its amount (checked in the repository inside the same transaction).
- Category `name_key` is unique per `kind`. Categories are never auto-created without a saved transaction.
- Deleting a category is only possible through the "move transactions first" flow (section 8).

**Migrations:** Drift's `schemaVersion` and `MigrationStrategy` hold the schema version. Each migration runs in one transaction. Before any migration the app copies the database file to a safety copy. Schema changes after Phase 2 need owner approval.

**Encryption at rest:** the database is created encrypted. An existing plain database cannot be encrypted in place with a simple key pragma, so this is decided at first creation and never changed afterwards. The key is a random 256-bit value stored in Android Keystore through `flutter_secure_storage`. If the key is lost (for example the app's data is wiped), the database cannot be opened, so backups matter. The app PIN is separate from the database key.

**Pending detections** live in their own table and never appear in any total.

## 7. Domain rules

### 7.1 Reporting rules (single source of truth)

| Record | In Spent | In Received | Account balance | Notes |
|---|---|---|---|---|
| Expense, confirmed | Adds | no | Reduces source | counts on `occurred_on` |
| Income, confirmed | no | Adds | Increases account | |
| Transfer | no | no | Moves between two accounts | shown in Activity only |
| Refund, confirmed | **Reduces** (month of refund, original category) | no | Increases account | shown in green with a "Refund" label |
| Voided (failed or reversed payment) | no | no | no | kept visible and labelled, never deleted |
| Soft-deleted | no | no | no | undo available |
| Pending detection | no | no | no | |
| Expense with no category | Adds | no | Reduces | appears as "Needs category" in the breakdown |

- **Net** = Received − Spent (Spent is already net of refunds).
- Bank fees are ordinary expenses; the user may categorise them however they like.
- Totals carry no sign; individual transactions do (see the design system).

### 7.2 Category lifecycle

- First launch: zero categories. The category picker shows the helper text "Categories appear as you add expenses".
- A category row is written only inside the same database transaction that saves a transaction using it.
- **Rename:** updates `name` and `name_key`; checks for duplicates and offers "Merge into existing" if the new name matches one.
- **Archive:** hides it from quick chips and suggestions but keeps it on all historical transactions and in the full picker under "Archived". Never automatic.
- **Merge:** moves all transactions to the target, then archives or removes the empty source. One database transaction.
- **Delete:** if used, the app must ask where its transactions go: another category or "Needs category". Done in one database transaction. Never silent.
- Unused categories are never hidden or removed automatically.
- Income and expense categories are separate (`kind`).

### 7.3 Category suggester specification

Input: description text, transaction kind, saved non-archived categories, learned keyword hints.
Output: `{ type: "existing" | "new" | "none", categoryId?, name?, iconKey?, confidence, reason }`.

1. **Normalise:** lowercase, remove punctuation and emoji, drop stop-words (for, with, at, to, the, and, my...), split into tokens, strip simple plurals.
2. If there are no meaningful tokens or fewer than 3 characters → `none`.
3. **Learned hints (strongest):** each saved transaction teaches `token → category`. Score per category = sum of log(1 + hits) over tokens. If the top score passes a threshold and clearly beats the runner-up → `existing`.
4. **Name match:** compare description tokens with saved category name tokens (for example "food" matches "Food & Dining") → `existing`.
5. **Built-in vocabulary (suggestion only):** a small static file (`assets/data/vocabulary.json`) maps keywords to a suggested NAME and icon (dinner, lunch, zomato, swiggy → Food & Dining; uber, ola, rapido, metro → Transport; and so on, with Indian context). Before proposing a new name, run the **duplicate check**: normalise the proposed name and compare with existing names using alias and similarity rules (for example "Food" ≈ "Food & Dining"). If a near-match exists → `existing`, never a new near-duplicate.
6. Otherwise → `none`. The transaction can be saved as **Needs category**, or the user types a name.

**UI contract:** preselect only when confidence is clear; show the suggestion in the form with a sparkle icon; the user can change it with one tap; saving saves the category; no extra confirmation. When not clear, leave it empty and offer "Needs category".

**Learning:** on save, increase the hint for the chosen category. If the user changed a suggestion, reduce the hint for the rejected category. The vocabulary file is data only; nothing in it becomes a category until a saved transaction uses it.

**Required tests:** empty-category start never creates "Other"; "Dinner with friends" → Food & Dining; near-duplicates are blocked; vague text → none; learning changes later suggestions.

### 7.4 Money and dates

- `lib/domain/money.dart` is the only place that parses user input into paise and formats paise into text. Paise are shown only when non-zero and are never rounded away. Formatting uses the Indian grouping (₹1,24,350.50) through our own tested formatter. Amounts accept up to 2 decimals.
- A month is a local calendar month by `occurred_on`. The chart's first month is the month of the earliest confirmed transaction; the previous arrow is disabled there and the caption "Your first record: 3 Oct" is shown. Editing a transaction to an earlier date moves that start.
- The next arrow is disabled for the current month.

## 8. Key flows

### 8.1 Add a transaction

```mermaid
sequenceDiagram
    actor U as User
    participant F as Add form
    participant S as Suggester
    participant R as Repository
    participant D as Database
    U->>F: types a description
    F->>S: suggest from description and kind
    S->>R: load saved categories and hints
    R->>D: read
    D-->>R: rows
    R-->>S: categories and hints
    S-->>F: existing, new name, or none
    U->>F: taps Save
    F->>R: saveTransaction with draft
    R->>D: one DB transaction - create category if new, insert transaction, update hints
    D-->>R: committed
    R-->>F: saved
    F-->>U: toast Saved
```

### 8.2 Delete a category safely

```mermaid
flowchart TD
    A([User taps Delete on a category]) --> B{Any transactions use it?}
    B -- No --> C[Confirm, then delete in one DB transaction]
    B -- Yes --> D[Show: N transactions use this category]
    D --> E{Choose destination}
    E -- Another category --> F[Move all N, then delete the empty category]
    E -- Needs category --> G[Set category to NULL on all N, then delete]
    F --> H([Done, all in one DB transaction])
    G --> H
    C --> H
```

### 8.3 Backup and restore

1. **Export:** read all tables (`account`, `category`, `transactions` incl. soft-deleted & voided, `keyword_hint`, `pending_detection`) plus `prefs` (`appearance`, `profile_name`, `onboarding_completed`) in one DB read transaction; never include the database key → build versioned JSON (`format_version: 1`, `app_schema_version: 1`) → derive a 256-bit key off the UI thread (`Isolate.run`) using **Argon2id** (`19 MiB`, `2` iterations, `parallelism = 1`, `16-byte` salt) via `cryptography: 2.9.0` → encrypt with **AES-256-GCM** (`12-byte` nonce, `16-byte` tag) binding the magic bytes, length, and JSON header as authenticated additional data (AAD) → write `Koshya-YYYY-MM-DD.koshya` directly through Android SAF (`file_picker: 13.6.3`, zero unencrypted temporary files). The passphrase is never stored or logged.
2. **Import:** pick a file via SAF → fail fast on non-backup or unsupported-version headers → decrypt & authenticate header + ciphertext off the UI thread → validate every field, enum, amount (`> 0` int), date, foreign key, category kind, and refund link/sum → show record counts and date range with an explicit replace warning and confirmation → build a new encrypted staging `.sqlite` reusing the device Keystore key (never inside the backup) → verify `PRAGMA cipher = chacha20`, `PRAGMA integrity_check = ok`, `PRAGMA foreign_key_check`, and row counts → swap atomically (`db -> .pre_restore.bak`, `staging -> db`), deleting `.pre_restore.bak` only after reopening and verifying. On startup, `recoverInterruptedRestoreIfNeeded` restores `.pre_restore.bak` if the app was killed mid-swap.
3. If the passphrase is lost the backup cannot be opened. The UI states this plainly before export. *(Implemented 2026-12-23; `release` APK verified zero `INTERNET` and zero storage permissions.)*

## 9. Security and privacy

| Concern | Mitigation in v1 |
|---|---|
| Other apps reading data | Android per-app sandbox; no exported content providers |
| Data at rest | Encrypted database (SQLite3 Multiple Ciphers); key in Android Keystore |
| Lost or borrowed phone | Optional app lock: biometric with PIN fallback; PIN stored only as a salted hash in secure storage; delay after repeated wrong PINs; auto-lock after the app is backgrounded |
| Silent cloud copies | Auto Backup disabled (D13); no network requests; no analytics or crash SDKs; fonts bundled; release manifest has no INTERNET permission (Flutter's template requests it only for debug and profile builds, to be verified in Phase 5) |
| Stolen backup file | Passphrase encryption (section 8.3) |
| Sensitive data in logs | No transaction data in logs in release builds |
| Screenshots in app switcher | Optional "hide in recents" setting (Flutter documents a sensitive-content protection page for Android; to be evaluated) |
| Rooted device | Limited protection; stated honestly on the Privacy screen |

Release audit (Phase 5): inspect the built APK's permissions and confirm no network access.

## 10. Performance, offline, and the development loop

- Everything works offline because nothing depends on a network.
- Aggregates (daily totals, category totals) are computed by SQL queries with indexes on `occurred_on`, `category_id` and `(type, status, occurred_on)`.
- Lists are lazy (`ListView.builder`) and paginated (for example 50 rows at a time); expensive widgets are `const` or cached.
- Approved frosted glass (`KGlass` on tab bar, quick-action pills, modal sheets) and static `KTopFade` are isolated in `RepaintBoundary` layers with automatic fallback to solid surfaces when `KEffects.glass` is off or `MediaQuery.highContrast` is enabled. Animations respect tiered `KMotion` limits and the system "reduce motion" setting. *(Supersedes earlier "no live blur on Android by default" note, 2026-12-23.)*
- Target: the add-transaction sheet opens in under 300 ms and saves with no visible delay on a low-end phone.

**Development loop on Windows (no Android Studio, no Mac):**

| View | How | Good for | Limits |
|---|---|---|---|
| Real phone | USB, `flutter run`, hot reload; mirrored on the laptop with scrcpy next to the editor | The truth: performance, fonts, safe areas, permissions, encrypted storage | Phone must be connected |
| Browser with an iPhone frame | `flutter run -d chrome -t lib/main_preview.dart`; a small built-in frame widget draws the phone outline and status-area padding; in-memory demo data with "Fresh install" and "Lived-in" switch | Fast visual iteration, design reviews, screenshots, empty-state checks | An approximation, not a simulator: no encrypted database, secure storage, biometrics, file picker or share sheet |
| Flutter Widget Previewer | Flutter's own tool for previewing single widgets (listed in Flutter's tools docs) | Individual components | Not yet tried in this project |

The iOS Simulator only exists on a Mac and is not needed for an Android-only app. For layout checks pick an Android phone preset in the preview, because its safe areas and navigation bar differ from an iPhone's; use the iPhone frame for showcase and design review.

## 11. Testing and data integrity

- Unit tests: money parsing and formatting, reporting rules (every row of the table in 7.1), suggester cases, category flows, backup encrypt and decrypt round trip.
- Database tests: migrations, constraints, soft delete, category delete and merge, refund limits.
- Invariants checked by a "database health" routine and by tests: no orphaned foreign keys, no negative or zero amounts, transfers have two different accounts, refunds do not exceed the original.
- Manual device checklist per phase (kept in the roadmap): fresh install, lived-in data, rotate the phone, kill and reopen, low battery mode, large font size, airplane mode.

## 12. Smart Transaction Detection (Future, research gate first)

The design reserves a self-contained module so that if the platform blocks it, the rest of the app is unaffected.

```mermaid
flowchart LR
    Src["Input: Android SMS or notification, or share-sheet text"] --> Flt["Local filter: supported bank senders only"]
    Flt --> Par["Local parser: amount, debit or credit, date, merchant, reference"]
    Flt --> Drp["Discard everything else immediately: OTPs, chats, contacts"]
    Par --> Pen["pending_detection table"]
    Pen --> Inb["Review inbox"]
    Inb -->|"user confirms"| Tx["Create a confirmed transaction"]
```

- The raw message text is never stored; only the extracted fields and a duplicate-detection hash.
- Opt-in, with a clear permission explanation, easy to switch off, and no repeated interruptions.
- In Flutter this needs a small Kotlin component inside `android/` talking to Dart through a platform channel. It does not need a special build type. It does need `AndroidManifest.xml` changes, so it requires the owner's approval.
- **Research gate before building:** (1) the real Android permission model for SMS and for notification access, including restrictions on sideloaded apps; (2) whether an existing maintained package fits or a custom Kotlin component is needed; (3) Play Store policy if the app is ever published. Do not claim the OS restricts access to bank messages only; the app must filter locally.
- iOS cannot read the SMS inbox. Out of scope while Android only.

## 13. Project structure

`koshya/` below is the **repository root**: the folder you open in the editor. Do not create a second `koshya` folder inside it.

```
koshya/
  AGENTS.md
  pubspec.yaml
  analysis_options.yaml
  lib/
    main.dart                # real app
    main_preview.dart        # Chrome preview with device frame and in-memory data
    app/                     # app widget, router, theme, provider wiring
    ui/                      # tokens/, components/  (the design system)
    features/                # transactions, categories, insights, accounts, backup, lock, onboarding
    domain/                  # money.dart, models/, reporting/, suggester/, rules/, backup_crypto/
    data/                    # repositories/ (interfaces), drift/ (tables, database, migrations), memory/ (fakes)
  android/                   # Gradle project, manifest, future Kotlin module
  assets/
    fonts/
    data/vocabulary.json
  test/
  docs/                      # brief, HLD, design system, design guidelines, roadmap, setup, DECISIONS.md, design/
```

## 14. Risks and open items

| Risk | Impact | Plan |
|---|---|---|
| Free tools can change (Antigravity quotas, others) | Slower work | Keep everything in plain files and Git so any editor or agent can continue |
| Flutter's docs assume Android Studio; the command-line-only path is community-documented | Setup friction | Phase 0 proof gate: build and install a signed release APK of the blank app before writing any project code |
| Encrypted SQLite with Drift can fail in odd ways (library not found; cannot encrypt an existing plain database) | Wrong first-run behaviour | Phase 1 spike; encrypt from first creation; fallback to plain SQLite plus encrypted backups |
| Lost signing key | Friends must uninstall and lose data | Back up the keystore in two places; never commit it |
| Lost database key or wiped app data | Database unreadable | Backups; clear in-app reminders |
| Low-end phone performance | Poor feel | Test early on the weakest phone; keep surfaces opaque, avoid blur |
| Android SMS access is restricted | Feature may be partial | Research gate (section 12), manual and share-based fallbacks |
| Preview in Chrome hides device-only bugs | False confidence | Every phase ends with a real-phone check |

**Items needing the owner's confirmation:** D11 (default Cash and UPI accounts), D12 (refund treatment), D13 (Auto Backup off).

## 15. Verification notes

Checked on 8 December 2026 with web search and Flutter's own docs:
- Flutter's Android setup page (docs for Flutter 3.50) documents Android Studio as the setup path and lists the SDK components needed: an Android SDK platform (API 36), Build-Tools, Command-line Tools, Platform-Tools, plus Emulator, CMake and NDK. Community guides show the same SDK installed from the command-line tools alone with `sdkmanager`, followed by `flutter config --android-sdk` and `flutter doctor --android-licenses`. The command-line-only path is not officially documented.
- Flutter's release-signing page says to create the keystore with `keytool`, which is part of Java.
- Flutter's docs describe Antigravity support through Dart and Flutter extensions, and agent-triggered hot reload. One forum report describes the Flutter daemon failing to start in Antigravity on a Mac; keep VS Code with the same extensions as a free fallback.
- Drift's current docs (checked 2026-12-18) recommend `NativeDatabase` with SQLite3 Multiple Ciphers, enabled through `hooks: user_defines: sqlite3: source: sqlite3mc` in `pubspec.yaml`. `sqlcipher_flutter_libs` is an end-of-life stub. The sqlite3 build hook downloads a prebuilt, hash-verified binary from GitHub releases at BUILD time (never at run time; the app stays offline). Do not use `drift_flutter`'s default setup. The app must assert at startup that the cipher is active (`PRAGMA cipher`), so a silently unencrypted database is impossible.
- `device_preview` 3.0.0 failed to compile on Flutter 3.50.2 (`PlatformDispatcher.resetInternalState` missing), so the Chrome preview uses a built-in frame widget instead. The preview remains an approximation of a phone.
- scrcpy is free and open source, mirrors an Android phone over USB or Wi-Fi, and needs USB debugging on. Download it only from the official Genymobile repository.

**Not yet verified (check at the point of use):** the minimum JDK version for the current Flutter and Android Gradle plugin; the newest `build-tools` version name to install; Android restrictions for sideloaded apps that read SMS or notifications; Play Store policy details; the exact rules-file name Antigravity reads. *(Verified 2026-12-23: custom zero-dependency `KIcon` SVG painter replaced `lucide_icons_flutter` entirely; `release` APK omits `INTERNET`.)*
