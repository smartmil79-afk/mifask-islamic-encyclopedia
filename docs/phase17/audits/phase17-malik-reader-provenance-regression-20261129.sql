-- Phase 17 read-only audit: Muwatta Malik reader provenance contract.
-- Schema inspected first: ie_hadiths.source_refs JSONB, arabic TEXT,
-- translations JSONB, source_import_id UUID; collection key is 'malik'.
-- Pinned upstream revision: df57907be35291c91ad6a6691180e22ca9920784.
-- No writes, inferred text, grading, narrator, book or chapter values.

SELECT
  count(*)::integer AS total_records,
  count(*) FILTER (
    WHERE jsonb_typeof(source_refs->'phase17_source_provenance') = 'object'
  )::integer AS provenance_objects,
  count(*) FILTER (
    WHERE source_refs->'phase17_source_provenance'->>'source_revision' =
      'df57907be35291c91ad6a6691180e22ca9920784'
  )::integer AS pinned_revision_matches,
  count(*) FILTER (
    WHERE source_refs->'phase17_source_provenance'->>'section_status' =
      'matched_to_pinned_section_index'
      AND jsonb_typeof(source_refs->'phase17_source_provenance'->'section') = 'object'
  )::integer AS mapped_sections,
  count(*) FILTER (
    WHERE source_refs->'phase17_source_provenance'->>'section_status' =
      'upstream_unsectioned_empty_text_placeholder'
  )::integer AS unsectioned_placeholders,
  count(*) FILTER (
    WHERE source_refs->'phase17_source_provenance'->'section'->>'number' IS NOT NULL
  )::integer AS section_numbers_present,
  count(*) FILTER (WHERE coalesce(arabic, '') = '')::integer AS arabic_gaps,
  count(*) FILTER (WHERE coalesce(translations->>'en', '') = '')::integer AS english_gaps,
  count(*) FILTER (
    WHERE source_import_id = '320df361-c563-4b5f-a438-4ede05a82b4e'::uuid
  )::integer AS expected_import_links
FROM public.ie_hadiths
WHERE collection_key = 'malik';

SELECT
  hadith_number,
  coalesce(arabic, '') = '' AS arabic_empty,
  coalesce(translations->>'en', '') = '' AS english_empty,
  source_refs->'phase17_source_provenance'->>'section_status' AS section_status,
  source_refs->'phase17_source_provenance'->'placeholder_evidence' AS placeholder_evidence
FROM public.ie_hadiths
WHERE collection_key = 'malik'
  AND hadith_number IN ('958', '1090')
ORDER BY hadith_number;

SELECT
  c.collection_key,
  c.metadata ? 'phase17_source_provenance' AS collection_provenance_present,
  i.id AS import_id,
  i.source_manifest ? 'phase17_source_provenance' AS manifest_provenance_present,
  i.content_hash IS NULL AS historical_content_hash_still_unavailable,
  i.source_manifest->>'source_hash' IS NULL AS historical_source_hash_still_unavailable
FROM public.ie_hadith_collections AS c
JOIN public.ie_source_imports AS i ON i.id = c.source_import_id
WHERE c.collection_key = 'malik';
