-- Phase 17 read-only audit: article revision snapshot, publication gate and source integrity
-- Schema-first statement, followed by five read-only data audits.
-- Project: honsqapwikfghoubwhcf
-- Observed: 2026-11-30 10:37 Africa/Lagos
-- No INSERT, UPDATE, DELETE, DDL, policy or grant statements are present.

-- Statement 1
SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions','ie_categories')
ORDER BY table_name, ordinal_position;

-- Statement 2
WITH latest AS (
  SELECT DISTINCT ON (article_id) article_id, revision_number, snapshot, created_at
  FROM public.ie_article_revisions
  ORDER BY article_id, revision_number DESC, created_at DESC, id DESC
)
SELECT a.slug, a.title, a.status AS current_status, a.verification_status,
       l.revision_number AS latest_revision, l.created_at AS revision_created_at,
       a.updated_at AS article_updated_at,
       (a.content IS DISTINCT FROM l.snapshot->'content') AS content_differs,
       (a.slug IS DISTINCT FROM l.snapshot->>'slug') AS slug_differs,
       (a.status IS DISTINCT FROM l.snapshot->>'status') AS status_differs,
       (l.snapshot ? 'slug') AS snapshot_has_slug,
       (l.snapshot ? 'content') AS snapshot_has_content,
       jsonb_typeof(a.content) AS current_content_type,
       jsonb_typeof(l.snapshot->'content') AS snapshot_content_type,
       CASE WHEN jsonb_typeof(a.content)='array' THEN jsonb_array_length(a.content) END AS current_block_count,
       CASE WHEN jsonb_typeof(l.snapshot->'content')='array' THEN jsonb_array_length(l.snapshot->'content') END AS snapshot_block_count,
       round(extract(epoch FROM (a.updated_at-l.created_at))*1000,3) AS updated_minus_snapshot_ms
FROM public.ie_articles a
JOIN latest l ON l.article_id=a.id
WHERE a.content IS DISTINCT FROM l.snapshot->'content'
   OR a.slug IS DISTINCT FROM l.snapshot->>'slug'
   OR a.status IS DISTINCT FROM l.snapshot->>'status'
ORDER BY a.slug;

-- Statement 3
SELECT status, verification_status,
       count(*) AS articles,
       count(*) FILTER (WHERE reviewer_name IS NULL OR btrim(reviewer_name)='') AS missing_reviewer,
       count(*) FILTER (WHERE verified_by IS NULL OR btrim(verified_by)='') AS missing_verified_by,
       count(*) FILTER (WHERE verified_at IS NULL) AS missing_verified_at,
       count(*) FILTER (WHERE published_at IS NOT NULL) AS with_published_at
FROM public.ie_articles
GROUP BY status, verification_status
ORDER BY status, verification_status;

-- Statement 4
SELECT count(*) AS links,
       count(*) FILTER (WHERE s.url IS NULL OR btrim(s.url)='') AS missing_url,
       count(*) FILTER (WHERE s.url !~* '^https://') AS non_https_url,
       count(*) FILTER (WHERE s.citation IS NULL OR btrim(s.citation)='') AS missing_source_citation,
       count(*) FILTER (WHERE als.citation_detail IS NULL OR btrim(als.citation_detail)='') AS missing_link_locator,
       count(DISTINCT s.id) AS distinct_sources
FROM public.ie_article_sources als
JOIN public.ie_sources s ON s.id=als.source_id
JOIN public.ie_articles a ON a.id=als.article_id;

-- Statement 5
SELECT s.title, s.source_type, s.url,
       (s.citation IS NULL OR btrim(s.citation)='') AS citation_missing,
       left(coalesce(s.notes,''),180) AS notes_excerpt
FROM public.ie_sources s
LEFT JOIN public.ie_article_sources als ON als.source_id=s.id
WHERE als.source_id IS NULL
ORDER BY s.title;

-- Statement 6
WITH per_article AS (
 SELECT a.id, a.slug, count(r.id) AS revision_count,
        count(DISTINCT r.revision_number) AS distinct_revision_numbers,
        min(r.revision_number) AS min_revision,
        max(r.revision_number) AS max_revision
 FROM public.ie_articles a
 LEFT JOIN public.ie_article_revisions r ON r.article_id=a.id
 GROUP BY a.id,a.slug
)
SELECT count(*) AS article_count,
       count(*) FILTER (WHERE revision_count=0) AS no_revision_articles,
       count(*) FILTER (WHERE revision_count>0) AS with_revisions,
       count(*) FILTER (WHERE revision_count<>distinct_revision_numbers) AS duplicate_revision_number_articles,
       count(*) FILTER (WHERE revision_count>0 AND (min_revision<>1 OR max_revision<>revision_count)) AS non_contiguous_revision_articles,
       sum(revision_count) AS revision_rows
FROM per_article;
