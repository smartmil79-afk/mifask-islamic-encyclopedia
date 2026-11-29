-- Phase 17: Seerah Qur'an-reference manifest scope and lineage audit
-- Read-only. Schema was inspected before execution:
-- ie_seerah_events.source_refs/metadata are JSONB; source_import_id is UUID FK.
-- ie_quran_verses primary key is (surah_number, ayah_number).
-- ie_source_imports.source_manifest is JSONB.

SELECT
  count(*) AS seerah_events,
  count(*) FILTER (WHERE source_import_id IS NOT NULL) AS manifest_linked_events,
  count(*) FILTER (WHERE source_import_id IS NULL) AS events_without_manifest_link,
  count(*) FILTER (WHERE jsonb_typeof(source_refs) = 'array') AS array_shaped_source_refs,
  count(*) FILTER (WHERE metadata->>'entry_type' = 'quranic_event_reference_index_only') AS reference_index_only_events,
  count(*) FILTER (WHERE metadata->>'verification_status' = 'not_scholarly_verified') AS explicitly_unverified_events
FROM public.ie_seerah_events;

SELECT
  e.id,
  e.title,
  e.source_import_id,
  i.dataset_key,
  i.records_total AS manifest_records_total,
  jsonb_array_length(e.source_refs) AS source_ref_entries,
  count(*) FILTER (WHERE r.ref->>'kind' = 'quran') AS quran_refs,
  count(*) FILTER (WHERE r.ref->>'kind' = 'tafsir') AS tafsir_refs,
  count(*) FILTER (
    WHERE r.ref->>'kind' = 'quran'
      AND EXISTS (
        SELECT 1 FROM public.ie_quran_verses q
        WHERE q.surah_number = (r.ref->>'surah')::integer
          AND q.ayah_number = (r.ref->>'ayah')::integer
      )
  ) AS canonical_quran_matches,
  count(*) FILTER (
    WHERE r.ref->>'kind' = 'quran'
      AND (
        r.ref->>'url' IS DISTINCT FROM
          'https://quran.com/' || (r.ref->>'surah') || '/' || (r.ref->>'ayah')
        OR r.ref->>'local_reader' IS DISTINCT FROM
          '/quran?surah=' || (r.ref->>'surah') || '&ayah=' || (r.ref->>'ayah')
      )
  ) AS quran_link_shape_mismatches,
  e.metadata->>'editorial_status' AS editorial_status,
  e.metadata->>'verification_status' AS verification_status
FROM public.ie_seerah_events e
LEFT JOIN public.ie_source_imports i ON i.id = e.source_import_id
CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS r(ref)
GROUP BY e.id, e.title, e.source_import_id, i.dataset_key, i.records_total, e.source_refs, e.metadata
ORDER BY e.id;

WITH refs AS (
  SELECT e.id AS event_id, r.ref
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS r(ref)
  WHERE r.ref->>'kind' = 'quran'
)
SELECT
  count(*) AS quran_reference_entries,
  count(*) FILTER (WHERE q.surah_number IS NOT NULL) AS canonical_verse_matches,
  count(*) FILTER (WHERE q.surah_number IS NULL) AS unresolved_verse_coordinates,
  count(*) FILTER (
    WHERE refs.ref->>'url' =
      'https://quran.com/' || (refs.ref->>'surah') || '/' || (refs.ref->>'ayah')
  ) AS canonical_external_url_shapes,
  count(*) FILTER (
    WHERE refs.ref->>'local_reader' =
      '/quran?surah=' || (refs.ref->>'surah') || '&ayah=' || (refs.ref->>'ayah')
  ) AS canonical_local_reader_shapes
FROM refs
LEFT JOIN public.ie_quran_verses q
  ON q.surah_number = (refs.ref->>'surah')::integer
 AND q.ayah_number = (refs.ref->>'ayah')::integer;

SELECT
  i.dataset_key,
  i.records_total,
  i.records_imported,
  i.status,
  i.source_manifest->>'entry_type' AS manifest_entry_type,
  (i.source_manifest->>'reference_count')::integer AS manifest_reference_count,
  jsonb_array_length(COALESCE(i.source_manifest->'external_sources', '[]'::jsonb)) AS manifest_external_source_count,
  count(e.id) AS linked_event_rows,
  count(*) FILTER (WHERE e.id IS NOT NULL AND jsonb_typeof(e.source_refs) = 'array') AS linked_rows_with_reference_arrays,
  sum(CASE WHEN e.id IS NOT NULL THEN (
    SELECT count(*) FROM jsonb_array_elements(e.source_refs) rr(ref)
    WHERE rr.ref->>'kind' = 'quran'
  ) ELSE 0 END) AS linked_quran_reference_count,
  sum(CASE WHEN e.id IS NOT NULL THEN (
    SELECT count(*) FROM jsonb_array_elements(e.source_refs) rr(ref)
    WHERE rr.ref->>'kind' = 'tafsir'
  ) ELSE 0 END) AS linked_tafsir_reference_count
FROM public.ie_source_imports i
LEFT JOIN public.ie_seerah_events e ON e.source_import_id = i.id
WHERE i.dataset_key = 'seerah-quran-reference-index-v1'
GROUP BY i.id, i.dataset_key, i.records_total, i.records_imported, i.status, i.source_manifest;

WITH linked_tafsir AS (
  SELECT DISTINCT r.ref->>'url' AS url
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS r(ref)
  WHERE e.source_import_id = (
    SELECT id FROM public.ie_source_imports
    WHERE dataset_key = 'seerah-quran-reference-index-v1'
  )
    AND r.ref->>'kind' = 'tafsir'
),
manifest_tafsir AS (
  SELECT DISTINCT x.value->>'url' AS url
  FROM public.ie_source_imports i
  CROSS JOIN LATERAL jsonb_array_elements(
    COALESCE(i.source_manifest->'external_sources', '[]'::jsonb)
  ) AS x(value)
  WHERE i.dataset_key = 'seerah-quran-reference-index-v1'
)
SELECT
  (SELECT count(*) FROM linked_tafsir) AS distinct_linked_tafsir_urls,
  (SELECT count(*) FROM manifest_tafsir) AS distinct_manifest_tafsir_urls,
  (SELECT count(*) FROM linked_tafsir l WHERE NOT EXISTS (
    SELECT 1 FROM manifest_tafsir m WHERE m.url = l.url
  )) AS linked_tafsir_urls_missing_from_manifest,
  COALESCE((
    SELECT jsonb_agg(l.url ORDER BY l.url)
    FROM linked_tafsir l
    WHERE NOT EXISTS (SELECT 1 FROM manifest_tafsir m WHERE m.url = l.url)
  ), '[]'::jsonb) AS missing_manifest_tafsir_urls;

SELECT
  e.id,
  e.title,
  jsonb_array_length(e.source_refs) AS source_ref_entries,
  count(*) FILTER (WHERE r.ref->>'kind' = 'quran') AS quran_refs,
  count(*) FILTER (WHERE r.ref->>'kind' = 'tafsir') AS tafsir_refs,
  bool_and(e.metadata->>'entry_type' = 'quranic_event_reference_index_only') AS reference_index_only,
  bool_and(e.metadata->>'narrative_status' = 'not_provided') AS narrative_not_provided,
  bool_and(e.metadata->>'chronology_status' = 'not_provided') AS chronology_not_provided,
  bool_and(e.metadata->>'verification_status' = 'not_scholarly_verified') AS not_scholarly_verified
FROM public.ie_seerah_events e
CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS r(ref)
WHERE e.source_import_id IS NULL
GROUP BY e.id, e.title, e.source_refs, e.metadata
ORDER BY e.id;
