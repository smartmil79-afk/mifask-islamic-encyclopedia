-- Phase 17: Hadith provenance, edition, and metadata integrity audit
-- Date: 2026-11-28
-- Project: honsqapwikfghoubwhcf
-- Read-only. No DDL, grants, imports, or data changes.
--
-- Schema was inspected first with Supabase list_tables(verbose=true).
-- Confirmed ie_hadiths columns include:
-- collection_key, hadith_number, book_number, chapter_number, chapter_title,
-- arabic, translations (jsonb), narrator, grading (jsonb), source_refs (jsonb),
-- metadata (jsonb), source_import_id.
-- Confirmed ie_hadith_collections and ie_hadith_books schemas before querying.
--
-- source_refs.source_url is a dataset-level pointer repeated on each row in a
-- collection. Reuse of that pointer is not a duplicate hadith. source_refs.number
-- is the per-record source identifier; both number fields are compared below.

WITH h AS (
  SELECT
    collection_key, hadith_number, arabic, translations, narrator,
    book_number, chapter_number, chapter_title, grading, source_refs,
    metadata, source_import_id
  FROM public.ie_hadiths
),
per_collection AS (
  SELECT
    collection_key,
    coalesce(source_refs->>'dataset', '[missing]') AS source_dataset,
    coalesce(source_refs->>'edition', '[missing]') AS source_edition,
    coalesce(split_part(split_part(source_refs->>'source_url', '/', 3), ' ', 1), '[missing]') AS source_host,
    coalesce(metadata->>'source_dataset', '[missing]') AS metadata_source_dataset,
    coalesce(metadata->>'reader_api_source', '[missing]') AS reader_api_source,
    coalesce(metadata->>'independent_copy', '[missing]') AS independent_copy,
    count(*) AS records,
    count(DISTINCT hadith_number) AS distinct_hadith_numbers,
    count(DISTINCT source_refs->>'number') AS distinct_source_numbers,
    count(*) FILTER (
      WHERE hadith_number IS DISTINCT FROM source_refs->>'number'
    ) AS hadith_vs_source_number_mismatches,
    count(DISTINCT source_refs->>'source_url') AS distinct_dataset_source_urls,
    count(*) FILTER (
      WHERE source_refs->>'source_url' ~ '^https?://[^[:space:]]+$'
    ) AS rows_with_single_absolute_source_url,
    count(*) FILTER (
      WHERE source_refs->>'source_url' LIKE '% + %'
    ) AS composite_source_url_rows,
    count(*) FILTER (
      WHERE source_refs->>'source_url' IS NULL OR btrim(source_refs->>'source_url') = ''
    ) AS missing_source_urls,
    count(*) FILTER (
      WHERE source_refs->>'number' IS NULL OR btrim(source_refs->>'number') = ''
    ) AS missing_source_numbers,
    count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic) = '') AS arabic_gaps,
    count(*) FILTER (
      WHERE translations->>'en' IS NULL OR btrim(translations->>'en') = ''
    ) AS english_gaps,
    count(*) FILTER (
      WHERE narrator IS NULL OR btrim(narrator) = ''
    ) AS narrator_gaps,
    count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
    count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
    count(*) FILTER (
      WHERE chapter_title IS NULL OR btrim(chapter_title) = ''
    ) AS chapter_title_gaps,
    count(*) FILTER (WHERE grading <> '{}'::jsonb) AS nonempty_grading_records,
    count(*) FILTER (WHERE jsonb_typeof(grading) <> 'object') AS grading_shape_gaps,
    count(*) FILTER (WHERE jsonb_typeof(source_refs) <> 'object') AS source_refs_shape_gaps,
    count(*) FILTER (WHERE jsonb_typeof(metadata) <> 'object') AS metadata_shape_gaps,
    count(*) FILTER (WHERE source_import_id IS NULL) AS source_import_link_gaps
  FROM h
  GROUP BY
    collection_key, source_dataset, source_edition, source_host,
    metadata_source_dataset, reader_api_source, independent_copy
),
duplicate_hadith_numbers AS (
  SELECT count(*) AS duplicate_groups
  FROM (
    SELECT collection_key, hadith_number
    FROM h
    GROUP BY collection_key, hadith_number
    HAVING count(*) > 1
  ) d
),
duplicate_source_numbers AS (
  SELECT count(*) AS duplicate_groups
  FROM (
    SELECT collection_key, source_refs->>'number' AS source_number
    FROM h
    WHERE source_refs->>'number' IS NOT NULL
    GROUP BY collection_key, source_refs->>'number'
    HAVING count(*) > 1
  ) d
),
dataset_url_reuse AS (
  SELECT
    collection_key,
    source_refs->>'source_url' AS dataset_source_url,
    count(*) AS records_pointing_to_dataset_file,
    count(DISTINCT source_refs->>'number') AS distinct_record_numbers
  FROM h
  WHERE source_refs->>'source_url' IS NOT NULL
  GROUP BY collection_key, source_refs->>'source_url'
  HAVING count(*) > 1
),
catalogue AS (
  SELECT
    collection_key, name, author, description, source_import_id, metadata
  FROM public.ie_hadith_collections
)
SELECT jsonb_build_object(
  'total_hadith_records', (SELECT count(*) FROM h),
  'collection_provenance', (
    SELECT coalesce(jsonb_agg(to_jsonb(p) ORDER BY collection_key, source_edition), '[]'::jsonb)
    FROM per_collection p
  ),
  'duplicate_hadith_number_groups', (SELECT duplicate_groups FROM duplicate_hadith_numbers),
  'duplicate_source_number_groups', (SELECT duplicate_groups FROM duplicate_source_numbers),
  'dataset_level_url_reuse', (
    SELECT coalesce(jsonb_agg(to_jsonb(u) ORDER BY collection_key), '[]'::jsonb)
    FROM dataset_url_reuse u
  ),
  'hadith_book_catalogue_rows', (SELECT count(*) FROM public.ie_hadith_books),
  'collection_catalogue', (
    SELECT coalesce(jsonb_agg(jsonb_build_object(
      'collection_key', c.collection_key,
      'name', c.name,
      'author', c.author,
      'description_present', c.description IS NOT NULL AND btrim(c.description) <> '',
      'source_import_linked', c.source_import_id IS NOT NULL,
      'metadata_keys', CASE
        WHEN jsonb_typeof(c.metadata) = 'object'
        THEN (
          SELECT coalesce(jsonb_agg(k.key ORDER BY k.key), '[]'::jsonb)
          FROM jsonb_object_keys(c.metadata) AS k(key)
        )
        ELSE '[]'::jsonb
      END
    ) ORDER BY c.collection_key), '[]'::jsonb)
    FROM catalogue c
  ),
  'collection_rows_with_explicit_rights_keys', (
    SELECT count(*) FROM catalogue c
    WHERE c.metadata ?| ARRAY['license','licence','rights','terms_url','redistribution_terms']
  ),
  'grading_nonempty_records', (SELECT count(*) FROM h WHERE grading <> '{}'::jsonb),
  'grading_wrong_shape_records', (SELECT count(*) FROM h WHERE jsonb_typeof(grading) <> 'object'),
  'source_refs_wrong_shape_records', (SELECT count(*) FROM h WHERE jsonb_typeof(source_refs) <> 'object'),
  'metadata_wrong_shape_records', (SELECT count(*) FROM h WHERE jsonb_typeof(metadata) <> 'object')
) AS hadith_provenance_audit;
