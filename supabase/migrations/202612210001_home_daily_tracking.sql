-- Adds Home tracking fields to the existing daily_logs table.
-- No existing rows are deleted or rewritten. Preflight failures roll back the migration.
begin;

do $$
declare
  existing_type text;
  invalid_values boolean;
begin
  if to_regclass('public.daily_logs') is null then
    raise exception 'Expected public.daily_logs to exist; inspect the deployed schema before applying this migration.';
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'daily_logs' and column_name = 'user_id'
  ) or not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'daily_logs' and column_name = 'log_date'
  ) then
    raise exception 'public.daily_logs must already contain user_id and log_date.';
  end if;

  select format_type(a.atttypid, a.atttypmod) into existing_type
  from pg_attribute a
  where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'user_id' and not a.attisdropped;
  if existing_type <> 'uuid' then
    raise exception 'public.daily_logs.user_id must be uuid for auth.uid() ownership checks; found %.', existing_type;
  end if;
  select format_type(a.atttypid, a.atttypmod) into existing_type
  from pg_attribute a
  where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'log_date' and not a.attisdropped;
  if existing_type <> 'date' then
    raise exception 'public.daily_logs.log_date must be date for the Home date queries; found %.', existing_type;
  end if;

  if exists (select 1 from public.daily_logs where user_id is null or log_date is null) then
    raise exception 'daily_logs contains null user_id or log_date values. Review these rows before applying this migration.';
  end if;
  if exists (
    select 1 from public.daily_logs
    group by user_id, log_date
    having count(*) > 1
  ) then
    raise exception 'Duplicate (user_id, log_date) rows exist in daily_logs. Resolve them without deleting data before applying this migration.';
  end if;

  select format_type(a.atttypid, a.atttypmod) into existing_type from pg_attribute a where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'journal' and not a.attisdropped;
  if existing_type is not null and existing_type <> 'text' and existing_type not like 'character varying%' then raise exception 'daily_logs.journal has incompatible type %.', existing_type; end if;
  select format_type(a.atttypid, a.atttypmod) into existing_type from pg_attribute a where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'water_glasses' and not a.attisdropped;
  if existing_type is not null and existing_type <> 'integer' then raise exception 'daily_logs.water_glasses has incompatible type %.', existing_type; end if;
  select format_type(a.atttypid, a.atttypmod) into existing_type from pg_attribute a where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'sleep_hours' and not a.attisdropped;
  if existing_type is not null and existing_type not like 'numeric%' and existing_type not in ('real', 'double precision') then raise exception 'daily_logs.sleep_hours has incompatible type %.', existing_type; end if;
  select format_type(a.atttypid, a.atttypmod) into existing_type from pg_attribute a where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'sleep_quality' and not a.attisdropped;
  if existing_type is not null and existing_type <> 'text' and existing_type not like 'character varying%' then raise exception 'daily_logs.sleep_quality has incompatible type %.', existing_type; end if;
  select format_type(a.atttypid, a.atttypmod) into existing_type from pg_attribute a where a.attrelid = 'public.daily_logs'::regclass and a.attname = 'energy_level' and not a.attisdropped;
  if existing_type is not null and existing_type not in ('smallint', 'integer') then raise exception 'daily_logs.energy_level has incompatible type %.', existing_type; end if;

  if exists (select 1 from pg_attribute where attrelid = 'public.daily_logs'::regclass and attname = 'water_glasses' and not attisdropped) then
    execute 'select exists (select 1 from public.daily_logs where water_glasses < 0)' into invalid_values;
    if invalid_values then raise exception 'Existing water_glasses values below zero need review.'; end if;
  end if;
  if exists (select 1 from pg_attribute where attrelid = 'public.daily_logs'::regclass and attname = 'sleep_hours' and not attisdropped) then
    execute 'select exists (select 1 from public.daily_logs where sleep_hours < 0 or sleep_hours > 24)' into invalid_values;
    if invalid_values then raise exception 'Existing sleep_hours values outside 0 through 24 need review.'; end if;
  end if;
  if exists (select 1 from pg_attribute where attrelid = 'public.daily_logs'::regclass and attname = 'energy_level' and not attisdropped) then
    execute 'select exists (select 1 from public.daily_logs where energy_level < 1 or energy_level > 5)' into invalid_values;
    if invalid_values then raise exception 'Existing energy_level values outside 1 through 5 need review.'; end if;
  end if;
end $$;

alter table public.daily_logs
  add column if not exists journal text,
  add column if not exists water_glasses integer,
  add column if not exists sleep_hours numeric(4,1),
  add column if not exists sleep_quality text,
  add column if not exists energy_level integer;

-- Null means the user did not record hydration. Existing values are retained.
alter table public.daily_logs
  alter column water_glasses drop not null,
  alter column water_glasses drop default;

do $$
declare
  constraint_spec record;
  actual_definition text;
  normalized_definition text;
begin
  for constraint_spec in
    select * from (values
      ('daily_logs_home_water_nonnegative', 'water_glasses is null or water_glasses >= 0'),
      ('daily_logs_home_sleep_range', 'sleep_hours is null or sleep_hours between 0 and 24'),
      ('daily_logs_home_energy_range', 'energy_level is null or energy_level between 1 and 5')
    ) as expected(name, expression)
  loop
    select pg_get_constraintdef(c.oid)
      into actual_definition
    from pg_constraint c
    where c.conrelid = 'public.daily_logs'::regclass
      and c.conname = constraint_spec.name;

    if actual_definition is null then
      execute format(
        'alter table public.daily_logs add constraint %I check (%s) not valid',
        constraint_spec.name,
        constraint_spec.expression
      );
      select pg_get_constraintdef(c.oid)
        into actual_definition
      from pg_constraint c
      where c.conrelid = 'public.daily_logs'::regclass
        and c.conname = constraint_spec.name;
    end if;

    normalized_definition := lower(regexp_replace(
      replace(replace(actual_definition, '(', ''), ')', ''),
      '[[:space:]";]', '', 'g'
    ));
    normalized_definition := replace(normalized_definition, 'notvalid', '');
    normalized_definition := regexp_replace(
      normalized_definition,
      '::(numeric|integer|smallint|bigint|real|doubleprecision)',
      '',
      'g'
    );
    normalized_definition := replace(
      normalized_definition,
      'sleep_hoursbetween0and24',
      'sleep_hours>=0andsleep_hours<=24'
    );
    normalized_definition := replace(
      normalized_definition,
      'energy_levelbetween1and5',
      'energy_level>=1andenergy_level<=5'
    );

    if constraint_spec.name = 'daily_logs_home_water_nonnegative'
       and normalized_definition <> 'checkwater_glassesisnullorwater_glasses>=0' then
      raise exception 'Constraint % has a conflicting definition: %. Expected water_glasses IS NULL OR water_glasses >= 0.',
        constraint_spec.name, actual_definition;
    elsif constraint_spec.name = 'daily_logs_home_sleep_range'
       and normalized_definition <> 'checksleep_hoursisnullorsleep_hours>=0andsleep_hours<=24' then
      raise exception 'Constraint % has a conflicting definition: %. Expected sleep_hours IS NULL OR sleep_hours BETWEEN 0 AND 24.',
        constraint_spec.name, actual_definition;
    elsif constraint_spec.name = 'daily_logs_home_energy_range'
       and normalized_definition <> 'checkenergy_levelisnullorenergy_level>=1andenergy_level<=5' then
      raise exception 'Constraint % has a conflicting definition: %. Expected energy_level IS NULL OR energy_level BETWEEN 1 AND 5.',
        constraint_spec.name, actual_definition;
    end if;
  end loop;
end $$;

-- Abort rather than choose or delete rows when the required unique key is not safe.
do $$
declare
  equivalent_index_exists boolean;
begin
  select exists (
    select 1 from pg_index i
    where i.indrelid = 'public.daily_logs'::regclass
      and i.indisunique and i.indisvalid and i.indpred is null and i.indexprs is null
      and i.indnkeyatts = 2
      and (
        select array_agg(a.attname::text order by k.ordinality)
        from unnest(i.indkey) with ordinality as k(attnum, ordinality)
        join pg_attribute a on a.attrelid = i.indrelid and a.attnum = k.attnum
        where k.ordinality <= i.indnkeyatts
      ) = array['user_id', 'log_date']::text[]
  ) into equivalent_index_exists;

  if not equivalent_index_exists then
    if to_regclass('public.daily_logs_user_date_uidx') is not null then
      raise exception 'Index name public.daily_logs_user_date_uidx is already used by a different index. Inspect it manually.';
    end if;
    execute 'create unique index daily_logs_user_date_uidx on public.daily_logs (user_id, log_date)';
  end if;
end $$;

-- Existing policies are preserved. A restrictive owner guard prevents legacy
-- permissive policies from exposing another user's daily health rows.
alter table public.daily_logs enable row level security;

do $$
declare
  policy_row record;
  owner_qual constant text := 'auth.uid()=user_id';
  normalized_qual text;
  normalized_check text;
begin
  for policy_row in
    select policyname, permissive, cmd, roles, qual, with_check
    from pg_policies
    where schemaname = 'public' and tablename = 'daily_logs'
      and policyname in ('daily_logs_home_owner_access', 'daily_logs_home_owner_guard')
  loop
    normalized_qual := lower(regexp_replace(replace(replace(coalesce(policy_row.qual, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g'));
    normalized_check := lower(regexp_replace(replace(replace(coalesce(policy_row.with_check, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g'));
    if normalized_qual <> owner_qual or normalized_check <> owner_qual then
      raise exception 'Existing policy % has a conflicting definition. Review pg_policies before applying this migration.', policy_row.policyname;
    end if;
    if policy_row.cmd <> 'ALL' then
      raise exception 'Existing policy % has a conflicting command scope. Review pg_policies before applying this migration.', policy_row.policyname;
    end if;
    if policy_row.policyname = 'daily_logs_home_owner_access' and (policy_row.permissive <> 'PERMISSIVE' or not (policy_row.roles @> array['authenticated']::name[])) then
      raise exception 'Existing policy daily_logs_home_owner_access has conflicting role or mode settings.';
    end if;
    if policy_row.policyname = 'daily_logs_home_owner_guard' and (policy_row.permissive <> 'RESTRICTIVE' or not (policy_row.roles @> array['public']::name[])) then
      raise exception 'Existing policy daily_logs_home_owner_guard has conflicting role or mode settings.';
    end if;
  end loop;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'daily_logs'
      and permissive = 'PERMISSIVE' and cmd = 'ALL'
      and roles @> array['authenticated']::name[]
      and lower(regexp_replace(replace(replace(coalesce(qual, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_qual
      and lower(regexp_replace(replace(replace(coalesce(with_check, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_qual
  ) then
    create policy daily_logs_home_owner_access on public.daily_logs
      as permissive for all to authenticated
      using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'daily_logs'
      and permissive = 'RESTRICTIVE' and cmd = 'ALL'
      and roles @> array['public']::name[]
      and lower(regexp_replace(replace(replace(coalesce(qual, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_qual
      and lower(regexp_replace(replace(replace(coalesce(with_check, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_qual
  ) then
    create policy daily_logs_home_owner_guard on public.daily_logs
      as restrictive for all to public
      using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
end $$;

revoke delete on table public.daily_logs from authenticated, public;
grant select, insert, update on table public.daily_logs to authenticated;

-- Grant sequence access only to sequences owned by daily_logs columns, if any.
do $$
declare
  sequence_name regclass;
begin
  for sequence_name in
    select seq.oid::regclass
    from pg_class seq
    join pg_depend dep on dep.objid = seq.oid
    where seq.relkind = 'S' and dep.refobjid = 'public.daily_logs'::regclass
      and dep.deptype in ('a', 'i')
  loop
    execute format('grant usage, select on sequence %s to authenticated', sequence_name);
  end loop;
end $$;

commit;
