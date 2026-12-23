-- sexual health module (backend Sexual Health and Sex Check-in module)
create extension if not exists "uuid-ossp";

create table if not exists public.sexual_health_checkins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  activity_occurred boolean,
  protection_used boolean,
  protection_methods text[],
  contraception_methods text[],
  missed_doses boolean,
  protection_failure boolean,
  emergency_contraception_used boolean,
  pregnancy_concern boolean,
  possible_sperm_exposure boolean,
  pregnancy_test_status text check (pregnancy_test_status is null or pregnancy_test_status in (
    'not_taken','negative','positive','awaiting_result','prefer_not_to_say'
  )),
  pregnancy_intention text check (pregnancy_intention is null or pregnancy_intention in (
    'trying_to_conceive','avoiding_pregnancy','unsure','not_currently_concerned','prefer_not_to_say'
  )),
  pain_experienced boolean,
  pain_severity integer check (pain_severity is null or pain_severity between 1 and 10),
  pain_location text check (pain_location is null or pain_location in (
    'pelvic','abdominal','vaginal','vulvar','lower_back','other'
  )),
  pain_timing text check (pain_timing is null or pain_timing in (
    'before_activity','during_activity','after_activity','ongoing','intermittent','other'
  )),
  pain_duration_minutes integer check (pain_duration_minutes is null or pain_duration_minutes >= 0),
  bleeding_after_activity boolean,
  recurring_discomfort boolean,
  symptoms text[],
  symptom_onset_date date,
  symptom_severity integer check (symptom_severity is null or symptom_severity between 1 and 10),
  symptom_duration_days integer check (symptom_duration_days is null or symptom_duration_days >= 0),
  desire_level integer check (desire_level is null or desire_level between 1 and 10),
  desire_change text check (desire_change is null or desire_change in (
    'increased','decreased','unchanged','fluctuating'
  )),
  desire_concerns boolean,
  desire_factors text[],
  emotional_comfort integer check (emotional_comfort is null or emotional_comfort between 1 and 10),
  emotions text[],
  anxiety_level integer check (anxiety_level is null or anxiety_level between 1 and 10),
  felt_safe boolean,
  relationship_concerns boolean,
  consent_status text check (consent_status is null or consent_status in (
    'consensual','non_consensual','unsure','prefer_not_to_say'
  )),
  safety_concern boolean,
  safety_notes text check (safety_notes is null or char_length(safety_notes) <= 2000),
  last_screening_date date,
  screening_concerns boolean,
  interested_in_testing_info boolean,
  private_notes text check (private_notes is null or char_length(private_notes) <= 5000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists sexual_health_checkins_user_idx
  on public.sexual_health_checkins (user_id);

create index if not exists sexual_health_checkins_user_date_idx
  on public.sexual_health_checkins (user_id, date desc, created_at desc);

create index if not exists sexual_health_checkins_date_idx
  on public.sexual_health_checkins (date);

create table if not exists public.sexual_health_preferences (
  user_id uuid primary key references auth.users (id) on delete cascade,
  pregnancy_intention text check (pregnancy_intention is null or pregnancy_intention in (
    'trying_to_conceive','avoiding_pregnancy','unsure','not_currently_concerned','prefer_not_to_say'
  )),
  ai_personalization_enabled boolean not null default false,
  ai_context_window_days integer not null default 30
    check (ai_context_window_days between 1 and 365),
  ai_include_private_notes boolean not null default false,
  screening_reminders_enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.sexual_health_checkins enable row level security;
alter table public.sexual_health_preferences enable row level security;

do $$ begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_checkins' and policyname='Users can read their own sexual health check-ins') then
    create policy "Users can read their own sexual health check-ins" on public.sexual_health_checkins for select using (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_checkins' and policyname='Users can insert their own sexual health check-ins') then
    create policy "Users can insert their own sexual health check-ins" on public.sexual_health_checkins for insert with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_checkins' and policyname='Users can update their own sexual health check-ins') then
    create policy "Users can update their own sexual health check-ins" on public.sexual_health_checkins for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_checkins' and policyname='Users can delete their own sexual health check-ins') then
    create policy "Users can delete their own sexual health check-ins" on public.sexual_health_checkins for delete using (auth.uid() = user_id);
  end if;

  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_preferences' and policyname='Users can read their own sexual health preferences') then
    create policy "Users can read their own sexual health preferences" on public.sexual_health_preferences for select using (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_preferences' and policyname='Users can insert their own sexual health preferences') then
    create policy "Users can insert their own sexual health preferences" on public.sexual_health_preferences for insert with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_preferences' and policyname='Users can update their own sexual health preferences') then
    create policy "Users can update their own sexual health preferences" on public.sexual_health_preferences for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='sexual_health_preferences' and policyname='Users can delete their own sexual health preferences') then
    create policy "Users can delete their own sexual health preferences" on public.sexual_health_preferences for delete using (auth.uid() = user_id);
  end if;
end $$;

grant select, insert, update, delete on table public.sexual_health_checkins to authenticated;
grant select, insert, update, delete on table public.sexual_health_preferences to authenticated;

notify pgrst, 'reload schema';
