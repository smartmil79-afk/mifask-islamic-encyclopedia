-- Phase 17: QuranEnc English Saheeh republication-terms provenance reconciliation
-- Run: 2026-12-02 15:15 Africa/Lagos
-- Project: honsqapwikfghoubwhcf
--
-- Schema-first inspection confirmed:
--   public.ie_source_imports.id UUID
--   public.ie_source_imports.source_manifest JSONB NOT NULL
--   public.ie_source_imports.updated_at TIMESTAMPTZ
-- No DDL, grants, policies, or RLS changes are part of this audit.
--
-- Official evidence:
--   https://quranenc.com/en/home
--   https://quranenc.com/en/browse/english_saheeh/
-- QuranEnc states the Noor International Center English translation can be
-- downloaded and republished subject to its seven displayed conditions.
-- This is conditional republication permission, not a blanket open licence.
-- The English translation terms page does not independently establish rights
-- for the Arabic Quran text, audio, or unrelated assets.
--
-- Original import files are unavailable and all 12 content_hash values remain
-- NULL. Therefore the imported text has NOT been independently byte-compared
-- against the original files. This update records terms evidence only; it does
-- not assert that content identity or every condition has been independently
-- verified.

-- Preflight: expected 12 completed English Saheeh batches, 6,236 rows.
SELECT
  count(*) AS target_batches,
  sum(records_imported) AS imported_records,
  count(*) FILTER (WHERE content_hash IS NULL) AS missing_hashes,
  count(*) FILTER (WHERE source_manifest ? 'license_terms_url') AS existing_terms_urls,
  count(*) FILTER (WHERE source_manifest ? 'phase17_prior_manifest_snapshot') AS existing_snapshots
FROM public.ie_source_imports
WHERE dataset_key = 'quran-english-saheeh'
  AND import_version = '1.1.2'
  AND status = 'completed'
  AND source_manifest->>'translation_key' = 'english_saheeh'
  AND source_manifest->>'publisher' = 'English Translation - Noor International Center'
  AND source_manifest->>'version' = '1.1.2';

-- Idempotent additive update. Each row stores its exact previous manifest
-- before adding the official terms URL, scope, conditions, and review status.
WITH target AS MATERIALIZED (
  SELECT id, source_manifest AS prior_manifest
  FROM public.ie_source_imports
  WHERE dataset_key = 'quran-english-saheeh'
    AND import_version = '1.1.2'
    AND status = 'completed'
    AND source_manifest->>'translation_key' = 'english_saheeh'
    AND source_manifest->>'publisher' = 'English Translation - Noor International Center'
    AND source_manifest->>'version' = '1.1.2'
    AND source_manifest->'batch' IS NOT NULL
    AND NOT (source_manifest ? 'phase17_prior_manifest_snapshot')
    AND NOT (source_manifest ? 'license_terms_url')
)
UPDATE public.ie_source_imports AS i
SET source_manifest = i.source_manifest || jsonb_build_object(
  'license_terms_url', 'https://quranenc.com/en/home',
  'license_status', 'conditional_republication_terms_documented; not a blanket open licence',
  'license_scope', 'Noor International Center English Saheeh translation, version 1.1.2 only; this terms page does not independently establish rights for the Arabic text or unrelated assets',
  'license_terms_checked_on', '2026-12-02',
  'license_evidence', jsonb_build_object(
    'official_listing', 'QuranEnc English Translation - Noor International Center',
    'translation_key', 'english_saheeh',
    'version', '1.1.2',
    'listing_date', '2025-06-24',
    'source_page', 'https://quranenc.com/en/browse/english_saheeh/'
  ),
  'license_conditions', jsonb_build_array(
    $$Do not modify, add to, or delete the translation content.$$,
    $$Clearly attribute the publisher and QuranEnc.com.$$,
    $$State the translation version when republishing.$$,
    $$Retain the source-provided transcript/translation information inside the document.$$,
    $$Notify QuranEnc.com of notes or recommendations concerning the translation.$$,
    $$Update according to the latest version issued by QuranEnc.com.$$,
    $$Do not include inappropriate advertisements when displaying the translation.$$
  ),
  'rights_review_status', 'conditional_republication_terms_found; existing content identity not independently byte-verified because original import files are unavailable',
  'arabic_text_rights_status', 'not_independently_established_by_the_English_translation_terms_page',
  'phase17_prior_manifest_snapshot', target.prior_manifest
),
updated_at = now()
FROM target
WHERE i.id = target.id;

-- Postflight: exact prior-manifest preservation and metadata completeness.
SELECT
  count(*) AS batches,
  coalesce(sum(records_imported), 0) AS imported_records,
  count(*) FILTER (
    WHERE source_manifest - ARRAY[
      'license_terms_url','license_status','license_scope',
      'license_terms_checked_on','license_evidence','license_conditions',
      'rights_review_status','arabic_text_rights_status',
      'phase17_prior_manifest_snapshot'
    ] = source_manifest->'phase17_prior_manifest_snapshot'
  ) AS exact_prior_manifest_matches,
  count(*) FILTER (WHERE source_manifest->>'license_terms_url' = 'https://quranenc.com/en/home') AS terms_urls,
  count(*) FILTER (WHERE jsonb_array_length(source_manifest->'license_conditions') = 7) AS seven_conditions,
  count(*) FILTER (WHERE content_hash IS NULL) AS hashes_still_unavailable
FROM public.ie_source_imports
WHERE dataset_key = 'quran-english-saheeh'
  AND import_version = '1.1.2'
  AND status = 'completed'
  AND source_manifest->>'translation_key' = 'english_saheeh';

-- Quran text/provenance coverage; English JSON path is intentionally nested.
SELECT
  count(*) AS verses,
  count(*) FILTER (WHERE nullif(btrim(arabic), '') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'text'), '') IS NULL) AS english_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'edition'), '') IS NULL) AS edition_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'version'), '') IS NULL) AS version_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'publisher'), '') IS NULL) AS publisher_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->'en'->>'source_url'), '') IS NULL) AS source_url_gaps,
  count(*) FILTER (WHERE nullif(btrim(transliteration), '') IS NULL) AS transliteration_gaps
FROM public.ie_quran_verses;

-- RLS remains enabled on all public IE tables.
SELECT
  count(*) AS ie_tables,
  count(*) FILTER (WHERE rowsecurity) AS rls_enabled,
  count(*) FILTER (WHERE NOT rowsecurity) AS rls_disabled
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename LIKE 'ie\_%' ESCAPE '\';
