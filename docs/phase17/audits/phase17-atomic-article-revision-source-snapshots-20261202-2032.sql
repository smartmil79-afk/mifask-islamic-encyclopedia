-- Phase 17: read-only verification for atomic source-aware article revision transactions.
-- Run each SELECT independently. No test call is made to the authenticated RPC.

-- 1. Function security mode and configuration.
SELECT n.nspname, p.proname, p.prosecdef, p.proconfig,
       pg_catalog.pg_get_function_identity_arguments(p.oid) AS identity_arguments
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='public' AND p.proname='ie_update_article_with_revision';

-- 2. Effective EXECUTE grants: anon must be false, authenticated true.
SELECT
  has_function_privilege('anon','public.ie_update_article_with_revision(uuid,timestamptz,jsonb,text)','EXECUTE') AS anon_execute,
  has_function_privilege('authenticated','public.ie_update_article_with_revision(uuid,timestamptz,jsonb,text)','EXECUTE') AS authenticated_execute,
  has_function_privilege('service_role','public.ie_update_article_with_revision(uuid,timestamptz,jsonb,text)','EXECUTE') AS service_role_execute;

-- 3. Unique article/revision index.
SELECT indexname,indexdef
FROM pg_catalog.pg_indexes
WHERE schemaname='public' AND tablename='ie_article_revisions'
  AND indexname='ie_article_revisions_article_revision_number_uidx';

-- 4. Duplicate article/revision keys must remain zero.
SELECT count(*) AS duplicate_revision_key_groups
FROM (
  SELECT article_id,revision_number
  FROM public.ie_article_revisions
  GROUP BY article_id,revision_number
  HAVING count(*)>1
) d;

-- 5. Preserve and classify legacy snapshots; do not backfill them.
SELECT count(*) AS revisions,
       count(*) FILTER (WHERE snapshot ? 'source_ids') AS with_source_ids,
       count(*) FILTER (WHERE snapshot ? 'source_links') AS with_source_links,
       count(*) FILTER (WHERE snapshot->>'source_links_snapshot_version'='1') AS version_1_source_link_snapshots
FROM public.ie_article_revisions;

-- 6. Confirm only the pre-existing article verification trigger remains.
SELECT c.relname AS table_name,t.tgname,pg_catalog.pg_get_triggerdef(t.oid) AS trigger_definition
FROM pg_catalog.pg_trigger t
JOIN pg_catalog.pg_class c ON c.oid=t.tgrelid
JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND c.relname IN ('ie_articles','ie_article_sources','ie_article_revisions')
  AND NOT t.tgisinternal
ORDER BY c.relname,t.tgname;

-- 7. All public IE tables retain RLS.
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_catalog.pg_class c
JOIN pg_catalog.pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND c.relname LIKE 'ie_%';

-- 8. Article, revision and source-link row counts.
SELECT
  (SELECT count(*) FROM public.ie_articles) AS articles,
  (SELECT count(*) FROM public.ie_article_revisions) AS revisions,
  (SELECT count(*) FROM public.ie_article_sources) AS article_source_links,
  (SELECT count(*) FROM public.ie_sources) AS sources;

-- 9. Source-link referential integrity.
SELECT
  (SELECT count(*) FROM public.ie_article_sources s LEFT JOIN public.ie_articles a ON a.id=s.article_id WHERE a.id IS NULL) AS orphan_article_links,
  (SELECT count(*) FROM public.ie_article_sources s LEFT JOIN public.ie_sources x ON x.id=s.source_id WHERE x.id IS NULL) AS orphan_source_links,
  (SELECT count(*) FROM (SELECT article_id,source_id FROM public.ie_article_sources GROUP BY article_id,source_id HAVING count(*)>1) d) AS duplicate_article_source_pairs;

-- 10. Applied migration record.
SELECT version,name
FROM supabase_migrations.schema_migrations
WHERE version='20261202193628';

-- 12. The function must be invoker-only and not SECURITY DEFINER.
SELECT p.prosecdef AS is_security_definer,p.proconfig AS function_configuration
FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='public' AND p.proname='ie_update_article_with_revision';

-- 13. The follow-up migration removes the default service_role EXECUTE grant.
SELECT version,name
FROM supabase_migrations.schema_migrations
WHERE version='20261202194011';

-- 14. Content remains review-gated; no verification statuses are promoted by these migrations.
SELECT verification_status,status,count(*) AS records
FROM public.ie_articles
GROUP BY verification_status,status
ORDER BY verification_status,status;
