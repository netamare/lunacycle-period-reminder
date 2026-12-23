-- health_patterns table (backend Health and Emotional Patterns module)
create extension if not exists "uuid-ossp";

create table if not exists public.health_patterns (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  primary_mood text check (primary_mood is null or primary_mood in (
    'happy','sad','anxious','angry','calm','irritable','excited','lonely',
    'sensitive','neutral','overwhelmed','motivated'
  )),
  emotions text[],
  mood_intensity integer check (mood_intensity is null or mood_intensity between 1 and 10),
  wellbeing_score integer check (wellbeing_score is null or wellbeing_score between 1 and 10),
  stress_level integer check (stress_level is null or stress_level between 1 and 10),
  anxiety_level integer check (anxiety_level is null or anxiety_level between 1 and 10),
  sleep_hours numeric(4,2) check (sleep_hours is null or (sleep_hours >= 0 and sleep_hours <= 24)),
  sleep_quality integer check (sleep_quality is null or sleep_quality between 1 and 10),
  energy_level integer check (energy_level is null or energy_level between 1 and 10),
  fatigue_level integer check (fatigue_level is null or fatigue_level between 1 and 10),
  stress_triggers text[],
  focus_level integer check (focus_level is null or focus_level between 1 and 10),
  motivation_level integer check (motivation_level is null or motivation_level between 1 and 10),
  water_intake_liters numeric(5,2) check (water_intake_liters is null or water_intake_liters >= 0),
  activity_type text check (activity_type is null or activity_type in (
    'walking','running','gym','cycling','dancing','yoga','swimming','other','none'
  )),
  activity_minutes integer check (activity_minutes is null or activity_minutes >= 0),
  journal text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint health_patterns_user_date_unique unique (user_id, date)
);

create index if not exists health_patterns_user_idx
  on public.health_patterns (user_id);

create index if not exists health_patterns_date_idx
  on public.health_patterns (date);

create index if not exists health_patterns_user_date_idx
  on public.health_patterns (user_id, date desc);

alter table public.health_patterns enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='health_patterns' and policyname='Users can read their own health patterns') then
    create policy "Users can read their own health patterns" on public.health_patterns for select using (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='health_patterns' and policyname='Users can insert their own health patterns') then
    create policy "Users can insert their own health patterns" on public.health_patterns for insert with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='health_patterns' and policyname='Users can update their own health patterns') then
    create policy "Users can update their own health patterns" on public.health_patterns for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='health_patterns' and policyname='Users can delete their own health patterns') then
    create policy "Users can delete their own health patterns" on public.health_patterns for delete using (auth.uid() = user_id);
  end if;
end $$;

grant select, insert, update, delete on table public.health_patterns to authenticated;

notify pgrst, 'reload schema';