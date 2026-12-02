-- Phase 17: reconcile the 99 Names source attribution against a pinned upstream dataset.
-- Metadata-only. Arabic, transliteration, English meanings, explanations, references,
-- source_import_id, review status and verification status are not changed.
-- Each row retains its exact pre-change metadata object.

DO $phase17$
DECLARE
  v_expected integer;
  v_updated integer;
BEGIN
  SELECT count(*)
    INTO v_expected
    FROM public.ie_names_of_allah
   WHERE number BETWEEN 1 AND 99
     AND metadata->>'source' = 'UmmahLibrary dataset; attribution points to my-prayers/muslim-data (Apache-2.0)';

  IF v_expected <> 99 THEN
    RAISE EXCEPTION 'Expected 99 rows with the audited legacy attribution; found %', v_expected;
  END IF;

  IF EXISTS (
    SELECT 1
      FROM public.ie_names_of_allah
     WHERE metadata ? 'phase17_source_attribution_reconciliation'
  ) THEN
    RAISE EXCEPTION 'Phase 17 source attribution metadata already exists; refusing to overwrite';
  END IF;

  UPDATE public.ie_names_of_allah AS n
     SET metadata = n.metadata || jsonb_build_object(
       'phase17_source_attribution_reconciliation',
       jsonb_build_object(
         'source_dataset_repository', 'UmmahLibrary/ummah-library',
         'source_dataset_version', '1.0.0',
         'source_dataset_commit_sha', '2e0250d136553d0363fc00b6ef247c3cfa7e2f1a',
         'source_dataset_path', 'packages/data/datasets/asma.json',
         'source_dataset_git_blob_sha1', '98dcec486f2bc93557eccd0ae7be9a83ab955fd9',
         'source_attribution_path', 'packages/data/ATTRIBUTION.md',
         'source_attribution_git_blob_sha1', 'cff4b33253ad320f06e59a079273bb7b907d5dc7',
         'source_attribution_commit_sha', '2e0250d136553d0363fc00b6ef247c3cfa7e2f1a',
         'upstream_data_repository', 'my-prayers/muslim-data-flutter',
         'upstream_data_asset', 'muslim_db SQLite asset; queried by upstream ingest process',
         'dataset_license', 'Apache-2.0 per dataset-specific attribution',
         'license_scope_note', 'The UmmahLibrary repository itself declares AGPL-3.0; its dataset-specific attribution declares Apache-2.0 for the 99 Names dataset. Retain both scopes accurately and confirm downstream redistribution conditions before publication.',
         'names_origin_statement', 'The Names are from the Quran and Sunnah; Arabic, transliteration and English meaning are extracted from the attributed dataset.',
         'database_comparison', 'Exact match for number, Arabic, transliteration and English meaning across all 99 records against pinned asma.json.',
         'upstream_description_coverage', 'All 99 upstream description fields are empty.',
         'upstream_individual_reference_coverage', 'All 99 upstream references arrays are empty; no per-name citations are supplied by this dataset.',
         'english_meaning_review_status', 'pending scholarly review per upstream attribution',
         'scholarly_verification_status', 'not_scholarly_verified',
         'source_import_link_status', 'not backfilled; no original source import record or import artifact recovered',
         'previous_metadata_snapshot', n.metadata,
         'reconciled_at', now()
       )
     )
   WHERE n.number BETWEEN 1 AND 99
     AND n.metadata->>'source' = 'UmmahLibrary dataset; attribution points to my-prayers/muslim-data (Apache-2.0)'
     AND NOT (n.metadata ? 'phase17_source_attribution_reconciliation');

  GET DIAGNOSTICS v_updated = ROW_COUNT;

  IF v_updated <> 99 THEN
    RAISE EXCEPTION 'Expected to reconcile 99 Names metadata records; updated %', v_updated;
  END IF;
END
$phase17$;
