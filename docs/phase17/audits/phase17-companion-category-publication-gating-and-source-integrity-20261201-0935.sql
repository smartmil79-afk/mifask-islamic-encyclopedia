-- Phase 17: Companion article publication-gating and source-integrity audit
-- Read-only PostgreSQL statements. Schema inspection is first. No writes, DDL, grants, or policy changes.
-- Project: honsqapwikfghoubwhcf
-- Evidence timestamp: 2026-12-01 09:35 Africa/Lagos

-- Audit 1
SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_articles','ie_categories','ie_article_sources','ie_sources','ie_article_revisions')
ORDER BY table_name, ordinal_position;

-- Audit 2
SELECT count(*) AS companion_articles,
       count(*) FILTER (WHERE a.status='published') AS published,
       count(*) FILTER (WHERE a.status='review') AS review,
       count(*) FILTER (WHERE a.verification_status='unverified') AS unverified,
       count(*) FILTER (WHERE a.verification_status='verified') AS verified,
       count(*) FILTER (WHERE a.verified_by IS NOT NULL AND btrim(a.verified_by)<>'') AS reviewer_identity,
       count(*) FILTER (WHERE a.verified_at IS NOT NULL) AS verification_timestamp,
       count(*) FILTER (WHERE jsonb_typeof(a.content)='array') AS content_arrays,
       sum(jsonb_array_length(a.content)) AS content_blocks,
       sum(COALESCE(array_length(a.reference_texts,1),0)) AS reference_entries,
       sum(COALESCE(array_length(a.tags,1),0)) AS tag_entries
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
WHERE c.slug='companions';

-- Audit 3
WITH blocks AS (
  SELECT a.id, b.value
  FROM public.ie_articles a
  JOIN public.ie_categories c ON c.id=a.category_id
  CROSS JOIN LATERAL jsonb_array_elements(a.content) AS b(value)
  WHERE c.slug='companions'
)
SELECT count(*) AS content_blocks,
       count(*) FILTER (WHERE jsonb_typeof(value)='string') AS string_blocks,
       count(*) FILTER (WHERE jsonb_typeof(value)<>'string') AS nonstring_blocks,
       count(*) FILTER (WHERE COALESCE(btrim(value #>> '{}'),'')='') AS blank_blocks
FROM blocks;

-- Audit 4
WITH refs AS (
  SELECT a.id, btrim(r) AS ref, count(*) AS n
  FROM public.ie_articles a
  JOIN public.ie_categories c ON c.id=a.category_id
  CROSS JOIN LATERAL unnest(a.reference_texts) r
  WHERE c.slug='companions'
  GROUP BY a.id,btrim(r)
)
SELECT sum(n) AS reference_entries,
       count(*) FILTER (WHERE ref='') AS blank_reference_groups,
       count(*) FILTER (WHERE n>1) AS duplicate_reference_groups,
       COALESCE(sum(n-1) FILTER (WHERE n>1),0) AS duplicate_reference_excess
FROM refs;

-- Audit 5
SELECT s.source_type,
       count(*) AS links,
       count(DISTINCT s.id) AS distinct_sources,
       count(*) FILTER (WHERE s.url IS NULL OR btrim(s.url)='') AS missing_url,
       count(*) FILTER (WHERE s.url IS NOT NULL AND s.url !~* '^https://') AS non_https,
       count(*) FILTER (WHERE l.citation_detail IS NULL OR btrim(l.citation_detail)='') AS citation_gaps
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
JOIN public.ie_article_sources l ON l.article_id=a.id
JOIN public.ie_sources s ON s.id=l.source_id
WHERE c.slug='companions'
GROUP BY s.source_type
ORDER BY s.source_type;

-- Audit 6
SELECT count(*) AS source_links,
       count(DISTINCT l.source_id) AS distinct_source_ids,
       count(*)-count(DISTINCT (l.article_id,l.source_id)) AS duplicate_article_source_pairs,
       count(*) FILTER (WHERE l.citation_detail IS NULL OR btrim(l.citation_detail)='') AS citation_gaps,
       count(DISTINCT s.url) FILTER (WHERE s.url IS NOT NULL) AS distinct_nonnull_urls,
       count(*) FILTER (WHERE s.url IS NULL OR btrim(s.url)='') AS missing_url_links
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
JOIN public.ie_article_sources l ON l.article_id=a.id
JOIN public.ie_sources s ON s.id=l.source_id
WHERE c.slug='companions';

-- Audit 7
SELECT c.slug,
       count(a.id) AS articles,
       count(a.id) FILTER (WHERE a.status='published') AS published,
       count(a.id) FILTER (WHERE a.status='review') AS review,
       count(a.id) FILTER (WHERE a.verification_status='verified') AS verified
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id=c.id
WHERE c.slug='companions'
GROUP BY c.slug;

-- Audit 8
SELECT t.table_name,
       coalesce(bool_or(c.relrowsecurity),false) AS rls_enabled
FROM (VALUES ('ie_articles'),('ie_categories'),('ie_article_sources'),('ie_sources'),('ie_article_revisions')) AS t(table_name)
LEFT JOIN pg_class c
  ON c.relname=t.table_name
 AND c.relnamespace='public'::regnamespace
GROUP BY t.table_name
ORDER BY t.table_name;

-- Audit 9
SELECT count(r.id) AS companion_revisions,
       count(DISTINCT r.article_id) AS articles_with_revisions,
       count(*) FILTER (WHERE jsonb_typeof(r.snapshot)='object') AS object_snapshots,
       count(*) FILTER (WHERE r.snapshot ? 'verification_status') AS snapshots_with_verification_status,
       count(*) FILTER (WHERE r.snapshot->>'verification_status'='verified') AS verified_snapshots,
       count(*) FILTER (WHERE r.changed_by IS NOT NULL AND btrim(r.changed_by)<>'') AS attributed_revisions,
       count(*) FILTER (WHERE r.change_note IS NOT NULL AND btrim(r.change_note)<>'') AS revisions_with_change_notes
FROM public.ie_article_revisions r
JOIN public.ie_articles a ON a.id=r.article_id
JOIN public.ie_categories c ON c.id=a.category_id
WHERE c.slug='companions';

-- Audit 10
SELECT a.slug,
       a.title AS article_title,
       s.title AS source_title,
       s.citation,
       s.url,
       l.citation_detail,
       a.reference_texts
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
JOIN public.ie_article_sources l ON l.article_id=a.id
JOIN public.ie_sources s ON s.id=l.source_id
WHERE c.slug='companions'
  AND s.source_type='quran'
ORDER BY a.slug,s.title;

-- Audit 11
SELECT count(*) AS dedicated_ie_companions_table_count
FROM information_schema.tables
WHERE table_schema='public'
  AND table_name='ie_companions';

-- Audit 12
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT relrowsecurity) AS rls_disabled
FROM pg_class
WHERE relnamespace='public'::regnamespace
  AND relkind='r'
  AND left(relname,3)='ie_';
