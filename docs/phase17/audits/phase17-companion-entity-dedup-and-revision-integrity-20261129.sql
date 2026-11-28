-- Phase 17: Companion entity deduplication candidates and revision integrity
-- Date: 2026-11-29
-- Read-only audit. No INSERT, UPDATE, DELETE, DDL, grants, or policy changes.
-- Schema inspected first:
--   ie_articles.content is jsonb (array for the audited Companion records)
--   ie_articles.reviewer_name/status/verification_status are text
--   ie_categories.slug identifies the companions category
--   ie_article_sources(article_id, source_id, citation_detail)
--   ie_sources(title, source_type, url, citation)
--   ie_article_revisions(article_id, revision_number, snapshot, changed_by, change_note, created_at)
-- Snapshot is a JSON object; its historical article body is snapshot->'content'.

with companion_articles as (
  select a.id, a.slug, a.title, a.status, a.verification_status,
         a.reviewer_name, a.content
  from public.ie_articles a
  join public.ie_categories c on c.id = a.category_id
  where c.slug = 'companions'
),
latest_revision as (
  select distinct on (r.article_id)
         r.article_id, r.revision_number, r.snapshot, r.created_at
  from public.ie_article_revisions r
  join companion_articles a on a.id = r.article_id
  order by r.article_id, r.revision_number desc, r.created_at desc
),
category_summary as (
  select
    count(*) as article_count,
    count(*) filter (where a.status = 'published') as published_count,
    count(*) filter (where a.verification_status = 'verified') as verified_count,
    count(*) filter (where nullif(btrim(a.reviewer_name), '') is not null) as named_reviewer_count,
    count(*) filter (
      where not exists (
        select 1 from public.ie_article_sources s where s.article_id = a.id
      )
    ) as no_source_link_count,
    (select count(*) from public.ie_article_sources s
      join companion_articles ca on ca.id = s.article_id) as source_link_rows
  from companion_articles a
),
revision_summary as (
  select
    count(*) as article_count,
    count(*) filter (where l.article_id is null) as articles_without_revision,
    count(*) filter (where l.article_id is not null) as articles_with_revision,
    count(*) filter (
      where l.article_id is not null
        and l.snapshot->'content' is not distinct from a.content
    ) as latest_snapshot_content_matches,
    count(*) filter (
      where l.article_id is not null
        and l.snapshot->'content' is distinct from a.content
    ) as latest_snapshot_content_mismatches,
    count(*) filter (
      where l.article_id is not null
        and l.snapshot->>'title' is distinct from a.title
    ) as latest_snapshot_title_mismatches,
    (select count(*) from public.ie_article_revisions r
      join companion_articles ca on ca.id = r.article_id) as total_revision_rows
  from companion_articles a
  left join latest_revision l on l.article_id = a.id
),
shared_source_pairs as (
  select a.slug as article_a, b.slug as article_b,
         s.title as shared_source_title, s.source_type, s.url
  from companion_articles a
  join public.ie_article_sources x on x.article_id = a.id
  join public.ie_sources s on s.id = x.source_id
  join public.ie_article_sources y on y.source_id = s.id
  join companion_articles b on b.id = y.article_id and b.id > a.id
  group by a.slug, b.slug, s.title, s.source_type, s.url
),
salman_pair as (
  select a.slug, a.title, a.status, a.verification_status,
         jsonb_typeof(a.content) as content_type,
         case when jsonb_typeof(a.content) = 'array'
              then jsonb_array_length(a.content) end as content_paragraphs,
         (select count(*) from public.ie_article_sources x where x.article_id = a.id) as source_link_count,
         (select count(*) from public.ie_article_revisions r where r.article_id = a.id) as revision_count,
         (select l.snapshot->'content' is not distinct from a.content
            from latest_revision l where l.article_id = a.id) as latest_snapshot_content_matches,
         exists (
           select 1
           from public.ie_article_sources x
           join public.ie_sources s on s.id = x.source_id
           where x.article_id = a.id
             and s.url = 'https://islamansiklopedisi.org.tr/selman-i-farisi'
         ) as has_shared_tdv_reference,
         exists (
           select 1
           from public.ie_article_sources x
           join public.ie_sources s on s.id = x.source_id
           where x.article_id = a.id
             and s.url = 'https://sunnah.com/riyadussalihin:148'
         ) as has_riyad_148_pointer
  from companion_articles a
  where a.slug in (
    'companion-salman-al-farisi-reference-index',
    'companion-salman-reference-index'
  )
)
select jsonb_build_object(
  'companion_category', (select to_jsonb(cs) from category_summary cs),
  'revision_integrity', (select to_jsonb(rs) from revision_summary rs),
  'shared_source_pairs', coalesce((
    select jsonb_agg(to_jsonb(p) order by p.article_a, p.article_b, p.url)
    from shared_source_pairs p
  ), '[]'::jsonb),
  'salman_entity_review_candidates', coalesce((
    select jsonb_agg(to_jsonb(sp) order by sp.slug)
    from salman_pair sp
  ), '[]'::jsonb),
  'salman_content_arrays_equal', (
    select a.content = b.content
    from companion_articles a
    join companion_articles b
      on a.slug = 'companion-salman-al-farisi-reference-index'
     and b.slug = 'companion-salman-reference-index'
  )
) as phase17_companion_audit;
