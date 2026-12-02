-- Phase 17 least-privilege hardening for the CMS admin registry and aggregate analytics table.
-- Preserve authenticated SELECT paths, service_role access, and the two SECURITY DEFINER RPCs.
-- This does not alter RLS, policies, data, function ACLs, or the historical Quran-import controls.

DO $phase17$
DECLARE
  v_active_admins integer;
  v_admins_rls boolean;
  v_analytics_rls boolean;
BEGIN
  SELECT count(*) INTO v_active_admins
  FROM public.ie_admins
  WHERE active IS TRUE AND role = 'admin';

  IF v_active_admins <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one active IE admin before grant hardening; found %', v_active_admins;
  END IF;

  SELECT c.relrowsecurity INTO v_admins_rls
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'ie_admins' AND c.relkind = 'r';

  SELECT c.relrowsecurity INTO v_analytics_rls
  FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'ie_analytics_daily' AND c.relkind = 'r';

  IF v_admins_rls IS DISTINCT FROM TRUE OR v_analytics_rls IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Refusing grant hardening because RLS is not enabled on both target tables';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'ie_admins'
      AND policyname = 'IE admins may view own access record'
      AND cmd = 'SELECT'
      AND array_position(roles, 'authenticated'::name) IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Expected authenticated own-record SELECT policy on ie_admins';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'ie_analytics_daily'
      AND policyname = 'IE admins read analytics'
      AND cmd = 'SELECT'
      AND array_position(roles, 'authenticated'::name) IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Expected authenticated admin-only SELECT policy on ie_analytics_daily';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('ie_admins', 'ie_analytics_daily')
      AND cmd IN ('INSERT', 'UPDATE', 'DELETE', 'ALL')
  ) THEN
    RAISE EXCEPTION 'Unexpected DML policy exists on a target table; review before changing grants';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'ie_bootstrap_first_admin'
      AND p.prosecdef IS TRUE
      AND p.proowner = 'postgres'::regrole
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'Expected postgres-owned, empty-search_path SECURITY DEFINER bootstrap function';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'ie_record_analytics'
      AND p.prosecdef IS TRUE
      AND p.proowner = 'postgres'::regrole
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'Expected postgres-owned, empty-search_path SECURITY DEFINER analytics function';
  END IF;

  IF NOT has_function_privilege('authenticated', 'public.ie_bootstrap_first_admin()', 'EXECUTE')
     OR NOT has_function_privilege('anon', 'public.ie_record_analytics(text,text)', 'EXECUTE')
     OR NOT has_function_privilege('authenticated', 'public.ie_record_analytics(text,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Expected application RPC EXECUTE grants are not present';
  END IF;
END
$phase17$;

-- Admin registry: authenticated users retain own-row SELECT only; anon receives no table privileges.
REVOKE ALL PRIVILEGES ON TABLE public.ie_admins FROM anon;
REVOKE ALL PRIVILEGES ON TABLE public.ie_admins FROM authenticated;
GRANT SELECT ON TABLE public.ie_admins TO authenticated;

-- Analytics: authenticated administrators retain SELECT only; writes remain inside the
-- validated SECURITY DEFINER RPC. anon has no direct table privileges.
REVOKE ALL PRIVILEGES ON TABLE public.ie_analytics_daily FROM anon;
REVOKE ALL PRIVILEGES ON TABLE public.ie_analytics_daily FROM authenticated;
GRANT SELECT ON TABLE public.ie_analytics_daily TO authenticated;
