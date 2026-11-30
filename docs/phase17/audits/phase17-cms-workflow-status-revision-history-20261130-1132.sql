-- Phase 17 CMS workflow revision-history and editorial gate audit
-- Read-only statements. Schema inspection precedes data checks.

-- 1. Exact current schema for article, revision, and source-link records.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_articles', 'ie_article_revisions', 'ie_article_sources')
ORDER BY table_name, ordinal_position;

-- 2. Compare each article with its latest pre-change revision snapshot.
WITH latest AS (
  SELECT DISTINCT ON (article_id)
    article_id, revision_number, snapshot, changed_by, change_note, created_at
  FROM public.ie_article_revisions
  ORDER BY article_id, revision_number DESC, created_at DESC, id
),
checks AS (
  SELECT
    a.slug,
    a.status AS current_status,
    a.verification_status,
    l.revision_number,
    l.change_note,
    (l.snapshot ? 'content' AND l.snapshot->'content' IS DISTINCT FROM a.content) AS content_diff,
    (l.snapshot ? 'summary' AND l.snapshot->>'summary' IS DISTINCT FROM a.summary) AS summary_diff,
    (l.snapshot ? 'reference_texts' AND l.snapshot->'reference_texts' IS DISTINCT FROM to_jsonb(a.reference_texts)) AS references_diff,
    (l.snapshot ? 'tags' AND l.snapshot->'tags' IS DISTINCT FROM to_jsonb(a.tags)) AS tags_diff,
    (l.snapshot ? 'status' AND l.snapshot->>'status' IS DISTINCT FROM a.status) AS status_diff,
    NOT (l.snapshot ? 'slug') AS missing_slug_key,
    (l.snapshot ? 'source_ids') AS snapshot_has_source_ids
  FROM public.ie_articles a
  JOIN latest l ON l.article_id = a.id
)
SELECT
  count(*) AS articles_with_latest_snapshots,
  count(*) FILTER (WHERE content_diff) AS content_differences,
  count(*) FILTER (WHERE summary_diff) AS summary_differences,
  count(*) FILTER (WHERE references_diff) AS reference_differences,
  count(*) FILTER (WHERE tags_diff) AS tag_differences,
  count(*) FILTER (WHERE status_diff) AS status_differences,
  count(*) FILTER (WHERE missing_slug_key) AS snapshots_missing_slug_key,
  count(*) FILTER (WHERE snapshot_has_source_ids) AS snapshots_with_source_ids,
  array_agg(slug ORDER BY slug) FILTER (WHERE content_diff) AS content_difference_slugs,
  array_agg(slug ORDER BY slug) FILTER (WHERE status_diff) AS status_difference_slugs,
  array_agg(slug ORDER BY slug) FILTER (WHERE missing_slug_key) AS missing_slug_slugs
FROM checks;

-- 3. Articles with no prior revision record. These may simply be unedited initial rows.
SELECT
  a.slug, a.status, a.verification_status,
  jsonb_array_length(a.content) AS content_blocks,
  cardinality(a.reference_texts) AS reference_count,
  cardinality(a.tags) AS tag_count,
  a.created_at, a.updated_at
FROM public.ie_articles a
WHERE NOT EXISTS (
  SELECT 1 FROM public.ie_article_revisions r WHERE r.article_id = a.id
)
ORDER BY a.slug;

-- 4. Snapshot JSON key coverage across all historical revisions.
SELECT k.key AS snapshot_key, count(*) AS snapshots_with_key
FROM public.ie_article_revisions r
CROSS JOIN LATERAL jsonb_object_keys(r.snapshot) AS k(key)
GROUP BY k.key
ORDER BY k.key;

-- 5. Current publication and verification state. Publication is not verification.
SELECT
  status,
  verification_status,
  count(*) AS articles,
  count(*) FILTER (WHERE reviewer_name IS NOT NULL AND btrim(reviewer_name) <> '') AS named_reviewers,
  count(*) FILTER (WHERE verified_by IS NOT NULL AND btrim(verified_by) <> '') AS verified_by_present,
  count(*) FILTER (WHERE verified_at IS NOT NULL) AS verified_at_present
FROM public.ie_articles
GROUP BY status, verification_status
ORDER BY status, verification_status;

-- 6. Qur'an coverage guard using the nested QuranEnc English JSON object.
SELECT
  count(*) AS verse_count,
  count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic) = '') AS arabic_gaps,
  count(*) FILTER (WHERE translations->'en'->>'text' IS NULL OR btrim(translations->'en'->>'text') = '') AS english_text_gaps,
  count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration) = '') AS transliteration_gaps,
  count(*) FILTER (
    WHERE translations->'en'->>'edition' IS NULL
       OR translations->'en'->>'version' IS NULL
       OR translations->'en'->>'publisher' IS NULL
       OR translations->'en'->>'source_url' IS NULL
  ) AS english_metadata_gaps
FROM public.ie_quran_verses;

-- 7. RLS state for all encyclopedia tables touched by this audit.
SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname LIKE 'ie_%'
ORDER BY c.relname;