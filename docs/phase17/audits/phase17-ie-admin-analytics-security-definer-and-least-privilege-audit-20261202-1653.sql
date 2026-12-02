-- Phase 17 read-only audit: IE CMS admin and aggregate analytics security boundary.
-- Schema-first review was completed before the least-privilege migration.
-- This file contains SELECT statements only. It does not alter data, grants, policies or RLS.

-- 1. Public IE table RLS inventory.
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class AS c
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname LIKE 'ie_%'
  AND c.relkind = 'r'
ORDER BY c.relname;

-- 2. SECURITY DEFINER functions in the IE namespace.
SELECT p.oid::regprocedure AS signature,
       p.prosecdef AS security_definer,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig AS function_settings,
       p.proacl::text AS acl,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname LIKE 'ie_%'
  AND p.prosecdef
ORDER BY p.proname;

-- 3. Exact RPC grants and hardening settings. Function ACLs are intentionally unchanged.
SELECT p.proname,
       p.prosecdef,
       pg_get_userbyid(p.proowner) AS owner,
       p.proconfig,
       p.proacl::text AS acl,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute
FROM pg_proc AS p
JOIN pg_namespace AS n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('ie_bootstrap_first_admin', 'ie_record_analytics')
ORDER BY p.proname;

-- 4. Admin registry state (no user identifiers are selected).
SELECT role, active, count(*) AS accounts
FROM public.ie_admins
GROUP BY role, active
ORDER BY role, active;

-- 5. Admin registry RLS policies.
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'ie_admins'
ORDER BY policyname;

-- 6. Effective table privileges after the least-privilege migration.
SELECT c.relname AS table_name,
       r.rolname AS grantee,
       has_table_privilege(r.rolname, c.oid, 'SELECT') AS can_select,
       has_table_privilege(r.rolname, c.oid, 'INSERT') AS can_insert,
       has_table_privilege(r.rolname, c.oid, 'UPDATE') AS can_update,
       has_table_privilege(r.rolname, c.oid, 'DELETE') AS can_delete,
       has_table_privilege(r.rolname, c.oid, 'TRUNCATE') AS can_truncate
FROM pg_class AS c
JOIN pg_namespace AS n ON n.oid = c.relnamespace
CROSS JOIN pg_roles AS r
WHERE n.nspname = 'public'
  AND c.relname IN ('ie_admins', 'ie_analytics_daily')
  AND r.rolname IN ('anon', 'authenticated', 'service_role')
ORDER BY c.relname, r.rolname;

-- 7. Aggregate analytics RLS policy.
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'ie_analytics_daily'
ORDER BY policyname;

-- 8. Aggregate analytics data inventory.
SELECT count(*) AS analytics_rows,
       coalesce(sum(event_count), 0) AS total_events,
       count(*) FILTER (WHERE event_type = 'search') AS search_buckets,
       count(*) FILTER (WHERE event_type = 'article_view') AS article_view_buckets
FROM public.ie_analytics_daily;

-- 9. Analytics constraints.
SELECT c.relname AS table_name,
       con.conname AS constraint_name,
       con.contype AS constraint_type,
       pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint AS con
JOIN pg_class AS c ON c.oid = con.conrelid
JOIN pg_namespace AS n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname = 'ie_analytics_daily'
ORDER BY con.conname;

-- 10. Triggers on the two target tables.
SELECT event_object_table, trigger_name, action_timing,
       event_manipulation, action_statement
FROM information_schema.triggers
WHERE trigger_schema = 'public'
  AND event_object_table IN ('ie_admins', 'ie_analytics_daily')
ORDER BY event_object_table, trigger_name;
