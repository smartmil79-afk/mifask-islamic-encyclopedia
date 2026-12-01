-- Phase 17: SECURITY DEFINER ACL, trigger classification, content and source baseline
-- Project: honsqapwikfghoubwhcf
-- READ ONLY: execute each SELECT separately. No DDL, DML, policy, grant or auth changes.
-- Schema-first snapshot for the content/source columns and JSONB contracts used below.

SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
    'ie_quran_surahs','ie_quran_verses','ie_hadith_collections','ie_hadith_books','ie_hadiths',
    'ie_prophets','ie_seerah_events','ie_duas','ie_adhkar','ie_names_of_allah',
    'ie_articles','ie_categories','ie_article_sources','ie_article_revisions','ie_sources','ie_source_imports'
  )
ORDER BY table_name, ordinal_position;

-- SECURITY DEFINER function inventory, ACL flags, trigger classification and textual auth-guard markers.

SELECT
  p.oid::regprocedure::text AS signature,
  pg_get_userbyid(p.proowner) AS owner_name,
  l.lanname AS language,
  p.prorettype::regtype::text AS return_type,
  COALESCE(array_to_string(p.proconfig, ','), '(database default)') AS function_settings,
  EXISTS (
    SELECT 1
    FROM aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) a
    WHERE a.grantee = 0 AND a.privilege_type = 'EXECUTE'
  ) AS public_execute_acl,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS authenticated_execute,
  EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgfoid = p.oid AND NOT t.tgisinternal) AS is_trigger_function,
  EXISTS (SELECT 1 FROM pg_event_trigger e WHERE e.evtfoid = p.oid) AS is_event_trigger_function,
  (p.prosrc ~* 'auth[.]uid[[:space:]]*[(]') AS references_auth_uid,
  (p.prosrc ~* 'is_admin[[:space:]]*[(]') AS references_is_admin,
  (p.prosrc ~* 'is_super_admin[[:space:]]*[(]') AS references_is_super_admin,
  (p.prosrc ~* 'auth[.]jwt[[:space:]]*[(]') AS references_auth_jwt
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
JOIN pg_language l ON l.oid = p.prolang
WHERE n.nspname = 'public' AND p.prosecdef
ORDER BY p.proname, p.oid;

-- Aggregate function ACL and search_path counts; PUBLIC ACL is distinct from explicit role grants.

SELECT
  count(*) AS security_definer_functions,
  count(*) FILTER (WHERE has_function_privilege('anon', p.oid, 'EXECUTE')) AS anon_executable,
  count(*) FILTER (WHERE has_function_privilege('authenticated', p.oid, 'EXECUTE')) AS authenticated_executable,
  count(*) FILTER (WHERE EXISTS (
    SELECT 1 FROM aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) a
    WHERE a.grantee = 0 AND a.privilege_type = 'EXECUTE'
  )) AS public_execute_acl,
  count(*) FILTER (WHERE COALESCE(array_to_string(p.proconfig, ','), '') = 'search_path=public') AS public_search_path,
  count(*) FILTER (WHERE COALESCE(array_to_string(p.proconfig, ','), '') = 'search_path=public'
    AND EXISTS (
      SELECT 1 FROM aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) a
      WHERE a.grantee = 0 AND a.privilege_type = 'EXECUTE'
    )) AS public_search_path_and_public_execute,
  count(*) FILTER (WHERE p.prorettype = 'trigger'::regtype) AS trigger_return_functions,
  count(*) FILTER (WHERE p.prorettype = 'event_trigger'::regtype) AS event_trigger_return_functions
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.prosecdef;

-- Heuristic relation map for search_path=public SECURITY DEFINER functions.
-- This scans function definitions for FROM/JOIN/UPDATE/INTO tokens; it is not a SQL parser.

WITH funcs AS (
  SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.prosecdef
    AND COALESCE(array_to_string(p.proconfig, ','), '') = 'search_path=public'
), refs AS (
  SELECT f.oid, f.proname, f.args, m[2] AS token
  FROM funcs f
  CROSS JOIN LATERAL regexp_matches(
    pg_get_functiondef(f.oid),
    '(from|join|update|into)[[:space:]]+([a-z_][a-z0-9_]*)',
    'gi'
  ) AS m
)
SELECT
  r.proname,
  r.args,
  array_agg(DISTINCT r.token ORDER BY r.token)
    FILTER (WHERE c.oid IS NOT NULL) AS matched_public_relations
FROM refs r
LEFT JOIN pg_class c
  ON c.relnamespace = 'public'::regnamespace
 AND c.relname = r.token
GROUP BY r.proname, r.args
ORDER BY r.proname, r.args;

-- Current canonical content and historical import-hash baseline.

SELECT
  (SELECT count(*) FROM public.ie_quran_surahs) AS quran_surahs,
  (SELECT count(*) FROM public.ie_quran_verses) AS quran_verses,
  (SELECT count(*) FROM public.ie_quran_verses WHERE NULLIF(btrim(arabic), '') IS NULL) AS quran_arabic_gaps,
  (SELECT count(*) FROM public.ie_quran_verses WHERE NULLIF(btrim(translations->'en'->>'text'), '') IS NULL) AS quran_english_gaps,
  (SELECT count(*) FROM public.ie_quran_verses WHERE NULLIF(btrim(transliteration), '') IS NULL) AS quran_transliteration_gaps,
  (SELECT count(*) FROM public.ie_hadith_collections) AS hadith_collections,
  (SELECT count(*) FROM public.ie_hadith_books) AS hadith_books,
  (SELECT count(*) FROM public.ie_hadiths) AS hadiths,
  (SELECT count(*) FROM public.ie_prophets) AS prophets,
  (SELECT count(*) FROM public.ie_seerah_events) AS seerah_events,
  (SELECT count(*) FROM public.ie_duas) AS duas,
  (SELECT count(*) FROM public.ie_adhkar) AS adhkar,
  (SELECT count(*) FROM public.ie_names_of_allah) AS names_of_allah,
  (SELECT count(*) FROM public.ie_articles) AS articles,
  (SELECT count(*) FROM public.ie_article_revisions) AS article_revisions,
  (SELECT count(*) FROM public.ie_source_imports) AS source_imports,
  (SELECT count(*) FROM public.ie_source_imports WHERE content_hash IS NULL) AS imports_missing_content_hash,
  (SELECT count(*) FROM public.ie_source_imports WHERE NULLIF(source_manifest->>'source_hash', '') IS NULL) AS imports_missing_manifest_hash;

-- Article editorial state and source-catalog quality, including unlinked source records.

SELECT
  (SELECT count(*) FROM public.ie_articles) AS articles,
  (SELECT count(*) FROM public.ie_articles WHERE status = 'published') AS published_articles,
  (SELECT count(*) FROM public.ie_articles WHERE status = 'review') AS review_articles,
  (SELECT count(*) FROM public.ie_articles WHERE verification_status = 'verified') AS verified_articles,
  (SELECT count(*) FROM public.ie_articles WHERE verification_status = 'unverified') AS unverified_articles,
  (SELECT count(*) FROM public.ie_article_revisions) AS revisions,
  (SELECT count(*) FROM public.ie_article_sources) AS article_source_links,
  (SELECT count(*) FROM public.ie_article_sources l LEFT JOIN public.ie_sources s ON s.id = l.source_id WHERE s.id IS NULL) AS dangling_source_links,
  (SELECT count(*) FROM public.ie_article_sources WHERE NULLIF(btrim(citation_detail), '') IS NULL) AS citation_detail_gaps,
  (SELECT count(*) FROM public.ie_article_sources l JOIN public.ie_sources s ON s.id = l.source_id WHERE s.url IS NULL) AS linked_null_url_sources,
  (SELECT count(*) FROM public.ie_article_sources l JOIN public.ie_sources s ON s.id = l.source_id WHERE s.url IS NOT NULL AND s.url !~* '^https://') AS linked_non_https_urls,
  (SELECT count(*) FROM (
    SELECT article_id, source_id FROM public.ie_article_sources
    GROUP BY article_id, source_id HAVING count(*) > 1
  ) d) AS duplicate_article_source_pairs,
  (SELECT count(*) FROM (
    SELECT url FROM public.ie_sources WHERE url IS NOT NULL
    GROUP BY url HAVING count(*) > 1
  ) d) AS duplicate_source_urls,
  (SELECT count(*) FROM public.ie_sources) AS source_catalog_rows,
  (SELECT count(*) FROM public.ie_sources WHERE url IS NULL) AS null_url_placeholders,
  (SELECT count(*) FROM public.ie_sources WHERE url IS NOT NULL) AS nonnull_url_source_rows,
  (SELECT count(*) FROM public.ie_sources WHERE url IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.ie_article_sources l WHERE l.source_id = public.ie_sources.id
  )) AS unlinked_nonnull_sources;

-- Category distribution for the current article dataset.

SELECT COALESCE(c.name, '(uncategorized)') AS category, count(*) AS articles
FROM public.ie_articles a
LEFT JOIN public.ie_categories c ON c.id = a.category_id
GROUP BY COALESCE(c.name, '(uncategorized)')
ORDER BY category;

-- Hadith collection coverage; translations->>'en' is a JSON string for this table.

SELECT
  collection_key,
  count(*) AS records,
  count(*) FILTER (WHERE NULLIF(btrim(arabic), '') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE NULLIF(btrim(translations->>'en'), '') IS NULL) AS english_gaps,
  count(*) FILTER (WHERE NULLIF(btrim(narrator), '') IS NULL) AS narrator_gaps,
  count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
  count(*) FILTER (WHERE source_refs->>'number' IS DISTINCT FROM hadith_number) AS source_number_mismatches,
  count(*) FILTER (WHERE source_refs->>'source_url' IS NULL OR source_refs->>'source_url' !~* '^https://') AS invalid_source_urls
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- Encyclopedia RLS baseline. This query does not change policies or grants.

SELECT
  count(*) FILTER (WHERE c.relname LIKE 'ie_%') AS ie_tables,
  count(*) FILTER (WHERE c.relname LIKE 'ie_%' AND c.relrowsecurity) AS ie_tables_rls_enabled,
  count(*) FILTER (WHERE c.relname LIKE 'ie_%' AND NOT c.relrowsecurity) AS ie_tables_rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind = 'r';
