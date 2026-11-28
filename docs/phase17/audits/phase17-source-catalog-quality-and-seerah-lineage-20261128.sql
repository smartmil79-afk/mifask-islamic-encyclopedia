-- Phase 17: source catalog quality and Seerah import-lineage audit
-- Date: 2026-11-28
-- Read-only. Schema was inspected before authoring:
-- ie_sources(id, source_type, title, citation, url, notes, reliability_note, created_at)
-- ie_article_sources(article_id, source_id, citation_detail)
-- ie_source_imports(id, source_name, source_site, source_path, dataset_key,
--   import_version, status, records_total, records_imported, records_skipped,
--   content_hash, notes, source_manifest, started_at, completed_at, created_at, updated_at)
-- ie_seerah_events(id, title, source_refs, metadata, source_import_id, updated_at)
-- No rows, grants, policies, RLS, or schema objects are modified.

-- 1. Catalog-wide quality and article-link coverage.
WITH source_quality AS (
  SELECT
    s.id,
    s.source_type,
    s.title,
    s.citation,
    s.url,
    s.notes,
    s.reliability_note,
    count(ass.article_id)::integer AS linked_articles,
    count(*) FILTER (
      WHERE ass.citation_detail IS NOT NULL AND btrim(ass.citation_detail) <> ''
    )::integer AS detailed_links
  FROM public.ie_sources AS s
  LEFT JOIN public.ie_article_sources AS ass ON ass.source_id = s.id
  GROUP BY s.id
),
duplicate_urls AS (
  SELECT lower(btrim(url)) AS normalized_url, count(*)::integer AS n
  FROM public.ie_sources
  WHERE url IS NOT NULL AND btrim(url) <> ''
  GROUP BY lower(btrim(url))
  HAVING count(*) > 1
)
SELECT jsonb_build_object(
  'source_rows', count(*),
  'null_url', count(*) FILTER (WHERE url IS NULL),
  'blank_url', count(*) FILTER (WHERE url IS NOT NULL AND btrim(url) = ''),
  'non_http_url', count(*) FILTER (
    WHERE url IS NOT NULL AND btrim(url) <> '' AND url !~* '^https?://'
  ),
  'blank_citation', count(*) FILTER (WHERE citation IS NULL OR btrim(citation) = ''),
  'blank_reliability_note', count(*) FILTER (
    WHERE reliability_note IS NULL OR btrim(reliability_note) = ''
  ),
  'unlinked_sources', count(*) FILTER (WHERE linked_articles = 0),
  'sources_linked_to_articles', count(*) FILTER (WHERE linked_articles > 0),
  'source_type_groups', (
    SELECT COALESCE(
      jsonb_agg(jsonb_build_object('source_type', source_type, 'n', n) ORDER BY source_type),
      '[]'::jsonb
    )
    FROM (
      SELECT source_type, count(*)::integer AS n
      FROM public.ie_sources
      GROUP BY source_type
    ) AS types
  ),
  'duplicate_url_groups', (SELECT count(*) FROM duplicate_urls),
  'duplicate_url_rows', (SELECT COALESCE(sum(n), 0) FROM duplicate_urls),
  'article_links', (SELECT count(*) FROM public.ie_article_sources),
  'links_without_citation_detail', (
    SELECT count(*)
    FROM public.ie_article_sources
    WHERE citation_detail IS NULL OR btrim(citation_detail) = ''
  )
) AS source_catalog_quality
FROM source_quality;

-- 2. Explicit exception register: do not automatically delete or attach these.
WITH source_quality AS (
  SELECT
    s.id, s.source_type, s.title, s.citation, s.url, s.reliability_note,
    count(ass.article_id)::integer AS linked_articles
  FROM public.ie_sources AS s
  LEFT JOIN public.ie_article_sources AS ass ON ass.source_id = s.id
  GROUP BY s.id
)
SELECT
  title,
  source_type,
  url,
  citation,
  reliability_note,
  linked_articles
FROM source_quality
WHERE url IS NULL
   OR btrim(url) = ''
   OR url !~* '^https?://'
   OR citation IS NULL
   OR btrim(citation) = ''
   OR reliability_note IS NULL
   OR btrim(reliability_note) = ''
   OR linked_articles = 0
ORDER BY source_type, title;

-- 3. Duplicate absolute source URLs, if any.
SELECT lower(btrim(url)) AS normalized_url, count(*)::integer AS source_rows
FROM public.ie_sources
WHERE url IS NOT NULL AND btrim(url) <> ''
GROUP BY lower(btrim(url))
HAVING count(*) > 1
ORDER BY normalized_url;

-- 4. Seerah source-import ledger reconciliation.
-- A linked import ID proves a recorded relationship, not that unlinked rows
-- were historically imported. Do not infer or backfill IDs from title similarity.
SELECT
  si.id AS source_import_id,
  si.dataset_key,
  si.status,
  si.records_total,
  si.records_imported,
  si.records_skipped,
  si.content_hash IS NOT NULL AS content_hash_present,
  si.source_manifest->>'entry_type' AS entry_type,
  si.source_manifest->>'reference_count' AS declared_reference_count,
  count(se.id)::integer AS currently_linked_seerah_rows,
  COALESCE(
    jsonb_agg(jsonb_build_object('id', se.id, 'title', se.title)
      ORDER BY se.id) FILTER (WHERE se.id IS NOT NULL),
    '[]'::jsonb
  ) AS linked_events
FROM public.ie_source_imports AS si
LEFT JOIN public.ie_seerah_events AS se ON se.source_import_id = si.id
WHERE si.dataset_key = 'seerah-quran-reference-index-v1'
GROUP BY si.id, si.dataset_key, si.status, si.records_total, si.records_imported,
         si.records_skipped, si.content_hash, si.source_manifest;

-- 5. Seerah rows without an import link, preserving their existing source refs.
SELECT
  id,
  title,
  source_import_id,
  jsonb_typeof(source_refs) AS source_refs_type,
  CASE
    WHEN jsonb_typeof(source_refs) = 'array' THEN jsonb_array_length(source_refs)
    ELSE NULL
  END AS source_reference_count,
  metadata->>'editorial_status' AS editorial_status,
  metadata->>'verification_status' AS verification_status
FROM public.ie_seerah_events
WHERE source_import_id IS NULL
ORDER BY id;
