SELECT c.slug, c.name, COUNT(a.id)::int AS article_count,
       COUNT(a.id) FILTER (WHERE a.status = 'published')::int AS published_count,
       COUNT(a.id) FILTER (WHERE a.status <> 'published')::int AS nonpublished_count,
       COUNT(a.id) FILTER (WHERE a.verification_status = 'verified')::int AS verified_count,
       COUNT(a.id) FILTER (WHERE a.verification_status <> 'verified' OR a.verification_status IS NULL)::int AS not_verified_count,
       COUNT(a.id) FILTER (WHERE a.reviewer_name IS NULL OR btrim(a.reviewer_name) = '')::int AS missing_reviewer_count
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id = c.id
GROUP BY c.slug, c.name, c.sort_order
ORDER BY c.sort_order, c.slug;

SELECT COUNT(*)::int AS article_source_links,
       COUNT(DISTINCT article_id)::int AS articles_with_sources,
       COUNT(*) FILTER (WHERE citation_detail IS NULL OR btrim(citation_detail) = '')::int AS missing_citation_detail,
       COUNT(*) FILTER (WHERE s.id IS NULL)::int AS dangling_source_links,
       COUNT(*) FILTER (WHERE s.url IS NULL OR btrim(s.url) = '')::int AS missing_source_urls,
       COUNT(*) FILTER (WHERE s.url IS NOT NULL AND s.url !~* '^https://')::int AS non_https_source_urls,
       COUNT(DISTINCT source_id)::int AS distinct_sources
FROM public.ie_article_sources als
LEFT JOIN public.ie_sources s ON s.id = als.source_id;

SELECT COUNT(*)::int AS revision_rows,
       COUNT(DISTINCT article_id)::int AS articles_with_revisions,
       COUNT(*) FILTER (WHERE jsonb_typeof(snapshot) <> 'object')::int AS non_object_snapshots,
       COUNT(*) FILTER (WHERE NOT (snapshot ? 'title'))::int AS snapshots_missing_title,
       COUNT(*) FILTER (WHERE NOT (snapshot ? 'content'))::int AS snapshots_missing_content,
       COUNT(*) FILTER (WHERE NOT (snapshot ? 'slug'))::int AS snapshots_missing_slug,
       COUNT(*) FILTER (WHERE snapshot->>'title' IS NULL OR btrim(snapshot->>'title') = '')::int AS empty_snapshot_titles,
       COUNT(*) FILTER (WHERE snapshot->'content' IS NULL OR snapshot->'content' = 'null'::jsonb)::int AS null_snapshot_content
FROM public.ie_article_revisions;

SELECT a.status, a.verification_status,
       COUNT(*)::int AS article_count,
       COUNT(*) FILTER (WHERE als.article_id IS NULL)::int AS articles_without_source_links
FROM public.ie_articles a
LEFT JOIN (SELECT DISTINCT article_id FROM public.ie_article_sources) als ON als.article_id = a.id
GROUP BY a.status, a.verification_status
ORDER BY a.status, a.verification_status;

WITH latest AS (
  SELECT DISTINCT ON (article_id) article_id, revision_number, snapshot, created_at
  FROM public.ie_article_revisions
  ORDER BY article_id, revision_number DESC, created_at DESC, id DESC
)
SELECT COUNT(*)::int AS articles_with_latest_revision,
       COUNT(*) FILTER (WHERE NOT (l.snapshot ? 'slug'))::int AS latest_snapshots_missing_slug,
       COUNT(*) FILTER (WHERE l.snapshot->>'title' IS DISTINCT FROM a.title)::int AS title_drift,
       COUNT(*) FILTER (WHERE l.snapshot->'content' IS DISTINCT FROM a.content)::int AS content_drift,
       COUNT(*) FILTER (WHERE l.snapshot->>'slug' IS DISTINCT FROM a.slug)::int AS slug_drift,
       COUNT(*) FILTER (WHERE l.snapshot->>'status' IS DISTINCT FROM a.status)::int AS status_drift
FROM latest l
JOIN public.ie_articles a ON a.id = l.article_id;

SELECT key AS snapshot_key, COUNT(*)::int AS revision_count
FROM public.ie_article_revisions r
CROSS JOIN LATERAL jsonb_object_keys(r.snapshot) AS k(key)
GROUP BY key
ORDER BY key;

SELECT COUNT(*)::int AS source_catalog_rows,
       COUNT(*) FILTER (WHERE als.source_id IS NULL)::int AS unlinked_catalog_sources,
       COUNT(*) FILTER (WHERE s.url IS NULL OR btrim(s.url) = '')::int AS catalog_sources_without_url,
       COUNT(*) FILTER (WHERE s.url IS NOT NULL AND s.url !~* '^https://')::int AS catalog_non_https_urls,
       COUNT(*) FILTER (WHERE s.url IS NOT NULL AND s.url IN (
         SELECT url FROM public.ie_sources WHERE url IS NOT NULL GROUP BY url HAVING COUNT(*) > 1
       ))::int AS rows_with_duplicate_urls
FROM public.ie_sources s
LEFT JOIN (SELECT DISTINCT source_id FROM public.ie_article_sources) als ON als.source_id = s.id;

SELECT article_id, COUNT(*)::int AS revision_count,
       COUNT(DISTINCT revision_number)::int AS distinct_revision_numbers,
       MIN(revision_number)::int AS first_revision,
       MAX(revision_number)::int AS last_revision
FROM public.ie_article_revisions
GROUP BY article_id
HAVING COUNT(*) <> COUNT(DISTINCT revision_number)
    OR MAX(revision_number) - MIN(revision_number) + 1 <> COUNT(DISTINCT revision_number)
ORDER BY article_id;

WITH latest AS (
  SELECT DISTINCT ON (r.article_id) r.article_id, r.revision_number, r.snapshot, r.created_at
  FROM public.ie_article_revisions r
  ORDER BY r.article_id, r.revision_number DESC, r.created_at DESC, r.id DESC
)
SELECT a.slug, a.title, a.status AS current_status, l.snapshot->>'status' AS snapshot_status,
       a.verification_status AS current_verification, l.snapshot->>'verification_status' AS snapshot_verification,
       l.revision_number, l.created_at AS snapshot_created_at,
       (l.snapshot->'content' IS DISTINCT FROM a.content) AS content_differs,
       (l.snapshot->>'slug' IS DISTINCT FROM a.slug) AS slug_differs,
       (l.snapshot->>'status' IS DISTINCT FROM a.status) AS status_differs
FROM latest l
JOIN public.ie_articles a ON a.id = l.article_id
WHERE l.snapshot->'content' IS DISTINCT FROM a.content
   OR l.snapshot->>'slug' IS DISTINCT FROM a.slug
   OR l.snapshot->>'status' IS DISTINCT FROM a.status
ORDER BY a.slug;

SELECT s.id, s.source_type, s.title, s.citation, s.url, s.notes, s.reliability_note
FROM public.ie_sources s
LEFT JOIN public.ie_article_sources als ON als.source_id = s.id
WHERE als.source_id IS NULL
ORDER BY s.title;
