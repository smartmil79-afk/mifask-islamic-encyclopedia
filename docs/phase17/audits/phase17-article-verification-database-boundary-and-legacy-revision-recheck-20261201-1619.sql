SELECT table_name, ordinal_position, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_articles','ie_article_revisions','ie_admins')
ORDER BY table_name, ordinal_position;

SELECT c.relname AS table_name, con.conname, pg_get_constraintdef(con.oid) AS definition
FROM pg_constraint con
JOIN pg_class c ON c.oid=con.conrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relname IN ('ie_admins','ie_articles','ie_article_revisions') AND con.contype='c'
ORDER BY c.relname,con.conname;

SELECT conname, contype, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid='public.ie_article_revisions'::regclass
ORDER BY contype, conname;

SELECT tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname='public'
  AND tablename IN ('ie_articles','ie_article_revisions','ie_admins')
ORDER BY tablename, policyname;

SELECT
 has_table_privilege('authenticated','public.ie_articles','SELECT') AS articles_select,
 has_table_privilege('authenticated','public.ie_articles','INSERT') AS articles_insert,
 has_table_privilege('authenticated','public.ie_articles','UPDATE') AS articles_update,
 has_table_privilege('authenticated','public.ie_articles','DELETE') AS articles_delete,
 has_table_privilege('authenticated','public.ie_article_revisions','SELECT') AS revisions_select,
 has_table_privilege('authenticated','public.ie_article_revisions','INSERT') AS revisions_insert,
 has_table_privilege('authenticated','public.ie_article_revisions','UPDATE') AS revisions_update,
 has_table_privilege('authenticated','public.ie_article_revisions','DELETE') AS revisions_delete,
 has_column_privilege('authenticated','public.ie_articles','verification_status','UPDATE') AS can_update_verification_status,
 has_column_privilege('authenticated','public.ie_articles','verified_by','UPDATE') AS can_update_verified_by,
 has_column_privilege('authenticated','public.ie_articles','verified_at','UPDATE') AS can_update_verified_at,
 has_column_privilege('authenticated','public.ie_articles','reviewer_name','UPDATE') AS can_update_reviewer_name,
 has_column_privilege('authenticated','public.ie_articles','verification_notes','UPDATE') AS can_update_verification_notes;

SELECT c.relname AS table_name, t.tgname AS trigger_name,
       pg_get_triggerdef(t.oid, true) AS trigger_definition,
       p.proname AS function_name, pg_get_userbyid(p.proowner) AS function_owner,
       p.prosecdef AS security_definer, p.proconfig AS function_settings,
       pg_get_functiondef(p.oid) AS function_definition
FROM pg_trigger t
JOIN pg_class c ON c.oid=t.tgrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
JOIN pg_proc p ON p.oid=t.tgfoid
WHERE n.nspname='public'
  AND c.relname IN ('ie_articles','ie_article_revisions','ie_admins')
  AND NOT t.tgisinternal
ORDER BY c.relname,t.tgname;

SELECT status, verification_status,
 count(*) AS articles,
 count(*) FILTER (WHERE reviewer_name IS NOT NULL AND btrim(reviewer_name)<>'') AS reviewer_name_present,
 count(*) FILTER (WHERE verified_by IS NOT NULL AND btrim(verified_by)<>'') AS verified_by_present,
 count(*) FILTER (WHERE verified_at IS NOT NULL) AS verified_at_present
FROM public.ie_articles
GROUP BY status, verification_status
ORDER BY status, verification_status;

SELECT role, active, count(*) AS accounts
FROM public.ie_admins
GROUP BY role, active
ORDER BY role, active;

SELECT
 count(*) AS revisions,
 count(DISTINCT article_id) AS articles_with_revisions,
 count(*) FILTER (WHERE jsonb_typeof(snapshot)='object') AS object_snapshots,
 count(*) FILTER (WHERE jsonb_typeof(snapshot->'source_links')='array') AS source_link_snapshot_arrays,
 count(*) FILTER (WHERE jsonb_typeof(snapshot->'source_links') IS DISTINCT FROM 'array') AS revisions_without_source_link_snapshot_array,
 count(*) FILTER (WHERE snapshot ? 'verification_status') AS snapshots_with_verification_status,
 count(*) FILTER (WHERE snapshot->>'verification_status'='verified') AS snapshots_marked_verified,
 count(*) FILTER (WHERE snapshot ? 'verified_by' AND nullif(btrim(snapshot->>'verified_by'),'') IS NOT NULL) AS snapshots_with_reviewer_identity,
 count(*) FILTER (WHERE snapshot ? 'verified_at' AND nullif(btrim(snapshot->>'verified_at'),'') IS NOT NULL) AS snapshots_with_verification_time,
 count(*) FILTER (WHERE changed_by IS NOT NULL AND btrim(changed_by)<>'') AS revisions_with_change_attribution,
 count(*) FILTER (WHERE change_note IS NOT NULL AND btrim(change_note)<>'') AS revisions_with_change_note
FROM public.ie_article_revisions;

WITH seq AS (
 SELECT article_id, count(*) AS n, count(DISTINCT revision_number) AS distinct_n,
        min(revision_number) AS min_rev, max(revision_number) AS max_rev
 FROM public.ie_article_revisions GROUP BY article_id
)
SELECT count(*) AS articles_with_revisions,
 count(*) FILTER (WHERE n<>distinct_n) AS articles_with_duplicate_revision_numbers,
 count(*) FILTER (WHERE min_rev<>1 OR max_rev<>n) AS articles_with_noncontiguous_revision_numbers,
 max(n) AS maximum_revisions_per_article
FROM seq;

SELECT count(*) AS ie_tables,
 count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
 count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';
