-- Phase 17 read-only audit: Muwatta Malik source-section range integrity.
-- Schema inspected first: ie_hadiths.hadith_number TEXT, collection_key TEXT,
-- source_refs JSONB; ie_hadith_collections.metadata JSONB; ie_source_imports.source_manifest JSONB.
-- Pinned upstream revision: df57907be35291c91ad6a6691180e22ca9920784.
-- This audit validates source-section metadata only. It does not equate source
-- sections with MIFASK book/chapter numbering and performs no writes.

WITH malik AS (
  SELECT hadith_number,
         source_refs->'phase17_source_provenance' AS p,
         source_refs->'phase17_source_provenance'->'section' AS s
  FROM public.ie_hadiths
  WHERE collection_key = 'malik'
), mapped AS (
  SELECT *, hadith_number::integer AS hadith_no
  FROM malik
  WHERE jsonb_typeof(s) = 'object'
)
SELECT
  (SELECT count(*) FROM malik) AS total_records,
  (SELECT count(*) FROM mapped) AS mapped_records,
  (SELECT count(*) FROM malik
    WHERE p->>'section_status' = 'upstream_unsectioned_empty_text_placeholder') AS placeholders,
  (SELECT count(*) FROM malik WHERE p->>'section_status' IS NULL) AS missing_status,
  (SELECT count(DISTINCT s->>'number') FROM mapped) AS distinct_sections,
  (SELECT count(*) FROM mapped WHERE hadith_number !~ '^[0-9]+$') AS non_numeric_hadith_numbers,
  (SELECT count(*) FROM mapped WHERE
    coalesce(s->>'first_hadith_number', '') !~ '^[0-9]+$'
    OR coalesce(s->>'last_hadith_number', '') !~ '^[0-9]+$'
    OR hadith_no < (s->>'first_hadith_number')::integer
    OR hadith_no > (s->>'last_hadith_number')::integer
  ) AS range_violations,
  (SELECT count(*) FROM mapped WHERE
    coalesce(p->'section_index'->>'url', '') NOT LIKE
      'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/%'
  ) AS non_pinned_section_index_urls,
  (SELECT count(*) FROM malik WHERE
    p->>'source_revision' IS DISTINCT FROM
      'df57907be35291c91ad6a6691180e22ca9920784'
  ) AS revision_mismatches;

WITH mapped AS (
  SELECT hadith_number::integer AS hadith_no,
         source_refs->'phase17_source_provenance'->'section' AS s
  FROM public.ie_hadiths
  WHERE collection_key = 'malik'
    AND jsonb_typeof(source_refs->'phase17_source_provenance'->'section') = 'object'
), section_groups AS (
  SELECT
    s->>'number' AS section_number,
    count(*) AS actual_rows,
    count(DISTINCT s->>'title') AS distinct_titles,
    count(DISTINCT s->>'first_hadith_number') AS distinct_firsts,
    count(DISTINCT s->>'last_hadith_number') AS distinct_lasts,
    count(*) FILTER (
      WHERE hadith_no < (s->>'first_hadith_number')::integer
         OR hadith_no > (s->>'last_hadith_number')::integer
    ) AS outside_declared_range,
    count(*) FILTER (
      WHERE coalesce(s->>'title', '') = ''
         OR coalesce(s->>'number', '') !~ '^[0-9]+$'
         OR coalesce(s->>'first_hadith_number', '') !~ '^[0-9]+$'
         OR coalesce(s->>'last_hadith_number', '') !~ '^[0-9]+$'
    ) AS malformed_section_metadata
  FROM mapped
  GROUP BY s->>'number'
)
SELECT
  count(*) AS section_groups,
  count(*) FILTER (
    WHERE distinct_titles <> 1 OR distinct_firsts <> 1 OR distinct_lasts <> 1
  ) AS inconsistent_section_definitions,
  count(*) FILTER (WHERE outside_declared_range <> 0) AS groups_with_out_of_range_records,
  count(*) FILTER (WHERE malformed_section_metadata <> 0) AS groups_with_malformed_metadata,
  sum(actual_rows) AS mapped_rows
FROM section_groups;

WITH sections AS (
  SELECT DISTINCT
    (source_refs->'phase17_source_provenance'->'section'->>'number')::integer AS section_number,
    (source_refs->'phase17_source_provenance'->'section'->>'first_hadith_number')::integer AS first_no,
    (source_refs->'phase17_source_provenance'->'section'->>'last_hadith_number')::integer AS last_no
  FROM public.ie_hadiths
  WHERE collection_key = 'malik'
    AND jsonb_typeof(source_refs->'phase17_source_provenance'->'section') = 'object'
), expected AS (
  SELECT s.section_number, s.first_no, s.last_no, n AS hadith_no
  FROM sections s
  CROSS JOIN LATERAL generate_series(s.first_no, s.last_no) AS n
), actual AS (
  SELECT hadith_number::integer AS hadith_no
  FROM public.ie_hadiths
  WHERE collection_key = 'malik'
)
SELECT
  (SELECT count(*) FROM sections) AS section_count,
  (SELECT sum(last_no - first_no + 1) FROM sections) AS expected_number_slots,
  (SELECT count(*) FROM expected e
    LEFT JOIN actual a USING (hadith_no)
    WHERE a.hadith_no IS NULL) AS missing_numbers_inside_ranges,
  (SELECT count(*) FROM expected e
    JOIN actual a USING (hadith_no)) AS matched_range_numbers,
  (SELECT min(first_no) FROM sections) AS first_sectioned_hadith,
  (SELECT max(last_no) FROM sections) AS last_sectioned_hadith,
  (SELECT count(*) FROM sections WHERE first_no > last_no) AS inverted_ranges;

SELECT
  c.collection_key,
  (c.metadata->'phase17_source_provenance') =
    (i.source_manifest->'phase17_source_provenance') AS collection_manifest_provenance_equal,
  count(h.hadith_number) AS linked_hadith_rows,
  count(*) FILTER (
    WHERE h.source_refs->'phase17_source_provenance'->'section_index'
      IS DISTINCT FROM c.metadata->'phase17_source_provenance'->'section_index'
  ) AS rows_with_different_section_index
FROM public.ie_hadith_collections AS c
JOIN public.ie_source_imports AS i ON i.id = c.source_import_id
JOIN public.ie_hadiths AS h ON h.collection_key = c.collection_key
WHERE c.collection_key = 'malik'
GROUP BY c.collection_key, c.metadata, i.source_manifest;


WITH sections AS (
  SELECT DISTINCT
    (source_refs->'phase17_source_provenance'->'section'->>'number')::integer AS section_number,
    (source_refs->'phase17_source_provenance'->'section'->>'first_hadith_number')::integer AS first_no,
    (source_refs->'phase17_source_provenance'->'section'->>'last_hadith_number')::integer AS last_no
  FROM public.ie_hadiths
  WHERE collection_key = 'malik'
    AND jsonb_typeof(source_refs->'phase17_source_provenance'->'section') = 'object'
)
SELECT count(*) AS overlapping_section_pairs
FROM sections AS a
JOIN sections AS b
  ON a.section_number < b.section_number
 AND int4range(a.first_no, a.last_no, '[]') && int4range(b.first_no, b.last_no, '[]');
