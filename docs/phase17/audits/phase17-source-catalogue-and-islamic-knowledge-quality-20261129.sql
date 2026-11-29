-- Phase 17: CMS source-catalogue quality and Companion/Islamic-knowledge coverage
-- Read-only audit. Schema verified via Supabase list_tables (2026-11-29):
-- ie_sources(id, source_type, title, citation, url, notes, reliability_note, created_at)
-- ie_article_sources(article_id, source_id, citation_detail)
-- ie_articles(id, slug, title, category_id, status, reviewer_name, verification_status)
-- ie_categories(id, slug, name, ...)
-- No writes, DDL, policy changes, or RLS changes.

-- 1. Source catalogue quality by source type.
SELECT
  s.source_type,
  COUNT(DISTINCT s.id) AS source_records,
  COUNT(DISTINCT s.id) FILTER (WHERE s.url IS NOT NULL) AS records_with_url,
  COUNT(DISTINCT lower(btrim(s.url))) FILTER (WHERE s.url IS NOT NULL) AS distinct_normalized_urls,
  COUNT(DISTINCT s.id) FILTER (WHERE s.citation IS NULL OR btrim(s.citation) = '') AS missing_citation,
  COUNT(DISTINCT s.id) FILTER (WHERE s.notes IS NULL OR btrim(s.notes) = '') AS missing_notes,
  COUNT(DISTINCT s.id) FILTER (WHERE s.reliability_note IS NULL OR btrim(s.reliability_note) = '') AS missing_reliability_note,
  COUNT(DISTINCT l.source_id) AS linked_source_records,
  COUNT(l.source_id) AS article_link_rows
FROM public.ie_sources s
LEFT JOIN public.ie_article_sources l ON l.source_id = s.id
GROUP BY s.source_type
ORDER BY s.source_type;

-- 2. URL scheme and normalization hygiene.
SELECT
  COUNT(*) AS total_sources,
  COUNT(*) FILTER (WHERE url IS NULL) AS null_url_placeholders,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND url ~* '^https://') AS https_urls,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND url ~* '^http://') AS http_urls,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND url !~* '^https?://') AS other_or_missing_scheme,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND url <> btrim(url)) AS urls_with_outer_whitespace,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND url ~ '[[:space:]]') AS urls_with_any_whitespace,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND position('#' IN url) > 0) AS urls_with_fragments,
  COUNT(*) FILTER (WHERE url IS NOT NULL AND position('?' IN url) > 0) AS urls_with_query_strings
FROM public.ie_sources;

-- 3. Duplicate normalized source URLs (reported, never auto-merged).
SELECT
  lower(btrim(url)) AS normalized_url,
  COUNT(*) AS source_record_count,
  array_agg(title ORDER BY title) AS source_titles,
  array_agg(source_type ORDER BY source_type) AS source_types
FROM public.ie_sources
WHERE url IS NOT NULL
GROUP BY lower(btrim(url))
HAVING COUNT(*) > 1
ORDER BY source_record_count DESC, normalized_url;

-- 4. Explicit source records without an article link, retaining NULL-URL placeholders.
SELECT
  s.id,
  s.source_type,
  s.title,
  s.url,
  s.citation,
  s.notes,
  s.reliability_note
FROM public.ie_sources s
WHERE NOT EXISTS (
  SELECT 1 FROM public.ie_article_sources l WHERE l.source_id = s.id
)
ORDER BY s.url NULLS FIRST, s.title;

-- 5. Article/source coverage by category and editorial state.
SELECT
  c.slug AS category_slug,
  c.name AS category_name,
  COUNT(DISTINCT a.id) AS article_count,
  COUNT(DISTINCT a.id) FILTER (WHERE a.status = 'published') AS published_articles,
  COUNT(DISTINCT a.id) FILTER (WHERE a.verification_status = 'verified') AS verified_articles,
  COUNT(DISTINCT a.id) FILTER (WHERE a.reviewer_name IS NOT NULL AND btrim(a.reviewer_name) <> '') AS named_reviewers,
  COUNT(DISTINCT a.id) FILTER (WHERE l.source_id IS NOT NULL) AS articles_with_sources,
  COUNT(l.source_id) AS article_source_link_rows
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id = c.id
LEFT JOIN public.ie_article_sources l ON l.article_id = a.id
GROUP BY c.id, c.slug, c.name
ORDER BY c.name;

-- 6. Source-link referential and duplicate-pair integrity.
SELECT
  COUNT(*) AS article_source_link_rows,
  COUNT(*) FILTER (WHERE a.id IS NULL) AS links_without_article,
  COUNT(*) FILTER (WHERE s.id IS NULL) AS links_without_source,
  COUNT(*) - COUNT(DISTINCT (l.article_id, l.source_id)) AS duplicate_article_source_pairs
FROM public.ie_article_sources l
LEFT JOIN public.ie_articles a ON a.id = l.article_id
LEFT JOIN public.ie_sources s ON s.id = l.source_id;

-- 7. Source provenance completeness for Companion and Islamic-knowledge articles.
SELECT
  c.slug AS category_slug,
  a.slug AS article_slug,
  a.verification_status,
  CASE WHEN a.reviewer_name IS NULL OR btrim(a.reviewer_name) = '' THEN false ELSE true END AS has_named_reviewer,
  COUNT(l.source_id) AS source_link_count,
  COUNT(*) FILTER (
    WHERE s.id IS NOT NULL AND (
      s.citation IS NULL OR btrim(s.citation) = '' OR
      s.reliability_note IS NULL OR btrim(s.reliability_note) = ''
    )
  ) AS linked_sources_missing_citation_or_reliability_note
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id = a.category_id
LEFT JOIN public.ie_article_sources l ON l.article_id = a.id
LEFT JOIN public.ie_sources s ON s.id = l.source_id
WHERE c.slug IN ('companions', 'aqeedah', 'fiqh', 'hadith', 'history', 'muslim-life', 'scholars', 'seerah', 'quran')
GROUP BY c.slug, a.id, a.slug, a.verification_status, a.reviewer_name
ORDER BY c.slug, a.slug;
