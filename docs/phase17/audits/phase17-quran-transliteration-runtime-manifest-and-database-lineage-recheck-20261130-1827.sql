-- Phase 17: Qur'an transliteration runtime manifest and database lineage recheck
-- Read-only audit. No imports, updates, DDL, grants or policy changes.
-- Schema inspected first: ie_quran_verses.transliteration TEXT, translations JSONB,
-- source_import_id UUID; ie_quran_surahs.ayah_count SMALLINT;
-- ie_source_imports.source_manifest JSONB and content_hash TEXT.

SELECT count(*) AS verse_rows,
       count(*) FILTER (WHERE transliteration IS NOT NULL AND btrim(transliteration) <> '') AS stored_transliteration_rows,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic) = '') AS arabic_gaps,
       count(*) FILTER (
         WHERE jsonb_typeof(translations->'en') = 'object'
           AND nullif(btrim(translations->'en'->>'text'), '') IS NOT NULL
       ) AS nested_english_text_rows,
       count(DISTINCT source_import_id) AS linked_import_count,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links
FROM public.ie_quran_verses;

SELECT count(*) AS surah_rows,
       min(surah_number) AS first_surah,
       max(surah_number) AS last_surah,
       sum(ayah_count) AS declared_ayah_total,
       count(*) FILTER (WHERE name_arabic IS NULL OR btrim(name_arabic) = '') AS arabic_name_gaps,
       count(*) FILTER (WHERE ayah_count IS NULL OR ayah_count < 1) AS invalid_ayah_counts
FROM public.ie_quran_surahs;

SELECT i.dataset_key,
       i.source_name,
       i.source_site,
       i.source_path,
       i.import_version,
       i.status,
       i.records_total,
       i.records_imported,
       i.records_skipped,
       (i.content_hash IS NULL) AS content_hash_missing,
       count(v.*) AS linked_verse_rows
FROM public.ie_source_imports i
LEFT JOIN public.ie_quran_verses v ON v.source_import_id = i.id
WHERE i.dataset_key ILIKE '%quran%'
   OR i.source_name ILIKE '%QuranEnc%'
GROUP BY i.id
ORDER BY i.created_at;

SELECT count(*) AS transliteration_manifest_rows
FROM public.ie_source_imports
WHERE dataset_key ILIKE '%translit%'
   OR source_manifest::text ILIKE '%ara-quran-la%';

SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND left(c.relname, 3) = 'ie_';
