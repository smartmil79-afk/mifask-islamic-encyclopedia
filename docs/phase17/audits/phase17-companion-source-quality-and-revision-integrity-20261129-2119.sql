-- Phase 17: Companion article source quality, reuse, revision coverage and duplicate-candidate audit
-- Read-only SELECT statements. Schema was inspected with verbose list_tables before execution.
-- Do not treat a linked reference as proof that every article claim is supported by that reference.

-- 1. Current article inventory by category
SELECT c.slug,c.name,count(a.id)::int AS article_count
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id=c.id
GROUP BY c.id,c.slug,c.name,c.sort_order
ORDER BY c.sort_order,c.slug;

-- 2. Companion article review, reference, source-link and revision coverage
SELECT a.slug,a.title,a.status,a.verification_status,a.reviewer_name,
       cardinality(a.reference_texts) AS reference_text_count,
       length(coalesce(a.summary,'')) AS summary_chars,
       count(DISTINCT s.source_id)::int AS linked_sources,
       count(DISTINCT s.source_id) FILTER (WHERE src.url IS NOT NULL)::int AS linked_sources_with_url,
       count(DISTINCT s.source_id) FILTER (WHERE s.citation_detail IS NOT NULL AND btrim(s.citation_detail)<>'')::int AS links_with_citation_detail,
       count(DISTINCT r.id)::int AS revision_count
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
LEFT JOIN public.ie_article_sources s ON s.article_id=a.id
LEFT JOIN public.ie_sources src ON src.id=s.source_id
LEFT JOIN public.ie_article_revisions r ON r.article_id=a.id
WHERE lower(c.slug) LIKE '%companion%' OR lower(c.name) LIKE '%companion%'
GROUP BY a.id,a.slug,a.title,a.status,a.verification_status,a.reviewer_name,a.reference_texts,a.summary
ORDER BY a.slug;

-- 3. Companion source quality by source type
SELECT src.source_type,
       count(*)::int AS link_rows,
       count(DISTINCT src.id)::int AS distinct_sources,
       count(*) FILTER (WHERE src.url IS NOT NULL AND src.url ~ '^https://')::int AS https_urls,
       count(*) FILTER (WHERE src.citation IS NOT NULL AND btrim(src.citation)<>'')::int AS citations_present,
       count(*) FILTER (WHERE src.reliability_note IS NOT NULL AND btrim(src.reliability_note)<>'')::int AS reliability_notes_present,
       count(*) FILTER (WHERE s.citation_detail IS NOT NULL AND btrim(s.citation_detail)<>'')::int AS link_details_present,
       count(*) FILTER (WHERE src.url IN ('https://quran.com','https://sunnah.com','https://sunnah.com/bukhari'))::int AS generic_landing_urls,
       count(*) FILTER (WHERE coalesce(src.citation,'') ~* '(where available|as cited in articles|book/chapter|review status pending|reference pointer only)')::int AS generic_locator_citations
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
JOIN public.ie_article_sources s ON s.article_id=a.id
JOIN public.ie_sources src ON src.id=s.source_id
WHERE lower(c.slug) LIKE '%companion%' OR lower(c.name) LIKE '%companion%'
GROUP BY src.source_type
ORDER BY src.source_type;

-- 4. Exact source URLs reused across multiple Companion articles
SELECT src.url,count(DISTINCT a.id)::int AS article_count,
       array_agg(DISTINCT a.slug ORDER BY a.slug) AS article_slugs,
       min(src.title) AS source_title
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
JOIN public.ie_article_sources s ON s.article_id=a.id
JOIN public.ie_sources src ON src.id=s.source_id
WHERE (lower(c.slug) LIKE '%companion%' OR lower(c.name) LIKE '%companion%')
  AND src.url IS NOT NULL
GROUP BY src.url
HAVING count(DISTINCT a.id)>1
ORDER BY article_count DESC,src.url;

-- 5. Companion revision and editorial-review coverage
SELECT count(*)::int AS companion_articles,
       count(*) FILTER (WHERE rc.revision_count>0)::int AS with_revisions,
       count(*) FILTER (WHERE rc.revision_count=0)::int AS without_revisions,
       sum(rc.revision_count)::int AS revision_rows,
       count(*) FILTER (WHERE a.reviewer_name IS NOT NULL AND btrim(a.reviewer_name)<>'')::int AS named_reviewers,
       count(*) FILTER (WHERE a.verification_status='verified')::int AS verified_articles
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
LEFT JOIN LATERAL (
  SELECT count(*)::int AS revision_count
  FROM public.ie_article_revisions r
  WHERE r.article_id=a.id
) rc ON true
WHERE lower(c.slug) LIKE '%companion%' OR lower(c.name) LIKE '%companion%';

-- 6. Candidate duplicate or overlapping Companion entries for human editorial review
SELECT a.slug,a.title,
       CASE WHEN jsonb_typeof(a.content)='array' THEN jsonb_array_length(a.content) END AS content_items,
       length(a.content::text) AS content_json_chars,
       cardinality(a.reference_texts) AS reference_count,
       (SELECT count(*) FROM public.ie_article_sources s WHERE s.article_id=a.id)::int AS source_links,
       (SELECT count(*) FROM public.ie_article_revisions r WHERE r.article_id=a.id)::int AS revisions
FROM public.ie_articles a
WHERE a.slug IN ('companion-salman-al-farisi-reference-index','companion-salman-reference-index',
                 'companion-abu-bakr-reference-index','companions-abu-bakr-introduction')
ORDER BY a.slug;
