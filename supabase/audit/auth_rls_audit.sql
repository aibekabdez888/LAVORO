-- Read-only audit. Run in the intended Supabase project before enabling account deletion.
-- Reports public relations, RLS state, owner columns, grants, and policy predicates.
select
  n.nspname as schema_name,
  c.relname as table_name,
  c.relkind as relation_kind,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as force_rls,
  c.reloptions as relation_options,
  exists (
    select 1 from information_schema.columns col
    where col.table_schema = n.nspname and col.table_name = c.relname and col.column_name = 'user_id'
  ) as has_user_id,
  coalesce((
    select jsonb_agg(jsonb_build_object(
      'name', p.policyname, 'command', p.cmd, 'roles', p.roles,
      'using', p.qual, 'with_check', p.with_check
    ) order by p.policyname)
    from pg_catalog.pg_policies p
    where p.schemaname = n.nspname and p.tablename = c.relname
  ), '[]'::jsonb) as policies
from pg_catalog.pg_class c
join pg_catalog.pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm')
order by c.relname;

-- Shows user_id foreign keys and their delete behavior. Orphan-prone tables are a blocker for safe account deletion.
select
  src.relname as table_name,
  con.conname as constraint_name,
  pg_catalog.pg_get_constraintdef(con.oid) as definition
from pg_catalog.pg_constraint con
join pg_catalog.pg_class src on src.oid = con.conrelid
join pg_catalog.pg_namespace n on n.oid = src.relnamespace
where n.nspname = 'public'
  and con.contype = 'f'
  and (pg_catalog.pg_get_constraintdef(con.oid) ilike '%user_id%' or pg_catalog.pg_get_constraintdef(con.oid) ilike '%auth.users%')
order by src.relname, con.conname;

-- Direct API grants can expose tables and views independently of application UI checks.
select table_name, grantee, privilege_type, is_grantable
from information_schema.role_table_grants
where table_schema = 'public'
  and grantee in ('anon', 'authenticated')
order by table_name, grantee, privilege_type;

-- Review exposed RPCs for SECURITY DEFINER and a pinned search_path.
select
  n.nspname as schema_name,
  p.proname as function_name,
  pg_catalog.pg_get_function_identity_arguments(p.oid) as arguments,
  p.prosecdef as security_definer,
  p.proconfig as function_settings,
  p.proacl as privileges
from pg_catalog.pg_proc p
join pg_catalog.pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.prokind in ('f', 'p')
order by p.proname, arguments;
