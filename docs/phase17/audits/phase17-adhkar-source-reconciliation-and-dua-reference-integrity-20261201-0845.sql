-- Phase 17: Adhkar source reconciliation and Qur'anic dua reference integrity
-- Generated 2026-12-01 08:45 Africa/Lagos.
-- Read-only audit. No INSERT, UPDATE, DELETE, DDL, grants, or policy changes.
-- Schema was inspected first with Supabase list_tables(verbose=true).

-- 1. Exact schema for the audited content and provenance tables.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_adhkar', 'ie_duas', 'ie_source_imports', 'ie_sources')
ORDER BY table_name, ordinal_position;

-- 2. Adhkar coverage, source metadata, review state, and missing provenance links.
SELECT count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic) = '') AS arabic_gaps,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration) = '') AS transliteration_gaps,
       count(*) FILTER (WHERE translations = '{}'::jsonb OR translations IS NULL) AS empty_translation_objects,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links,
       count(*) FILTER (WHERE jsonb_typeof(source_refs) <> 'array' OR jsonb_array_length(source_refs) = 0) AS invalid_or_empty_source_refs,
       count(*) FILTER (WHERE metadata->>'source_dataset' IS NULL OR btrim(metadata->>'source_dataset') = '') AS missing_dataset_labels,
       count(*) FILTER (WHERE metadata->>'source_order' IS NULL) AS missing_source_order,
       count(*) FILTER (WHERE metadata->>'verification_status' = 'source-imported-not-scholarly-verified') AS explicitly_unverified,
       count(*) FILTER (WHERE metadata->>'source_review_status' = 'pending scholarly review') AS review_pending,
       count(*) FILTER (WHERE metadata->>'hadith_text' IS NULL OR btrim(metadata->>'hadith_text') = '') AS empty_embedded_hadith_text
FROM public.ie_adhkar;

-- 3. Adhkar source-order continuity and duplicate order identifiers.
WITH orders AS (
  SELECT (metadata->>'source_order')::integer AS source_order
  FROM public.ie_adhkar
  WHERE metadata->>'source_order' ~ '^[0-9]+$'
)
SELECT count(*) AS records,
       min(source_order) AS min_order,
       max(source_order) AS max_order,
       count(DISTINCT source_order) AS distinct_orders,
       (SELECT count(*) FROM (SELECT source_order FROM orders GROUP BY source_order HAVING count(*) > 1) d) AS duplicate_order_groups,
       (SELECT count(*) FROM generate_series(1, 34) g(n) WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.source_order = g.n)) AS missing_orders
FROM orders;

-- 4. Adhkar import-manifest availability and dataset-level provenance.
SELECT (SELECT count(*) FROM public.ie_adhkar) AS adhkar_records,
       (SELECT count(*) FROM public.ie_adhkar WHERE source_import_id IS NULL) AS adhkar_without_import_link,
       (SELECT count(*) FROM public.ie_source_imports
        WHERE dataset_key ILIKE '%adhkar%' OR source_name ILIKE '%adhkar%' OR source_path ILIKE '%adhkar%') AS matching_adhkar_manifests,
       (SELECT count(DISTINCT metadata->>'source_dataset') FROM public.ie_adhkar) AS distinct_row_dataset_labels,
       (SELECT count(DISTINCT metadata->>'source_book') FROM public.ie_adhkar) AS distinct_source_book_labels;

-- 5. Exact repeated Arabic strings. These are candidates for review, not automatic deletion.
SELECT btrim(arabic) AS repeated_arabic_text,
       count(*) AS records,
       array_agg(id ORDER BY (metadata->>'source_order')::integer) AS record_ids,
       array_agg(metadata->>'source_order' ORDER BY (metadata->>'source_order')::integer) AS source_orders,
       count(DISTINCT source_refs::text) AS distinct_source_reference_payloads
FROM public.ie_adhkar
WHERE arabic IS NOT NULL AND btrim(arabic) <> ''
GROUP BY btrim(arabic)
HAVING count(*) > 1
ORDER BY records DESC, repeated_arabic_text;

-- 6. Audio host coverage and source-provided empty audio/hadith-text fields.
SELECT coalesce(substring(metadata->>'audio_url' FROM '^https?://([^/]+)'), '<missing-or-empty>') AS audio_host,
       count(*) AS records,
       count(*) FILTER (WHERE metadata->>'hadith_text' IS NULL OR btrim(metadata->>'hadith_text') = '') AS empty_hadith_text
FROM public.ie_adhkar
GROUP BY coalesce(substring(metadata->>'audio_url' FROM '^https?://([^/]+)'), '<missing-or-empty>')
ORDER BY records DESC, audio_host;

-- 7. Qur'anic dua collection coverage and import-link split.
SELECT count(*) AS records,
       count(*) FILTER (WHERE source_import_id IS NOT NULL) AS linked_to_import,
       count(*) FILTER (WHERE source_import_id IS NULL) AS not_linked_to_import,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration) = '') AS transliteration_gaps,
       count(*) FILTER (WHERE source_reference IS NULL OR btrim(source_reference) = '') AS missing_source_reference,
       count(*) FILTER (WHERE metadata->>'review_status' = 'pending') AS pending_review,
       count(*) FILTER (WHERE metadata->'quran_reference' IS NULL) AS missing_reference_object
FROM public.ie_duas;

-- 8. Canonical Qur'an verse and English edition/provenance integrity for all dua references.
WITH d AS (
  SELECT id, source_reference, source_import_id,
         CASE WHEN metadata->'quran_reference'->>'surah' ~ '^[0-9]+$'
              THEN (metadata->'quran_reference'->>'surah')::smallint END AS surah_number,
         CASE WHEN metadata->'quran_reference'->>'ayah' ~ '^[0-9]+$'
              THEN (metadata->'quran_reference'->>'ayah')::smallint END AS ayah_number,
         translations->'en' AS en
  FROM public.ie_duas
)
SELECT count(*) AS records,
       count(*) FILTER (WHERE d.surah_number IS NULL OR d.ayah_number IS NULL) AS malformed_reference,
       count(*) FILTER (WHERE v.surah_number IS NULL) AS unresolved_canonical_verse,
       count(*) FILTER (WHERE d.source_reference IS NULL OR btrim(d.source_reference) = '') AS missing_source_reference,
       count(*) FILTER (WHERE jsonb_typeof(d.en) <> 'object') AS wrong_english_json_shape,
       count(*) FILTER (WHERE d.en->>'text' IS NULL OR btrim(d.en->>'text') = '') AS missing_english_text,
       count(*) FILTER (WHERE d.en->>'edition' IS NULL OR d.en->>'version' IS NULL OR d.en->>'publisher' IS NULL OR d.en->>'source_url' IS NULL) AS missing_edition_provenance,
       count(*) FILTER (WHERE d.source_import_id IS NULL) AS unlinked_import
FROM d
LEFT JOIN public.ie_quran_verses v
  ON v.surah_number = d.surah_number AND v.ayah_number = d.ayah_number;

-- 9. Exact coordinate reconciliation between the QuranEnc 1.1.2 manifest and its 34 linked rows.
WITH manifest_refs AS (
  SELECT (r->>'surah')::smallint AS surah_number,
         (r->>'ayah')::smallint AS ayah_number
  FROM public.ie_source_imports i
  CROSS JOIN LATERAL jsonb_array_elements(i.source_manifest->'references') r
  WHERE i.dataset_key = 'quranic-duas-english-saheeh-v1'
), linked_duas AS (
  SELECT (metadata->'quran_reference'->>'surah')::smallint AS surah_number,
         (metadata->'quran_reference'->>'ayah')::smallint AS ayah_number
  FROM public.ie_duas
  WHERE source_import_id = 'eb0f23f9-a120-4802-93cf-bb65a41af345'
)
SELECT (SELECT count(*) FROM manifest_refs) AS manifest_reference_count,
       (SELECT count(*) FROM linked_duas) AS linked_dua_count,
       (SELECT count(*) FROM manifest_refs m LEFT JOIN linked_duas d USING (surah_number, ayah_number) WHERE d.surah_number IS NULL) AS manifest_refs_missing_in_db,
       (SELECT count(*) FROM linked_duas d LEFT JOIN manifest_refs m USING (surah_number, ayah_number) WHERE m.surah_number IS NULL) AS db_refs_absent_from_manifest,
       (SELECT count(*) FROM (SELECT surah_number, ayah_number FROM linked_duas GROUP BY 1, 2 HAVING count(*) > 1) x) AS duplicate_db_coordinate_groups;

-- 10. RLS state for the audited content and source tables.
SELECT c.relname AS table_name,
       c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relname IN ('ie_adhkar', 'ie_duas', 'ie_source_imports', 'ie_sources')
ORDER BY c.relname;


-- 11. Upstream fields not represented in the current Adhkar row metadata.
-- The source JSON's type (0=both, 1=morning-only, 2=evening-only) and
-- explanation_of_hadith_vocabulary are checked without modifying the database.
SELECT count(*) AS records,
       count(*) FILTER (WHERE metadata ? 'type') AS rows_preserving_source_type,
       count(*) FILTER (WHERE metadata ? 'explanation_of_hadith_vocabulary') AS rows_preserving_hadith_vocabulary_explanation,
       count(*) FILTER (WHERE metadata ? 'virtue_or_context') AS rows_preserving_virtue_or_context,
       count(*) FILTER (WHERE metadata ? 'source_order') AS rows_preserving_source_order
FROM public.ie_adhkar;
