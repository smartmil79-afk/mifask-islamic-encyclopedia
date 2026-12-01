-- Phase 17: read-only audit of public-schema default ACLs and IE table RLS alignment.
-- This audit performs SELECT only. It does not alter grants, policies, RLS, functions or data.

-- 1. Public-schema default privileges by object owner and object type.
SELECT n.nspname AS schema_name,
       CASE d.defaclobjtype
         WHEN 'r' THEN 'tables'
         WHEN 'S' THEN 'sequences'
         WHEN 'f' THEN 'functions'
         ELSE d.defaclobjtype::text
       END AS object_type,
       d.defaclrole::regrole::text AS owner_role,
       d.defaclacl::text AS default_acl
FROM pg_default_acl d
JOIN pg_namespace n ON n.oid = d.defaclnamespace
WHERE n.nspname = 'public'
ORDER BY object_type, owner_role;

-- 2. RLS and ownership coverage for all public IE tables.
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled,
       count(*) FILTER (WHERE c.relforcerowsecurity) AS force_rls_enabled,
       count(DISTINCT c.relowner) AS distinct_table_owners
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND left(c.relname, 3) = 'ie_';

-- 3. Actual ACL privilege coverage for anon and authenticated on IE tables.
WITH ie_tables AS (
  SELECT c.oid, c.relname, c.relowner
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relkind = 'r'
    AND left(c.relname, 3) = 'ie_'
),
expanded AS (
  SELECT t.relname,
         CASE WHEN x.grantee = 0 THEN 'PUBLIC'
              ELSE x.grantee::regrole::text END AS grantee,
         x.privilege_type
  FROM ie_tables t
  CROSS JOIN LATERAL aclexplode(
    coalesce((SELECT c.relacl FROM pg_class c WHERE c.oid = t.oid),
             acldefault('r', t.relowner))
  ) x
)
SELECT grantee,
       privilege_type,
       count(DISTINCT relname) AS table_count
FROM expanded
WHERE grantee IN ('anon', 'authenticated', 'PUBLIC')
GROUP BY grantee, privilege_type
ORDER BY grantee, privilege_type;

-- 4. Per-table effective table privileges, with RLS status shown separately.
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       has_table_privilege('anon', c.oid, 'SELECT') AS anon_select,
       has_table_privilege('anon', c.oid, 'INSERT') AS anon_insert,
       has_table_privilege('anon', c.oid, 'UPDATE') AS anon_update,
       has_table_privilege('anon', c.oid, 'DELETE') AS anon_delete,
       has_table_privilege('anon', c.oid, 'TRUNCATE') AS anon_truncate,
       has_table_privilege('anon', c.oid, 'MAINTAIN') AS anon_maintain,
       has_table_privilege('authenticated', c.oid, 'SELECT') AS auth_select,
       has_table_privilege('authenticated', c.oid, 'INSERT') AS auth_insert,
       has_table_privilege('authenticated', c.oid, 'UPDATE') AS auth_update,
       has_table_privilege('authenticated', c.oid, 'DELETE') AS auth_delete,
       has_table_privilege('authenticated', c.oid, 'TRUNCATE') AS auth_truncate,
       has_table_privilege('authenticated', c.oid, 'MAINTAIN') AS auth_maintain
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND left(c.relname, 3) = 'ie_'
ORDER BY c.relname;

-- 5. Per-operation RLS write-policy coverage; PUBLIC policies apply to both API roles.
SELECT tablename,
       bool_or(cmd IN ('INSERT','ALL')
         AND (roles @> ARRAY['anon']::name[] OR roles @> ARRAY['public']::name[])) AS anon_insert_policy,
       bool_or(cmd IN ('UPDATE','ALL')
         AND (roles @> ARRAY['anon']::name[] OR roles @> ARRAY['public']::name[])) AS anon_update_policy,
       bool_or(cmd IN ('DELETE','ALL')
         AND (roles @> ARRAY['anon']::name[] OR roles @> ARRAY['public']::name[])) AS anon_delete_policy,
       bool_or(cmd IN ('INSERT','ALL')
         AND (roles @> ARRAY['authenticated']::name[] OR roles @> ARRAY['public']::name[])) AS auth_insert_policy,
       bool_or(cmd IN ('UPDATE','ALL')
         AND (roles @> ARRAY['authenticated']::name[] OR roles @> ARRAY['public']::name[])) AS auth_update_policy,
       bool_or(cmd IN ('DELETE','ALL')
         AND (roles @> ARRAY['authenticated']::name[] OR roles @> ARRAY['public']::name[])) AS auth_delete_policy
FROM pg_policies
WHERE schemaname = 'public'
  AND left(tablename, 3) = 'ie_'
GROUP BY tablename
ORDER BY tablename;

-- 6. Exact policies on the editorial and public-signup boundary tables.
SELECT tablename, policyname, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('ie_admins','ie_articles','ie_article_revisions','ie_reminder_subscribers')
ORDER BY tablename, policyname;

-- 7. Relevant IE security-definer functions and their execution grants.
SELECT p.proname,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       p.prosecdef AS security_definer,
       p.proconfig AS function_settings,
       pg_get_userbyid(p.proowner) AS owner,
       coalesce(p.proacl::text, '(default ACL)') AS function_acl,
       has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
       has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role_execute,
       left(pg_get_functiondef(p.oid), 3000) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'ie_bootstrap_first_admin',
    'ie_record_analytics',
    'ie_articles_verification_guard',
    'ie_search_published_articles'
  )
ORDER BY p.proname;

-- 8. Editorial account, article and revision state at audit time.
SELECT
  (SELECT count(*) FROM public.ie_admins WHERE active) AS active_editorial_accounts,
  (SELECT count(*) FROM public.ie_admins WHERE active AND role = 'reviewer') AS active_reviewers,
  (SELECT count(*) FROM public.ie_articles) AS articles,
  (SELECT count(*) FROM public.ie_articles WHERE status = 'published' AND verification_status = 'unverified') AS published_unverified,
  (SELECT count(*) FROM public.ie_articles WHERE status = 'review' AND verification_status = 'unverified') AS review_unverified,
  (SELECT count(*) FROM public.ie_articles WHERE verification_status = 'verified') AS verified_articles,
  (SELECT count(*) FROM public.ie_article_revisions) AS revisions,
  (SELECT count(*) FROM public.ie_article_revisions
     WHERE jsonb_typeof(snapshot->'source_links') = 'array') AS revisions_with_source_link_snapshots;

-- 9. Public reminder signup policy and its table constraints.
SELECT p.policyname, p.roles, p.cmd, p.qual, p.with_check,
       con.conname, pg_get_constraintdef(con.oid) AS constraint_definition
FROM pg_policies p
LEFT JOIN pg_constraint con
  ON con.conrelid = 'public.ie_reminder_subscribers'::regclass
WHERE p.schemaname = 'public'
  AND p.tablename = 'ie_reminder_subscribers'
ORDER BY p.policyname, con.conname;
