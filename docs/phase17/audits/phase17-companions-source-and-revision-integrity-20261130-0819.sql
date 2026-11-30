-- Statement 1
SELECT table_name,column_name,data_type,is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_categories','ie_articles','ie_article_sources','ie_sources','ie_article_revisions')
ORDER BY table_name,ordinal_position;

-- Statement 2
SELECT c.slug AS category_slug,c.name AS category_name,
       count(a.id) AS articles,
       count(a.id) FILTER (WHERE a.status='published') AS published,
       count(a.id) FILTER (WHERE a.status='review') AS in_review,
       count(a.id) FILTER (WHERE a.verification_status='verified') AS verified,
       count(a.id) FILTER (WHERE a.verification_status='unverified') AS unverified,
       count(a.id) FILTER (WHERE a.reviewer_name IS NULL OR btrim(a.reviewer_name)='') AS missing_reviewer
FROM public.ie_categories c
LEFT JOIN public.ie_articles a ON a.category_id=c.id
GROUP BY c.id,c.slug,c.name
ORDER BY c.sort_order,c.slug;

-- Statement 3
SELECT a.slug,a.title,a.status,a.verification_status,
       a.reviewer_name,jsonb_typeof(a.content) AS content_type,
       CASE WHEN jsonb_typeof(a.content)='array' THEN jsonb_array_length(a.content) END AS content_blocks,
       (SELECT count(*) FROM public.ie_article_sources als WHERE als.article_id=a.id) AS source_links,
       (SELECT count(*) FROM public.ie_article_revisions r WHERE r.article_id=a.id) AS revision_count
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
WHERE c.slug='companions'
ORDER BY a.slug;

-- Statement 4
WITH per_article AS (
  SELECT a.id,
         count(DISTINCT r.id) AS revision_count,
         count(DISTINCT r.id) FILTER (WHERE jsonb_typeof(r.snapshot)<>'object') AS non_object_snapshots,
         count(DISTINCT r.id) FILTER (WHERE NOT (r.snapshot ? 'slug')) AS snapshots_missing_slug,
         count(DISTINCT r.id) FILTER (WHERE NOT (r.snapshot ? 'title')) AS snapshots_missing_title,
         count(DISTINCT r.id) FILTER (WHERE NOT (r.snapshot ? 'content')) AS snapshots_missing_content,
         count(DISTINCT r.revision_number) AS distinct_revision_numbers,
         min(r.revision_number) AS first_revision,
         max(r.revision_number) AS last_revision
  FROM public.ie_articles a
  JOIN public.ie_categories c ON c.id=a.category_id
  LEFT JOIN public.ie_article_revisions r ON r.article_id=a.id
  WHERE c.slug='companions'
  GROUP BY a.id
), duplicate_revision_groups AS (
  SELECT count(*) AS n
  FROM (
    SELECT r.article_id,r.revision_number
    FROM public.ie_article_revisions r
    JOIN public.ie_articles a ON a.id=r.article_id
    JOIN public.ie_categories c ON c.id=a.category_id
    WHERE c.slug='companions'
    GROUP BY r.article_id,r.revision_number
    HAVING count(*)>1
  ) d
)
SELECT count(*) AS companion_articles,
       count(*) FILTER (WHERE revision_count>0) AS articles_with_revisions,
       count(*) FILTER (WHERE revision_count=0) AS articles_without_revisions,
       sum(revision_count) AS revision_rows,
       sum(non_object_snapshots) AS non_object_snapshots,
       sum(snapshots_missing_slug) AS snapshots_missing_slug,
       sum(snapshots_missing_title) AS snapshots_missing_title,
       sum(snapshots_missing_content) AS snapshots_missing_content,
       count(*) FILTER (WHERE revision_count>0 AND last_revision-first_revision+1<>distinct_revision_numbers) AS articles_with_revision_sequence_gaps,
       (SELECT n FROM duplicate_revision_groups) AS duplicate_revision_number_groups
FROM per_article;

-- Statement 5
SELECT count(DISTINCT a.id) AS companion_articles,
       count(*) AS source_relationships,
       count(DISTINCT s.id) AS distinct_sources,
       count(*) FILTER (WHERE als.citation_detail ILIKE '%pending%') AS relationships_marked_pending,
       count(*) FILTER (WHERE s.url ~ '^https://[^/]+/?$' OR s.url='https://sunnah.com/bukhari') AS generic_root_or_collection_urls,
       count(*) FILTER (WHERE als.citation_detail IS NULL OR btrim(als.citation_detail)='') AS missing_citation_details,
       count(*) FILTER (WHERE s.url IS NULL OR s.url !~ '^https://') AS missing_or_non_https_urls,
       count(DISTINCT a.id) FILTER (WHERE NOT EXISTS (SELECT 1 FROM public.ie_article_sources x WHERE x.article_id=a.id)) AS articles_without_sources
FROM public.ie_articles a
JOIN public.ie_categories c ON c.id=a.category_id
LEFT JOIN public.ie_article_sources als ON als.article_id=a.id
LEFT JOIN public.ie_sources s ON s.id=als.source_id
WHERE c.slug='companions';

-- Statement 6
SELECT s.title,s.source_type,s.citation,s.url,
       count(DISTINCT a.id) AS companion_articles,
       count(*) AS relationship_rows
FROM public.ie_sources s
JOIN public.ie_article_sources als ON als.source_id=s.id
JOIN public.ie_articles a ON a.id=als.article_id
JOIN public.ie_categories c ON c.id=a.category_id
WHERE c.slug='companions'
GROUP BY s.id,s.title,s.source_type,s.citation,s.url
HAVING count(DISTINCT a.id)>1
ORDER BY companion_articles DESC,s.title;

-- Statement 7
SELECT a.slug AS article_a,b.slug AS article_b,
       a.title AS title_a,b.title AS title_b,
       a.summary IS NOT DISTINCT FROM b.summary AS summaries_identical,
       a.content=b.content AS content_identical,
       jsonb_array_length(a.content) AS blocks_a,
       jsonb_array_length(b.content) AS blocks_b,
       (SELECT count(*) FROM public.ie_article_sources x
        JOIN public.ie_article_sources y ON y.source_id=x.source_id AND y.article_id=b.id
        WHERE x.article_id=a.id) AS shared_source_count
FROM public.ie_articles a
JOIN public.ie_categories ca ON ca.id=a.category_id
JOIN public.ie_articles b ON b.id>a.id
JOIN public.ie_categories cb ON cb.id=b.category_id AND cb.slug=ca.slug
WHERE ca.slug='companions'
  AND a.slug LIKE '%salman%'
  AND b.slug LIKE '%salman%';

-- Statement 8
SELECT count(*) AS encyclopedia_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND c.relname LIKE 'ie\_%' ESCAPE '\';