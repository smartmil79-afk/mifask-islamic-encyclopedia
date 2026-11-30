SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN ('ie_prophets','ie_quran_verses','ie_source_imports')
ORDER BY table_name, ordinal_position;

SELECT id, source_name, source_site, source_path, dataset_key, import_version,
       status, records_total, records_imported, records_skipped, content_hash,
       source_manifest, notes
FROM public.ie_source_imports
WHERE dataset_key='quran-prophets-reference-index-v1'
ORDER BY created_at;

SELECT count(*) AS prophet_rows,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links,
       min(updated_at) AS earliest_row_updated_at,
       max(updated_at) AS latest_row_updated_at,
       min(jsonb_array_length(quran_references)) AS min_reference_entries,
       max(jsonb_array_length(quran_references)) AS max_reference_entries,
       sum(jsonb_array_length(quran_references)) AS total_reference_entries
FROM public.ie_prophets;

WITH refs AS (
  SELECT p.id, p.name, e.value AS ref, e.ordinality,
         e.value->>'surah' AS surah_text,
         e.value->>'ayah' AS ayah_text
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(p.quran_references)='array' THEN p.quran_references ELSE '[]'::jsonb END
  ) WITH ORDINALITY AS e(value, ordinality)
), parsed AS (
  SELECT *, CASE WHEN surah_text ~ '^[0-9]+$' THEN surah_text::integer END AS surah,
            CASE WHEN ayah_text ~ '^[0-9]+$' THEN ayah_text::integer END AS ayah
  FROM refs
), checked AS (
  SELECT p.*, v.surah_number AS matched_surah, v.ayah_number AS matched_ayah
  FROM parsed p
  LEFT JOIN public.ie_quran_verses v
    ON v.surah_number=p.surah AND v.ayah_number=p.ayah
)
SELECT count(*) AS total_reference_entries,
       count(DISTINCT id) AS prophets_with_references,
       count(*) FILTER (WHERE jsonb_typeof(ref)<>'object') AS non_object_references,
       count(*) FILTER (WHERE surah IS NULL OR ayah IS NULL OR surah NOT BETWEEN 1 AND 114 OR ayah<1) AS malformed_coordinates,
       count(*) FILTER (WHERE matched_surah IS NULL) AS unresolved_canonical_verses,
       count(*) FILTER (WHERE coalesce(ref->>'url','') <> 'https://quran.com/'||surah||'/'||ayah) AS external_url_mismatches,
       count(*) FILTER (WHERE coalesce(ref->>'local_reader','') <> '/quran?surah='||surah||'&ayah='||ayah) AS local_reader_mismatches,
       count(*) FILTER (WHERE coalesce(ref->>'label','') <> 'Qur''an '||surah||':'||ayah) AS label_mismatches,
       count(*) FILTER (WHERE NOT (ref ? 'surah' AND ref ? 'ayah' AND ref ? 'url' AND ref ? 'local_reader' AND ref ? 'label')) AS missing_required_keys
FROM checked;

WITH refs AS (
  SELECT p.id, e.value AS ref,
         CASE WHEN e.value->>'surah' ~ '^[0-9]+$' THEN (e.value->>'surah')::integer END AS surah,
         CASE WHEN e.value->>'ayah' ~ '^[0-9]+$' THEN (e.value->>'ayah')::integer END AS ayah
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
), groups AS (
  SELECT id,surah,ayah,count(*) AS n,count(DISTINCT ref) AS variants
  FROM refs GROUP BY id,surah,ayah HAVING count(*)>1
)
SELECT count(*) AS duplicate_coordinate_groups,
       sum(n) AS entries_in_duplicate_groups,
       sum(n-1) AS coordinate_surplus_entries,
       count(*) FILTER (WHERE variants=1) AS all_identical_groups,
       count(*) FILTER (WHERE variants>1) AS metadata_variant_groups,
       sum(n-variants) AS exact_duplicate_surplus_across_all_groups,
       sum(variants-1) AS distinct_variant_surplus
FROM groups;

SELECT p.id, p.name, jsonb_array_length(p.quran_references) AS reference_count,
       count(*) FILTER (WHERE v.surah_number IS NOT NULL) AS canonical_matches,
       count(*) FILTER (WHERE v.surah_number IS NULL) AS unresolved
FROM public.ie_prophets p
CROSS JOIN LATERAL jsonb_array_elements(p.quran_references) AS e(value)
LEFT JOIN public.ie_quran_verses v
  ON v.surah_number = CASE WHEN e.value->>'surah' ~ '^[0-9]+$' THEN (e.value->>'surah')::smallint END
 AND v.ayah_number = CASE WHEN e.value->>'ayah' ~ '^[0-9]+$' THEN (e.value->>'ayah')::smallint END
GROUP BY p.id,p.name
ORDER BY p.name;

WITH r AS (
  SELECT p.id, jsonb_array_length(p.quran_references) AS raw_refs,
         jsonb_array_length(coalesce(p.metadata->'draft_reference_list','[]'::jsonb)) AS draft_refs,
         p.updated_at, p.source_import_id
  FROM public.ie_prophets p
), imp AS (
  SELECT id, completed_at, records_total, records_imported, records_skipped,
         source_manifest->>'reference_count' AS manifest_reference_count
  FROM public.ie_source_imports
  WHERE dataset_key='quran-prophets-reference-index-v1'
)
SELECT imp.records_total, imp.records_imported, imp.records_skipped,
       imp.manifest_reference_count,
       (SELECT sum(raw_refs) FROM r) AS current_raw_reference_entries,
       (SELECT sum(draft_refs) FROM r) AS draft_reference_list_entries,
       (SELECT count(*) FROM r WHERE updated_at > imp.completed_at) AS rows_updated_after_import_completion,
       (SELECT min(updated_at) FROM r) AS earliest_row_updated_at,
       (SELECT max(updated_at) FROM r) AS latest_row_updated_at
FROM imp;

SELECT c.relname AS table_name, c.relrowsecurity AS rls_enabled
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND c.relname LIKE 'ie_%'
ORDER BY c.relname;
