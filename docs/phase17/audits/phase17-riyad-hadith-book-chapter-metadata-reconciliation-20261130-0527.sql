-- Phase 17: Riyad as-Salihin book/chapter metadata and source-manifest reconciliation
-- Schema was inspected with list_tables(verbose=true) and information_schema.columns first.
-- All statements are read-only SELECTs. No content, import, grading, or metadata rows are changed.

-- 1. Exact schema for the related collection, book, Hadith, and import tables.
SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_hadith_collections','ie_hadith_books','ie_hadiths','ie_source_imports')
ORDER BY table_name, ordinal_position;

-- 2. Collection records, book-table coverage, and Hadith totals.
SELECT c.collection_key, c.name, c.name_arabic, c.author, c.source_import_id,
       (SELECT count(*) FROM public.ie_hadith_books b
        WHERE b.collection_key=c.collection_key) AS book_rows,
       (SELECT count(*) FROM public.ie_hadiths h
        WHERE h.collection_key=c.collection_key) AS hadith_rows
FROM public.ie_hadith_collections c
ORDER BY c.collection_key;

-- 3. Riyad source-import manifest and chapter-index evidence.
SELECT i.id, i.dataset_key, i.source_name, i.source_path, i.import_version, i.status,
       i.records_total, i.records_imported, i.records_skipped,
       i.source_manifest->>'source_hash' AS source_hash,
       jsonb_typeof(i.source_manifest->'phase17_chapter_source_index') AS chapter_index_type,
       CASE WHEN jsonb_typeof(i.source_manifest->'phase17_chapter_source_index')='array'
            THEN jsonb_array_length(i.source_manifest->'phase17_chapter_source_index') ELSE 0 END
            AS chapter_index_entries,
       i.source_manifest->'phase17_source_rights_review' AS rights_review
FROM public.ie_source_imports i
WHERE i.dataset_key='riyad';

-- 4. Reconcile every manifest chapter entry to live Hadith counts and global-number ranges.
WITH manifest AS (
 SELECT i.id, x.value AS entry,
        (x.value->>'chapter_id')::integer AS chapter_number,
        (x.value->>'book_id')::integer AS source_book_id,
        (x.value->>'record_count')::integer AS expected_records,
        (x.value->>'db_hadith_number_first')::bigint AS expected_first,
        (x.value->>'db_hadith_number_last')::bigint AS expected_last,
        x.value->>'file_path' AS source_file,
        x.value->>'git_blob_sha' AS source_blob
 FROM public.ie_source_imports i
 CROSS JOIN LATERAL jsonb_array_elements(
   CASE WHEN jsonb_typeof(i.source_manifest->'phase17_chapter_source_index')='array'
        THEN i.source_manifest->'phase17_chapter_source_index' ELSE '[]'::jsonb END
 ) AS x(value)
 WHERE i.dataset_key='riyad'
), live AS (
 SELECT chapter_number, count(*) AS actual_records,
        min(hadith_number::bigint) FILTER (WHERE hadith_number ~ '^[0-9]+$') AS actual_first,
        max(hadith_number::bigint) FILTER (WHERE hadith_number ~ '^[0-9]+$') AS actual_last,
        count(DISTINCT chapter_title) AS distinct_titles,
        min(chapter_title) AS chapter_title,
        count(*) FILTER (WHERE book_number IS NULL) AS missing_book_number
 FROM public.ie_hadiths
 WHERE collection_key='riyad'
 GROUP BY chapter_number
)
SELECT m.chapter_number, m.source_book_id, m.expected_records, l.actual_records,
       m.expected_first, l.actual_first, m.expected_last, l.actual_last,
       l.distinct_titles, l.chapter_title, l.missing_book_number,
       m.source_file, m.source_blob,
       (m.expected_records=l.actual_records
        AND m.expected_first=l.actual_first
        AND m.expected_last=l.actual_last) AS range_and_count_match
FROM manifest m
LEFT JOIN live l USING(chapter_number)
ORDER BY m.chapter_number;

-- 5. Numeric Hadith-number continuity; text MIN/MAX alone is not numerically reliable.
WITH numeric_rows AS (
 SELECT collection_key, hadith_number,
        CASE WHEN hadith_number ~ '^[0-9]+$' THEN hadith_number::bigint END AS n
 FROM public.ie_hadiths
), stats AS (
 SELECT collection_key, count(*) AS rows,
        count(n) AS numeric_rows,
        count(DISTINCT n) AS distinct_numeric_numbers,
        min(n) AS min_number,
        max(n) AS max_number
 FROM numeric_rows GROUP BY collection_key
), gaps AS (
 SELECT s.collection_key,
        count(*) FILTER (WHERE nr.n IS NULL) AS missing_numbers_in_range
 FROM stats s
 LEFT JOIN LATERAL generate_series(s.min_number,s.max_number) g(n) ON true
 LEFT JOIN numeric_rows nr ON nr.collection_key=s.collection_key AND nr.n=g.n
 GROUP BY s.collection_key
)
SELECT s.*, g.missing_numbers_in_range,
       s.numeric_rows-s.distinct_numeric_numbers AS duplicate_numeric_values
FROM stats s JOIN gaps g USING(collection_key)
ORDER BY s.collection_key;

-- 6. Metadata completeness by collection.
SELECT collection_key, count(*) AS total,
       count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
       count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
       count(*) FILTER (WHERE chapter_title IS NULL OR btrim(chapter_title)='') AS chapter_title_gaps,
       count(DISTINCT chapter_number) AS distinct_chapter_numbers,
       count(DISTINCT chapter_title) AS distinct_chapter_titles,
       count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps,
       count(*) FILTER (WHERE grading='{}'::jsonb) AS empty_grading,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 7. RLS state for the three Hadith tables; no policy changes are made.
SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled,
       c.relforcerowsecurity AS force_rls
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r'
  AND c.relname IN ('ie_hadith_collections','ie_hadith_books','ie_hadiths')
ORDER BY c.relname;
