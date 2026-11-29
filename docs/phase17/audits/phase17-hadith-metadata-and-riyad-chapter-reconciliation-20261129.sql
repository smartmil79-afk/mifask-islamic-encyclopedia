-- Phase 17: Hadith metadata completeness and Riyad chapter-source reconciliation
-- Created: 2026-11-29 16:37 Africa/Lagos
-- READ-ONLY SELECT statements only. No data, schema, grants, policies, or RLS changes.
-- Schema-first review: verbose Supabase table inventory confirmed the exact columns,
-- JSONB fields, primary keys, and source_import_id foreign keys before this audit.

-- QUERY 1: collection and pinned source-manifest summary.
SELECT c.collection_key,
       c.name,
       c.author,
       c.metadata->>'source_dataset' AS source_dataset,
       c.metadata->>'imported_from' AS imported_from,
       c.metadata->'phase17_source_provenance'->>'source_revision' AS pinned_revision,
       c.metadata->'phase17_source_provenance'->'rights_scope_note' AS rights_scope_note,
       jsonb_array_length(
         CASE WHEN jsonb_typeof(c.metadata->'phase17_chapter_source_index')='array'
              THEN c.metadata->'phase17_chapter_source_index'
              ELSE '[]'::jsonb END
       ) AS pinned_chapter_file_count,
       i.dataset_key,
       i.import_version,
       i.status AS import_status,
       i.records_total,
       i.records_imported,
       i.records_skipped,
       i.content_hash IS NOT NULL AND btrim(i.content_hash)<>'' AS has_historical_content_hash
FROM public.ie_hadith_collections c
LEFT JOIN public.ie_source_imports i ON i.id=c.source_import_id
ORDER BY c.collection_key;

-- QUERY 2: collection-level text, metadata, grading, and numbering coverage.
SELECT collection_key,
       count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE translations->>'en' IS NULL OR btrim(translations->>'en')='') AS english_gaps,
       count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps,
       count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
       count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
       count(*) FILTER (WHERE chapter_title IS NULL OR btrim(chapter_title)='') AS chapter_title_gaps,
       count(*) FILTER (WHERE grading='{}'::jsonb OR grading='null'::jsonb) AS empty_grading_objects,
       count(*) FILTER (WHERE source_refs='{}'::jsonb OR source_refs='null'::jsonb) AS empty_source_refs,
       count(*) FILTER (WHERE metadata='{}'::jsonb OR metadata='null'::jsonb) AS empty_metadata,
       count(DISTINCT hadith_number) AS distinct_numbers,
       count(*) FILTER (WHERE hadith_number !~ '^[0-9]+$') AS non_numeric_numbers,
       min(CASE WHEN hadith_number ~ '^[0-9]+$' THEN hadith_number::integer END) AS min_number,
       max(CASE WHEN hadith_number ~ '^[0-9]+$' THEN hadith_number::integer END) AS max_number
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- QUERY 3: exact Riyad records whose narrator field is missing.
SELECT hadith_number,
       chapter_number,
       chapter_title
FROM public.ie_hadiths
WHERE collection_key='riyad'
  AND (narrator IS NULL OR btrim(narrator)='')
ORDER BY chapter_number, hadith_number;

-- QUERY 4: reconcile every Riyad chapter's actual database range and count
-- against the pinned 20-file source index stored in collection metadata.
WITH source_index AS (
  SELECT c.collection_key, x AS idx
  FROM public.ie_hadith_collections c
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(c.metadata->'phase17_chapter_source_index')='array'
         THEN c.metadata->'phase17_chapter_source_index'
         ELSE '[]'::jsonb END
  ) x
  WHERE c.collection_key='riyad'
),
chapter_rows AS (
  SELECT chapter_number,
         chapter_title,
         count(*) AS actual_count,
         min(hadith_number::integer) AS actual_first,
         max(hadith_number::integer) AS actual_last,
         count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND hadith_number ~ '^[0-9]+$'
  GROUP BY chapter_number, chapter_title
)
SELECT cr.chapter_number,
       cr.chapter_title,
       cr.actual_count,
       (si.idx->>'record_count')::integer AS indexed_count,
       cr.actual_first,
       (si.idx->>'db_hadith_number_first')::integer AS indexed_first,
       cr.actual_last,
       (si.idx->>'db_hadith_number_last')::integer AS indexed_last,
       cr.narrator_gaps,
       (cr.actual_count=(si.idx->>'record_count')::integer
        AND cr.actual_first=(si.idx->>'db_hadith_number_first')::integer
        AND cr.actual_last=(si.idx->>'db_hadith_number_last')::integer) AS range_match
FROM chapter_rows cr
LEFT JOIN source_index si
  ON (si.idx->>'chapter_id')::integer=cr.chapter_number
ORDER BY cr.chapter_number;

-- QUERY 5: verify JSONB shape without assuming the same English translation
-- representation across collections.
SELECT collection_key,
       count(*) AS records,
       count(*) FILTER (WHERE jsonb_typeof(translations)='object') AS translations_object_rows,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en')='string') AS english_string_rows,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en')='object') AS english_object_rows,
       count(*) FILTER (WHERE jsonb_typeof(source_refs)='object') AS source_refs_object_rows,
       count(*) FILTER (WHERE jsonb_typeof(metadata)='object') AS metadata_object_rows,
       count(*) FILTER (WHERE jsonb_typeof(grading)='object') AS grading_object_rows
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;
