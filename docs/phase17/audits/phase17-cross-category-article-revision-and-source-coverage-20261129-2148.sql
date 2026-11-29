-- Phase 17 cross-category article revision and source coverage audit
-- Read-only audit for the live MIFASK Supabase project
-- Schema was inspected before data queries
-- No DDL, DML, grants, policies, or RLS changes are included

-- 1. Confirm exact columns used by this audit
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_categories','ie_articles','ie_article_revisions','ie_article_sources','ie_sources')
order by table_name, ordinal_position;

-- 2. Article inventory and content structure
select
  count(*) as article_count,
  count(*) filter (where status='published') as published_count,
  count(*) filter (where status='review') as review_count,
  count(*) filter (where verification_status='verified') as verified_count,
  count(*) filter (where verification_status<>'verified') as unverified_count,
  count(*) filter (where jsonb_typeof(content)='array') as content_array_count,
  count(*) filter (where jsonb_typeof(content)<>'array') as non_array_content_count,
  count(*) filter (where jsonb_typeof(content)='array' and jsonb_array_length(content)=0) as empty_content_arrays,
  count(*) filter (where cardinality(reference_texts)=0) as no_reference_texts,
  count(*) filter (where reviewer_name is null or btrim(reviewer_name)='') as no_named_reviewer,
  count(*) filter (where verified_by is null or btrim(verified_by)='') as no_verifier
from public.ie_articles;

-- 3. Revision snapshot JSON shape
select
  jsonb_typeof(snapshot) as snapshot_json_type,
  count(*) as revision_rows,
  count(*) filter (where snapshot ? 'title') as with_title_key,
  count(*) filter (where snapshot ? 'content') as with_content_key,
  count(*) filter (where snapshot ? 'slug') as with_slug_key
from public.ie_article_revisions
group by jsonb_typeof(snapshot)
order by jsonb_typeof(snapshot);

-- 4. Per-article revision coverage and sequence integrity
select
  count(*) as article_count,
  count(*) filter (where coalesce(r.revision_count,0)=0) as articles_without_revisions,
  count(*) filter (where coalesce(r.revision_count,0)>0) as articles_with_revisions,
  coalesce(sum(r.revision_count),0) as total_revision_rows,
  count(*) filter (where coalesce(r.duplicate_revision_numbers,0)>0) as articles_with_duplicate_revision_numbers,
  count(*) filter (where coalesce(r.sequence_gaps,0)>0) as articles_with_revision_sequence_gaps
from public.ie_articles a
left join (
  select article_id,
         count(*) as revision_count,
         count(*)-count(distinct revision_number) as duplicate_revision_numbers,
         greatest(max(revision_number)-min(revision_number)+1-count(distinct revision_number),0) as sequence_gaps
  from public.ie_article_revisions
  group by article_id
) r on r.article_id=a.id;

-- 5. Articles whose existing revision snapshots omit the slug key
select
  a.slug,
  a.title,
  c.slug as category_slug,
  r.revision_number,
  r.created_at,
  jsonb_typeof(r.snapshot) as snapshot_json_type,
  r.snapshot ? 'title' as has_title_key,
  r.snapshot ? 'content' as has_content_key,
  r.snapshot ? 'slug' as has_slug_key
from public.ie_article_revisions r
join public.ie_articles a on a.id=r.article_id
left join public.ie_categories c on c.id=a.category_id
where jsonb_typeof(r.snapshot)='object'
  and not (r.snapshot ? 'slug')
order by c.slug,a.slug,r.revision_number;

-- 6. Articles with no revision snapshot
select
  a.slug,
  a.title,
  c.slug as category_slug,
  a.status,
  a.verification_status
from public.ie_articles a
left join public.ie_categories c on c.id=a.category_id
left join public.ie_article_revisions r on r.article_id=a.id
group by a.id,c.slug
having count(r.id)=0
order by c.slug,a.slug;

-- 7. Duplicate slug and normalized-title check
select
  count(*) as total_articles,
  count(*)-count(distinct slug) as duplicate_slug_excess,
  count(*)-count(distinct lower(btrim(title))) as duplicate_normalized_title_excess
from public.ie_articles;

-- 8. Category-level article and revision coverage
select
  c.slug as category_slug,
  c.name as category_name,
  count(a.id) as article_count,
  count(a.id) filter(where a.verification_status='verified') as verified_count,
  count(a.id) filter(where a.status='review') as review_count,
  count(a.id) filter(where a.status='published') as published_count,
  count(a.id) filter(where a.id is not null and coalesce(r.revision_count,0)=0) as without_revision_count,
  coalesce(sum(r.revision_count),0) as revision_rows
from public.ie_categories c
left join public.ie_articles a on a.category_id=c.id
left join (
  select article_id,count(*) as revision_count
  from public.ie_article_revisions
  group by article_id
) r on r.article_id=a.id
group by c.id,c.slug,c.name
order by c.slug;

-- 9. Category-level source-link coverage and citation quality
with link_summary as (
  select
    als.article_id,
    count(*) as source_link_count,
    count(*) filter (where als.citation_detail is null or btrim(als.citation_detail)='') as missing_link_citation_detail,
    count(*) filter (where s.url is null or s.url !~ '^https://') as missing_or_non_https_url
  from public.ie_article_sources als
  join public.ie_sources s on s.id=als.source_id
  group by als.article_id
)
select
  c.slug as category_slug,
  count(a.id) as article_count,
  count(a.id) filter (where coalesce(ls.source_link_count,0)>0) as articles_with_sources,
  count(a.id) filter (where coalesce(ls.source_link_count,0)=0) as articles_without_sources,
  coalesce(sum(ls.source_link_count),0) as source_link_rows,
  coalesce(sum(ls.missing_link_citation_detail),0) as missing_link_citation_details,
  coalesce(sum(ls.missing_or_non_https_url),0) as missing_or_non_https_source_urls
from public.ie_categories c
left join public.ie_articles a on a.category_id=c.id
left join link_summary ls on ls.article_id=a.id
group by c.id,c.slug
order by c.slug;

-- 10. RLS status for all public ie_ tables
select
  count(*) as ie_table_count,
  count(*) filter (where c.relrowsecurity) as rls_enabled_count,
  count(*) filter (where not c.relrowsecurity) as rls_disabled_count
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relkind='r'
  and c.relname like 'ie\_%' escape '\';
