-- Phase 17 read-only verification: SECURITY DEFINER path hardening and content regression.
-- Execute each SELECT independently. No statements below modify database state.

-- 1. SECURITY DEFINER path and execution-grant counts.
WITH f AS (
  SELECT p.oid,p.proconfig
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public' AND p.prosecdef
)
SELECT count(*) AS security_definer_total,
       count(*) FILTER(WHERE proconfig @> ARRAY['search_path=pg_catalog, public, pg_temp']::text[]) AS hardened_path_count,
       count(*) FILTER(WHERE proconfig @> ARRAY['search_path=public']::text[]) AS legacy_public_path_count,
       count(*) FILTER(WHERE proconfig @> ARRAY['search_path=""']::text[]) AS empty_path_count,
       count(*) FILTER(WHERE proconfig @> ARRAY['search_path=pg_catalog']::text[]) AS pg_catalog_only_count,
       count(*) FILTER(WHERE has_function_privilege('anon',oid,'EXECUTE')) AS anon_execute_count,
       count(*) FILTER(WHERE has_function_privilege('authenticated',oid,'EXECUTE')) AS authenticated_execute_count
FROM f;

-- 2. Exact SECURITY DEFINER inventory after the migration.
SELECT p.proname,
       pg_catalog.pg_get_function_identity_arguments(p.oid) AS identity_args,
       CASE WHEN p.prorettype='trigger'::regtype THEN 'trigger'
            WHEN p.prorettype='event_trigger'::regtype THEN 'event_trigger'
            ELSE 'callable' END AS function_kind,
       coalesce(array_to_string(p.proconfig,','),'(unset)') AS function_config,
       has_function_privilege('anon',p.oid,'EXECUTE') AS anon_execute,
       has_function_privilege('authenticated',p.oid,'EXECUTE') AS authenticated_execute
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='public' AND p.prosecdef
ORDER BY p.proname,pg_catalog.pg_get_function_identity_arguments(p.oid);

-- 3. Untrusted API roles cannot CREATE objects in public.
SELECT has_schema_privilege('anon','public','CREATE') AS anon_can_create_in_public,
       has_schema_privilege('authenticated','public','CREATE') AS authenticated_can_create_in_public;

-- 4. Encyclopedia RLS remains enabled.
SELECT count(*) AS ie_table_count,
       count(*) FILTER(WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER(WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_catalog.pg_class c
JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relname LIKE 'ie_%' AND c.relkind IN ('r','p');

-- 5. Qur'an and Hadith completeness. Qur'an English is nested JSON object; Hadith English is a string.
SELECT 'quran_verses' AS dataset,count(*) AS total,
       count(*) FILTER(WHERE nullif(btrim(arabic),'') IS NULL) AS arabic_gaps,
       count(*) FILTER(WHERE nullif(btrim(translations->'en'->>'text'),'') IS NULL) AS english_gaps,
       count(*) FILTER(WHERE nullif(btrim(transliteration),'') IS NULL) AS transliteration_gaps
FROM public.ie_quran_verses
UNION ALL
SELECT 'malik',count(*),
       count(*) FILTER(WHERE nullif(btrim(arabic),'') IS NULL),
       count(*) FILTER(WHERE nullif(btrim(translations->>'en'),'') IS NULL),
       count(*) FILTER(WHERE nullif(btrim(narrator),'') IS NULL)
FROM public.ie_hadiths WHERE collection_key='malik'
UNION ALL
SELECT 'riyad',count(*),
       count(*) FILTER(WHERE nullif(btrim(arabic),'') IS NULL),
       count(*) FILTER(WHERE nullif(btrim(translations->>'en'),'') IS NULL),
       count(*) FILTER(WHERE nullif(btrim(narrator),'') IS NULL)
FROM public.ie_hadiths WHERE collection_key='riyad';

-- 6. Category coverage and verification status.
SELECT c.name,c.slug,count(a.id) AS article_count,
       count(a.id) FILTER(WHERE a.verification_status='verified') AS verified_count
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id=c.id
GROUP BY c.name,c.slug
ORDER BY c.name;

SELECT status,verification_status,count(*) AS records
FROM public.ie_articles
GROUP BY status,verification_status
ORDER BY status,verification_status;

-- 7. Source catalogue and article-source relationship integrity.
SELECT (SELECT count(*) FROM public.ie_sources) AS sources,
       (SELECT count(*) FROM public.ie_sources WHERE nullif(btrim(url),'') IS NULL) AS missing_url,
       (SELECT count(*) FROM (
          SELECT lower(btrim(url)) u FROM public.ie_sources
          WHERE nullif(btrim(url),'') IS NOT NULL
          GROUP BY 1 HAVING count(*)>1
       ) d) AS duplicate_urls,
       (SELECT count(*) FROM public.ie_sources WHERE nullif(btrim(notes),'') IS NULL) AS missing_notes,
       (SELECT count(*) FROM public.ie_sources WHERE nullif(btrim(reliability_note),'') IS NULL) AS missing_reliability_notes,
       (SELECT count(*) FROM public.ie_article_sources) AS article_source_links,
       (SELECT count(*) FROM public.ie_article_sources x
          LEFT JOIN public.ie_articles a ON a.id=x.article_id
          LEFT JOIN public.ie_sources s ON s.id=x.source_id
          WHERE a.id IS NULL OR s.id IS NULL) AS orphan_links,
       (SELECT count(*) FROM (
          SELECT article_id,source_id FROM public.ie_article_sources
          GROUP BY 1,2 HAVING count(*)>1
       ) d) AS duplicate_article_source_pairs;

-- 8. Historical article revision snapshot coverage.
SELECT count(*) AS revision_count,
       count(*) FILTER(WHERE snapshot ? 'source_ids') AS revisions_with_source_ids,
       count(*) FILTER(WHERE snapshot ? 'source_links') AS revisions_with_source_links,
       count(*) FILTER(WHERE snapshot ? 'title' AND snapshot ? 'content') AS revisions_with_article_fields,
       (SELECT jsonb_agg(DISTINCT k)
        FROM public.ie_article_revisions r
        CROSS JOIN LATERAL jsonb_object_keys(r.snapshot) k) AS snapshot_keys
FROM public.ie_article_revisions;

-- 9. Revision-related triggers.
SELECT c.relname AS table_name,t.tgname AS trigger_name,p.proname AS trigger_function
FROM pg_catalog.pg_trigger t
JOIN pg_catalog.pg_class c ON c.oid=t.tgrelid
JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
JOIN pg_catalog.pg_proc p ON p.oid=t.tgfoid
WHERE n.nspname='public'
  AND c.relname IN ('ie_articles','ie_article_sources','ie_article_revisions')
  AND NOT t.tgisinternal
ORDER BY c.relname,t.tgname;

-- 10. Applied migration record.
SELECT version,name
FROM supabase_migrations.schema_migrations
WHERE version='20261202185757';

-- 11. Direct table grants for anon/authenticated/service_role.
SELECT table_name,grantee,array_agg(privilege_type ORDER BY privilege_type) AS privileges
FROM information_schema.role_table_grants
WHERE table_schema='public' AND table_name LIKE 'ie_%'
  AND grantee IN ('anon','authenticated','service_role')
GROUP BY table_name,grantee
ORDER BY table_name,grantee;
