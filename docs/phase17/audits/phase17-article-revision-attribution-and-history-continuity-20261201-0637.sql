-- Phase 17 read-only audit: article revision attribution and history continuity
-- Run: 2026-12-01 06:37 Africa/Lagos
-- Schema preflight was completed against information_schema.columns for
-- ie_articles, ie_article_revisions, ie_article_sources, ie_sources,
-- ie_source_imports, ie_quran_verses, ie_quran_surahs and ie_hadiths.
-- ie_hadiths.book_number is INTEGER; test it with IS NULL, not btrim().
-- This file contains SELECT statements only. No content, verification,
-- provenance, permissions, policies or schema are modified.

-- Audit 1
select status, verification_status, count(*)::int as records,
       count(*) filter (where verified_by is not null)::int as current_verified_by,
       count(*) filter (where verified_at is not null)::int as current_verified_at
from public.ie_articles
group by status, verification_status
order by status, verification_status;

-- Audit 2
select count(*)::int as revisions,
       count(*) filter (where nullif(btrim(changed_by),'') is not null)::int as revisions_with_changed_by,
       count(distinct nullif(btrim(changed_by),''))::int as distinct_changed_by_values,
       count(*) filter (where nullif(btrim(change_note),'') is not null)::int as revisions_with_change_note,
       count(*) filter (where nullif(btrim(changed_by),'') is null)::int as missing_changed_by,
       count(*) filter (where nullif(btrim(change_note),'') is null)::int as missing_change_note,
       count(*) filter (where nullif(btrim(snapshot->>'verified_by'),'') is not null)::int as snapshot_verified_by_nonempty,
       count(*) filter (where nullif(btrim(snapshot->>'verified_at'),'') is not null)::int as snapshot_verified_at_nonempty,
       count(*) filter (where snapshot->>'verification_status'='verified')::int as verified_snapshot_status
from public.ie_article_revisions;

-- Audit 3
with per_article as (
 select article_id, count(*)::int as revision_count,
        min(revision_number) as min_revision,
        max(revision_number) as max_revision,
        count(distinct revision_number)::int as distinct_revision_numbers
 from public.ie_article_revisions
 group by article_id
), numbered as (
 select article_id, revision_number, created_at,
        lag(created_at) over (partition by article_id order by revision_number) as previous_created_at
 from public.ie_article_revisions
)
select (select count(*) from public.ie_articles)::int as articles,
       (select count(*) from public.ie_article_revisions)::int as revisions,
       (select count(*) from per_article)::int as articles_with_revisions,
       (select count(*) from per_article where revision_count <> distinct_revision_numbers)::int as duplicate_revision_number_articles,
       (select count(*) from per_article where min_revision <> 1 or max_revision <> revision_count)::int as non_contiguous_revision_articles,
       (select count(*) from numbered where previous_created_at is not null and created_at < previous_created_at)::int as timestamp_order_inversions,
       (select count(*) from public.ie_article_revisions r left join public.ie_articles a on a.id=r.article_id where a.id is null)::int as orphan_revision_rows;

-- Audit 4
select k.key,
       count(*) filter (where r.snapshot ? k.key)::int as revisions_with_key,
       count(*) filter (where r.snapshot ? k.key and nullif(btrim(r.snapshot->>k.key),'') is not null)::int as nonempty_values
from public.ie_article_revisions r
cross join lateral unnest(array['title','summary','content','arabic_text','tags','source_ids','reference_texts','verification_status','verified_by','verified_at','verification_notes']) as k(key)
group by k.key
order by k.key;

-- Audit 5
select (select count(*) from public.ie_sources)::int as source_catalog,
       (select count(*) from public.ie_sources where url is null or btrim(url)='')::int as null_url_sources,
       (select count(*) from public.ie_sources where url is not null and url !~* '^https://')::int as non_https_sources,
       (select count(*) from public.ie_article_sources)::int as article_source_links,
       (select count(*) from (select article_id, source_id from public.ie_article_sources group by article_id, source_id having count(*)>1) d)::int as duplicate_article_source_pairs,
       (select count(*) from public.ie_article_sources l left join public.ie_articles a on a.id=l.article_id where a.id is null)::int as dangling_article_links,
       (select count(*) from public.ie_article_sources l left join public.ie_sources s on s.id=l.source_id where s.id is null)::int as dangling_source_links;

-- Audit 6
select count(*)::int as import_manifests,
       count(*) filter (where content_hash is null or btrim(content_hash)='')::int as missing_content_hash,
       count(*) filter (where source_manifest ? 'source_hash' and nullif(btrim(source_manifest->>'source_hash'),'') is not null)::int as nonempty_manifest_source_hash,
       count(*) filter (where jsonb_typeof(source_manifest) <> 'object')::int as non_object_manifests
from public.ie_source_imports;

-- Audit 7
select count(*)::int as quran_verses,
       count(*) filter (where nullif(btrim(arabic),'') is null)::int as arabic_gaps,
       count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is null)::int as english_gaps,
       count(*) filter (where nullif(btrim(transliteration),'') is null)::int as transliteration_gaps,
       (select count(*) from public.ie_quran_surahs)::int as surahs
from public.ie_quran_verses;

-- Audit 8
select source_refs->>'dataset' as source_dataset,
       count(*)::int as records,
       count(*) filter (where nullif(btrim(arabic),'') is null)::int as arabic_gaps,
       count(*) filter (where nullif(btrim(translations->>'en'),'') is null)::int as english_gaps,
       count(*) filter (where nullif(btrim(narrator),'') is null)::int as narrator_gaps,
       count(*) filter (where book_number is null)::int as book_number_gaps,
       count(*) filter (where nullif(btrim(source_refs->>'source_url'),'') is null)::int as source_url_gaps
from public.ie_hadiths
group by source_refs->>'dataset'
order by source_dataset;

-- Audit 9
select count(*) filter (where c.relrowsecurity)::int as rls_enabled,
       count(*) filter (where not c.relrowsecurity)::int as rls_disabled,
       count(*)::int as public_ie_tables
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_';
