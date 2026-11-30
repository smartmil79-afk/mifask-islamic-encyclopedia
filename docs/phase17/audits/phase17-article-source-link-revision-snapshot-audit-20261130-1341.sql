-- Phase 17: article-source relationship revision snapshot audit
-- Read-only SELECT statements. Schema and FK definitions were inspected before execution.
-- No DDL, DML, RLS, grant, or policy changes.
-- Statement 1
select table_name, column_name, data_type, is_nullable, column_default from information_schema.columns where table_schema='public' and table_name in ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions') order by table_name, ordinal_position;

-- Statement 2
select tc.table_name, tc.constraint_name, kcu.column_name, ccu.table_name as foreign_table_name, ccu.column_name as foreign_column_name from information_schema.table_constraints tc join information_schema.key_column_usage kcu on tc.constraint_name=kcu.constraint_name and tc.table_schema=kcu.table_schema join information_schema.constraint_column_usage ccu on ccu.constraint_name=tc.constraint_name and ccu.table_schema=tc.table_schema where tc.constraint_type='FOREIGN KEY' and tc.table_schema='public' and tc.table_name in ('ie_article_sources','ie_article_revisions') order by tc.table_name,tc.constraint_name;

-- Statement 3
select c.relname as table_name, c.relrowsecurity as rls_enabled from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions') order by c.relname;

-- Statement 4
select tablename, policyname, permissive, roles, cmd, qual, with_check from pg_policies where schemaname='public' and tablename in ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions') order by tablename, policyname;

-- Statement 5
select (select count(*) from public.ie_articles) as article_count, (select count(*) from public.ie_article_sources) as article_source_links, (select count(distinct article_id) from public.ie_article_sources) as articles_with_sources, (select count(distinct source_id) from public.ie_article_sources) as distinct_linked_sources, (select count(*) from public.ie_sources) as source_catalog_count;

-- Statement 6
select count(*) as revision_count, count(*) filter (where not (snapshot ? 'source_links')) as revisions_without_source_links_key, count(*) filter (where jsonb_typeof(snapshot->'source_links')='array') as revisions_with_source_links_array, count(*) filter (where snapshot ? 'source_links' and jsonb_typeof(snapshot->'source_links') <> 'array') as revisions_with_non_array_source_links from public.ie_article_revisions;

-- Statement 7
select a.slug, a.title, count(*) as source_links, jsonb_agg(jsonb_build_object('source_id',s.id,'source_type',s.source_type,'title',s.title,'citation',s.citation,'url',s.url,'notes',s.notes,'reliability_note',s.reliability_note,'source_created_at',s.created_at,'citation_detail',asrc.citation_detail) order by s.title) as source_snapshot_example from public.ie_articles a join public.ie_article_sources asrc on asrc.article_id=a.id join public.ie_sources s on s.id=asrc.source_id where a.slug='abu-hanifa-reference-index' group by a.id,a.slug,a.title;

-- Statement 8
select status, verification_status, count(*) as article_count, count(*) filter (where nullif(btrim(reviewer_name),'') is not null) as named_reviewers, count(*) filter (where nullif(btrim(verified_by),'') is not null and verified_at is not null) as attributed_verifications from public.ie_articles group by status, verification_status order by status, verification_status;
