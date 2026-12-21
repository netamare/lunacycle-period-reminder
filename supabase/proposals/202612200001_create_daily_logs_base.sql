-- PROPOSAL ONLY: prerequisite for migration 202612210001_home_daily_tracking.sql.
-- Creates only the base daily_logs columns that migration 001 expects.
begin;

do $$
begin
  if to_regclass('public.daily_logs') is not null then
    raise exception 'public.daily_logs already exists. Inspect its schema before applying this proposal.';
  end if;
end
$$;

create table public.daily_logs (
  user_id uuid not null references auth.users(id) on delete cascade,
  log_date date not null,
  mood text,
  symptoms jsonb not null default '[]'::jsonb,
  constraint daily_logs_symptoms_array check (jsonb_typeof(symptoms) = 'array')
);

alter table public.daily_logs enable row level security;
revoke all on table public.daily_logs from public, anon, authenticated;

commit;
