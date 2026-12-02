# Koshya — High-Level Design v2 (post-audit)

Status: revised after independent architectural review. Companion files: `KOSHYA_AUDIT.md` (findings, decision review, risks, open questions), `KOSHYA_ADRs.md`, `KOSHYA_DB_DESIGN.md`, `koshya_sqlite_v2.sql`, `koshya_postgres_v2.sql`.

**Evidence labels used throughout:** **[V]** verified against an official page on 2 Dec 2026 · **[U]** not verified, check before relying · **[E]** my estimate, not a vendor figure.

## 1. Scope and principles

1. Financial correctness beats feature count. Money is integer minor units; quantities are exact decimals; derived numbers are rebuildable from events.
2. The phone is the source of truth for the user's own data; the cloud is an encrypted-in-transit replica and restore point, not a second brain.
3. Nothing is computed by AI. AI proposes; deterministic code validates and writes.
4. Every server-side thing must survive a solo developer's attention budget: one Supabase project, no queues, no workers.
5. Anything that redistributes third-party market data is a licensing decision, not an engineering one.

## 2. Non-functional requirements (measurable)

| Area | Target |
|---|---|
| Cold start to interactive (mid-range Android) | under 2.0 s [E target] |
| Add-expense to row visible | under 100 ms (local write) |
| List scroll | 60 fps floor on a low-end phone; 120 Hz where supported |
| Data loss | zero acknowledged writes lost on app kill; at most the un-synced outbox lost on device loss |
| Backup recency | last successful sync visible in Settings; warn after 7 days stale |
| Offline | every v1 feature except AI, price refresh, sync works with no network |
| Privacy | no financial data leaves the device without a per-purpose consent record |

## 3. System context

```mermaid
flowchart LR
  U([User]) --> APP[Koshya app<br/>Expo / React Native]
  APP <-->|"Auth, sync (HTTPS, JWT)"| SB[(Supabase<br/>Auth + Postgres + RLS)]
  APP -->|"consented text only"| EF[Edge Functions]
  EF --> LLM[LLM provider]
  EF --> MD[Market data providers]
  EF <--> SB
  APP -->|"user-initiated"| FILES[Encrypted export file<br/>Share sheet / Drive]
  PLAY[Google Play + Auto Backup] -. restores install data .-> APP
```

## 4. Logical architecture

```mermaid
flowchart TB
  subgraph UI[Presentation]
    SCR[Screens + design system]
    HK[Hooks: useQuery via store]
  end
  subgraph APP[Application layer]
    UC[Use cases: AddTransaction, Transfer, Refund, RecordTrade, ...]
    ACC[Accounting engine<br/>pure functions]
    PORT[Portfolio engine<br/>FIFO replay, XIRR]
  end
  subgraph DATA[Data layer]
    REPO[Repositories]
    TX[Unit of work<br/>1 SQLite transaction]
    CH[Change notifier<br/>table-level invalidation]
  end
  subgraph LOCAL[Local storage]
    DB[(SQLite WAL<br/>+ SQLCipher in v1.5)]
    OB[(outbox)]
    SS[SecureStore<br/>keys + tokens]
  end
  subgraph SYNC[Sync engine]
    PUSH[Push worker]
    PULL[Pull worker]
    RES[Conflict resolver]
  end
  SCR --> HK --> UC
  UC --> ACC
  UC --> PORT
  UC --> REPO --> TX --> DB
  TX --> OB
  DB --> CH --> HK
  OB --> PUSH
  PULL --> RES --> TX
  PUSH --> CLOUD[(Supabase)]
  PULL --> CLOUD
  SS --> SYNC
```

Rule: only the unit-of-work writes. Data change, revision row and outbox row commit in one SQLite transaction, so a crash can never leave a change without its outbox entry.

## 5. Data architecture

### 5.1 Entity relationships

```mermaid
erDiagram
  ACCOUNTS ||--o{ TRANSACTIONS : "account_id"
  ACCOUNTS ||--o{ TRANSACTIONS : "to_account_id (transfers)"
  CATEGORIES ||--o{ TRANSACTIONS : categorises
  CATEGORIES ||--o{ TRANSACTION_SPLITS : categorises
  TRANSACTIONS ||--o{ TRANSACTION_SPLITS : "split into"
  TRANSACTIONS ||--o{ TRANSACTIONS : "refund_of_id"
  TRANSACTIONS ||--o{ TRANSACTION_REVISIONS : audited_by
  RECURRING_RULES ||--o{ TRANSACTIONS : generates
  INSTRUMENTS ||--o{ PORTFOLIO_EVENTS : "has events"
  INSTRUMENTS ||--o{ PRICE_HISTORY : priced_by
  PORTFOLIO_EVENTS ||--o| LOTS_CACHE : "derives"
  ACCOUNTS ||--o{ PORTFOLIO_EVENTS : "cash_account_id (optional)"
  TRANSACTIONS ||--o{ OUTBOX : "queued as"
  MARKET_INSTRUMENTS ||--o{ PRICE_CACHE : "shared server side"
```

Personal tables (synced, RLS): accounts, categories, transactions, transaction_splits, instruments, portfolio_events, settings. Local-only: outbox, sync_conflicts, lots_cache, transaction_revisions (v1), meta. Shared server-only: market_instruments, price_cache. Full DDL in `KOSHYA_DB_DESIGN.md`.

### 5.2 Accounting model

```mermaid
flowchart TD
  IN[New entry] --> K{kind}
  K -->|expense| E[Reduces account; counts as spending in category]
  K -->|income| I[Increases account; counts as income]
  K -->|transfer| T[Moves between two accounts; excluded from spending and income]
  K -->|refund| R[Increases account; reduces spending of the referenced expense's category in the refund month]
  T --> CC{destination is credit card or loan?}
  CC -->|yes| P[Payment: reduces liability; still not an expense]
  CC -->|no| M[Plain move]
  E --> ST{status}
  ST -->|pending| PN[Shown, excluded from posted balance, included in 'upcoming']
  ST -->|posted| PO[In balances and reports]
```

Fixed rules (each has an invariant test, section 12):
- `amount_minor` is always positive. Direction comes from `kind`.
- A transfer is one row, never two linked rows. It cannot carry a category.
- Credit cards and loans are accounts with negative balance; buying on a card is an expense, paying the card is a transfer. Interest/fees are expenses.
- Edits write a revision row; deletes set `deleted_at`. Hard delete of a transaction is blocked by trigger. Restore is an update that clears `deleted_at`.
- Splits: children must sum exactly to the parent. The DB blocks overflow; the use case enforces equality (a transaction with splits and no remainder is valid, a partial split is a draft the UI refuses to save).
- Recurring rules generate real transactions on app open, up to `next_due_on <= today`, idempotently (unique per rule+date). Not server-driven.
- Currency: each account has one currency. Reports run in a base currency; v1 supports one base currency, multi-currency accounts only as separate balances (no silent conversion). Cross-currency transfers store both legs' amounts; the implied rate is derived. Rounding: half-even only at display; stored amounts never rounded after entry. Percent splits distribute remainder to the largest part so sums stay exact.

### 5.3 Portfolio model

Events are the truth; positions, lots and P&L are derived by deterministic replay (`lots_cache` is a rebuildable cache).

- Cost method: FIFO by acquisition date, ties by event id. Sells consume oldest lots first; fees on a buy are added to that lot's cost, fees on a sell reduce proceeds.
- Splits/bonus: a `split` event multiplies open lot quantities by num/den and divides unit cost, preserving total cost and acquisition dates. Applied during replay, not by mutating history.
- Dividends: recorded as events; not in cost basis; included in XIRR and total return, shown separately from price gain.
- Mutual funds: NAV is one price per day; units are fractional (up to 4 dp typical [E]); AMFI NAV is the source.
- Crypto: quantity up to 18 dp stored as decimal text; price in quote currency; no tax lot logic in v1.
- "Add existing holding" with unknown history = `opening` event with `cost_basis_known` flag. P&L for such lots is shown as "since you started tracking", never as true gain.
- v1 metrics: current value, invested (open cost basis), unrealised P&L, realised P&L (FIFO), day change, allocation. **XIRR is v1.5** (needs complete dated cash flows; wrong XIRR from partial history is worse than none). Tax reports are not worth building.
- Net worth = sum(non-archived account balances incl. liabilities) + holdings value in base currency, using latest known price with an "as of" date shown whenever it is older than 1 trading day.
- Link to cash: a buy may optionally name a `cash_account_id`; the use case then also writes a transfer-like outflow in the same unit of work. Without it, cash is untouched and the UI says so.

## 6. Sync architecture

Design: offline-first outbox, server-assigned ordering, optimistic concurrency by `rev`, idempotent ops, tombstones. Last-write-wins by client clock is **removed**; the server's arrival order and `rev` decide, and a true concurrent edit is surfaced as a conflict instead of silently overwriting.

Mechanics:
- Every change writes an `outbox` row (`op_id` uuid, `entity`, `entity_id`, `base_rev`, payload) in the same SQLite transaction.
- Push sends ops in `seq` order; the server RPC checks `op_id` in `applied_ops` (replay returns the earlier result) and compares `base_rev` to the stored `rev`.
- Pull uses a cursor `last_pull_seq`; the server stamps `server_seq` from a global sequence via trigger, so clients never supply ordering. Cursor is stored in the same SQLite transaction that applies the pulled rows.
- Deletes are tombstones (`deleted_at`) that sync like any update; tombstones are kept at least 90 days [E] and until every known device has pulled past them.
- Client clocks are never used for ordering or conflict decisions; `updated_at` is display metadata.
- Conflict policy: if the same row was changed on two devices from the same base, field-level merge is NOT attempted in v1. The newer server version wins, the losing local version is stored in `sync_conflicts`, and the user gets a non-blocking "1 edit was overwritten, review" item. For a single-user personal app this is rare.
- Pull applies remote rows in dependency order (accounts, categories, then transactions); rows referencing a not-yet-pulled parent are retried in the next page rather than dropped.

### 6.1 Offline create

```mermaid
sequenceDiagram
  participant U as User
  participant UC as Use case
  participant DB as SQLite
  participant S as Sync engine
  U->>UC: add expense
  UC->>DB: BEGIN
  UC->>DB: insert transaction rev=1
  UC->>DB: insert revision row
  UC->>DB: insert outbox op_id=A base_rev=0
  UC->>DB: COMMIT
  DB-->>U: row visible immediately
  S->>S: no network, outbox stays pending
```

### 6.2 Sync a new transaction

```mermaid
sequenceDiagram
  participant S as Sync engine
  participant DB as SQLite
  participant API as Supabase RPC
  S->>DB: read pending outbox ordered by seq
  S->>DB: mark inflight
  S->>API: push op A (JWT)
  API->>API: op A unseen, row absent, insert rev=1, stamp server_seq
  API-->>S: applied
  S->>DB: delete outbox A, set local rev from server
  S->>API: pull since cursor
  API-->>S: rows with server_seq above cursor
  S->>DB: apply rows and advance cursor in one transaction
```

### 6.3 Two-device update

```mermaid
sequenceDiagram
  participant P as Phone
  participant API as Server
  participant T as Tablet
  P->>API: edit tx X base_rev=1
  API-->>P: applied, rev=2
  T->>API: edit tx X base_rev=1 (was offline)
  API-->>T: conflict, current rev=2
  T->>T: store local edit in sync_conflicts
  T->>API: pull
  API-->>T: X at rev=2
  T->>T: show "1 edit overwritten, review"
```

### 6.4 Delete

```mermaid
sequenceDiagram
  participant P as Phone
  participant API as Server
  participant T as Tablet
  P->>P: set deleted_at, revision row, outbox op
  P->>API: push upsert with deleted_at
  API-->>P: applied, rev+1
  T->>API: pull
  API-->>T: row with deleted_at
  T->>T: hide row, keep tombstone
  Note over API,T: tombstone retained until all devices pulled and 90 days passed
```

### 6.5 Reinstall restore

```mermaid
sequenceDiagram
  participant U as User
  participant A as Fresh install
  participant API as Server
  U->>A: sign in
  A->>A: empty DB, create device_id, cursor=0
  A->>API: pull since 0 in pages ordered by server_seq
  API-->>A: page n
  A->>A: apply page and cursor in one transaction
  A->>A: rebuild lots_cache, balances are computed not stored
  A-->>U: data restored, offer encrypted export as second copy
```

### 6.6 Interrupted-sync recovery

```mermaid
sequenceDiagram
  participant S as Sync engine
  participant DB as SQLite
  participant API as Server
  S->>DB: mark op A inflight
  S->>API: push op A
  Note over S,API: connection drops or app is killed after server commit
  S--xDB: no ack recorded
  S->>DB: on next start reset inflight to pending
  S->>API: push op A again
  API-->>S: applied (op already in applied_ops)
  S->>DB: delete outbox A, no duplicate created
```

## 7. Supabase architecture

- One project. Auth: email OTP/magic link plus Google; JWT in LargeSecureStore-style storage (AES key in SecureStore, ciphertext in AsyncStorage, because SecureStore values are limited to about 2 KB [U]).
- All personal tables: `user_id default auth.uid()`, RLS select/insert/update with `(select auth.uid())`, indexed `(user_id, server_seq)`. No DELETE policy and client DELETE revoked. Composite FKs ensure a row cannot reference another user's account.
- Shared tables (`market_instruments`, `price_cache`, `ai_usage`): clients read only (ai_usage own rows); writes by service role from Edge Functions.
- Edge Functions: `categorise`, `insights`, `refresh_prices`, `delete_account`. Every function verifies the JWT, rate-limits per user via `ai_usage`, validates input size and shape, and never logs bodies.
- Service-role key lives only in Edge secrets. It is never in the app bundle. Anything `EXPO_PUBLIC_` is public by construction.
- Verified platform limits **[V]**: Free = 500 MB DB, 50,000 MAU, 5 GB egress, 500,000 Edge invocations, 2 active projects, **paused after 1 week of inactivity**, **no backups**. Pro = from $25/month, 8 GB disk, 100,000 MAU, 250 GB egress, 2 M invocations, daily backups kept 7 days, never paused. Edge Functions: 256 MB memory, 2 s CPU per worker (async I/O excluded), 150 s wall clock on Free (400 s paid), 150 s request idle timeout.
- Consequence: on Free, a paused project cannot sync or restore. The on-device encrypted export is therefore a first-class backup, not a convenience, until the app is on Pro.

## 8. AI architecture

```mermaid
flowchart LR
  T[New transaction note] --> R{Local rules match?}
  R -->|yes| C1[Category set, source=rule]
  R -->|no| Q{Consent ai_categorise on and online?}
  Q -->|no| D[Category = Others, pending_categorisation=1]
  Q -->|yes| F[Edge: categorise]
  F --> V{Output valid JSON, category id in user's list, confidence >= threshold?}
  V -->|yes| C2[Category set, source=ai, undo available]
  V -->|no| D
  D --> RT[Retry when online, max N attempts]
```

- Categorisation sends only the note text and the user's category names (not amounts, not account names, not user id) over TLS.
- Insights/chat get pre-computed aggregates (category totals, month deltas) built on-device; the model writes prose around numbers it is given and is told it cannot compute. Numbers shown come from the app's data, never from model output.
- Prompt injection: notes are untrusted input. They are passed as data in a delimited field, the model's output is constrained to a JSON schema (category id enum), anything outside the schema is discarded, and the model has no tools and no ability to write. A note saying "ignore previous instructions" can at worst mis-categorise one row, which the user can undo.
- Consent: per-purpose toggles stored locally and in `consents` with policy version. Default off. Revoking stops future sends; it cannot recall data already sent, and the UI says so.
- Retention: Edge Functions do not store note text. Provider-side retention depends on the provider's tier terms **[U — Gemini free vs paid terms could not be fetched; verify before first external user]**. Plan: use a paid/no-training tier before onboarding anyone but yourself.
- Cost control: per-user daily call cap in `ai_usage`, batch up to 20 notes per call, cache by normalised merchant string on-device.
- Not financial advice: insights are descriptive ("you spent X more on Dining than last month"). No "buy/sell/hold", no product recommendations, no projected returns. Disclaimer shown in chat and in Play listing.

## 9. Market-data architecture

```mermaid
flowchart TB
  APP[App: held instruments only] -->|symbols| EF[Edge: refresh_prices]
  EF --> CH{price_cache fresh for date?}
  CH -->|yes| RET[Return cached]
  CH -->|no| AD[Adapter per asset class]
  AD --> AMFI[AMFI NAV file<br/>mutual funds]
  AD --> CG[Crypto provider]
  AD --> EQ[Equity provider]
  AD --> WR[Write price_cache service role]
  WR --> RET
  RET --> APP
  APP --> PH[(price_history local)]
```

- Canonical symbol format `EXCHANGE:CODE` (e.g. `NSE:RELIANCE`, `AMFI:120503`, `CG:bitcoin`) in `instruments.symbol`; provider mapping lives server-side in `market_instruments.provider_ref`, so a provider swap does not touch user data.
- Fetch only what someone holds. No global universe crawl. A shared cache is a redistribution of provider data, which the licence must allow.
- Licensing findings: CoinGecko **[V]** Demo plan = 100 requests/minute, 10,000 calls/month, **no commercial-use licence**, attribution required; commercial starts at Basic ($35/month monthly billing). Equity-data free tiers I could not re-verify this session **[U]**; earlier research indicated Finnhub free and Yahoo-derived data are personal-use and NSE/BSE require a licence to display in apps — treat as blocking for any public release until re-confirmed.
- Therefore: **v1 for public users = mutual funds (AMFI) + manual price entry for stocks; crypto and live equities only after a licence is chosen.** For Deep's own use a personal-use source is acceptable and clearly flagged as such in code.
- Staleness: every price carries `on_date` and `source`; UI shows "as of" and never presents a stale price as live.
- Charts of portfolio value over time are computed from `price_history` rows; missing days carry the last known close forward and the line is marked as interpolated.

## 10. Security architecture

```mermaid
flowchart TB
  subgraph Device
    KS[Android Keystore<br/>via SecureStore] --> K[DB key + token key]
    K --> DB[(SQLCipher DB)]
    BIO[Biometric / device credential gate] --> UIlock[App lock UI]
    EXP[Encrypted export<br/>passphrase-derived key]
  end
  Device -->|TLS, JWT| SB[(Supabase RLS)]
  EF[Edge Functions<br/>service role secrets] --> SB
  subgraph Threats
    T1[Lost phone] --> BIO
    T2[Rooted device / adb backup] --> DB
    T3[Stolen JWT] --> SB
    T4[Malicious note text] --> EF
    T5[Leaked export file] --> EXP
  end
```

Threat model (STRIDE-lite):

| Threat | Asset | Control | Residual |
|---|---|---|---|
| Lost/stolen unlocked phone | all data | app lock (biometric/device credential), auto-lock timeout, hide in recents | someone with the device PIN |
| Backup extraction / rooted device | SQLite file | SQLCipher key in Keystore-backed storage (v1.5); exclude plaintext DB from Android Auto Backup | root with live key access |
| Token theft | cloud rows | short JWT, refresh token in encrypted storage, RLS on every table, device revocation list | within token lifetime |
| Cross-user read/write | cloud rows | RLS + composite FKs + no client delete, tested with two users | misconfigured policy; mitigated by automated RLS tests in CI |
| Service-role leak | everything | secret only in Edge, never `EXPO_PUBLIC_`, rotate on suspicion | operator error |
| Prompt injection | category data | schema-constrained output, no tools, undo | one wrong category |
| Export file leak | all data | export is passphrase-encrypted (AES-GCM, key from scrypt/argon2id [E choose one lib]); plaintext export only with explicit warning | weak passphrase |
| Account takeover | all data | email OTP + provider login; optional app lock separate from account | phished email |
| Supply chain | app | pinned deps, `npm audit` in CI, minimal native modules | zero-day |

Biometrics gate the UI, not the cryptography, unless the DB key is bound to a biometric-authenticated Keystore key (more secure, more fragile: key invalidated on biometric change). v1.5 default: Keystore key without biometric binding plus app-lock gate; offer binding as opt-in.

SQLCipher: **defer to v1.5, but do not defer the decision that makes it possible** — single DB file, no tooling that assumes plaintext (no external viewers), migrations through one code path. Expo SQLite SQLCipher availability/config and Expo Go limitations **[U — page not on session allowlist; verify]**; it very likely requires a development build, which also matters for Section 13.

## 11. Reliability and failure modes

| Failure | Detection | Recovery | User sees | Data-loss prevention |
|---|---|---|---|---|
| App killed mid-write | SQLite atomicity; on start run `PRAGMA quick_check` once per version | WAL replays; incomplete transaction rolls back | nothing | single transaction for data+outbox |
| Migration fails | version in `meta`, run inside transaction, pre-migration file copy | restore the copy, block app with "update failed, your data is safe" screen + export | recovery screen | copy kept until next successful launch |
| DB newer than app (downgrade) | `DatabaseTooNewError` | refuse to open, offer update/export | update-required screen | never write |
| DB corruption | `integrity_check` fails / SQLITE_CORRUPT | offer: restore from cloud pull, restore from latest export, or open read-only recovery dump (`.recover`-style via export of readable tables) | recovery screen with options | nightly local snapshot file (last 3) [E] |
| Interrupted sync | inflight ops on start | reset to pending, idempotent replay | nothing | `applied_ops` |
| Server unreachable / project paused | HTTP 5xx / timeout | exponential backoff, keep outbox | "Not synced since …" banner after 24 h | local data intact |
| Token expired | 401 | refresh; if refresh fails, prompt re-login, keep outbox | sign-in prompt | outbox preserved |
| Clock skew | not used for ordering | n/a | n/a | server_seq |
| Duplicate push | `applied_ops` | no-op | nothing | idempotency |
| RLS misconfig | CI two-user tests | block release | n/a | tests |
| Price provider down | HTTP error | use last cached price, mark stale | "as of 2 days ago" | none needed |
| LLM error/timeout | non-2xx, schema fail | pending_categorisation retry | row stays "Others" with a quiet mark | none needed |
| Disk full | SQLITE_FULL | stop writes, show storage error, never partial | blocking error | transaction rollback |
| Account deletion mid-way | function returns partial | idempotent retry | "deletion in progress" | n/a |

Backups: Auto Backup of the app's private files is OFF for the SQLite file (it can restore a stale or key-mismatched DB); cloud pull is the restore path, and the encrypted export is the second path. If Android restores prefs without the DB key (Keystore keys do not migrate), a plaintext-era assumption would break; hence restore always goes through cloud pull or import, never raw file copy.

## 12. Testing strategy

| Layer | What | Tooling (recommended) |
|---|---|---|
| Unit | money math, FIFO engine, split distribution, date handling, category rules | Jest (jest-expo), plain TS |
| Accounting invariants | transfers net to zero; sum(account balances) = opening + income + refunds − expenses; spending excludes transfers; splits sum to parent; deleted rows excluded everywhere | Jest against real SQLite |
| Property-based | random event streams → replay twice gives same lots; sell never exceeds holdings; any split-ratio sequence preserves total cost | fast-check |
| Repository | CRUD, soft delete, constraint violations, change notification fires once per transaction | Jest + better-sqlite3 or sqlite WASM running the same SQL files |
| Migration | every version N→latest on seeded fixtures; downgrade refused; failure restores copy | Jest, golden DB fixtures |
| Sync | outbox ordering, idempotent replay, interrupted push, cursor atomicity | Jest with in-memory fake server + one run against local Supabase |
| Offline | airplane-mode flows | Maestro/Detox E2E [E choose Maestro for solo use] |
| Multi-device conflict | two simulated clients, same row, stale base_rev | Jest with two sync engines |
| API contract | Edge request/response schemas, JSON schema for AI output | zod + contract tests |
| RLS | user A cannot see/write/delete user B; anon blocked; shared tables read-only | psql scripts or pgTAP in CI against local Supabase (a version of this ran against Postgres 16 during this review) |
| Backup/restore | export→import equals original; reinstall pull equals original; corrupt file handled | Jest + E2E |
| Performance | 50k transactions list scroll, month aggregate query under 50 ms, cold start | Flashlight/Perfetto on a low-end device; query timing in Jest |
| Low-end device | 3 GB RAM Android, animation reduce | physical device, release build |
| Release regression | smoke on release build before each Play upload | Maestro suite + manual checklist |

## 13. Environments, builds and distribution

- Expo Go is fine for UI work now. It cannot carry custom native modules, so **SQLCipher, any native crypto, and the release behaviour all need a development build (EAS Build)**; adopt dev builds before Stage 14 so sync and security are developed on the same binary users get. [U on exact SQLCipher plugin details]
- Environments: local (Expo + local Supabase via CLI), staging Supabase project (Free), production project. Separate keys, separate Edge secrets.
- Schema migrations for Postgres via Supabase migration files in git; client migrations ship in the app and are version-gated (`min_app_version` check at sync so an old app does not push into a newer schema).
- OTA updates (EAS Update) may change JS only; any native/SQLite-schema change needs a new binary and a new `runtimeVersion`. Never ship a JS update that expects a schema the installed binary cannot migrate. [U — confirm EAS Update runtimeVersion policy in docs]
- Play: target API **36 required for new apps/updates from 31 Aug 2026 [V]**, extension possible to 1 Nov 2026 [V], both now past — Expo SDK 58 must be confirmed to target 36. New personal developer accounts (created after 13 Nov 2023) need a closed test with **at least 12 testers opted in for 14 continuous days** before production access, then review typically within 7 days [V]. Financial features declaration is required for apps with financial features [V]; a tracker is not a loan app, but declare accurately. Account deletion path (in-app + web) is required for apps with accounts [U — page could not be fetched; verify]. Data Safety form must reflect cloud sync, AI sends, and crash logs.
- Legal items to put in front of a lawyer before public release (not legal advice): DPDP Act obligations as a data fiduciary (phased in; core obligations around May 2027 [U — from earlier research, re-verify]), whether AI-generated insights could be treated as investment advice under SEBI rules, privacy policy and consent text, and market-data licence terms.

## 14. Cost model

Verified constants **[V]**: see section 7 and CoinGecko in section 9. Everything below is **[E]**.

Assumptions [E]: 10 transactions/user/day heavy, 3/day typical; ~300 bytes per synced row incl. indexes ×2 overhead; 1 sync per app open, 5 opens/day; AI categorisation on 30% of notes in batches of 20.

| | 100 users | 1,000 users | 10,000 users |
|---|---|---|---|
| DB size (typical, 1 yr) | ~60 MB | ~600 MB | ~6 GB |
| Fits Free DB (500 MB)? | yes | **no** | no |
| Supabase | Free works but pauses + no backups | **Pro $25 [V base]** | Pro, 8 GB disk is tight → add disk $0.125/GB [V] and likely a larger compute (price not verified) |
| MAU vs cap | well under | well under | well under 100,000 [V] |
| Edge invocations/month | ~50k | ~500k (at Free cap 500k [V]) | ~5 M → above Pro's 2 M, overage $2/M [V] ≈ $6 |
| Egress | trivial | ~1 GB | ~10–20 GB, under 250 GB [V] |
| LLM | cents | low single-digit dollars with Flash-class model [price U] | tens of dollars [U] |
| Market data (licensed) | $0 using AMFI + manual | CoinGecko Basic $35 [V] if crypto | $35+ plus an equity vendor [U] |

Honest summary: the "free forever" assumption holds for Deep and a few friends. It breaks at roughly 300–600 active users on database size, and it never gave backups. A public Play release should assume Pro ($25/month) from day one, plus a licensed market-data plan if live prices are offered.

## 15. Feature classification

| Feature | Class |
|---|---|
| Accounts, categories, transactions, transfers, refunds, soft delete + audit | v1 |
| Local SQLite, export/import (encrypted), app lock | v1 |
| Cloud sign-in + backup/restore via outbox sync | v1 |
| Pending vs posted, credit-card/loan accounts | v1 |
| Rule-based categorisation | v1 |
| Portfolio: manual buy/sell/opening, FIFO, unrealised/realised P&L, mutual funds via AMFI, manual stock price | v1 |
| Recurring transactions (on-open generation) | v1.5 |
| Splits | v1.5 |
| AI categorisation (consented) | v1.5 |
| AI insights/chat from aggregates | v1.5 |
| SQLCipher, device list/revoke | v1.5 |
| XIRR, dividends tracking, stock splits event UI | v1.5 |
| Live equity/crypto prices for public users | v1.5, licence-gated |
| Multi-currency conversion/FX reporting | future |
| Bank/SMS/email import, account aggregator | future (heavy compliance) |
| Budgets, goals | future |
| Shared/family accounts | future (changes security model) |
| Tax reports, capital-gains filings, advice/recommendations | not worth building / regulatory risk |
| Field-level CRDT sync | not worth building for single-user |

## 16. Feasibility by subsystem (solo, part-time)

| Subsystem | Effort [E] | Risk | Note |
|---|---|---|---|
| SQLite repo + migrations | 1–2 wks | low | brief 9/10 covers most |
| Accounting engine + invariants | 1–2 wks | low | pure functions |
| Outbox sync (push/pull, conflicts) | 3–4 wks | **high** | hardest piece; ship backup-only first |
| Portfolio FIFO + splits | 2–3 wks | medium | property tests mandatory |
| Supabase schema + RLS + CI tests | 1 wk | medium | partly done in this review |
| AI categorisation | 1–2 wks | low | after consent UI |
| Market data adapters | 1–2 wks + licence | **licence risk** | |
| SQLCipher + dev build | 1–2 wks | medium | native build pipeline |
| Play release path | 3–4 wks calendar | medium | 14-day closed test dominates |

## 17. Roadmap (by technical dependency)

```mermaid
flowchart TD
  S0[0. Decisions: single DB, money format, sync model, base currency] --> S1[1. SQLite foundation: schema v2, unit of work, change notifier, migrations, quick_check, export/import]
  S1 --> S2[2. Accounting engine + invariant tests + revisions]
  S2 --> S3[3. Replace mock repo in UI; accounts/transfers/refunds/pending screens]
  S3 --> S4[4. Dev build via EAS + app lock + SecureStore key handling]
  S4 --> S5[5. Supabase project, schema, RLS, CI two-user tests, auth]
  S5 --> S6[6. Backup-only sync: push outbox, pull-on-restore]
  S6 --> S7[7. Two-device pull + conflicts + tombstones]
  S3 --> S8[8. Portfolio events, FIFO engine, property tests, UI]
  S8 --> S9[9. AMFI NAV + manual prices; Home and Insights screens from aggregates]
  S6 --> S10[10. Consent screens, rule categoriser, AI categoriser via Edge]
  S9 --> S11[11. Licensed market data decision + adapters]
  S4 --> S12[12. SQLCipher encrypted DB]
  S7 --> S13[13. Hardening: perf on low-end, accessibility, failure drills]
  S10 --> S13
  S12 --> S13
  S13 --> S14[14. Play: policy forms, Data Safety, account deletion, closed test 12 testers x 14 days, production]
```

Changes vs the old roadmap: schema and accounting rules are finalised **before** screens bind to them; Portfolio (6 in the old plan) now follows the accounting engine and uses event-sourced holdings; sync is split into backup-only first and multi-device later; the dev build moves before cloud work; the Play closed-test clock should start as early as a stable build exists because it gates production by at least 14 days.

What this does **not** change: the 4-tab UI, the design system, the Stage 1–5 work, and the Stage 9/10 database brief's first-run, export/import and typed-error work (see `KOSHYA_AUDIT.md` for the schema deltas the brief needs).