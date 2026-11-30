-- Statement 1
SELECT h.collection_key,
       count(*) AS records,
       count(*) FILTER (WHERE h.hadith_number !~ '^[0-9]+$') AS nonnumeric_hadith_numbers,
       count(*) FILTER (WHERE h.source_refs->>'number' IS DISTINCT FROM h.hadith_number) AS source_number_mismatches,
       count(*) FILTER (WHERE h.source_refs->>'dataset' IS DISTINCT FROM CASE WHEN h.collection_key = 'malik' THEN 'fawazahmed0/hadith-api' ELSE 'AhmedBaset/hadith-json' END) AS dataset_label_mismatches,
       count(*) FILTER (WHERE COALESCE(h.source_refs->>'source_url','') !~ '^https://') AS non_https_or_missing_source_urls,
       count(*) FILTER (WHERE h.source_import_id IS NULL) AS missing_import_links,
       count(*) FILTER (WHERE jsonb_typeof(h.translations) <> 'object' OR h.translations->>'en' IS NULL) AS translation_shape_or_english_gaps,
       count(*) FILTER (WHERE jsonb_typeof(h.source_refs) <> 'object') AS source_refs_non_object
FROM public.ie_hadiths h
GROUP BY h.collection_key
ORDER BY h.collection_key;

-- Statement 2
WITH numeric_rows AS (
  SELECT collection_key, hadith_number::integer AS hadith_number
  FROM public.ie_hadiths
  WHERE hadith_number ~ '^[0-9]+$'
),
bounds AS (
  SELECT collection_key, count(*) AS rows, count(DISTINCT hadith_number) AS distinct_numbers,
         min(hadith_number) AS first_number, max(hadith_number) AS last_number
  FROM numeric_rows GROUP BY collection_key
),
duplicates AS (
  SELECT collection_key, count(*) AS duplicate_groups, sum(n - 1) AS duplicate_surplus
  FROM (SELECT collection_key, hadith_number, count(*) AS n FROM numeric_rows GROUP BY collection_key, hadith_number HAVING count(*) > 1) d
  GROUP BY collection_key
),
gaps AS (
  SELECT b.collection_key, count(*) AS missing_numbers
  FROM bounds b
  CROSS JOIN LATERAL generate_series(b.first_number, b.last_number) AS g(n)
  WHERE NOT EXISTS (SELECT 1 FROM numeric_rows r WHERE r.collection_key = b.collection_key AND r.hadith_number = g.n)
  GROUP BY b.collection_key
)
SELECT b.collection_key, b.rows, b.distinct_numbers, b.first_number, b.last_number,
       COALESCE(d.duplicate_groups, 0) AS duplicate_groups,
       COALESCE(d.duplicate_surplus, 0) AS duplicate_surplus,
       COALESCE(g.missing_numbers, 0) AS missing_numbers
FROM bounds b
LEFT JOIN duplicates d USING (collection_key)
LEFT JOIN gaps g USING (collection_key)
ORDER BY b.collection_key;

-- Statement 3
SELECT h.collection_key,
       count(*) AS records,
       count(*) FILTER (WHERE h.metadata ? 'imported_at') AS imported_at_present,
       count(*) FILTER (WHERE h.metadata ? 'imported_from') AS imported_from_present,
       count(*) FILTER (WHERE h.metadata ? 'source_dataset') AS source_dataset_present,
       count(*) FILTER (WHERE h.metadata->>'independent_copy' = 'true') AS independent_copy_flagged,
       count(*) FILTER (WHERE h.source_refs ? 'phase17_source_provenance') AS malik_provenance_objects,
       count(*) FILTER (WHERE h.source_refs ? 'phase17_chapter_source') AS riyad_chapter_source_objects,
       count(*) FILTER (WHERE h.grading = '{}'::jsonb) AS empty_grading_objects,
       count(*) FILTER (WHERE h.collection_key = 'malik' AND h.source_refs->'phase17_source_provenance'->>'rights_scope_note' IS NOT NULL) AS malik_rights_scope_notes,
       count(*) FILTER (WHERE h.collection_key = 'riyad' AND h.source_refs->'phase17_chapter_source'->>'redistribution_rights_status' = 'unresolved') AS riyad_rights_unresolved
FROM public.ie_hadiths h
GROUP BY h.collection_key
ORDER BY h.collection_key;

-- Statement 4
WITH manifest AS (
  SELECT source_manifest->'phase17_chapter_source_index' AS chapter_index
  FROM public.ie_source_imports
  WHERE dataset_key = 'riyad'
),
expected AS (
  SELECT (e->>'chapter_id')::integer AS chapter_id,
         e->>'git_blob_sha' AS git_blob_sha,
         e->>'file_url' AS file_url,
         e->>'file_path' AS file_path,
         (e->>'record_count')::integer AS record_count,
         (e->>'file_size_bytes')::integer AS file_size_bytes,
         (e->>'source_local_id_first')::integer AS source_local_id_first,
         (e->>'source_local_id_last')::integer AS source_local_id_last,
         (e->>'db_hadith_number_first')::integer AS db_hadith_number_first,
         (e->>'db_hadith_number_last')::integer AS db_hadith_number_last
  FROM manifest, LATERAL jsonb_array_elements(chapter_index) AS e
),
actual AS (
  SELECT (h.source_refs->>'chapter_id')::integer AS chapter_id,
         h.hadith_number::integer AS hadith_number,
         h.source_refs->'phase17_chapter_source'->>'git_blob_sha' AS git_blob_sha,
         h.source_refs->'phase17_chapter_source'->>'file_url' AS file_url,
         h.source_refs->'phase17_chapter_source'->>'file_path' AS file_path,
         (h.source_refs->'phase17_chapter_source'->>'record_count')::integer AS record_count,
         (h.source_refs->'phase17_chapter_source'->>'file_size_bytes')::integer AS file_size_bytes,
         (h.source_refs->'phase17_chapter_source'->>'source_local_id_first')::integer AS source_local_id_first,
         (h.source_refs->'phase17_chapter_source'->>'source_local_id_last')::integer AS source_local_id_last,
         (h.source_refs->'phase17_chapter_source'->>'db_hadith_number_first')::integer AS db_hadith_number_first,
         (h.source_refs->'phase17_chapter_source'->>'db_hadith_number_last')::integer AS db_hadith_number_last,
         h.source_refs->'phase17_chapter_source'->>'commit_sha' AS commit_sha
  FROM public.ie_hadiths h
  WHERE h.collection_key = 'riyad'
)
SELECT e.chapter_id, e.record_count AS manifest_records, count(a.hadith_number) AS database_records,
       count(a.hadith_number) FILTER (
         WHERE a.git_blob_sha IS DISTINCT FROM e.git_blob_sha
            OR a.file_url IS DISTINCT FROM e.file_url
            OR a.file_path IS DISTINCT FROM e.file_path
            OR a.record_count IS DISTINCT FROM e.record_count
            OR a.file_size_bytes IS DISTINCT FROM e.file_size_bytes
            OR a.source_local_id_first IS DISTINCT FROM e.source_local_id_first
            OR a.source_local_id_last IS DISTINCT FROM e.source_local_id_last
            OR a.db_hadith_number_first IS DISTINCT FROM e.db_hadith_number_first
            OR a.db_hadith_number_last IS DISTINCT FROM e.db_hadith_number_last
            OR position(a.commit_sha in e.file_url) = 0
            OR a.hadith_number < e.db_hadith_number_first
            OR a.hadith_number > e.db_hadith_number_last
       ) AS row_provenance_mismatches
FROM expected e
LEFT JOIN actual a ON a.chapter_id = e.chapter_id
GROUP BY e.chapter_id, e.record_count
ORDER BY e.chapter_id;

-- Statement 5
SELECT count(*) AS malik_records,
       count(*) FILTER (WHERE source_refs->'phase17_source_provenance'->'section' IS NOT NULL AND source_refs->'phase17_source_provenance'->'section' <> 'null'::jsonb) AS sectioned_records,
       count(*) FILTER (WHERE source_refs->'phase17_source_provenance'->'section' = 'null'::jsonb) AS unsectioned_records,
       count(DISTINCT (source_refs->'phase17_source_provenance'->'section'->>'number')::integer) FILTER (WHERE source_refs->'phase17_source_provenance'->'section' <> 'null'::jsonb) AS distinct_section_numbers,
       count(*) FILTER (
         WHERE source_refs->'phase17_source_provenance'->'section' <> 'null'::jsonb
           AND (hadith_number::integer < (source_refs->'phase17_source_provenance'->'section'->>'first_hadith_number')::integer
             OR hadith_number::integer > (source_refs->'phase17_source_provenance'->'section'->>'last_hadith_number')::integer)
       ) AS rows_outside_recorded_section_bounds,
       count(*) FILTER (
         WHERE hadith_number IN ('958','1090')
           AND translations->>'en' = ''
           AND (arabic IS NULL OR btrim(arabic) = '')
           AND source_refs->'phase17_source_provenance'->'placeholder_evidence'->'arabic_text_empty_in_pinned_source' = 'true'::jsonb
           AND source_refs->'phase17_source_provenance'->'placeholder_evidence'->'english_text_empty_in_pinned_source' = 'true'::jsonb
       ) AS independently_documented_empty_placeholders
FROM public.ie_hadiths
WHERE collection_key = 'malik';

-- Statement 6
SELECT i.dataset_key, i.records_total, i.records_imported, i.records_skipped,
       i.content_hash IS NOT NULL AS manifest_content_hash_present,
       i.source_manifest->>'source_hash' AS source_hash,
       i.source_manifest->'phase17_source_rights_review'->>'status' AS rights_review_status,
       i.source_manifest->'phase17_source_provenance'->>'source_revision' AS malik_pinned_revision,
       i.source_manifest->'phase17_chapter_source_index' IS NOT NULL AS riyad_chapter_index_present,
       i.source_manifest->'phase17_source_provenance'->'edition_files'->'english'->>'author_in_upstream_catalog' AS malik_english_author_catalogue
FROM public.ie_source_imports i
WHERE i.dataset_key IN ('malik','riyad')
ORDER BY i.dataset_key;

-- Statement 7
SELECT collection_key, count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic) = '') AS arabic_text_gaps,
       count(*) FILTER (WHERE jsonb_typeof(translations) <> 'object' OR jsonb_typeof(translations->'en') <> 'string' OR translations->>'en' IS NULL OR btrim(translations->>'en') = '') AS english_text_or_shape_gaps,
       count(*) FILTER (WHERE translations->>'en' = '' AND (arabic IS NULL OR btrim(arabic) = '')) AS both_texts_empty
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;;
