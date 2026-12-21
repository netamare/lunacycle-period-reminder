-- PROPOSAL ONLY: final step after 202612210001 and 202612210002.
-- Creates cycle_settings and adds the missing finite-date constraint to the
-- period_logs table created by migration 002. Does not rewrite existing rows.
begin;

do $$
begin
  if to_regclass('public.period_logs') is null then
    raise exception 'public.period_logs is missing. Apply/inspect 202612210002_create_period_logs.sql first.';
  end if;
  if to_regclass('public.daily_logs') is null then
    raise exception 'public.daily_logs is missing. Apply/inspect 202612200001 and 202612210001 first.';
  end if;
  if to_regclass('public.cycle_settings') is not null then
    raise exception 'public.cycle_settings already exists. Inspect its schema before applying this proposal.';
  end if;
end
$$;

do $$
declare
  existing_definition text;
begin
  select pg_get_constraintdef(c.oid)
    into existing_definition
  from pg_constraint c
  where c.conrelid = 'public.period_logs'::regclass
    and c.conname = 'period_logs_dates_finite';

  if existing_definition is null then
    if exists (
      select 1 from public.period_logs
      where not isfinite(start_date)
         or (end_date is not null and not isfinite(end_date))
    ) then
      raise exception 'period_logs contains infinity or -infinity dates. Review those rows; this proposal will not change them.';
    end if;
    alter table public.period_logs
      add constraint period_logs_dates_finite
      check (isfinite(start_date) and (end_date is null or isfinite(end_date)));
  elsif lower(regexp_replace(
      replace(replace(existing_definition, '(', ''), ')', ''),
      '[[:space:]";]', '', 'g'
    )) <> 'checkisfinitestart_dateandend_dateisnullorisfiniteend_date' then
    raise exception 'Constraint period_logs_dates_finite has a conflicting definition: %. Inspect it manually.', existing_definition;
  end if;
end
$$;

create table public.cycle_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  average_cycle_length integer
);

alter table public.cycle_settings enable row level security;

create policy cycle_settings_owner_select
  on public.cycle_settings for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on table public.cycle_settings from public, anon, authenticated;
grant select on table public.cycle_settings to authenticated;

notify pgrst, 'reload schema';
commit;
