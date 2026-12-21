-- READ ONLY: inspect LunaCycle Home table shapes, policies, grants, and data anomalies.
-- Run in Supabase SQL Editor. This script uses SELECTs and RAISE NOTICE only.

-- 1. Presence and column definitions for the three Home tables.
select
  expected.table_name,
  to_regclass(expected.table_name) is not null as exists_in_public,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as rls_forced
from (values
  ('public.period_logs'),
  ('public.daily_logs'),
  ('public.cycle_settings')
) as expected(table_name)
left join pg_class c on c.oid = to_regclass(expected.table_name)
order by expected.table_name;

select table_name, column_name, data_type, udt_schema, udt_name,
       is_nullable, column_default
from information_schema.columns
where table_schema = 'public'
  and table_name in ('period_logs', 'daily_logs', 'cycle_settings')
order by table_name, ordinal_position;

-- 2. Period row checks. Counts only; no user IDs or health values are printed.
do $$
declare
  relation_oid regclass := to_regclass('public.period_logs');
  null_key_count bigint;
  orphan_count bigint;
  reversed_count bigint;
  infinite_count bigint;
  has_user_id boolean;
  has_start_date boolean;
  has_end_date boolean;
  start_type text;
  end_type text;
begin
  if relation_oid is null then
    raise notice 'period_logs: public.period_logs is absent.';
    return;
  end if;

  select exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'period_logs' and column_name = 'user_id'),
         exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'period_logs' and column_name = 'start_date'),
         exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'period_logs' and column_name = 'end_date')
  into has_user_id, has_start_date, has_end_date;

  if not (has_user_id and has_start_date and has_end_date) then
    raise notice 'period_logs: row checks skipped because one or more expected columns (user_id, start_date, end_date) are absent.';
    return;
  end if;

  execute 'select count(*) from public.period_logs where user_id is null or start_date is null'
    into null_key_count;
  execute 'select count(*) from public.period_logs p left join auth.users u on u.id::text = p.user_id::text where p.user_id is not null and u.id is null'
    into orphan_count;
  select udt_name into start_type from information_schema.columns where table_schema = 'public' and table_name = 'period_logs' and column_name = 'start_date';
  select udt_name into end_type from information_schema.columns where table_schema = 'public' and table_name = 'period_logs' and column_name = 'end_date';
  if start_type = 'date' and end_type = 'date' then
    execute 'select count(*) from public.period_logs where end_date is not null and end_date < start_date'
      into reversed_count;
    execute 'select count(*) from public.period_logs where not isfinite(start_date) or (end_date is not null and not isfinite(end_date))'
      into infinite_count;
  else
    reversed_count := null;
    infinite_count := null;
    raise notice 'period_logs reversed/infinite date checks skipped because start_date/end_date are not both date columns (types: %, %).', start_type, end_type;
  end if;

  raise notice 'period_logs counts: null user_id/start_date=%, orphan user_id=%, end_date before start_date=%, infinite dates=%',
    null_key_count, orphan_count, reversed_count, infinite_count;
end $$;

-- 3. daily_logs duplicate (user_id, log_date) groups and their excess rows.
do $$
declare
  relation_oid regclass := to_regclass('public.daily_logs');
  duplicate_groups bigint;
  duplicate_excess_rows bigint;
  has_user_id boolean;
  has_log_date boolean;
begin
  if relation_oid is null then
    raise notice 'daily_logs: public.daily_logs is absent.';
    return;
  end if;
  select exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'daily_logs' and column_name = 'user_id'),
         exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'daily_logs' and column_name = 'log_date')
  into has_user_id, has_log_date;
  if not (has_user_id and has_log_date) then
    raise notice 'daily_logs duplicate check skipped: user_id or log_date is absent.';
    return;
  end if;
  execute 'select count(*), coalesce(sum(row_count - 1), 0) from (select count(*) as row_count from public.daily_logs group by user_id, log_date having count(*) > 1) d'
    into duplicate_groups, duplicate_excess_rows;
  raise notice 'daily_logs duplicate (user_id, log_date) groups=%, excess rows=%', duplicate_groups, duplicate_excess_rows;
end $$;

-- 4. cycle_settings duplicate user rows.
do $$
declare
  relation_oid regclass := to_regclass('public.cycle_settings');
  duplicate_groups bigint;
  duplicate_excess_rows bigint;
  has_user_id boolean;
begin
  if relation_oid is null then
    raise notice 'cycle_settings: public.cycle_settings is absent.';
    return;
  end if;
  select exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'cycle_settings' and column_name = 'user_id')
  into has_user_id;
  if not has_user_id then
    raise notice 'cycle_settings duplicate check skipped: user_id is absent.';
    return;
  end if;
  execute 'select count(*), coalesce(sum(row_count - 1), 0) from (select count(*) as row_count from public.cycle_settings group by user_id having count(*) > 1) d'
    into duplicate_groups, duplicate_excess_rows;
  raise notice 'cycle_settings duplicate user_id groups=%, excess rows=%', duplicate_groups, duplicate_excess_rows;
end $$;

-- 5. All current policies plus restrictive policies that apply to authenticated.
select schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check,
       (permissive = 'RESTRICTIVE'
        and (roles @> array['authenticated']::name[] or roles @> array['public']::name[]))
         as restrictive_policy_applies_to_authenticated
from pg_policies
where schemaname = 'public'
  and tablename in ('period_logs', 'daily_logs', 'cycle_settings')
order by tablename, policyname;

-- 6. Constraints and their current definitions/validation state.
select c.conrelid::regclass as table_name, c.conname, c.contype, c.convalidated,
       pg_get_constraintdef(c.oid) as definition
from pg_constraint c
join pg_class t on t.oid = c.conrelid
join pg_namespace n on n.oid = t.relnamespace
where n.nspname = 'public'
  and t.relname in ('period_logs', 'daily_logs', 'cycle_settings')
order by t.relname, c.conname;

-- 7. Table privileges granted to the authenticated role.
select c.relname as table_name,
       has_table_privilege('authenticated', c.oid, 'SELECT') as can_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') as can_insert,
       has_table_privilege('authenticated', c.oid, 'UPDATE') as can_update,
       has_table_privilege('authenticated', c.oid, 'DELETE') as can_delete
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind in ('r', 'p')
  and c.relname in ('period_logs', 'daily_logs', 'cycle_settings')
order by c.relname;

-- 8. Index definitions, including unique indexes relevant to daily and settings rows.
select tablename, indexname, indexdef
from pg_indexes
where schemaname = 'public'
  and tablename in ('period_logs', 'daily_logs', 'cycle_settings')
order by tablename, indexname;

-- 9. Explicit symptoms type check (also present in the columns result above).
select table_name, column_name, data_type, udt_schema, udt_name, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'daily_logs'
  and column_name = 'symptoms';
