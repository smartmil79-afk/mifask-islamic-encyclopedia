-- Phase 17: CMS revision-history and snapshot integrity audit
-- Date: 2026-11-29
-- Read-only SELECT statements. No database changes are performed.
-- Snapshot comparison intentionally checks only keys actually present in each snapshot.
-- Volatile identity/timestamp keys and the separately compared source_ids key are excluded.

-- 1. Article/revision coverage and latest-snapshot counts.
with latest as (
  select distinct on (article_id)
         article_id, revision_number, snapshot, created_at
  from public.ie_article_revisions
  order by article_id, revision_number desc, created_at desc
)
select
  (select count(*)::int from public.ie_articles) as total_articles,
  (select count(*)::int from public.ie_article_revisions) as total_revision_rows,
  count(l.article_id)::int as articles_with_revisions,
  ((select count(*) from public.ie_articles) - count(l.article_id))::int as articles_without_revisions,
  count(l.article_id)::int as articles_with_latest_snapshot
from public.ie_articles a
left join latest l on l.article_id = a.id;

-- 2. Exact articles without any revision snapshot.
select
  a.slug,
  a.title,
  c.name as category,
  a.status,
  a.verification_status,
  a.reviewer_name
from public.ie_articles a
left join public.ie_categories c on c.id = a.category_id
left join public.ie_article_revisions r on r.article_id = a.id
where r.id is null
order by c.name, a.slug;

-- 3. Revision-number integrity summary.
with per_article as (
  select
    article_id,
    count(*)::int as revisions,
    count(distinct revision_number)::int as distinct_numbers,
    min(revision_number) as min_revision,
    max(revision_number) as max_revision,
    count(*) - count(distinct revision_number) as duplicate_number_rows
  from public.ie_article_revisions
  group by article_id
)
select
  count(*)::int as articles_with_revisions,
  sum(revisions)::int as total_revision_rows,
  count(*) filter (where duplicate_number_rows > 0)::int as articles_with_duplicate_revision_numbers,
  coalesce(sum(duplicate_number_rows), 0)::int as duplicate_revision_number_rows,
  count(*) filter (
    where min_revision <> 1 or max_revision <> distinct_numbers
  )::int as articles_with_noncontiguous_numbering
from per_article;

-- 4. Latest snapshot field-value differences, limited to keys actually present.
with latest as (
  select distinct on (article_id)
         article_id, revision_number, snapshot
  from public.ie_article_revisions
  order by article_id, revision_number desc, created_at desc
),
diff as (
  select
    a.id,
    a.slug,
    a.title,
    c.name as category,
    l.revision_number,
    bool_or(s.key = 'content' and s.value is distinct from to_jsonb(a)->s.key) as content_diff,
    bool_or(s.key = 'reference_texts' and s.value is distinct from to_jsonb(a)->s.key) as reference_diff,
    bool_or(s.key = 'summary' and s.value is distinct from to_jsonb(a)->s.key) as summary_diff,
    array_agg(s.key order by s.key) filter (
      where s.key not in ('id','created_at','updated_at','source_ids')
        and s.value is distinct from to_jsonb(a)->s.key
    ) as differing_fields
  from public.ie_articles a
  join latest l on l.article_id = a.id
  left join public.ie_categories c on c.id = a.category_id
  cross join lateral jsonb_each(l.snapshot) s
  group by a.id, a.slug, a.title, c.name, l.revision_number
)
select
  count(*) filter (
    where coalesce(cardinality(differing_fields), 0) > 0
  )::int as articles_with_snapshot_field_differences,
  count(*) filter (
    where coalesce(content_diff, false)
       or coalesce(reference_diff, false)
       or coalesce(summary_diff, false)
  )::int as articles_with_content_or_reference_differences,
  count(*) filter (
    where not coalesce(content_diff, false)
      and not coalesce(reference_diff, false)
      and not coalesce(summary_diff, false)
      and coalesce(cardinality(differing_fields), 0) > 0
  )::int as metadata_only_differences,
  count(*) filter (where content_diff)::int as content_json_differences,
  count(*) filter (where reference_diff)::int as reference_text_differences,
  count(*) filter (where summary_diff)::int as summary_differences
from diff;

-- 5. Exact list of articles whose latest saved snapshot differs on content-bearing fields.
with latest as (
  select distinct on (article_id)
         article_id, revision_number, snapshot
  from public.ie_article_revisions
  order by article_id, revision_number desc, created_at desc
),
diff as (
  select
    a.id,
    a.slug,
    a.title,
    c.name as category,
    l.revision_number,
    bool_or(s.key = 'content' and s.value is distinct from to_jsonb(a)->s.key) as content_diff,
    bool_or(s.key = 'reference_texts' and s.value is distinct from to_jsonb(a)->s.key) as reference_diff,
    bool_or(s.key = 'summary' and s.value is distinct from to_jsonb(a)->s.key) as summary_diff,
    array_agg(s.key order by s.key) filter (
      where s.key not in ('id','created_at','updated_at','source_ids')
        and s.value is distinct from to_jsonb(a)->s.key
    ) as differing_fields
  from public.ie_articles a
  join latest l on l.article_id = a.id
  left join public.ie_categories c on c.id = a.category_id
  cross join lateral jsonb_each(l.snapshot) s
  group by a.id, a.slug, a.title, c.name, l.revision_number
)
select slug, title, category, revision_number,
       content_diff, reference_diff, summary_diff, differing_fields
from diff
where coalesce(content_diff, false)
   or coalesce(reference_diff, false)
   or coalesce(summary_diff, false)
order by category, slug;

-- 6. Snapshot source_ids are compared separately with the current article-source links.
with latest as (
  select distinct on (article_id)
         article_id, revision_number, snapshot
  from public.ie_article_revisions
  order by article_id, revision_number desc, created_at desc
),
current_sources as (
  select article_id, array_agg(source_id::text order by source_id::text) as source_ids
  from public.ie_article_sources
  group by article_id
),
snapshot_sources as (
  select
    l.article_id,
    l.revision_number,
    array(
      select jsonb_array_elements_text(l.snapshot->'source_ids')
      order by 1
    ) as source_ids
  from latest l
  where jsonb_typeof(l.snapshot->'source_ids') = 'array'
)
select
  count(*)::int as latest_snapshots_with_source_ids,
  count(*) filter (
    where coalesce(s.source_ids, array[]::text[]) =
          coalesce(c.source_ids, array[]::text[])
  )::int as source_sets_match,
  count(*) filter (
    where coalesce(s.source_ids, array[]::text[]) <>
          coalesce(c.source_ids, array[]::text[])
  )::int as source_sets_differ
from snapshot_sources s
left join current_sources c on c.article_id = s.article_id;

-- 7. Source-catalog URL quality and article coverage.
select
  (select count(*)::int from public.ie_sources) as source_records,
  count(*) filter (where url is null)::int as null_url_sources,
  count(*) filter (
    where url is not null and url !~* '^https?://'
  )::int as non_http_url_sources,
  count(*) filter (where url ~* '^http://')::int as http_url_sources,
  count(distinct lower(url)) filter (where url is not null)::int as distinct_nonnull_urls,
  (select count(*)::int from public.ie_article_sources) as article_source_links,
  (select count(distinct article_id)::int from public.ie_article_sources) as articles_with_sources
from public.ie_sources;

-- 8. Editorial state; publication is not scholarly verification.
select
  count(*)::int as total_articles,
  count(*) filter (
    where reviewer_name is null or btrim(reviewer_name) = ''
  )::int as missing_reviewer,
  count(*) filter (where verification_status = 'verified')::int as verified_articles,
  count(*) filter (
    where status = 'published' and verification_status <> 'verified'
  )::int as published_but_not_verified
from public.ie_articles;
