-- Phase 17: Qur'anic supplication manifest reconciliation and Adhkar lineage separation
-- Schema was inspected with Supabase list_tables(verbose=true) before these queries.
-- All statements are read-only SELECTs. No text, import IDs, metadata, or source links are changed.

-- 1. Exact columns and nullability for the four related tables.
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_source_imports','ie_duas','ie_adhkar','ie_quran_verses')
ORDER BY table_name, ordinal_position;

-- 2. The completed QuranEnc Qur'anic supplication import and its manifest reference inventory.
SELECT id, dataset_key, source_name, source_site, source_path, import_version,
       status, records_total, records_imported, records_skipped, content_hash,
       jsonb_typeof(source_manifest->'references') AS references_type,
       jsonb_array_length(source_manifest->'references') AS manifest_reference_count,
       source_manifest->>'translation_key' AS translation_key,
       source_manifest->>'publisher' AS publisher,
       source_manifest->>'source_url' AS source_url
FROM public.ie_source_imports
WHERE id = 'eb0f23f9-a120-4802-93cf-bb65a41af345';

-- 3. Compare all 40 Dua records with the canonical Qur'an verse rows.
-- translations->'en' is an object; compare the full edition payload, not translations->>'en'.
WITH parsed AS (
  SELECT d.id, d.source_import_id, d.arabic, d.translations,
         d.metadata->'quran_reference' AS ref,
         CASE WHEN jsonb_typeof(d.metadata->'quran_reference')='object'
                    AND d.metadata->'quran_reference'->>'surah' ~ '^[0-9]+$'
              THEN (d.metadata->'quran_reference'->>'surah')::smallint END AS surah_number,
         CASE WHEN jsonb_typeof(d.metadata->'quran_reference')='object'
                    AND d.metadata->'quran_reference'->>'ayah' ~ '^[0-9]+$'
              THEN (d.metadata->'quran_reference'->>'ayah')::smallint END AS ayah_number
  FROM public.ie_duas d
), matched AS (
  SELECT p.*, q.arabic AS canonical_arabic, q.translations->'en' AS canonical_en
  FROM parsed p
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number=p.surah_number AND q.ayah_number=p.ayah_number
)
SELECT count(*) AS total_duas,
       count(*) FILTER (WHERE surah_number IS NOT NULL AND ayah_number IS NOT NULL) AS structured_refs,
       count(*) FILTER (WHERE canonical_arabic IS NOT NULL) AS canonical_verse_matches,
       count(*) FILTER (WHERE canonical_arabic IS NULL) AS unresolved_refs,
       count(*) FILTER (WHERE canonical_arabic IS NOT NULL AND arabic=canonical_arabic) AS exact_arabic_matches,
       count(*) FILTER (WHERE canonical_arabic IS NOT NULL AND translations->'en'=canonical_en) AS exact_english_payload_matches,
       count(*) FILTER (WHERE source_import_id='eb0f23f9-a120-4802-93cf-bb65a41af345'::uuid) AS linked_import_rows,
       count(*) FILTER (WHERE source_import_id IS NULL) AS unlinked_rows
FROM matched;

-- 4. Compare the import manifest's 34 reference coordinates to the 34 linked rows.
WITH imp AS (
  SELECT id, source_manifest->'references' AS refs
  FROM public.ie_source_imports
  WHERE id='eb0f23f9-a120-4802-93cf-bb65a41af345'
), expected AS (
  SELECT (x->>'surah')::smallint AS surah_number,
         (x->>'ayah')::smallint AS ayah_number
  FROM imp CROSS JOIN LATERAL jsonb_array_elements(refs) x
), actual AS (
  SELECT (metadata->'quran_reference'->>'surah')::smallint AS surah_number,
         (metadata->'quran_reference'->>'ayah')::smallint AS ayah_number
  FROM public.ie_duas
  WHERE source_import_id=(SELECT id FROM imp)
)
SELECT (SELECT count(*) FROM expected) AS expected_refs,
       (SELECT count(*) FROM actual) AS actual_import_rows,
       (SELECT count(*) FROM expected e LEFT JOIN actual a USING(surah_number,ayah_number)
         WHERE a.surah_number IS NULL) AS expected_refs_missing_from_rows,
       (SELECT count(*) FROM actual a LEFT JOIN expected e USING(surah_number,ayah_number)
         WHERE e.surah_number IS NULL) AS rows_not_in_manifest,
       (SELECT count(*) FROM (
          SELECT surah_number, ayah_number, count(*) AS n
          FROM actual GROUP BY 1,2 HAVING count(*)>1
        ) d) AS duplicate_actual_coordinates;

-- 5. Preserve and classify the six local-reference Dua rows without historical import IDs.
SELECT id, title, source_reference,
       metadata->>'source' AS metadata_source,
       metadata->>'translation_edition' AS translation_edition,
       metadata->'quran_reference' AS quran_reference,
       source_import_id
FROM public.ie_duas
WHERE source_import_id IS NULL
ORDER BY id;

-- 6. Adhkar lineage is distinct from the Quranic-duas import despite both collections having 34 rows.
WITH s AS (
  SELECT id, source_import_id, metadata->>'source_order' AS source_order
  FROM public.ie_adhkar
), stats AS (
  SELECT count(*) AS total,
         count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links,
         count(*) FILTER (WHERE source_order ~ '^[0-9]+$') AS numeric_source_orders,
         count(DISTINCT source_order) AS distinct_source_orders,
         min(source_order::integer) FILTER (WHERE source_order ~ '^[0-9]+$') AS first_source_order,
         max(source_order::integer) FILTER (WHERE source_order ~ '^[0-9]+$') AS last_source_order
  FROM s
)
SELECT stats.*,
       (SELECT count(*) FROM generate_series(1,34) n
        WHERE NOT EXISTS (SELECT 1 FROM s WHERE source_order=n::text))
        AS missing_source_order_values,
       (SELECT count(*) FROM public.ie_source_imports i
        WHERE i.dataset_key ILIKE '%adhkar%'
           OR i.source_name ILIKE '%adhkar%'
           OR i.source_path ILIKE '%adhkar%') AS matching_adhkar_import_manifests
FROM stats;

-- 7. Project-wide encyclopedia table RLS state; no policy changes are made.
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';
