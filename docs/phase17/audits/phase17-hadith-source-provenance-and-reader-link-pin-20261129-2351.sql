-- Phase 17 Hadith source provenance and reader-link audit
-- Schema was inspected with verbose public table metadata before these SELECT statements.
-- All statements are read-only. No imports, grading, narrator, or metadata fields are written.

-- 1. Import manifest inventory and rights/hash field presence
SELECT id, source_name, dataset_key, import_version, status, records_total, records_imported, records_skipped,
       content_hash IS NOT NULL AS has_content_hash,
       jsonb_typeof(source_manifest) AS manifest_type,
       (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(source_manifest) AS k) AS manifest_keys,
       source_manifest->>'source_hash' IS NOT NULL AND btrim(source_manifest->>'source_hash') <> '' AS has_source_hash,
       EXISTS (
         SELECT 1 FROM jsonb_object_keys(source_manifest) k
         WHERE lower(k) IN ('license','licence','license_url','licence_url','rights','terms','copyright','attribution')
       ) AS has_rights_key
FROM public.ie_source_imports
ORDER BY dataset_key, import_version, created_at;

-- 2. Collection text and metadata gaps
SELECT collection_key, count(*) AS total,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE translations->>'en' IS NULL OR btrim(translations->>'en')='') AS english_gaps,
       count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps,
       count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
       count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
       count(*) FILTER (WHERE chapter_title IS NULL OR btrim(chapter_title)='') AS chapter_title_gaps,
       count(*) FILTER (WHERE grading = '{}'::jsonb) AS empty_grading,
       count(*) FILTER (WHERE source_refs = '{}'::jsonb) AS empty_source_refs,
       count(*) FILTER (WHERE jsonb_typeof(source_refs) <> 'object') AS non_object_source_refs
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 3. JSON shape by collection
SELECT collection_key,
       jsonb_typeof(source_refs) AS source_refs_type,
       jsonb_typeof(metadata) AS metadata_type,
       jsonb_typeof(grading) AS grading_type,
       jsonb_typeof(translations) AS translations_type,
       count(*) AS rows,
       count(*) FILTER (WHERE source_refs <> '{}'::jsonb) AS nonempty_source_refs,
       count(*) FILTER (WHERE metadata <> '{}'::jsonb) AS nonempty_metadata,
       count(*) FILTER (WHERE grading <> '{}'::jsonb) AS nonempty_grading
FROM public.ie_hadiths
GROUP BY collection_key, source_refs_type, metadata_type, grading_type, translations_type
ORDER BY collection_key;

-- 4. Sample source-reference keys for a bounded review
SELECT collection_key, hadith_number, jsonb_object_keys(source_refs) AS source_ref_key
FROM public.ie_hadiths
WHERE source_refs <> '{}'::jsonb AND jsonb_typeof(source_refs)='object'
ORDER BY collection_key, hadith_number
LIMIT 50;

-- 5. Required per-record provenance fields and URL integrity
SELECT collection_key, count(*) AS total,
       count(*) FILTER (WHERE jsonb_typeof(source_refs)='object') AS object_refs,
       count(*) FILTER (WHERE source_refs ? 'number') AS has_number,
       count(*) FILTER (WHERE source_refs ? 'dataset') AS has_dataset,
       count(*) FILTER (WHERE source_refs ? 'edition') AS has_edition,
       count(*) FILTER (WHERE source_refs ? 'source_url') AS has_source_url,
       count(*) FILTER (WHERE source_refs ? 'phase17_source_provenance') AS has_provenance,
       count(*) FILTER (WHERE source_refs->>'number' IS DISTINCT FROM hadith_number) AS number_mismatch,
       count(*) FILTER (WHERE coalesce(source_refs->>'source_url','') !~ '^https://') AS non_https_or_missing_url,
       count(DISTINCT source_refs->>'source_url') AS distinct_source_urls,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en')='string') AS en_string,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en')='object') AS en_object,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en') IS NULL) AS en_missing
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 6. Boundary records: compare source revision and exact pinned source URLs
SELECT collection_key, hadith_number,
       source_refs->>'dataset' AS dataset,
       source_refs->>'edition' AS edition,
       source_refs->>'number' AS source_number,
       source_refs->>'source_url' AS source_url,
       jsonb_typeof(source_refs->'phase17_source_provenance') AS provenance_type,
       (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(source_refs->'phase17_source_provenance') k) AS provenance_keys
FROM public.ie_hadiths
WHERE (collection_key='malik' AND hadith_number IN ('1','1858'))
   OR (collection_key='riyad' AND hadith_number IN ('1','1896'))
ORDER BY collection_key, hadith_number;

-- 7. Import-manifest rights and edition metadata for relevant datasets
SELECT dataset_key, source_name, source_site, source_path, import_version, status,
       source_manifest->>'source_url' AS manifest_source_url,
       source_manifest->>'source_hash' AS source_hash,
       source_manifest->>'method' AS import_method,
       source_manifest->'phase17_source_rights_review' AS rights_review,
       source_manifest->>'terms' AS terms,
       source_manifest->>'license_terms_url' AS license_terms_url,
       source_manifest->>'license' AS license
FROM public.ie_source_imports
WHERE dataset_key IN ('malik','riyad','quran-english-saheeh','quranic-duas-english-saheeh-v1')
ORDER BY dataset_key, created_at;

-- 8. Per-row Hadith metadata key coverage and grading status
SELECT collection_key, count(*) AS total,
       count(*) FILTER (WHERE grading='{}'::jsonb) AS empty_grading,
       count(*) FILTER (WHERE jsonb_typeof(metadata)='object' AND metadata<>'{}'::jsonb) AS nonempty_metadata,
       count(*) FILTER (WHERE metadata ? 'edition') AS metadata_edition,
       count(*) FILTER (WHERE metadata ? 'version') AS metadata_version,
       count(*) FILTER (WHERE metadata ? 'publisher') AS metadata_publisher,
       count(*) FILTER (WHERE metadata ? 'source_url') AS metadata_source_url,
       count(*) FILTER (WHERE metadata ? 'license') AS metadata_license,
       count(*) FILTER (WHERE metadata ? 'copyright') AS metadata_copyright
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 9. Pinned section-index provenance coverage and translation JSON shape
SELECT collection_key, count(*) AS total,
       count(*) FILTER (WHERE source_refs ? 'phase17_source_provenance') AS has_phase17_provenance,
       count(DISTINCT source_refs->'phase17_source_provenance'->>'source_revision')
         FILTER (WHERE source_refs ? 'phase17_source_provenance') AS distinct_source_revisions,
       count(*) FILTER (WHERE source_refs->'phase17_source_provenance'->>'section_status'='matched_to_pinned_section_index') AS matched_to_section_index,
       count(*) FILTER (WHERE source_refs->'phase17_source_provenance'->>'section_status'='upstream_unsectioned_empty_text_placeholder') AS unsectioned_placeholders,
       count(*) FILTER (WHERE source_refs->>'edition' LIKE '%70b83d6d21995bb32f8d7271cd75501be5a922a%') AS pinned_riyad_edition_rows,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en')='string') AS english_string_rows
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 10. Exact upstream placeholder evidence for Muwatta Malik
SELECT hadith_number,
       source_refs->'phase17_source_provenance'->>'section_status' AS section_status,
       source_refs->'phase17_source_provenance'->'placeholder_evidence' AS placeholder_evidence,
       length(coalesce(arabic,'')) AS arabic_chars,
       length(coalesce(translations->>'en','')) AS english_chars,
       source_refs->'phase17_source_provenance'->>'source_revision' AS source_revision
FROM public.ie_hadiths
WHERE collection_key='malik'
  AND source_refs->'phase17_source_provenance'->>'section_status'='upstream_unsectioned_empty_text_placeholder'
ORDER BY hadith_number;
