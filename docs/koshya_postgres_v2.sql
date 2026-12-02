-- Koshya cloud schema v2 (Supabase Postgres). Replica + sync target; never the first writer of truth.
-- Personal tables: user_id + RLS. Shared tables: read-only to clients, written by service role only.

create extension if not exists pgcrypto;

-- ---------- Sync ordering ----------
create sequence public.sync_seq;   -- global, monotonic; assigned by SERVER on every write (clients never supply it)

create or replace function public.stamp_row() returns trigger
language plpgsql as $$
begin
  new.server_seq := nextval('public.sync_seq');
  new.server_updated_at := now();
  return new;
end $$;

-- ---------- Personal tables ----------
create table public.accounts (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 60),
  kind text not null check (kind in ('cash','bank','wallet','credit_card','loan','brokerage')),
  currency char(3) not null,
  opening_minor bigint not null default 0,
  archived boolean not null default false,
  sort_order int not null default 0,
  rev int not null default 1,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  kind text not null check (kind in ('expense','income')),
  parent_id uuid references public.categories(id),
  is_system boolean not null default false,
  sort_order int not null default 0,
  rev int not null default 1,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now()
);

create table public.transactions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind text not null check (kind in ('expense','income','transfer','refund')),
  status text not null default 'posted' check (status in ('pending','posted')),
  account_id uuid not null references public.accounts(id),
  to_account_id uuid references public.accounts(id),
  amount_minor bigint not null check (amount_minor > 0),
  currency char(3) not null,
  to_amount_minor bigint check (to_amount_minor is null or to_amount_minor > 0),
  fx_rate numeric(24,10),
  category_id uuid references public.categories(id),
  refund_of_id uuid references public.transactions(id),
  occurred_on date not null,
  note text check (note is null or char_length(note) <= 500),
  category_source text not null default 'user' check (category_source in ('user','rule','ai','default')),
  rev int not null default 1,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now(),
  check ((kind = 'transfer') = (to_account_id is not null)),
  check (kind <> 'transfer' or to_account_id <> account_id),
  check (kind <> 'transfer' or category_id is null),
  check (kind = 'refund' or refund_of_id is null)
);
-- composite FK stops a row pointing at another user's account even if RLS were misconfigured
alter table public.accounts     add constraint accounts_id_user_uk unique (id, user_id);
alter table public.categories   add constraint categories_id_user_uk unique (id, user_id);
alter table public.transactions add constraint tx_account_owner foreign key (account_id, user_id) references public.accounts(id, user_id);
alter table public.transactions add constraint tx_category_owner foreign key (category_id, user_id) references public.categories(id, user_id);

create table public.transaction_splits (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  category_id uuid not null references public.categories(id),
  amount_minor bigint not null check (amount_minor > 0),
  note text,
  rev int not null default 1,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now()
);

create table public.instruments (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  asset_class text not null check (asset_class in ('equity','etf','mutual_fund','crypto','gold','other')),
  symbol text not null,
  name text not null,
  currency char(3) not null,
  qty_decimals int not null default 4 check (qty_decimals between 0 and 18),
  rev int not null default 1,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now(),
  unique (user_id, symbol)
);

create table public.portfolio_events (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  instrument_id uuid not null references public.instruments(id),
  kind text not null check (kind in ('opening','buy','sell','split','dividend','fee')),
  occurred_on date not null,
  qty numeric(38,18),
  unit_price numeric(38,10),
  fee_minor bigint not null default 0 check (fee_minor >= 0),
  split_num int check (split_num is null or split_num > 0),
  split_den int check (split_den is null or split_den > 0),
  cash_account_id uuid references public.accounts(id),
  cost_basis_known boolean not null default true,
  note text,
  rev int not null default 1,
  created_at timestamptz not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now(),
  check (kind not in ('buy','sell','opening') or (qty is not null and unit_price is not null)),
  check (kind <> 'split' or (split_num is not null and split_den is not null))
);

create table public.settings (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  key text not null,
  value text not null,
  updated_at timestamptz not null,
  server_seq bigint not null default 0,
  server_updated_at timestamptz not null default now(),
  primary key (user_id, key)
);

-- Idempotency ledger for push: replaying an op_id is a no-op that returns the original result.
create table public.applied_ops (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  op_id uuid not null,
  entity text not null,
  entity_id uuid not null,
  result text not null check (result in ('applied','conflict','rejected')),
  applied_at timestamptz not null default now(),
  primary key (user_id, op_id)
);

create table public.devices (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  label text,
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz
);

create table public.consents (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  purpose text not null check (purpose in ('cloud_backup','ai_categorise','ai_insights','market_data')),
  granted boolean not null,
  policy_version text not null,
  at timestamptz not null default now(),
  primary key (user_id, purpose, at)
);

-- ---------- Shared tables (no user data) ----------
create table public.market_instruments (
  symbol text primary key,
  asset_class text not null,
  name text not null,
  currency char(3) not null,
  provider text not null,
  provider_ref text not null,
  active boolean not null default true
);

create table public.price_cache (
  symbol text not null references public.market_instruments(symbol),
  on_date date not null,
  close numeric(38,10) not null,
  source text not null,
  fetched_at timestamptz not null default now(),
  primary key (symbol, on_date)
);

create table public.ai_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  purpose text not null,
  calls int not null default 0,
  input_chars bigint not null default 0,
  primary key (user_id, day, purpose)
);

-- ---------- Triggers + indexes ----------
do $$
declare t text;
begin
  foreach t in array array['accounts','categories','transactions','transaction_splits','instruments','portfolio_events','settings'] loop
    execute format('create trigger stamp before insert or update on public.%I for each row execute function public.stamp_row()', t);
    execute format('create index %I on public.%I (user_id, server_seq)', t||'_pull_idx', t);
  end loop;
end $$;
create index tx_user_day_idx on public.transactions (user_id, occurred_on desc);

-- ---------- RLS ----------
do $$
declare t text;
begin
  foreach t in array array['accounts','categories','transactions','transaction_splits','instruments','portfolio_events','settings','applied_ops','devices','consents'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy %I on public.%I for select to authenticated using (user_id = (select auth.uid()))', t||'_sel', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (user_id = (select auth.uid()))', t||'_ins', t);
    execute format('create policy %I on public.%I for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()))', t||'_upd', t);
  end loop;
end $$;
-- No DELETE policy on any personal table: deletion is soft (tombstone) or via account-deletion function.

alter table public.market_instruments enable row level security;
alter table public.price_cache        enable row level security;
alter table public.ai_usage           enable row level security;
create policy mi_read on public.market_instruments for select to authenticated using (true);
create policy pc_read on public.price_cache        for select to authenticated using (true);
create policy ai_read on public.ai_usage           for select to authenticated using (user_id = (select auth.uid()));
-- writes to shared tables / ai_usage: service role only (bypasses RLS); revoke direct grants:
revoke insert, update, delete on public.market_instruments, public.price_cache, public.ai_usage from anon, authenticated;
revoke all on all tables in schema public from anon;
revoke delete, truncate on all tables in schema public from authenticated;  -- no hard deletes from clients

-- ---------- Push RPC (optimistic concurrency + idempotency), SECURITY INVOKER so RLS applies ----------
create or replace function public.push_transaction(op_id uuid, p jsonb, base_rev int)
returns text language plpgsql security invoker set search_path = public as $$
declare cur int; exists_op boolean;
begin
  select true into exists_op from applied_ops where applied_ops.op_id = push_transaction.op_id;
  if exists_op then return 'applied'; end if;
  select rev into cur from transactions where id = (p->>'id')::uuid;
  if cur is not null and cur <> base_rev then
    insert into applied_ops(op_id, entity, entity_id, result) values (op_id,'transactions',(p->>'id')::uuid,'conflict');
    return 'conflict';
  end if;
  insert into transactions(id,kind,status,account_id,to_account_id,amount_minor,currency,to_amount_minor,fx_rate,category_id,refund_of_id,
                           occurred_on,note,category_source,rev,created_at,updated_at,deleted_at)
  values ((p->>'id')::uuid, p->>'kind', coalesce(p->>'status','posted'), (p->>'account_id')::uuid, (p->>'to_account_id')::uuid,
          (p->>'amount_minor')::bigint, p->>'currency', (p->>'to_amount_minor')::bigint, (p->>'fx_rate')::numeric,
          (p->>'category_id')::uuid, (p->>'refund_of_id')::uuid, (p->>'occurred_on')::date, p->>'note',
          coalesce(p->>'category_source','user'), coalesce(cur,0)+1,
          to_timestamp((p->>'created_at')::bigint/1000.0), to_timestamp((p->>'updated_at')::bigint/1000.0),
          case when p->>'deleted_at' is null then null else to_timestamp((p->>'deleted_at')::bigint/1000.0) end)
  on conflict (id) do update set
    kind=excluded.kind, status=excluded.status, account_id=excluded.account_id, to_account_id=excluded.to_account_id,
    amount_minor=excluded.amount_minor, currency=excluded.currency, to_amount_minor=excluded.to_amount_minor,
    fx_rate=excluded.fx_rate, category_id=excluded.category_id, refund_of_id=excluded.refund_of_id,
    occurred_on=excluded.occurred_on, note=excluded.note, category_source=excluded.category_source,
    rev=transactions.rev+1, updated_at=excluded.updated_at, deleted_at=excluded.deleted_at;
  insert into applied_ops(op_id, entity, entity_id, result) values (op_id,'transactions',(p->>'id')::uuid,'applied');
  return 'applied';
end $$;
revoke all on function public.push_transaction(uuid, jsonb, int) from public, anon;
grant execute on function public.push_transaction(uuid, jsonb, int) to authenticated;