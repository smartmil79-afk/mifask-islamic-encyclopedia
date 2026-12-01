-- Phase 17: Seerah reference integrity and import-provenance reconciliation
-- Project: honsqapwikfghoubwhcf
-- Read-only audit. Execute each statement separately.
-- Schema was inspected through information_schema before the data queries.
-- No DDL, DML, RLS, grant, or policy changes are included.

-- 1. Exact schema used by this audit.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_seerah_events', 'ie_quran_verses', 'ie_source_imports')
ORDER BY table_name, ordinal_position;

-- 2. Original Seerah reference-index import manifest.
SELECT id, source_name, source_site, source_path, dataset_key, import_version,
       status, records_total, records_imported, records_skipped, content_hash,
       source_manifest->>'reference_count' AS manifest_quran_reference_count,
       source_manifest->>'narrative_status' AS manifest_narrative_status,
       source_manifest->>'chronology_status' AS manifest_chronology_status,
       source_manifest->>'verification_status' AS manifest_verification_status
FROM public.ie_source_imports
WHERE id = '2f6d9f4e-06ae-43f5-949e-2a11ea5eb332'::uuid;

-- 3. Event-level editorial, chronology, import-link, and JSON-shape coverage.
SELECT count(*) AS event_count,
       count(*) FILTER (WHERE source_import_id IS NULL) AS events_without_import_link,
       count(*) FILTER (WHERE event_date IS NOT NULL OR hijri_date IS NOT NULL) AS events_with_date_values,
       count(*) FILTER (WHERE metadata->>'editorial_status' = 'needs_editorial_review') AS needs_editorial_review,
       count(*) FILTER (WHERE metadata->>'verification_status' = 'not_scholarly_verified') AS not_scholarly_verified,
       count(*) FILTER (WHERE metadata->>'chronology_status' = 'not_provided') AS chronology_not_provided,
       count(*) FILTER (WHERE jsonb_typeof(source_refs) = 'array') AS source_refs_arrays
FROM public.ie_seerah_events;

-- 4. Reference kinds in the Seerah index.
SELECT r.ref->>'kind' AS reference_kind, count(*) AS reference_count
FROM public.ie_seerah_events e
CROSS JOIN LATERAL jsonb_array_elements(
  CASE WHEN jsonb_typeof(e.source_refs) = 'array' THEN e.source_refs ELSE '[]'::jsonb END
) AS r(ref)
GROUP BY r.ref->>'kind'
ORDER BY reference_kind;

-- 5. Resolve every Qur'an reference against the canonical local verse table.
WITH refs AS (
  SELECT r.ref,
         CASE WHEN r.ref->>'surah' ~ '^[0-9]+$' THEN (r.ref->>'surah')::integer END AS surah_number,
         CASE WHEN r.ref->>'ayah' ~ '^[0-9]+$' THEN (r.ref->>'ayah')::integer END AS ayah_number
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(e.source_refs) = 'array' THEN e.source_refs ELSE '[]'::jsonb END
  ) AS r(ref)
  WHERE r.ref->>'kind' = 'quran'
),
checked AS (
  SELECT refs.*, v.surah_number AS matched_surah
  FROM refs
  LEFT JOIN public.ie_quran_verses v
    ON v.surah_number = refs.surah_number
   AND v.ayah_number = refs.ayah_number
)
SELECT count(*) AS quran_reference_count,
       count(*) FILTER (WHERE surah_number IS NULL OR ayah_number IS NULL) AS missing_coordinates,
       count(*) FILTER (WHERE surah_number NOT BETWEEN 1 AND 114 OR ayah_number < 1) AS out_of_range_coordinates,
       count(*) FILTER (WHERE matched_surah IS NULL) AS unresolved_canonical_verses
FROM checked;

-- 6. Verify local reader paths and external Qur'an URL coordinates.
WITH refs AS (
  SELECT r.ref,
         CASE WHEN r.ref->>'surah' ~ '^[0-9]+$' THEN (r.ref->>'surah')::integer END AS surah_number,
         CASE WHEN r.ref->>'ayah' ~ '^[0-9]+$' THEN (r.ref->>'ayah')::integer END AS ayah_number,
         r.ref->>'url' AS url,
         r.ref->>'local_reader' AS local_reader,
         CASE WHEN left(r.ref->>'url', length('https://quran.com/')) = 'https://quran.com/'
              THEN substring(r.ref->>'url' FROM length('https://quran.com/') + 1) END AS quran_path
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(e.source_refs) = 'array' THEN e.source_refs ELSE '[]'::jsonb END
  ) AS r(ref)
  WHERE r.ref->>'kind' = 'quran'
)
SELECT count(*) AS quran_refs,
       count(*) FILTER (WHERE local_reader IS NULL OR local_reader = '') AS missing_local_reader,
       count(*) FILTER (WHERE local_reader <> '/quran?surah=' || surah_number || '&ayah=' || ayah_number) AS local_reader_mismatches,
       count(*) FILTER (WHERE url IS NULL OR quran_path IS NULL
         OR split_part(quran_path, '/', 1) !~ '^[0-9]+$'
         OR split_part(quran_path, '/', 2) !~ '^[0-9]+$') AS malformed_quran_urls,
       count(*) FILTER (WHERE split_part(quran_path, '/', 1) ~ '^[0-9]+$'
         AND split_part(quran_path, '/', 2) ~ '^[0-9]+$'
         AND (split_part(quran_path, '/', 1)::integer <> surah_number
           OR split_part(quran_path, '/', 2)::integer <> ayah_number)) AS quran_url_coordinate_mismatches
FROM refs;

-- 7. Detect duplicate verse coordinates within events and duplicate source URLs.
WITH refs AS (
  SELECT e.id AS event_id, r.ref->>'url' AS url,
         CASE WHEN r.ref->>'surah' ~ '^[0-9]+$' THEN (r.ref->>'surah')::integer END AS surah_number,
         CASE WHEN r.ref->>'ayah' ~ '^[0-9]+$' THEN (r.ref->>'ayah')::integer END AS ayah_number,
         r.ref->>'kind' AS kind
  FROM public.ie_seerah_events e
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(e.source_refs) = 'array' THEN e.source_refs ELSE '[]'::jsonb END
  ) AS r(ref)
)
SELECT
  (SELECT count(*) FROM (
    SELECT event_id, surah_number, ayah_number
    FROM refs WHERE kind = 'quran'
    GROUP BY event_id, surah_number, ayah_number HAVING count(*) > 1
  ) d) AS duplicate_event_verse_groups,
  (SELECT count(*) FROM (
    SELECT url FROM refs WHERE url IS NOT NULL
    GROUP BY url HAVING count(*) > 1
  ) d) AS duplicate_source_url_groups,
  (SELECT count(*) FROM refs WHERE url IS NULL OR url = '') AS missing_source_urls;

-- 8. Per-event source-link and review-state reconciliation.
SELECT e.id, e.title, e.source_import_id,
       count(*) FILTER (WHERE r.ref->>'kind' = 'quran') AS quran_refs,
       count(*) FILTER (WHERE r.ref->>'kind' = 'tafsir') AS tafsir_refs,
       e.event_date, e.hijri_date,
       e.metadata->>'editorial_status' AS editorial_status,
       e.metadata->>'verification_status' AS verification_status,
       e.metadata->>'chronology_status' AS chronology_status
FROM public.ie_seerah_events e
LEFT JOIN LATERAL jsonb_array_elements(
  CASE WHEN jsonb_typeof(e.source_refs) = 'array' THEN e.source_refs ELSE '[]'::jsonb END
) AS r(ref) ON true
GROUP BY e.id, e.title, e.source_import_id, e.event_date, e.hijri_date, e.metadata
ORDER BY e.id;

-- 9. Encyclopedia-table RLS posture.
SELECT count(*) AS public_ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND c.relname LIKE 'ie\_%' ESCAPE '\\';
