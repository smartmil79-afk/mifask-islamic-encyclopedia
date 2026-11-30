/* Phase 17 — schema-first Qur'an edition, transliteration and import provenance audit.
   Read-only SELECT statements. Do not use this file to backfill or alter religious text. */

SELECT table_name, column_name, data_type, udt_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_quran_surahs', 'ie_quran_verses', 'ie_source_imports')
ORDER BY table_name, ordinal_position;

SELECT
  count(*) AS surah_rows,
  count(*) FILTER (WHERE nullif(btrim(name_arabic), '') IS NULL) AS arabic_name_gaps,
  count(*) FILTER (WHERE nullif(btrim(name_transliteration), '') IS NULL) AS transliteration_name_gaps,
  count(*) FILTER (WHERE nullif(btrim(name_english), '') IS NULL) AS english_name_gaps,
  sum(ayah_count) AS declared_ayah_total,
  count(*) FILTER (WHERE metadata IS NULL OR metadata = '{}'::jsonb) AS empty_metadata_rows
FROM public.ie_quran_surahs;

SELECT
  count(*) AS verse_rows,
  count(*) FILTER (WHERE nullif(btrim(arabic), '') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE nullif(btrim(transliteration), '') IS NULL) AS transliteration_gaps,
  count(*) FILTER (WHERE jsonb_typeof(translations->'en') IS DISTINCT FROM 'object') AS unexpected_english_payload_type,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'text'), '') IS NULL) AS english_text_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'edition'), '') IS NULL) AS edition_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'version'), '') IS NULL) AS version_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'publisher'), '') IS NULL) AS publisher_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'source_url'), '') IS NULL) AS source_url_gaps,
  count(*) FILTER (WHERE audio_urls = '{}'::jsonb) AS empty_audio_url_objects,
  count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links
FROM public.ie_quran_verses;

WITH verse_counts AS (
  SELECT surah_number, count(*)::integer AS actual_ayah_count,
         min(ayah_number) AS first_ayah, max(ayah_number) AS last_ayah,
         count(DISTINCT ayah_number) AS distinct_ayah_numbers
  FROM public.ie_quran_verses
  GROUP BY surah_number
)
SELECT
  count(*) AS surah_rows,
  count(*) FILTER (WHERE s.ayah_count IS DISTINCT FROM coalesce(v.actual_ayah_count, 0)) AS ayah_count_mismatches,
  count(*) FILTER (WHERE v.first_ayah IS DISTINCT FROM 1) AS non_one_start_surahs,
  count(*) FILTER (WHERE v.last_ayah IS DISTINCT FROM s.ayah_count) AS max_ayah_mismatches,
  count(*) FILTER (WHERE v.distinct_ayah_numbers IS DISTINCT FROM v.actual_ayah_count) AS duplicate_ayah_number_surahs,
  sum(coalesce(v.actual_ayah_count, 0)) AS actual_verse_total
FROM public.ie_quran_surahs s
LEFT JOIN verse_counts v ON v.surah_number = s.surah_number;

SELECT
  dataset_key, import_version, status,
  count(*) AS manifest_rows,
  sum(records_total) AS records_total_sum,
  sum(records_imported) AS records_imported_sum,
  sum(records_skipped) AS records_skipped_sum,
  count(*) FILTER (WHERE content_hash IS NULL) AS missing_content_hashes,
  jsonb_agg(jsonb_build_object(
    'id', id,
    'batch_start', source_manifest->'batch'->>'start',
    'batch_end', source_manifest->'batch'->>'end',
    'records_imported', records_imported,
    'status', status
  ) ORDER BY created_at) AS batch_evidence
FROM public.ie_source_imports
WHERE dataset_key = 'quran-english-saheeh'
GROUP BY dataset_key, import_version, status
ORDER BY status;

SELECT
  count(*) AS verse_rows,
  count(*) FILTER (WHERE v.source_import_id IS NULL) AS missing_import_ids,
  count(*) FILTER (WHERE i.id IS NULL) AS dangling_import_ids,
  count(*) FILTER (WHERE i.dataset_key IS DISTINCT FROM 'quran-english-saheeh') AS unexpected_import_dataset,
  count(*) FILTER (WHERE i.status IS DISTINCT FROM 'completed') AS noncompleted_import_links
FROM public.ie_quran_verses v
LEFT JOIN public.ie_source_imports i ON i.id = v.source_import_id;

SELECT
  count(*) AS ie_table_count,
  count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled_count,
  count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled_count
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND c.relkind = 'r'
  AND left(c.relname, 3) = 'ie_';

SELECT
  count(*) AS historical_revision_rows,
  count(*) FILTER (WHERE snapshot ? 'source_links_snapshot_version') AS source_snapshot_version_present,
  count(*) FILTER (WHERE jsonb_typeof(snapshot->'source_links') = 'array') AS source_links_array_present
FROM public.ie_article_revisions;
