-- Phase 17: Prophet reference-array and draft-metadata reconciliation
-- Supabase project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. No content, provenance, revision, DDL, ACL, or RLS writes.
-- Schema was inspected with list_tables(verbose=true) before these queries.
-- The public Prophet reader consumes quran_references and does not consume draft_reference_list.

-- 1. Schema confirmation for the exact columns used by this audit.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_prophets', 'ie_quran_verses', 'ie_source_imports')
ORDER BY table_name, ordinal_position;

-- 2. Original Prophet reference-index import manifest.
SELECT id, source_name, source_site, source_path, dataset_key, import_version,
       status, records_total, records_imported, records_skipped, content_hash,
       source_manifest, notes
FROM public.ie_source_imports
WHERE dataset_key = 'quran-prophets-reference-index-v1'
ORDER BY created_at;

-- 3. Separate the 25 manifest-declared first-position references from 146 supplemental array entries.
WITH prophet_rows AS (
  SELECT id, source_import_id, quran_references, metadata
  FROM public.ie_prophets
),
refs AS (
  SELECT p.id, p.source_import_id, e.ordinality, e.value AS ref
  FROM prophet_rows p
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(p.quran_references) = 'array'
         THEN p.quran_references ELSE '[]'::jsonb END
  ) WITH ORDINALITY AS e(value, ordinality)
)
SELECT
  (SELECT count(*) FROM prophet_rows) AS prophet_rows,
  (SELECT count(*) FROM refs) AS reference_objects,
  (SELECT count(*) FROM refs WHERE ordinality = 1) AS first_position_entries,
  (SELECT count(*) FROM refs WHERE ordinality > 1) AS supplemental_entries,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND ref->>'entry_type' = 'reference_index_only') AS supplemental_reference_index_only,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND ref->>'verification_status' = 'pending_review') AS supplemental_pending_review,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'source_revision')) AS supplemental_missing_source_revision,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'source_import_id')) AS supplemental_missing_source_import_id,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'edition')) AS supplemental_missing_edition,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'reviewed_by')) AS supplemental_missing_reviewer,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'reviewed_at')) AS supplemental_missing_review_timestamp,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'source_dataset')) AS supplemental_missing_source_dataset,
  (SELECT count(*) FROM refs WHERE ordinality > 1 AND NOT (ref ? 'source_url')) AS supplemental_missing_source_url_field,
  (SELECT count(*) FROM prophet_rows WHERE source_import_id IS NULL) AS prophet_rows_without_parent_import,
  (SELECT count(DISTINCT source_import_id) FROM prophet_rows) AS distinct_parent_imports,
  (SELECT count(*) FROM prophet_rows WHERE metadata->>'source_revision' IS NULL) AS prophet_rows_without_source_revision;

-- 4. Canonical Qur'an verse, Quran.com URL, local reader path, and label integrity.
WITH refs AS (
  SELECT p.id AS prophet_id, p.name, e.value AS ref,
         CASE WHEN (e.value->>'surah') ~ '^[0-9]+$' THEN (e.value->>'surah')::integer END AS surah_no,
         CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$' THEN (e.value->>'ayah')::integer END AS ayah_no
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
),
checked AS (
  SELECT r.*, q.surah_number IS NOT NULL AS verse_exists,
         'https://quran.com/' || surah_no::text || '/' || ayah_no::text AS expected_url,
         '/quran?surah=' || surah_no::text || '&ayah=' || ayah_no::text AS expected_local_reader,
         'Qur''an ' || surah_no::text || ':' || ayah_no::text AS expected_label
  FROM refs r
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number = r.surah_no AND q.ayah_number = r.ayah_no
)
SELECT
  count(*) AS total_references,
  count(*) FILTER (WHERE NOT verse_exists) AS unresolved_verses,
  count(*) FILTER (WHERE surah_no IS NULL OR ayah_no IS NULL) AS malformed_coordinates,
  count(*) FILTER (WHERE ref->>'url' IS DISTINCT FROM expected_url) AS external_url_mismatches,
  count(*) FILTER (WHERE ref->>'local_reader' IS DISTINCT FROM expected_local_reader) AS local_reader_mismatches,
  count(*) FILTER (WHERE ref->>'label' IS DISTINCT FROM expected_label) AS label_mismatches
FROM checked;

-- 5. Repeated coordinates are grouped per Prophet. They are reported, never merged or deleted.
WITH refs AS (
  SELECT p.id AS prophet_id, e.value AS ref,
         CASE WHEN (e.value->>'surah') ~ '^[0-9]+$' THEN (e.value->>'surah')::integer END AS surah_no,
         CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$' THEN (e.value->>'ayah')::integer END AS ayah_no
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
),
groups AS (
  SELECT prophet_id, surah_no, ayah_no,
         count(*) AS entries,
         count(DISTINCT ref) AS payload_variants
  FROM refs
  WHERE surah_no IS NOT NULL AND ayah_no IS NOT NULL
  GROUP BY prophet_id, surah_no, ayah_no
)
SELECT
  count(*) AS unique_prophet_verse_groups,
  count(*) FILTER (WHERE entries = 1) AS singleton_groups,
  count(*) FILTER (WHERE entries > 1) AS repeated_groups,
  count(*) FILTER (WHERE entries > 1 AND payload_variants = 1) AS exact_duplicate_groups,
  count(*) FILTER (WHERE entries > 1 AND payload_variants > 1) AS metadata_variant_groups,
  COALESCE(sum(entries - 1) FILTER (WHERE entries > 1), 0) AS excess_entries,
  COALESCE(sum(entries) FILTER (WHERE entries > 1), 0) AS entries_in_repeated_groups
FROM groups;

-- 6. Exact-label comparison between reference objects and metadata draft_reference_list.
-- Range labels are intentionally not equated with individual verse labels.
WITH refs AS (
  SELECT p.id AS prophet_id,
         replace(e.value->>'label', chr(8217), chr(39)) AS normalized_label
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
),
drafts AS (
  SELECT p.id AS prophet_id, d.value AS draft_label
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements_text(
    COALESCE(p.metadata->'draft_reference_list', '[]'::jsonb)
  ) AS d(value)
),
draft_match AS (
  SELECT d.*,
         EXISTS (
           SELECT 1 FROM refs r
           WHERE r.prophet_id = d.prophet_id
             AND r.normalized_label = replace(d.draft_label, chr(8217), chr(39))
         ) AS matches_reference
  FROM drafts d
),
ref_match AS (
  SELECT r.*,
         EXISTS (
           SELECT 1 FROM drafts d
           WHERE d.prophet_id = r.prophet_id
             AND replace(d.draft_label, chr(8217), chr(39)) = r.normalized_label
         ) AS appears_in_draft_list
  FROM refs r
)
SELECT
  (SELECT count(*) FROM drafts) AS draft_list_entries,
  (SELECT count(DISTINCT prophet_id || ':' || draft_label) FROM drafts) AS distinct_prophet_draft_labels,
  (SELECT count(*) FROM draft_match WHERE matches_reference) AS draft_entries_matching_reference_labels,
  (SELECT count(*) FROM draft_match WHERE NOT matches_reference) AS draft_entries_without_exact_single_verse_label,
  (SELECT count(*) FROM ref_match) AS reference_objects,
  (SELECT count(*) FROM ref_match WHERE appears_in_draft_list) AS reference_objects_listed_in_draft_metadata,
  (SELECT count(*) FROM ref_match WHERE NOT appears_in_draft_list) AS reference_objects_absent_from_draft_metadata;

-- 7. Parse single-verse and en-dash range labels, then compare their coordinate coverage.
WITH drafts AS (
  SELECT p.id AS prophet_id, p.name, d.value AS draft_label,
         regexp_match(
           replace(d.value, chr(8217), chr(39)),
           '^Qur''an ([0-9]+):([0-9]+)(?:–([0-9]+))?$'
         ) AS parts
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements_text(
    COALESCE(p.metadata->'draft_reference_list', '[]'::jsonb)
  ) AS d(value)
),
parsed AS (
  SELECT prophet_id, name, draft_label,
         (parts)[1]::integer AS surah_no,
         (parts)[2]::integer AS start_ayah,
         COALESCE((parts)[3]::integer, (parts)[2]::integer) AS end_ayah
  FROM drafts
  WHERE parts IS NOT NULL
),
coverage AS (
  SELECT d.*,
         count(r.ayah_no) AS selected_coordinate_count,
         q.surah_number IS NOT NULL AS canonical_start_exists
  FROM parsed d
  LEFT JOIN LATERAL (
    SELECT DISTINCT
           CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$'
                THEN (e.value->>'ayah')::integer END AS ayah_no
    FROM public.ie_prophets p2
    CROSS JOIN LATERAL jsonb_array_elements(p2.quran_references) AS e(value)
    WHERE p2.id = d.prophet_id
      AND CASE WHEN (e.value->>'surah') ~ '^[0-9]+$'
               THEN (e.value->>'surah')::integer END = d.surah_no
      AND CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$'
               THEN (e.value->>'ayah')::integer END BETWEEN d.start_ayah AND d.end_ayah
  ) r ON true
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number = d.surah_no AND q.ayah_number = d.start_ayah
  GROUP BY d.prophet_id, d.name, d.draft_label, d.surah_no,
           d.start_ayah, d.end_ayah, q.surah_number
)
SELECT
  count(*) AS parsed_draft_labels,
  count(*) FILTER (WHERE end_ayah > start_ayah) AS range_labels,
  count(*) FILTER (WHERE end_ayah = start_ayah) AS single_verse_labels,
  count(*) FILTER (WHERE end_ayah > start_ayah AND selected_coordinate_count > 0) AS ranges_with_any_selected_coordinate,
  count(*) FILTER (WHERE end_ayah > start_ayah AND selected_coordinate_count = 0) AS ranges_with_no_selected_coordinate,
  count(*) FILTER (WHERE end_ayah > start_ayah AND selected_coordinate_count = end_ayah - start_ayah + 1) AS fully_expanded_ranges,
  count(*) FILTER (WHERE end_ayah = start_ayah AND selected_coordinate_count = 0) AS single_verse_labels_absent_from_reference_index,
  count(*) FILTER (WHERE end_ayah = start_ayah AND selected_coordinate_count = 0 AND canonical_start_exists) AS absent_single_labels_with_valid_canonical_verse
FROM coverage;

-- 8. List only the draft labels with no selected coordinate in the corresponding Prophet reference array.
WITH drafts AS (
  SELECT p.id AS prophet_id, p.name, d.value AS draft_label,
         regexp_match(
           replace(d.value, chr(8217), chr(39)),
           '^Qur''an ([0-9]+):([0-9]+)(?:–([0-9]+))?$'
         ) AS parts
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements_text(
    COALESCE(p.metadata->'draft_reference_list', '[]'::jsonb)
  ) AS d(value)
),
parsed AS (
  SELECT prophet_id, name, draft_label,
         (parts)[1]::integer AS surah_no,
         (parts)[2]::integer AS start_ayah,
         COALESCE((parts)[3]::integer, (parts)[2]::integer) AS end_ayah
  FROM drafts
  WHERE parts IS NOT NULL
),
coverage AS (
  SELECT d.*,
         count(r.ayah_no) AS selected_coordinate_count,
         q.surah_number IS NOT NULL AS canonical_start_exists
  FROM parsed d
  LEFT JOIN LATERAL (
    SELECT DISTINCT
           CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$'
                THEN (e.value->>'ayah')::integer END AS ayah_no
    FROM public.ie_prophets p2
    CROSS JOIN LATERAL jsonb_array_elements(p2.quran_references) AS e(value)
    WHERE p2.id = d.prophet_id
      AND CASE WHEN (e.value->>'surah') ~ '^[0-9]+$'
               THEN (e.value->>'surah')::integer END = d.surah_no
      AND CASE WHEN (e.value->>'ayah') ~ '^[0-9]+$'
               THEN (e.value->>'ayah')::integer END BETWEEN d.start_ayah AND d.end_ayah
  ) r ON true
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number = d.surah_no AND q.ayah_number = d.start_ayah
  GROUP BY d.prophet_id, d.name, d.draft_label, d.surah_no,
           d.start_ayah, d.end_ayah, q.surah_number
)
SELECT name, draft_label, surah_no, start_ayah, end_ayah,
       end_ayah > start_ayah AS is_range,
       selected_coordinate_count,
       canonical_start_exists
FROM coverage
WHERE selected_coordinate_count = 0
ORDER BY name, draft_label;

-- 9. Confirm current RLS coverage for all public ie_* tables.
SELECT
  count(*) AS ie_public_tables,
  count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
  count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND left(c.relname, 3) = 'ie_';
