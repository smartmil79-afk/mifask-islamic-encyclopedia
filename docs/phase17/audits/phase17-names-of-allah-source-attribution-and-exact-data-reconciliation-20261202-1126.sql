-- Phase 17: read-only audit of the 99 Names source, coverage, and metadata snapshots.
-- Schema was inspected before the metadata-only migration.
-- The English meaning is read from meanings->>'en'; meanings is a JSONB object.

SELECT column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public' AND table_name='ie_names_of_allah'
ORDER BY ordinal_position;

SELECT count(*) AS rows, min(number) AS min_number, max(number) AS max_number,
       count(DISTINCT number) AS distinct_numbers,
       count(*) FILTER (WHERE number NOT BETWEEN 1 AND 99) AS out_of_range
FROM public.ie_names_of_allah;

SELECT count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps,
       count(*) FILTER (WHERE meanings->>'en' IS NULL OR btrim(meanings->>'en')='') AS english_meaning_gaps,
       count(*) FILTER (WHERE explanation IS NULL OR btrim(explanation)='') AS explanation_gaps,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_source_import_links
FROM public.ie_names_of_allah;

SELECT count(*) AS duplicate_arabic_groups
FROM (
  SELECT lower(btrim(arabic)) AS normalized_value
  FROM public.ie_names_of_allah
  WHERE arabic IS NOT NULL AND btrim(arabic)<>''
  GROUP BY lower(btrim(arabic)) HAVING count(*)>1
) d;

SELECT count(*) AS duplicate_transliteration_groups
FROM (
  SELECT lower(btrim(transliteration)) AS normalized_value
  FROM public.ie_names_of_allah
  WHERE transliteration IS NOT NULL AND btrim(transliteration)<>''
  GROUP BY lower(btrim(transliteration)) HAVING count(*)>1
) d;

SELECT key AS meaning_locale, count(*) AS records
FROM public.ie_names_of_allah n
CROSS JOIN LATERAL jsonb_object_keys(n.meanings) AS key
GROUP BY key ORDER BY key;

SELECT metadata->>'source' AS legacy_source_attribution,
       metadata->>'enumeration' AS enumeration_note,
       metadata->>'review_status' AS review_status,
       metadata->>'verification_status' AS verification_status,
       count(*) AS records
FROM public.ie_names_of_allah
GROUP BY 1,2,3,4;

SELECT count(*) AS total,
       count(*) FILTER (WHERE metadata ? 'phase17_source_attribution_reconciliation') AS reconciled,
       count(*) FILTER (
         WHERE (metadata - 'phase17_source_attribution_reconciliation') =
               (metadata->'phase17_source_attribution_reconciliation'->'previous_metadata_snapshot')
       ) AS exact_previous_metadata_snapshots,
       count(*) FILTER (
         WHERE metadata->'phase17_source_attribution_reconciliation'->>'source_dataset_commit_sha' =
               '2e0250d136553d0363fc00b6ef247c3cfa7e2f1a'
       ) AS pinned_commit_matches,
       count(*) FILTER (
         WHERE metadata->'phase17_source_attribution_reconciliation'->>'source_dataset_git_blob_sha1' =
               '98dcec486f2bc93557eccd0ae7be9a83ab955fd9'
       ) AS pinned_blob_matches
FROM public.ie_names_of_allah;

SELECT count(*) AS records,
       count(*) FILTER (
         WHERE metadata->'phase17_source_attribution_reconciliation'->>'english_meaning_review_status'
               LIKE 'pending scholarly review%'
       ) AS meanings_pending_review,
       count(*) FILTER (
         WHERE metadata->'phase17_source_attribution_reconciliation'->>'scholarly_verification_status'
               = 'not_scholarly_verified'
       ) AS not_scholarly_verified,
       count(*) FILTER (WHERE source_import_id IS NULL) AS source_import_links_still_null
FROM public.ie_names_of_allah;

SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';
