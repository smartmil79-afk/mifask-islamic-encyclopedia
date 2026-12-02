-- Phase 17: harden SECURITY DEFINER lookup order without changing function bodies or grants.
-- anon and authenticated cannot CREATE in public. Keep public available for existing
-- application objects, but explicitly put pg_temp last so temporary objects cannot
-- take the implicit first position for relation/type lookup.
-- This migration changes only the function-level search_path of the exact 30
-- public SECURITY DEFINER functions whose prior setting was search_path=public.
DO $phase17$
DECLARE
  v_count integer;
  r record;
BEGIN
  SELECT count(*)
    INTO v_count
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prosecdef
    AND p.proconfig @> ARRAY['search_path=public']::text[];

  IF v_count <> 30 THEN
    RAISE EXCEPTION 'Expected 30 reviewed public SECURITY DEFINER functions with search_path=public; found %', v_count;
  END IF;

  FOR r IN
    SELECT n.nspname, p.proname, pg_catalog.oidvectortypes(p.proargtypes) AS arg_types
    FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=public']::text[]
    ORDER BY p.proname, p.oid
  LOOP
    EXECUTE pg_catalog.format(
      'ALTER FUNCTION %I.%I(%s) SET search_path TO pg_catalog, public, pg_temp',
      r.nspname,
      r.proname,
      r.arg_types
    );
  END LOOP;
END
$phase17$;
