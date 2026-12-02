SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_quran_surahs','ie_quran_verses','ie_source_imports')
ORDER BY table_name, ordinal_position;

SELECT i.id, i.status, i.records_total, i.records_imported, i.records_skipped,
       i.source_manifest->'batch'->>'start' AS surah_start,
       i.source_manifest->'batch'->>'end' AS surah_end,
       count(v.surah_number) AS linked_verse_rows,
       count(DISTINCT v.surah_number) AS linked_surahs,
       min(v.surah_number) AS first_linked_surah,
       max(v.surah_number) AS last_linked_surah
FROM public.ie_source_imports AS i
LEFT JOIN public.ie_quran_verses AS v ON v.source_import_id=i.id
WHERE i.dataset_key='quran-english-saheeh'
GROUP BY i.id
ORDER BY min(v.surah_number) NULLS FIRST, i.id;

WITH batches AS (
  SELECT id,
         (source_manifest->'batch'->>'start')::int AS surah_start,
         (source_manifest->'batch'->>'end')::int AS surah_end
  FROM public.ie_source_imports
  WHERE dataset_key='quran-english-saheeh' AND status='completed'
),
coverage AS (
  SELECT gs.surah_number, count(b.id) AS batch_owners
  FROM generate_series(1,114) AS gs(surah_number)
  LEFT JOIN batches AS b
    ON gs.surah_number BETWEEN b.surah_start AND b.surah_end
  GROUP BY gs.surah_number
)
SELECT (SELECT count(*) FROM batches) AS completed_batch_count,
       count(*) FILTER (WHERE batch_owners=0) AS uncovered_surahs,
       count(*) FILTER (WHERE batch_owners>1) AS overlapping_surahs,
       min(surah_number) AS first_surah,
       max(surah_number) AS last_surah
FROM coverage;

SELECT count(*) AS completed_batches,
       sum(records_total) AS declared_total,
       sum(records_imported) AS declared_imported,
       sum(records_skipped) AS declared_skipped,
       sum(linked_rows) AS actual_linked_verses,
       count(*) FILTER (WHERE records_imported<>linked_rows) AS batch_count_mismatches
FROM (
  SELECT i.id, i.records_total, i.records_imported, i.records_skipped,
         count(v.surah_number) AS linked_rows
  FROM public.ie_source_imports AS i
  LEFT JOIN public.ie_quran_verses AS v ON v.source_import_id=i.id
  WHERE i.dataset_key='quran-english-saheeh' AND i.status='completed'
  GROUP BY i.id
) AS per_batch;

SELECT count(*) AS verse_rows,
       count(DISTINCT (surah_number,ayah_number)) AS unique_coordinates,
       count(*)-count(DISTINCT (surah_number,ayah_number)) AS duplicate_coordinate_excess,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links,
       count(*) FILTER (
         WHERE translations->'en'->>'text' IS NULL
            OR btrim(translations->'en'->>'text')=''
       ) AS english_text_gaps
FROM public.ie_quran_verses;

SELECT count(*) AS import_rows,
       count(*) FILTER (WHERE status='completed') AS completed_rows,
       count(*) FILTER (WHERE status='failed') AS failed_rows,
       count(*) FILTER (WHERE content_hash IS NULL) AS missing_content_hashes,
       count(*) FILTER (WHERE source_manifest->>'source_hash' IS NULL) AS missing_manifest_hashes,
       count(*) FILTER (WHERE source_manifest->>'license_terms_url' IS NOT NULL) AS rows_with_terms_url,
       count(*) FILTER (WHERE source_manifest->>'terms' IS NOT NULL) AS rows_with_terms_note,
       count(*) FILTER (
         WHERE source_manifest ? 'transliteration_source'
            OR source_manifest ? 'transliteration_edition'
       ) AS rows_declaring_transliteration,
       (
         SELECT array_agg(key ORDER BY key)
         FROM (
           SELECT DISTINCT k.key
           FROM public.ie_source_imports AS i2
           CROSS JOIN LATERAL jsonb_object_keys(i2.source_manifest) AS k(key)
           WHERE i2.dataset_key='quran-english-saheeh'
         ) AS keys
       ) AS observed_manifest_keys
FROM public.ie_source_imports AS i
WHERE i.dataset_key='quran-english-saheeh';

SELECT count(*) AS verse_rows,
       count(*) FILTER (
         WHERE transliteration IS NULL OR btrim(transliteration)=''
       ) AS transliteration_gaps,
       count(*) FILTER (
         WHERE metadata ? 'transliteration'
            OR metadata ? 'transliteration_source'
            OR metadata ? 'transliteration_edition'
       ) AS transliteration_metadata_rows,
       count(*) FILTER (
         WHERE jsonb_typeof(translations->'en')='object'
       ) AS english_object_rows,
       count(*) FILTER (
         WHERE translations->'en'->>'edition' IS NOT NULL
           AND translations->'en'->>'version' IS NOT NULL
           AND translations->'en'->>'publisher' IS NOT NULL
           AND translations->'en'->>'source_url' IS NOT NULL
       ) AS complete_translation_provenance_rows
FROM public.ie_quran_verses;

WITH per_surah AS (
  SELECT s.surah_number, s.ayah_count,
         count(v.ayah_number) AS stored_ayah_count,
         min(v.ayah_number) AS first_ayah,
         max(v.ayah_number) AS last_ayah,
         s.source_import_id
  FROM public.ie_quran_surahs AS s
  LEFT JOIN public.ie_quran_verses AS v
    ON v.surah_number=s.surah_number
  GROUP BY s.surah_number, s.ayah_count, s.source_import_id
)
SELECT count(*) AS surah_rows,
       count(*) FILTER (WHERE source_import_id IS NOT NULL) AS linked_surahs,
       count(*) FILTER (
         WHERE ayah_count<>stored_ayah_count
            OR first_ayah<>1
            OR last_ayah<>ayah_count
       ) AS per_surah_coverage_mismatches,
       sum(ayah_count) AS declared_ayah_total,
       sum(stored_ayah_count) AS stored_ayah_total
FROM per_surah;

SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class AS c
JOIN pg_namespace AS n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND c.relkind IN ('r','p')
  AND left(c.relname,3)='ie_'
  AND c.relname !~ '_[0-9]{4,}$';
