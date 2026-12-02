# Koshya — Revised Database Design (v2)

Two executable files accompany this document and were run during the review:
- `koshya_sqlite_v2.sql` — loaded in SQLite 3.53.1; 21 constraint tests + balance/spend invariants passed; `integrity_check` ok; 0 FK violations.
- `koshya_postgres_v2.sql` — loaded in PostgreSQL 16.15 with stubbed `auth` schema/roles (not a real Supabase instance; Supabase-specific behaviour such as role grants and `auth.uid()` internals should be re-tested on the real project). Two-user RLS tests, push RPC idempotency/conflict/edit, anon denial, shared-table write denial, client-delete revocation all behaved as intended.

## Principles
- Single local DB; owner in `meta`. Personal tables carry `rev`, `created_at`, `updated_at`, `deleted_at`; cloud copies add `user_id`, `server_seq`, `server_updated_at`.
- Money = integer minor units, positive; quantities/prices = decimal text locally and `NUMERIC` on the server.
- Dates: `occurred_on` is the user's calendar day (`YYYY-MM-DD`); timestamps are ms UTC locally, `timestamptz` on the server.
- Ids are client-generated UUIDs (v7 preferred for index locality [E]).

## Personal vs shared

| Table | Local | Cloud | Scope |
|---|---|---|---|
| accounts, categories, transactions, transaction_splits | yes | yes | personal, synced |
| recurring_rules | yes | v1.5 | personal |
| transaction_revisions | yes | v1.5 (append-only) | personal |
| instruments, portfolio_events | yes | yes | personal, synced |
| lots_cache | yes | no | derived, rebuildable |
| price_history, fx_rates | yes (held only) | no | derived cache |
| settings | yes | synced keys only | personal |
| outbox, sync_conflicts, meta | yes | no | local machinery |
| applied_ops, devices, consents | no | yes | personal, server-side |
| market_instruments, price_cache | no | yes | **shared**, service-role writes |
| ai_usage | no | yes | per-user counters, service-role writes |

## Key tables (summary; see SQL files for exact columns, types, constraints)

**transactions** — `id, kind(expense|income|transfer|refund), status(pending|posted), account_id, to_account_id, amount_minor>0, currency, to_amount_minor, fx_rate, category_id, refund_of_id, recurring_id, occurred_on, note≤500, category_source(user|rule|ai|default), pending_categorisation, is_demo, rev, timestamps, deleted_at`.
Constraints: transfer ⇔ `to_account_id` present; transfer accounts differ; transfer has no category; `refund_of_id` only on refunds and only to an expense (trigger); `to_amount_minor` only on transfers; hard delete blocked by trigger.

**portfolio_events** — `kind(opening|buy|sell|split|dividend|fee)`, `qty`, `unit_price` (decimal text), `fee_minor`, `split_num/den`, `cash_account_id`, `cost_basis_known`. CHECKs: buy/sell/opening need qty+price; split needs ratio.

**outbox** — `seq` autoincrement, `op_id` unique, `entity`, `entity_id`, `op`, `base_rev`, `payload_json`, `attempts`, `state(pending|inflight|failed)`.

**Cloud ordering** — `sync_seq` sequence; `stamp_row()` trigger sets `server_seq` and `server_updated_at` on every insert/update, so ordering never depends on the client.

## Indexes
- Local: `(occurred_on DESC, id)` partial on live rows; `(account_id, occurred_on DESC)`; `(category_id, occurred_on)`; partial index for `pending_categorisation=1`; `(instrument_id, occurred_on, id)` on events; `outbox(state, seq)`.
- Cloud: `(user_id, server_seq)` on every synced table (pull); `(user_id, occurred_on DESC)` on transactions. Policies use `(select auth.uid())` so the planner caches it.

## RLS and grants (cloud)
- RLS enabled on every personal table; select/insert/update policies `user_id = (select auth.uid())`, `to authenticated`. No delete policy; delete/truncate revoked from `authenticated`; all revoked from `anon`.
- Composite FKs `(account_id, user_id)` and `(category_id, user_id)` stop cross-user references even if a policy is mis-written. (Not yet applied to splits/portfolio/events FKs — add during implementation and extend the RLS test.)
- Shared tables: authenticated read-only; writes only by service role (Edge Functions).
- `push_transaction` RPC is `SECURITY INVOKER`, so RLS applies; execute granted to `authenticated` only. Equivalent RPCs are needed per entity (or one generic RPC with an entity whitelist).

## Known gaps to close during implementation
1. Push RPCs exist for transactions only; write the others (or a whitelisted generic one).
2. Pull needs a `pull_changes(entity, since_seq, limit)` read path (plain `select ... where server_seq > $1 order by server_seq limit 500` works with the index).
3. A `delete_account()` function and tombstone-purge job.
4. Recurring-rule uniqueness (rule+date) index for idempotent generation.
5. pgTAP/psql RLS tests wired into CI, run on the real Supabase local stack.
6. Server-side validation that `base_rev` for a not-yet-existing row is 0.
7. Splits: the DB only blocks overflow; equality is enforced in the use case. Consider a deferred constraint trigger on commit.

## Migration of the current Stage 9/10 schema (if the agent already built it)
Existing 0001 had accounts, categories, transactions, settings, per-user file naming. Delta migration 0002: add `rev`, `status`, `to_amount_minor`, `fx_rate`, `refund_of_id`, `recurring_id`, `kind` value `refund`, `meta` table with `owner_user_id`/`device_id`, `outbox`, `transaction_revisions`, triggers; rename file strategy to single `koshya.db` with a one-time move. Because nothing contains real user data yet, the cheapest path is replacing migration 0001 outright rather than layering 0002 — decide after Deep's reply to open question 8.