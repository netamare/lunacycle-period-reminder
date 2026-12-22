-- LunaCycle: create backend tables and fix permissions.
-- Run this entire script once in the Supabase SQL editor.

-- Required for the cycles overlap exclusion constraint.
create extension if not exists btree_gist;

-- cycles table (backend Cycle Management module)
create table if not exists public.cycles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  start_date date not null,
  end_date date,
  flow text not null check (flow in ('spotting', 'light', 'medium', 'heavy')),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint cycles_date_order check (end_date is null or end_date >= start_date)
);

create index if not exists cycles_user_start_idx
  on public.cycles (user_id, start_date desc);

alter table public.cycles enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='cycles' and policyname='Users can read their own cycles') then
    create policy "Users can read their own cycles" on public.cycles for select using (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='cycles' and policyname='Users can insert their own cycles') then
    create policy "Users can insert their own cycles" on public.cycles for insert with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='cycles' and policyname='Users can update their own cycles') then
    create policy "Users can update their own cycles" on public.cycles for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='cycles' and policyname='Users can delete their own cycles') then
    create policy "Users can delete their own cycles" on public.cycles for delete using (auth.uid() = user_id);
  end if;
end $$;

-- Prevent overlapping periods per user (idempotent).
do $$ begin
  if not exists (
    select 1 from pg_constraint where conname = 'cycles_no_overlap' and conrelid = 'public.cycles'::regclass
  ) then
    alter table public.cycles
      add constraint cycles_no_overlap
      exclude using gist (
        user_id with =,
        daterange(start_date, coalesce(end_date, '9999-12-31'::date), '[]') with &&
      );
  end if;
end $$;

-- symptoms table (backend Symptoms module)
create table if not exists public.symptoms (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  severity integer not null check (severity between 1 and 10),
  duration_minutes integer check (duration_minutes is null or duration_minutes >= 0),
  body_location text,
  symptom_date date not null,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists symptoms_user_idx on public.symptoms (user_id);
create index if not exists symptoms_date_idx on public.symptoms (symptom_date);
create index if not exists symptoms_user_date_idx on public.symptoms (user_id, symptom_date desc);

alter table public.symptoms enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='symptoms' and policyname='Users can read their own symptoms') then
    create policy "Users can read their own symptoms" on public.symptoms for select using (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='symptoms' and policyname='Users can insert their own symptoms') then
    create policy "Users can insert their own symptoms" on public.symptoms for insert with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='symptoms' and policyname='Users can update their own symptoms') then
    create policy "Users can update their own symptoms" on public.symptoms for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='symptoms' and policyname='Users can delete their own symptoms') then
    create policy "Users can delete their own symptoms" on public.symptoms for delete using (auth.uid() = user_id);
  end if;
end $$;

-- Fix period_logs write permissions (some deployments only granted SELECT).
grant select, insert, update, delete on table public.period_logs to authenticated;

notify pgrst, 'reload schema';
