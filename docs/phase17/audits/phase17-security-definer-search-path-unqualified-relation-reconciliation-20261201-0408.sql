-- Phase 17 read-only SECURITY DEFINER search-path reconciliation.
-- Executed against Supabase project honsqapwikfghoubwhcf on 2026-12-01 04:08 Africa/Lagos.
-- Query 3 is a lexical candidate scan of function source, not a SQL parser or exploit test.
-- No writes, DDL, temporary objects, privilege changes, or policy changes are performed.

SELECT
  count(*) AS security_definer_functions,
  count(*) FILTER (WHERE has_function_privilege('anon', p.oid, 'EXECUTE')) AS anon_executable,
  count(*) FILTER (WHERE has_function_privilege('authenticated', p.oid, 'EXECUTE')) AS authenticated_executable,
  count(*) FILTER (WHERE EXISTS (
    SELECT 1 FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) x
    WHERE x = 'search_path=public'
  )) AS search_path_public,
  count(*) FILTER (WHERE EXISTS (
    SELECT 1 FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) x
    WHERE x = 'search_path=""'
  )) AS search_path_empty,
  count(*) FILTER (WHERE EXISTS (
    SELECT 1 FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) x
    WHERE x = 'search_path=pg_catalog'
  )) AS search_path_pg_catalog,
  max(array_to_string(p.proconfig, ' | ')) FILTER (WHERE p.proname = 'ie_record_analytics') AS ie_record_analytics_config
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prosecdef;

SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  COALESCE(array_to_string(p.proconfig, ' | '), '(none)') AS function_config,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prosecdef
ORDER BY p.proname, pg_get_function_identity_arguments(p.oid);

WITH sd AS (
  SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS identity_arguments,
         p.proconfig, pg_get_functiondef(p.oid) AS definition
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.prosecdef
    AND EXISTS (
      SELECT 1 FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) x
      WHERE x = 'search_path=public'
    )
),
tokens AS (
  SELECT sd.proname, sd.identity_arguments,
         lower(trim(both '"' FROM m[2])) AS candidate_name
  FROM sd
  CROSS JOIN LATERAL regexp_matches(
    sd.definition,
    '\m(FROM|JOIN|UPDATE|INTO)\s+(?:ONLY\s+)?("?[\\w$]+"?)',
    'gi'
  ) AS m
),
matched AS (
  SELECT t.proname, t.identity_arguments, c.relname
  FROM tokens t
  JOIN pg_class c ON c.relname = t.candidate_name
  JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'public'
  WHERE c.relkind IN ('r','p','v','m','f')
)
SELECT proname, identity_arguments,
       count(DISTINCT relname) AS matched_public_relations,
       array_agg(DISTINCT relname ORDER BY relname) AS relation_candidates
FROM matched
GROUP BY proname, identity_arguments
ORDER BY proname;

SELECT
  current_database() AS database_name,
  has_database_privilege('anon', current_database(), 'TEMP') AS anon_can_create_temp,
  has_database_privilege('authenticated', current_database(), 'TEMP') AS authenticated_can_create_temp,
  has_schema_privilege('anon', 'public', 'CREATE') AS anon_can_create_public_objects,
  has_schema_privilege('authenticated', 'public', 'CREATE') AS authenticated_can_create_public_objects,
  has_schema_privilege('anon', 'public', 'USAGE') AS anon_public_usage,
  has_schema_privilege('authenticated', 'public', 'USAGE') AS authenticated_public_usage,
  (SELECT nspacl::text FROM pg_namespace WHERE nspname = 'public') AS public_schema_acl;

SELECT
  count(*) AS ie_table_count,
  count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled_count,
  count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled_count,
  count(*) FILTER (WHERE c.relname = 'ie_reminder_delivery_logs' AND NOT EXISTS (
    SELECT 1 FROM pg_policy pol WHERE pol.polrelid = c.oid
  )) AS rls_enabled_no_policy_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r','p')
  AND c.relname LIKE 'ie\_%' ESCAPE '\';
