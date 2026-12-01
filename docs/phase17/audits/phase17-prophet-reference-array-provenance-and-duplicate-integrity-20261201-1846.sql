-- Phase 17: Prophet Qur'an-reference array, provenance and duplicate-integrity audit
-- Project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. No content, provenance, revision, DDL, ACL or RLS writes.
-- Schema was inspected with Supabase list_tables(verbose=true) before the data queries.
-- quran_references is JSONB array; canonical verses are keyed by (surah_number, ayah_number).
-- Repeated coordinates are reported, not deleted or merged: per-entry lineage is unavailable.

-- Statement 1
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_prophets', 'ie_quran_verses', 'ie_source_imports')
ORDER BY table_name, ordinal_position;

-- Statement 2
SELECT
  count(*) AS prophet_rows,
  sum(CASE WHEN jsonb_typeof(quran_references) = 'array' THEN jsonb_array_length(quran_references) ELSE 0 END) AS total_reference_entries,
  count(*) FILTER (WHERE jsonb_typeof(quran_references) <> 'array') AS non_array_reference_roots,
  count(*) FILTER (WHERE jsonb_typeof(lessons) <> 'array') AS non_array_lessons_roots,
  count(*) FILTER (WHERE jsonb_typeof(metadata) <> 'object') AS non_object_metadata_roots,
  count(*) FILTER (WHERE metadata->>'editorial_status' = 'pending_editorial_review') AS pending_editorial_rows,
  count(*) FILTER (WHERE metadata->>'verification_status' = 'not_scholarly_verified') AS not_scholarly_verified_rows,
  count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links,
  count(DISTINCT source_import_id) AS distinct_import_links
FROM public.ie_prophets;

-- Statement 3
WITH refs AS (
  SELECT p.id AS prophet_id, p.name, e.value AS ref, e.ordinality
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) WITH ORDINALITY AS e(value, ordinality)
), normalized AS (
  SELECT
    *,
    ref->>'surah' AS surah_text,
    ref->>'ayah' AS ayah_text,
    ref->>'url' AS url,
    ref->>'label' AS label,
    ref->>'local_reader' AS local_reader
  FROM refs
), checked AS (
  SELECT
    n.*,
    q.surah_number IS NOT NULL AS canonical_verse_exists,
    CASE WHEN surah_text ~ '^[0-9]+$' AND ayah_text ~ '^[0-9]+$'
      THEN 'https://quran.com/' || surah_text || '/' || ayah_text END AS expected_url,
    CASE WHEN surah_text ~ '^[0-9]+$' AND ayah_text ~ '^[0-9]+$'
      THEN '/quran?surah=' || surah_text || '&ayah=' || ayah_text END AS expected_local_reader,
    CASE WHEN surah_text ~ '^[0-9]+$' AND ayah_text ~ '^[0-9]+$'
      THEN 'Qur''an ' || surah_text || ':' || ayah_text END AS expected_label
  FROM normalized n
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number = CASE WHEN n.surah_text ~ '^[0-9]+$' THEN n.surah_text::smallint END
   AND q.ayah_number = CASE WHEN n.ayah_text ~ '^[0-9]+$' THEN n.ayah_text::smallint END
)
SELECT
  count(*) AS total_refs,
  count(*) FILTER (WHERE jsonb_typeof(ref) <> 'object') AS non_object_refs,
  count(*) FILTER (WHERE surah_text !~ '^[0-9]+$' OR ayah_text !~ '^[0-9]+$') AS malformed_coordinates,
  count(*) FILTER (WHERE NOT canonical_verse_exists) AS unresolved_canonical_verses,
  count(*) FILTER (WHERE url IS DISTINCT FROM expected_url) AS external_url_mismatches,
  count(*) FILTER (WHERE label IS DISTINCT FROM expected_label) AS label_mismatches,
  count(*) FILTER (WHERE local_reader IS DISTINCT FROM expected_local_reader) AS local_reader_mismatches,
  count(*) FILTER (WHERE ref->>'verification_status' = 'pending_review') AS explicitly_pending_review,
  count(*) FILTER (WHERE ref->>'verification_status' IS NULL) AS missing_reference_review_status,
  count(*) FILTER (WHERE ref->>'entry_type' = 'reference_index_only') AS reference_index_only_entries,
  count(*) FILTER (WHERE ref->>'entry_type' IS NULL) AS entries_without_entry_type
FROM checked;

-- Statement 4
WITH refs AS (
  SELECT p.id AS prophet_id, e.value AS ref
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
), grouped AS (
  SELECT
    prophet_id,
    ref->>'surah' AS surah,
    ref->>'ayah' AS ayah,
    count(*) AS entries,
    count(DISTINCT ref) AS variants
  FROM refs
  GROUP BY prophet_id, ref->>'surah', ref->>'ayah'
)
SELECT
  (SELECT count(DISTINCT prophet_id) FROM refs) AS prophets,
  (SELECT count(*) FROM refs) AS total_entries,
  count(*) AS unique_prophet_verse_groups,
  count(*) FILTER (WHERE entries > 1) AS duplicate_groups,
  COALESCE(sum(entries - 1) FILTER (WHERE entries > 1), 0) AS excess_entries,
  count(*) FILTER (WHERE entries > 1 AND variants = 1) AS exact_duplicate_groups,
  count(*) FILTER (WHERE entries > 1 AND variants > 1) AS variant_duplicate_groups,
  count(*) FILTER (WHERE entries = 1) AS singleton_groups,
  COALESCE(sum(entries) FILTER (WHERE entries > 1), 0) AS entries_in_duplicate_groups
FROM grouped;

-- Statement 5
SELECT
  id,
  source_name,
  source_site,
  source_path,
  dataset_key,
  import_version,
  status,
  records_total,
  records_imported,
  records_skipped,
  content_hash,
  source_manifest,
  notes
FROM public.ie_source_imports
WHERE id = '766f0bf6-ae2e-46d3-8bfe-4ba482fc52ad'::uuid;

-- Statement 6
WITH per_prophet AS (
  SELECT
    p.id,
    p.name,
    jsonb_array_length(p.quran_references) AS reference_entries,
    count(*) FILTER (WHERE e.value->>'entry_type' = 'reference_index_only') AS reference_index_only_entries,
    count(*) FILTER (WHERE e.value->>'entry_type' IS NULL) AS entries_without_entry_type,
    count(*) FILTER (WHERE e.value->>'verification_status' = 'pending_review') AS pending_review_entries,
    count(*) FILTER (WHERE e.value->>'verification_status' IS NULL) AS entries_without_review_status
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
  GROUP BY p.id, p.name, p.quran_references
)
SELECT
  count(*) AS prophets,
  min(reference_entries) AS minimum_references_per_prophet,
  max(reference_entries) AS maximum_references_per_prophet,
  sum(reference_entries) AS total_reference_entries,
  sum(reference_index_only_entries) AS reference_index_only_entries,
  sum(entries_without_entry_type) AS entries_without_entry_type,
  sum(pending_review_entries) AS pending_review_entries,
  sum(entries_without_review_status) AS entries_without_review_status,
  count(*) FILTER (WHERE reference_entries > 1) AS prophets_with_multiple_entries
FROM per_prophet;

-- Statement 7
SELECT
  count(*) AS ie_table_count,
  count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled_count,
  count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled_count,
  count(*) FILTER (WHERE c.relforcerowsecurity) AS force_rls_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND left(c.relname, 3) = 'ie_';
