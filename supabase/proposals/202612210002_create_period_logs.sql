-- Create or validate the period_logs shape required by the LunaCycle Home queries.
-- This migration does not copy, delete, or rewrite period data.
begin;

do $$
declare
  relation_oid regclass;
  user_id_attnum smallint;
  auth_users_id_attnum smallint;
  user_fk_count integer;
  user_fk_valid boolean;
  user_fk_validated boolean;
  existing_user_fk_definition text;
  foreign_key_row record;
  existing_type text;
  existing_constraint_definition text;
  normalized_constraint_definition text;
begin
  relation_oid := to_regclass('public.period_logs');

  if relation_oid is null then
    if exists (
      select 1 from information_schema.tables
      where table_name = 'period_logs' and table_schema <> 'public'
    ) then
      raise exception 'A period_logs table exists outside public. Inspect it before creating public.period_logs.';
    end if;

    create table public.period_logs (
      user_id uuid not null references auth.users(id) on delete cascade,
      start_date date not null,
      end_date date,
      constraint period_logs_end_not_before_start check (end_date is null or end_date >= start_date)
    );
    relation_oid := 'public.period_logs'::regclass;
  end if;

  select format_type(a.atttypid, a.atttypmod), a.attnum
  into existing_type, user_id_attnum
  from pg_attribute a
  where a.attrelid = relation_oid and a.attname = 'user_id' and not a.attisdropped;
  if existing_type is distinct from 'uuid' then
    raise exception 'public.period_logs.user_id must be uuid; found %.', coalesce(existing_type, 'missing column');
  end if;

  select format_type(a.atttypid, a.atttypmod)
  into existing_type
  from pg_attribute a
  where a.attrelid = relation_oid and a.attname = 'start_date' and not a.attisdropped;
  if existing_type is distinct from 'date' then
    raise exception 'public.period_logs.start_date must be date; found %.', coalesce(existing_type, 'missing column');
  end if;

  select format_type(a.atttypid, a.atttypmod)
  into existing_type
  from pg_attribute a
  where a.attrelid = relation_oid and a.attname = 'end_date' and not a.attisdropped;
  if existing_type is distinct from 'date' then
    raise exception 'public.period_logs.end_date must be date; found %.', coalesce(existing_type, 'missing column');
  end if;

  if exists (select 1 from public.period_logs where user_id is null or start_date is null) then
    raise exception 'public.period_logs contains a null user_id or start_date. Review existing rows before applying this migration.';
  end if;
  if exists (select 1 from public.period_logs where end_date is not null and end_date < start_date) then
    raise exception 'public.period_logs contains an end_date before start_date. Review existing rows before applying this migration.';
  end if;
  if exists (
    select 1 from public.period_logs
    where not isfinite(start_date) or (end_date is not null and not isfinite(end_date))
  ) then
    raise exception 'public.period_logs contains infinity or -infinity dates. Review existing rows before applying this migration.';
  end if;

  alter table public.period_logs alter column user_id set not null;
  alter table public.period_logs alter column start_date set not null;

  select a.attnum
  into auth_users_id_attnum
  from pg_attribute a
  where a.attrelid = 'auth.users'::regclass
    and a.attname = 'id'
    and not a.attisdropped;

  select count(*),
    coalesce(bool_and(
      c.conkey = array[user_id_attnum]::smallint[]
      and c.confrelid = 'auth.users'::regclass
      and c.confkey = array[auth_users_id_attnum]::smallint[]
      and c.confdeltype = 'c'
    ), false),
    coalesce(bool_and(c.convalidated), false)
  into user_fk_count, user_fk_valid, user_fk_validated
  from pg_constraint c
  where c.conrelid = relation_oid
    and c.contype = 'f'
    and user_id_attnum = any(c.conkey);

  if user_fk_count > 0 and not user_fk_valid then
    select pg_get_constraintdef(c.oid)
    into existing_user_fk_definition
    from pg_constraint c
    where c.conrelid = relation_oid
      and c.contype = 'f'
      and user_id_attnum = any(c.conkey)
      and not (
        c.conkey = array[user_id_attnum]::smallint[]
        and c.confrelid = 'auth.users'::regclass
        and c.confkey = array[auth_users_id_attnum]::smallint[]
        and c.confdeltype = 'c'
      )
    limit 1;
    raise exception 'Existing public.period_logs user_id foreign key conflicts with the required REFERENCES auth.users(id) ON DELETE CASCADE: %.',
      existing_user_fk_definition;
  elsif user_fk_count = 0 then
    if exists (
      select 1 from public.period_logs p
      left join auth.users u on u.id = p.user_id
      where u.id is null
    ) then
      raise exception 'public.period_logs contains user_id values without a matching auth.users row; review them before adding the foreign key.';
    end if;
    alter table public.period_logs
      add constraint period_logs_user_id_auth_fkey
      foreign key (user_id) references auth.users(id) on delete cascade;
  elsif not user_fk_validated then
    for foreign_key_row in
      select c.conname
      from pg_constraint c
      where c.conrelid = relation_oid
        and c.contype = 'f'
        and c.conkey = array[user_id_attnum]::smallint[]
        and c.confrelid = 'auth.users'::regclass
        and c.confkey = array[auth_users_id_attnum]::smallint[]
        and c.confdeltype = 'c'
        and not c.convalidated
    loop
      begin
        execute format(
          'alter table public.period_logs validate constraint %I',
          foreign_key_row.conname
        );
      exception when others then
        raise exception 'Could not validate existing public.period_logs user_id foreign key %: %',
          foreign_key_row.conname, sqlerrm;
      end;
    end loop;
  end if;

  select pg_get_constraintdef(c.oid)
  into existing_constraint_definition
  from pg_constraint c
  where c.conrelid = relation_oid and c.conname = 'period_logs_end_not_before_start';

  if existing_constraint_definition is null then
    alter table public.period_logs
      add constraint period_logs_end_not_before_start
      check (end_date is null or end_date >= start_date) not valid;
  else
    normalized_constraint_definition := lower(regexp_replace(
      replace(replace(existing_constraint_definition, '(', ''), ')', ''),
      '[[:space:]";]', '', 'g'
    ));
    if normalized_constraint_definition <> 'checkend_dateisnullorend_date>=start_date' then
      raise exception 'Constraint period_logs_end_not_before_start has a conflicting definition: %. Inspect it manually.', existing_constraint_definition;
    end if;
  end if;
end $$;

do $$
declare
  equivalent_index_exists boolean;
begin
  select exists (
    select 1 from pg_index i
    where i.indrelid = 'public.period_logs'::regclass
      and i.indisvalid and i.indpred is null and i.indexprs is null
      and i.indnkeyatts = 2
      and (
        select array_agg(a.attname::text order by k.ordinality)
        from unnest(i.indkey) with ordinality as k(attnum, ordinality)
        join pg_attribute a on a.attrelid = i.indrelid and a.attnum = k.attnum
        where k.ordinality <= i.indnkeyatts
      ) = array['user_id', 'start_date']::text[]
  ) into equivalent_index_exists;

  if not equivalent_index_exists then
    if to_regclass('public.period_logs_user_start_date_idx') is not null then
      raise exception 'Index name public.period_logs_user_start_date_idx is already used by a different index. Inspect it manually.';
    end if;
    execute 'create index period_logs_user_start_date_idx on public.period_logs (user_id, start_date desc)';
  end if;
end $$;

alter table public.period_logs enable row level security;

-- Keep existing policies. A restrictive owner guard prevents a legacy permissive
-- policy from exposing or allowing changes to another user's rows.
do $$
declare
  owner_expression constant text := 'auth.uid()=user_id';
  policy_row record;
  expected_permissive text;
  expected_command text;
  expected_roles name[];
  expected_qual text;
  expected_check text;
  normalized_qual text;
  normalized_check text;
begin
  -- If a policy name is already taken, require its command, roles and predicates
  -- to match exactly; never silently reuse a conflicting policy.
  for policy_row in
    select policyname, permissive, cmd, roles, qual, with_check
    from pg_policies
    where schemaname = 'public' and tablename = 'period_logs'
      and policyname in (
        'period_logs_home_owner_select',
        'period_logs_home_owner_insert',
        'period_logs_home_owner_update',
        'period_logs_home_owner_delete',
        'period_logs_home_owner_guard'
      )
  loop
    expected_permissive := case when policy_row.policyname = 'period_logs_home_owner_guard' then 'RESTRICTIVE' else 'PERMISSIVE' end;
    expected_command := case
      when policy_row.policyname = 'period_logs_home_owner_select' then 'SELECT'
      when policy_row.policyname = 'period_logs_home_owner_insert' then 'INSERT'
      when policy_row.policyname = 'period_logs_home_owner_update' then 'UPDATE'
      when policy_row.policyname = 'period_logs_home_owner_delete' then 'DELETE'
      else 'ALL'
    end;
    expected_roles := case when policy_row.policyname = 'period_logs_home_owner_guard'
      then array['public']::name[] else array['authenticated']::name[] end;
    expected_qual := case
      when policy_row.policyname in ('period_logs_home_owner_select', 'period_logs_home_owner_update', 'period_logs_home_owner_delete', 'period_logs_home_owner_guard') then owner_expression
      else null
    end;
    expected_check := case
      when policy_row.policyname in ('period_logs_home_owner_insert', 'period_logs_home_owner_update', 'period_logs_home_owner_guard') then owner_expression
      else null
    end;
    normalized_qual := case when policy_row.qual is null then null else lower(regexp_replace(replace(replace(policy_row.qual, '(', ''), ')', ''), '[[:space:]";]', '', 'g')) end;
    normalized_check := case when policy_row.with_check is null then null else lower(regexp_replace(replace(replace(policy_row.with_check, '(', ''), ')', ''), '[[:space:]";]', '', 'g')) end;

    if policy_row.permissive is distinct from expected_permissive
      or policy_row.cmd is distinct from expected_command
      or policy_row.roles is distinct from expected_roles
      or normalized_qual is distinct from expected_qual
      or normalized_check is distinct from expected_check then
      raise exception 'Existing policy % has a conflicting definition or role. Inspect pg_policies before applying this migration.', policy_row.policyname;
    end if;
  end loop;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'period_logs'
      and permissive = 'PERMISSIVE' and cmd in ('SELECT', 'ALL')
      and roles @> array['authenticated']::name[]
      and lower(regexp_replace(replace(replace(coalesce(qual, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_expression
  ) then
    create policy period_logs_home_owner_select on public.period_logs
      as permissive for select to authenticated using (auth.uid() = user_id);
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'period_logs'
      and permissive = 'RESTRICTIVE' and cmd = 'ALL'
      and roles @> array['public']::name[]
      and lower(regexp_replace(replace(replace(coalesce(qual, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_expression
      and lower(regexp_replace(replace(replace(coalesce(with_check, ''), '(', ''), ')', ''), '[[:space:]";]', '', 'g')) = owner_expression
  ) then
    create policy period_logs_home_owner_guard on public.period_logs
      as restrictive for all to public
      using (auth.uid() = user_id) with check (auth.uid() = user_id);
  end if;
end $$;

revoke all on table public.period_logs from public, anon, authenticated;
grant select on table public.period_logs to authenticated;

notify pgrst, 'reload schema';

commit;
