-- Phase 17: Prophet Qur'an reference grouping and preservation audit
-- Read-only. Run each SELECT independently against the inspected public schema.
-- quran_references is JSONB; each item uses numeric surah/ayah plus optional label/url/local_reader.

-- 1. Raw entries, unique coordinates, repeated groups, and link/label consistency.
WITH refs AS (
  SELECT p.id, p.name,
         (r.value->>'surah')::integer AS surah,
         (r.value->>'ayah')::integer AS ayah,
         r.value AS ref
  FROM public.ie_prophets AS p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS r(value)
),
coordinate_groups AS (
  SELECT id, name, surah, ayah,
         count(*) AS copies,
         count(DISTINCT ref) AS distinct_record_variants,
         count(DISTINCT ref->>'url') AS external_url_variants,
         count(DISTINCT ref->>'local_reader') AS local_reader_variants,
         count(DISTINCT ref->>'label') AS label_variants
  FROM refs
  GROUP BY id, name, surah, ayah
)
SELECT
  (SELECT count(*) FROM refs) AS raw_reference_entries,
  count(*) AS unique_prophet_coordinates,
  count(*) FILTER (WHERE copies > 1) AS repeated_coordinate_groups,
  COALESCE(sum(copies - 1) FILTER (WHERE copies > 1), 0) AS excess_entries,
  count(*) FILTER (WHERE distinct_record_variants > 1) AS groups_with_distinct_record_variants,
  count(*) FILTER (WHERE external_url_variants > 1) AS groups_with_multiple_external_urls,
  count(*) FILTER (WHERE local_reader_variants > 1) AS groups_with_multiple_local_links,
  count(*) FILTER (WHERE label_variants > 1) AS groups_with_multiple_labels
FROM coordinate_groups;

-- 2. Per-Prophet repeated coordinates and source-record variants.
WITH refs AS (
  SELECT p.id, p.name,
         (r.value->>'surah')::integer AS surah,
         (r.value->>'ayah')::integer AS ayah,
         r.value AS ref
  FROM public.ie_prophets AS p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS r(value)
)
SELECT id, name, surah, ayah,
       count(*) AS source_entry_count,
       count(DISTINCT ref) AS distinct_source_record_variants,
       jsonb_agg(ref ORDER BY ref::text) AS preserved_source_entries
FROM refs
GROUP BY id, name, surah, ayah
HAVING count(*) > 1
ORDER BY id, surah, ayah;

-- 3. Canonical verse coordinates and reader/external URL consistency.
WITH refs AS (
  SELECT p.id, p.name,
         (r.value->>'surah')::integer AS surah,
         (r.value->>'ayah')::integer AS ayah,
         r.value AS ref
  FROM public.ie_prophets AS p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS r(value)
)
SELECT
  count(*) AS total_references,
  count(*) FILTER (WHERE v.ayah_number IS NULL) AS unresolved_canonical_coordinates,
  count(*) FILTER (
    WHERE ref->>'url' IS DISTINCT FROM
      'https://quran.com/' || surah::text || '/' || ayah::text
  ) AS external_url_mismatches,
  count(*) FILTER (
    WHERE ref->>'local_reader' IS DISTINCT FROM
      '/quran?surah=' || surah::text || '&ayah=' || ayah::text
  ) AS local_reader_mismatches
FROM refs
LEFT JOIN public.ie_quran_verses AS v
  ON v.surah_number = refs.surah
 AND v.ayah_number = refs.ayah;

-- 4. Same verse referenced by different Prophet entities (not within-entity duplicates).
WITH refs AS (
  SELECT p.id, p.name,
         (r.value->>'surah')::integer AS surah,
         (r.value->>'ayah')::integer AS ayah
  FROM public.ie_prophets AS p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS r(value)
)
SELECT surah, ayah,
       count(DISTINCT id) AS prophet_entities,
       string_agg(DISTINCT name, ', ' ORDER BY name) AS prophet_names
FROM refs
GROUP BY surah, ayah
HAVING count(DISTINCT id) > 1
ORDER BY surah, ayah;

-- 5. Prophet editorial/import state; coordinate matching is not scholarly verification.
SELECT
  count(*) AS prophet_records,
  count(*) FILTER (WHERE NULLIF(btrim(story), '') IS NOT NULL) AS stories_populated,
  count(*) FILTER (WHERE jsonb_typeof(lessons) = 'array' AND jsonb_array_length(lessons) > 0) AS lessons_populated,
  count(*) FILTER (WHERE source_import_id IS NOT NULL) AS source_import_links,
  count(*) FILTER (WHERE metadata->>'editorial_status' = 'pending_editorial_review') AS pending_editorial_review,
  count(*) FILTER (WHERE metadata->>'verification_status' = 'not_scholarly_verified') AS not_scholarly_verified
FROM public.ie_prophets;
