-- Phase 17: Names of Allah source reconciliation and provenance audit
-- Run: 2026-12-01 10:53 Africa/Lagos
-- Project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. No DDL, DML, grants, or policy changes.

-- 1. Schema-first inspection of the exact tables and columns used by this audit.
SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('ie_names_of_allah', 'ie_source_imports', 'ie_sources')
ORDER BY table_name, ordinal_position;

-- 2. Coverage, sequence, JSON shape, empty explanations, and import lineage.
SELECT
  count(*) AS total_rows,
  count(DISTINCT "number") AS distinct_numbers,
  min("number") AS min_number,
  max("number") AS max_number,
  count(*) FILTER (WHERE nullif(btrim("arabic"), '') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE nullif(btrim("transliteration"), '') IS NULL) AS transliteration_gaps,
  count(*) FILTER (
    WHERE jsonb_typeof("meanings") <> 'object'
       OR "meanings" = '{}'::jsonb
  ) AS meanings_shape_or_empty_gaps,
  count(*) FILTER (WHERE nullif(btrim("explanation"), '') IS NULL) AS explanation_empty_rows,
  count(*) FILTER (WHERE "source_import_id" IS NULL) AS missing_import_links
FROM public.ie_names_of_allah;

-- 3. Inventory metadata keys without interpreting them as scholarly verification.
SELECT key AS metadata_key, count(*) AS rows_with_key
FROM public.ie_names_of_allah n
CROSS JOIN LATERAL jsonb_object_keys(
  CASE WHEN jsonb_typeof(n.metadata) = 'object' THEN n.metadata ELSE '{}'::jsonb END
) AS key
GROUP BY key
ORDER BY key;

-- 4. Inventory language keys and non-empty values in meanings JSONB.
SELECT
  key AS meaning_key,
  count(*) AS rows_with_key,
  count(*) FILTER (WHERE nullif(btrim(value #>> '{}'), '') IS NOT NULL) AS nonempty_values
FROM public.ie_names_of_allah n
CROSS JOIN LATERAL jsonb_each(
  CASE WHEN jsonb_typeof(n.meanings) = 'object' THEN n.meanings ELSE '{}'::jsonb END
) AS e(key, value)
GROUP BY key
ORDER BY key;

-- 5. Detect exact duplicate Arabic names and case-insensitive duplicate transliterations.
SELECT 'arabic' AS field, value, count(*) AS occurrences
FROM (
  SELECT btrim(arabic) AS value
  FROM public.ie_names_of_allah
) s
GROUP BY value
HAVING count(*) > 1
UNION ALL
SELECT 'transliteration', value, count(*)
FROM (
  SELECT lower(btrim(transliteration)) AS value
  FROM public.ie_names_of_allah
  WHERE nullif(btrim(transliteration), '') IS NOT NULL
) s
GROUP BY value
HAVING count(*) > 1
ORDER BY field, value;

-- 6. Search historical import manifests for the known dataset/source identifiers.
SELECT
  source_name, source_site, source_path, dataset_key, import_version, status,
  records_total, records_imported, records_skipped, content_hash, source_manifest
FROM public.ie_source_imports
WHERE source_name ILIKE '%asma%'
   OR source_name ILIKE '%allah%'
   OR source_name ILIKE '%Ummah%'
   OR source_site ILIKE '%Ummah%'
   OR source_path ILIKE '%asma%'
   OR dataset_key ILIKE '%asma%'
   OR dataset_key ILIKE '%allah%'
ORDER BY created_at;

-- 7. Preserve the current review, verification, and enumeration declarations.
SELECT
  metadata->>'review_status' AS review_status,
  metadata->>'verification_status' AS verification_status,
  metadata->>'enumeration' AS enumeration_note,
  count(*) AS records,
  count(*) FILTER (WHERE source_import_id IS NULL) AS missing_import_links
FROM public.ie_names_of_allah
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;

-- 8. Verify RLS remains enabled on all public Encyclopedia tables.
SELECT
  count(*) AS ie_tables,
  count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
  count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace ns ON ns.oid = c.relnamespace
WHERE ns.nspname = 'public'
  AND c.relkind IN ('r', 'p')
  AND left(c.relname, 3) = 'ie_';

-- 9. Small, non-sensitive sample to make the stored provenance shape auditable.
SELECT
  "number", arabic, transliteration, meanings->>'en' AS meaning_en,
  explanation, metadata->>'source' AS source_attribution, source_import_id
FROM public.ie_names_of_allah
WHERE "number" IN (1, 2, 3)
ORDER BY "number";
