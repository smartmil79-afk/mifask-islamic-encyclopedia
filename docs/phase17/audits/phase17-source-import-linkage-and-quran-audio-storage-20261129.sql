-- Phase 17: source-import relationship and Qur'an audio-storage audit
-- Created: 2026-11-29 03:16 Africa/Lagos
-- Read-only SELECT statements only. No writes, DDL, grants, or policy changes.
-- Schema was inspected with Supabase list_tables(verbose=true) before authoring.
-- Confirmed FK: each listed source_import_id references ie_source_imports(id).

-- QUERY 1: source-import relationship coverage and dangling references.
WITH link_audit AS (
  SELECT 'ie_quran_surahs' AS table_name, count(*) AS total, count(source_import_id) AS linked,
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_quran_surahs.source_import_id)) AS dangling
  FROM public.ie_quran_surahs
  UNION ALL
  SELECT 'ie_quran_verses', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_quran_verses.source_import_id))
  FROM public.ie_quran_verses
  UNION ALL
  SELECT 'ie_hadith_collections', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_hadith_collections.source_import_id))
  FROM public.ie_hadith_collections
  UNION ALL
  SELECT 'ie_hadith_books', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_hadith_books.source_import_id))
  FROM public.ie_hadith_books
  UNION ALL
  SELECT 'ie_hadiths', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_hadiths.source_import_id))
  FROM public.ie_hadiths
  UNION ALL
  SELECT 'ie_adhkar', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_adhkar.source_import_id))
  FROM public.ie_adhkar
  UNION ALL
  SELECT 'ie_duas', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_duas.source_import_id))
  FROM public.ie_duas
  UNION ALL
  SELECT 'ie_names_of_allah', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_names_of_allah.source_import_id))
  FROM public.ie_names_of_allah
  UNION ALL
  SELECT 'ie_seerah_events', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_seerah_events.source_import_id))
  FROM public.ie_seerah_events
  UNION ALL
  SELECT 'ie_prophets', count(*), count(source_import_id),
         count(*) FILTER (WHERE source_import_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.ie_source_imports i WHERE i.id = ie_prophets.source_import_id))
  FROM public.ie_prophets
)
SELECT table_name, total, linked, total - linked AS unlinked, dangling
FROM link_audit
ORDER BY table_name;

-- QUERY 2: stored Qur'an audio_urls JSON shape.
-- An empty object means no per-verse URL is persisted in this column; it does not
-- prove that the reader cannot stream audio through its on-demand provider call.
SELECT COALESCE(jsonb_typeof(audio_urls), 'SQL_NULL') AS json_type,
       count(*) AS verse_rows,
       count(*) FILTER (WHERE audio_urls = '{}'::jsonb) AS empty_objects,
       count(*) FILTER (WHERE audio_urls = '[]'::jsonb) AS empty_arrays,
       count(*) FILTER (WHERE audio_urls = 'null'::jsonb) AS json_nulls
FROM public.ie_quran_verses
GROUP BY 1
ORDER BY 1;

-- QUERY 3: source-import manifest completeness by dataset and status.
SELECT COALESCE(dataset_key, '(null)') AS dataset_key,
       COALESCE(status, '(null)') AS status,
       count(*) AS manifests,
       sum(COALESCE(records_total, 0)) AS records_total,
       sum(COALESCE(records_imported, 0)) AS records_imported,
       sum(COALESCE(records_skipped, 0)) AS records_skipped,
       count(*) FILTER (WHERE content_hash IS NULL OR btrim(content_hash) = '') AS missing_content_hash,
       count(*) FILTER (WHERE source_manifest->>'source_hash' IS NULL OR btrim(source_manifest->>'source_hash') = '') AS missing_manifest_hash
FROM public.ie_source_imports
GROUP BY 1, 2
ORDER BY 1, 2;
