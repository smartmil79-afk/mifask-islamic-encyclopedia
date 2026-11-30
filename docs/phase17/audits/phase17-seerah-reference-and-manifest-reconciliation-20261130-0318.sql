-- Phase 17: Seerah Qur'an-reference, source-manifest and reader-route reconciliation
-- Read-only audit. No content, import manifest, chronology, or provenance fields are changed.
-- Schema was inspected first via information_schema.columns for:
-- ie_seerah_events, ie_source_imports, ie_quran_surahs, ie_quran_verses, ie_sources.

-- 1. Event coverage, editorial state, description presence, and chronology fields.
SELECT
  COUNT(*) AS seerah_events,
  COUNT(*) FILTER (WHERE NULLIF(BTRIM(description), '') IS NOT NULL) AS nonempty_descriptions,
  COUNT(*) FILTER (WHERE NULLIF(BTRIM(event_date), '') IS NULL) AS missing_event_date,
  COUNT(*) FILTER (WHERE NULLIF(BTRIM(hijri_date), '') IS NULL) AS missing_hijri_date,
  COUNT(*) FILTER (WHERE NULLIF(BTRIM(location), '') IS NULL) AS missing_location,
  COUNT(*) FILTER (WHERE metadata->>'editorial_status' IS DISTINCT FROM 'needs_editorial_review') AS not_pending_editorial_review,
  COUNT(*) FILTER (WHERE metadata->>'verification_status' IS DISTINCT FROM 'not_scholarly_verified') AS unexpected_verification_state,
  COUNT(*) FILTER (WHERE metadata->>'narrative_status' IS DISTINCT FROM 'not_provided') AS unexpected_narrative_state,
  COUNT(*) FILTER (WHERE metadata->>'chronology_status' IS DISTINCT FROM 'not_provided') AS unexpected_chronology_state,
  COUNT(*) FILTER (WHERE source_import_id IS NULL) AS rows_without_import_link
FROM public.ie_seerah_events;

-- 2. Reference-kind and canonical Qur'an/local-reader integrity.
WITH refs AS (
  SELECT
    e.id AS event_id,
    x.ordinality::integer AS ref_ordinal,
    x.ref,
    x.ref->>'kind' AS kind,
    CASE WHEN COALESCE(x.ref->>'surah', '') ~ '^[0-9]+$'
      THEN (x.ref->>'surah')::integer END AS surah_number,
    CASE WHEN COALESCE(x.ref->>'ayah', '') ~ '^[0-9]+$'
      THEN (x.ref->>'ayah')::integer END AS ayah_number
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) WITH ORDINALITY AS x(ref, ordinality)
),
checked AS (
  SELECT r.*, v.surah_number AS matched_surah
  FROM refs r
  LEFT JOIN public.ie_quran_verses v
    ON r.kind = 'quran'
   AND v.surah_number = r.surah_number
   AND v.ayah_number = r.ayah_number
)
SELECT
  kind,
  COUNT(*) AS reference_count,
  COUNT(*) FILTER (WHERE NULLIF(BTRIM(ref->>'url'), '') IS NULL) AS missing_urls,
  COUNT(*) FILTER (WHERE ref->>'url' !~ '^https://') AS non_https_urls,
  COUNT(*) FILTER (WHERE kind = 'quran' AND (surah_number IS NULL OR ayah_number IS NULL)) AS malformed_quran_coordinates,
  COUNT(*) FILTER (WHERE kind = 'quran' AND matched_surah IS NULL) AS unresolved_quran_verses,
  COUNT(*) FILTER (
    WHERE kind = 'quran'
      AND ref->>'url' IS DISTINCT FROM ('https://quran.com/' || surah_number::text || '/' || ayah_number::text)
  ) AS quran_url_mismatches,
  COUNT(*) FILTER (
    WHERE kind = 'quran'
      AND ref->>'local_reader' IS DISTINCT FROM ('/quran?surah=' || surah_number::text || '&ayah=' || ayah_number::text)
  ) AS local_reader_mismatches,
  COUNT(*) FILTER (
    WHERE kind = 'quran'
      AND ref->>'label' IS DISTINCT FROM ('Qur’an ' || surah_number::text || ':' || ayah_number::text)
  ) AS label_mismatches,
  COUNT(DISTINCT (surah_number, ayah_number)) FILTER (WHERE kind = 'quran') AS distinct_quran_coordinates
FROM checked
GROUP BY kind
ORDER BY kind;

-- 3. Per-event reference counts and exact local Qur'an verse resolution.
WITH refs AS (
  SELECT e.id AS event_id, x.ref, x.ref->>'kind' AS kind,
         CASE WHEN COALESCE(x.ref->>'surah', '') ~ '^[0-9]+$' THEN (x.ref->>'surah')::integer END AS surah_number,
         CASE WHEN COALESCE(x.ref->>'ayah', '') ~ '^[0-9]+$' THEN (x.ref->>'ayah')::integer END AS ayah_number
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS x(ref)
),
event_refs AS (
  SELECT r.*, v.surah_number AS matched_surah
  FROM refs r
  LEFT JOIN public.ie_quran_verses v
    ON r.kind = 'quran' AND v.surah_number = r.surah_number AND v.ayah_number = r.ayah_number
)
SELECT
  e.id,
  e.title,
  COUNT(r.ref) AS total_references,
  COUNT(*) FILTER (WHERE r.kind = 'quran') AS quran_references,
  COUNT(*) FILTER (WHERE r.kind = 'tafsir') AS tafsir_references,
  COUNT(*) FILTER (WHERE r.kind = 'quran' AND r.matched_surah IS NOT NULL) AS quran_references_resolved,
  COUNT(DISTINCT r.ref->>'url') FILTER (WHERE r.kind = 'tafsir') AS distinct_tafsir_urls,
  e.source_import_id IS NOT NULL AS has_source_import_link
FROM public.ie_seerah_events e
LEFT JOIN event_refs r ON r.event_id = e.id
GROUP BY e.id, e.title, e.source_import_id
ORDER BY e.id;

-- 4. Reconcile the linked Seerah import manifest against linked rows and their current references.
WITH linked AS (
  SELECT
    e.source_import_id,
    COUNT(DISTINCT e.id) AS linked_event_rows,
    COUNT(*) FILTER (WHERE x.ref->>'kind' = 'quran') AS linked_quran_references,
    COUNT(DISTINCT x.ref->>'url') FILTER (WHERE x.ref->>'kind' = 'tafsir') AS linked_distinct_tafsir_urls
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS x(ref)
  WHERE e.source_import_id IS NOT NULL
  GROUP BY e.source_import_id
)
SELECT
  i.id AS import_id,
  i.dataset_key,
  i.status,
  i.records_total,
  i.records_imported,
  i.records_skipped,
  COALESCE(l.linked_event_rows, 0) AS linked_event_rows,
  COALESCE(l.linked_quran_references, 0) AS linked_quran_references,
  COALESCE(l.linked_distinct_tafsir_urls, 0) AS linked_distinct_tafsir_urls,
  i.source_manifest->>'reference_count' AS manifest_reference_count,
  CASE
    WHEN jsonb_typeof(i.source_manifest->'external_sources') = 'array'
    THEN jsonb_array_length(i.source_manifest->'external_sources')
    ELSE 0
  END AS manifest_external_source_count
FROM public.ie_source_imports i
LEFT JOIN linked l ON l.source_import_id = i.id
WHERE i.dataset_key = 'seerah-quran-reference-index-v1';

-- 5. Preserve the six local reference-only entries as explicit provenance-review evidence.
SELECT
  e.id,
  e.title,
  e.event_date,
  e.hijri_date,
  e.location,
  jsonb_array_length(e.source_refs) AS reference_count,
  (SELECT COUNT(*) FROM jsonb_array_elements(e.source_refs) r WHERE r->>'kind' = 'quran') AS quran_reference_count,
  (SELECT COUNT(*) FROM jsonb_array_elements(e.source_refs) r WHERE r->>'kind' = 'tafsir') AS tafsir_reference_count,
  e.metadata->>'editorial_status' AS editorial_status,
  e.metadata->>'verification_status' AS verification_status
FROM public.ie_seerah_events e
WHERE e.source_import_id IS NULL
ORDER BY e.id;

-- 6. Detect repeated Qur'an coordinates within an individual event.
WITH refs AS (
  SELECT
    e.id AS event_id,
    CASE WHEN COALESCE(x.ref->>'surah', '') ~ '^[0-9]+$' THEN (x.ref->>'surah')::integer END AS surah_number,
    CASE WHEN COALESCE(x.ref->>'ayah', '') ~ '^[0-9]+$' THEN (x.ref->>'ayah')::integer END AS ayah_number
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(e.source_refs) AS x(ref)
  WHERE x.ref->>'kind' = 'quran'
)
SELECT event_id, surah_number, ayah_number, COUNT(*) AS repeated_count
FROM refs
GROUP BY event_id, surah_number, ayah_number
HAVING COUNT(*) > 1
ORDER BY event_id, surah_number, ayah_number;

-- 7. Confirm RLS remains enabled on every table used by this audit.
SELECT
  c.relname AS table_name,
  c.relrowsecurity AS rls_enabled,
  c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('ie_seerah_events','ie_source_imports','ie_quran_surahs','ie_quran_verses','ie_sources')
  AND c.relkind = 'r'
ORDER BY c.relname;

-- 8. Project-wide encyclopedia RLS coverage (all public ie_* base tables).
SELECT
  COUNT(*) AS ie_tables,
  COUNT(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
  COUNT(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname LIKE 'ie\\_%' ESCAPE '\\';
