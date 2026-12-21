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

create policy "Users can read their own cycles"
  on public.cycles for select
  using (auth.uid() = user_id);

create policy "Users can insert their own cycles"
  on public.cycles for insert
  with check (auth.uid() = user_id);

create policy "Users can update their own cycles"
  on public.cycles for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete their own cycles"
  on public.cycles for delete
  using (auth.uid() = user_id);

-- Prevent overlapping periods per user.
alter table public.cycles
  add constraint cycles_no_overlap
  exclude using gist (
    user_id with =,
    daterange(start_date, coalesce(end_date, '9999-12-31'::date), '[]') with &&
  );
