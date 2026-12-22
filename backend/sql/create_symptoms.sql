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

create index if not exists symptoms_user_idx
  on public.symptoms (user_id);

create index if not exists symptoms_date_idx
  on public.symptoms (symptom_date);

create index if not exists symptoms_user_date_idx
  on public.symptoms (user_id, symptom_date desc);

alter table public.symptoms enable row level security;

create policy "Users can read their own symptoms"
  on public.symptoms for select
  using (auth.uid() = user_id);

create policy "Users can insert their own symptoms"
  on public.symptoms for insert
  with check (auth.uid() = user_id);

create policy "Users can update their own symptoms"
  on public.symptoms for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete their own symptoms"
  on public.symptoms for delete
  using (auth.uid() = user_id);
