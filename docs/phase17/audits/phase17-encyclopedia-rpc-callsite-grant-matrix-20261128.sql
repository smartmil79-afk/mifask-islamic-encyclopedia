-- Phase 17: read-only reconciliation of public SECURITY DEFINER grants
-- against the MIFASK Islamic Encyclopedia application's direct RPC targets.
-- Schema inspected first: public.ie_analytics_daily columns are day, event_type,
-- article_slug, event_count. This query performs SELECTs only; it changes no ACLs.

WITH definer_functions AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS identity_args,
    p.proowner,
    p.proacl,
    p.proconfig,
    p.provolatile
  FROM pg_proc AS p
  JOIN pg_namespace AS n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prosecdef
),
definer_grants AS (
  SELECT
    f.*,
    has_function_privilege('anon', f.oid, 'EXECUTE') AS anon_execute,
    has_function_privilege('authenticated', f.oid, 'EXECUTE') AS authenticated_execute,
    has_function_privilege('service_role', f.oid, 'EXECUTE') AS service_role_execute,
    EXISTS (
      SELECT 1
      FROM aclexplode(COALESCE(f.proacl, acldefault('f', f.proowner))) AS acl
      WHERE acl.grantee = 0
        AND acl.privilege_type = 'EXECUTE'
    ) AS public_role_execute
  FROM definer_functions AS f
),
application_rpc AS (
  SELECT
    p.oid,
    p.proname,
    pg_get_function_identity_arguments(p.oid) AS identity_args,
    p.prosecdef AS security_definer,
    p.provolatile AS volatility,
    p.proconfig AS function_settings,
    has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
    has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
    has_function_privilege('service_role', p.oid, 'EXECUTE') AS service_role_execute,
    EXISTS (
      SELECT 1
      FROM aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) AS acl
      WHERE acl.grantee = 0
        AND acl.privilege_type = 'EXECUTE'
    ) AS public_role_execute,
    md5(pg_get_functiondef(p.oid)) AS live_definition_md5
  FROM pg_proc AS p
  JOIN pg_namespace AS n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN (
      'ie_bootstrap_first_admin',
      'ie_record_analytics',
      'ie_search_published_articles',
      'ie_search_quran'
    )
)
SELECT jsonb_build_object(
  'security_definer_summary',
  (
    SELECT jsonb_build_object(
      'total', count(*),
      'anon_execute', count(*) FILTER (WHERE anon_execute),
      'authenticated_execute', count(*) FILTER (WHERE authenticated_execute),
      'service_role_execute', count(*) FILTER (WHERE service_role_execute),
      'public_role_execute', count(*) FILTER (WHERE public_role_execute),
      'explicit_function_search_path',
        count(*) FILTER (
          WHERE EXISTS (
            SELECT 1
            FROM unnest(COALESCE(proconfig, ARRAY[]::text[])) AS setting
            WHERE setting LIKE 'search_path=%'
          )
        )
    )
    FROM definer_grants
  ),
  'security_definer_functions',
  (
    SELECT COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'name', proname,
          'identity_args', identity_args,
          'anon_execute', anon_execute,
          'authenticated_execute', authenticated_execute,
          'service_role_execute', service_role_execute,
          'public_role_execute', public_role_execute,
          'function_settings', proconfig,
          'live_definition_md5', md5(pg_get_functiondef(oid))
        )
        ORDER BY proname, identity_args
      ),
      '[]'::jsonb
    )
    FROM definer_grants
  ),
  'encyclopedia_application_rpc_targets',
  (
    SELECT COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'name', proname,
          'identity_args', identity_args,
          'security_definer', security_definer,
          'volatility', volatility,
          'anon_execute', anon_execute,
          'authenticated_execute', authenticated_execute,
          'service_role_execute', service_role_execute,
          'public_role_execute', public_role_execute,
          'function_settings', function_settings,
          'live_definition_md5', live_definition_md5
        )
        ORDER BY proname, identity_args
      ),
      '[]'::jsonb
    )
    FROM application_rpc
  ),
  'analytics_daily_rollup',
  (
    SELECT COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'event_type', rollup.event_type,
          'aggregate_rows', rollup.aggregate_rows,
          'recorded_events', rollup.recorded_events,
          'first_day', rollup.first_day,
          'last_day', rollup.last_day,
          'largest_daily_bucket', rollup.largest_daily_bucket
        )
        ORDER BY rollup.event_type
      ),
      '[]'::jsonb
    )
    FROM (
      SELECT
        event_type,
        count(*) AS aggregate_rows,
        COALESCE(sum(event_count), 0) AS recorded_events,
        min(day) AS first_day,
        max(day) AS last_day,
        max(event_count) AS largest_daily_bucket
      FROM public.ie_analytics_daily
      GROUP BY event_type
    ) AS rollup
  )
) AS phase17_rpc_grant_audit;
