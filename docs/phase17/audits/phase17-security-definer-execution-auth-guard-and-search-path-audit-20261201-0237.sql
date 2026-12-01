SELECT
  count(*) AS security_definer_functions,
  count(*) FILTER (WHERE has_function_privilege('anon', p.oid, 'EXECUTE')) AS anon_executable,
  count(*) FILTER (WHERE has_function_privilege('authenticated', p.oid, 'EXECUTE')) AS authenticated_executable,
  count(*) FILTER (
    WHERE p.proconfig IS NULL
       OR NOT EXISTS (SELECT 1 FROM unnest(p.proconfig) AS cfg WHERE cfg LIKE 'search_path=%')
  ) AS functions_without_function_level_search_path,
  jsonb_agg(jsonb_build_object(
    'name', p.proname,
    'identity_arguments', pg_get_function_identity_arguments(p.oid),
    'result_type', pg_get_function_result(p.oid),
    'anon_execute', has_function_privilege('anon', p.oid, 'EXECUTE'),
    'authenticated_execute', has_function_privilege('authenticated', p.oid, 'EXECUTE'),
    'function_config', COALESCE(p.proconfig, ARRAY['(no function-level config)']),
    'acl', COALESCE(p.proacl::text, '(default ACL)')
  ) ORDER BY p.proname, pg_get_function_identity_arguments(p.oid)) AS functions
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef;

SELECT
  p.proname,
  pg_get_function_identity_arguments(p.oid) AS identity_arguments,
  pg_get_function_result(p.oid) AS result_type,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
  p.proconfig AS function_config,
  pg_get_functiondef(p.oid) AS definition
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef
ORDER BY p.proname, pg_get_function_identity_arguments(p.oid);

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
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled,
  count(pol.oid) AS policy_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN pg_policy pol ON pol.polrelid = c.oid
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND c.relname LIKE 'ie\_%' ESCAPE '\'
GROUP BY c.relname, c.relrowsecurity
ORDER BY c.relname;