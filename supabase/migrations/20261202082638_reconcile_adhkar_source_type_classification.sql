-- Phase 17: preserve source-backed morning/evening classification for existing Adhkar rows.
-- The 34 database records were matched field-for-field to the pinned upstream en.json.
-- This is metadata-only: no Arabic, transliteration, translation, source text, audio or grading is changed.
-- Each row stores its exact pre-change metadata snapshot before adding classification.

DO $phase17$
DECLARE
  v_expected integer;
  v_unique_orders integer;
  v_updated integer;
BEGIN
  SELECT count(*)
    INTO v_expected
    FROM public.ie_adhkar
   WHERE metadata->>'source_dataset' = 'Seen-Arabic/Morning-And-Evening-Adhkar-DB';

  IF v_expected <> 34 THEN
    RAISE EXCEPTION 'Expected 34 source-matched Adhkar rows; found %', v_expected;
  END IF;

  SELECT count(DISTINCT CASE
           WHEN metadata->>'source_order' ~ '^[0-9]+$'
           THEN (metadata->>'source_order')::integer
         END)
    INTO v_unique_orders
    FROM public.ie_adhkar
   WHERE metadata->>'source_dataset' = 'Seen-Arabic/Morning-And-Evening-Adhkar-DB';

  IF v_unique_orders <> 34 THEN
    RAISE EXCEPTION 'Expected 34 unique numeric source_order values; found %', v_unique_orders;
  END IF;

  IF EXISTS (
    SELECT 1
      FROM public.ie_adhkar
     WHERE metadata->>'source_dataset' = 'Seen-Arabic/Morning-And-Evening-Adhkar-DB'
       AND metadata ? 'phase17_source_classification'
  ) THEN
    RAISE EXCEPTION 'Adhkar source classification already exists; refusing to overwrite metadata';
  END IF;

  UPDATE public.ie_adhkar AS a
     SET metadata = a.metadata || jsonb_build_object(
       'phase17_source_classification',
       jsonb_build_object(
         'source_type', v.source_type,
         'source_type_label', CASE v.source_type
           WHEN 0 THEN 'both_morning_and_evening'
           WHEN 1 THEN 'morning_only'
           WHEN 2 THEN 'evening_only'
         END,
         'source_type_definition', 'Upstream README: 0=both morning and evening; 1=morning only; 2=evening only',
         'source_repository', 'Seen-Arabic/Morning-And-Evening-Adhkar-DB',
         'source_commit_sha', '39d422fb3e3a6608b47a8f4e1040543220bfd215',
         'source_file_path', 'en.json',
         'source_file_git_blob_sha1', '09605bb640c9f67c5c895926433f945b52edf420',
         'source_order', v.source_order,
         'matched_fields', jsonb_build_array(
           'order', 'content', 'transliteration', 'translation', 'count',
           'source', 'hadith_text', 'count_description', 'audio', 'fadl'
         ),
         'source_match_status', 'exact_match_on_all_10_compared_fields',
         'repository_license_claim', 'MIT declared by the upstream repository LICENSE and README; underlying text/translation rights and external audio redistribution remain subject to review',
         'source_review_status', 'pending scholarly review',
         'previous_metadata_snapshot', a.metadata,
         'reconciled_at', now()
       )
     )
    FROM (VALUES
      (1, 0),
      (2, 0),
      (3, 2),
      (4, 0),
      (5, 0),
      (6, 0),
      (7, 1),
      (8, 2),
      (9, 1),
      (10, 2),
      (11, 0),
      (12, 1),
      (13, 2),
      (14, 1),
      (15, 2),
      (16, 0),
      (17, 0),
      (18, 0),
      (19, 0),
      (20, 0),
      (21, 0),
      (22, 0),
      (23, 1),
      (24, 2),
      (25, 1),
      (26, 2),
      (27, 1),
      (28, 0),
      (29, 0),
      (30, 2),
      (31, 1),
      (32, 1),
      (33, 1),
      (34, 0)
    ) AS v(source_order, source_type)
   WHERE a.metadata->>'source_dataset' = 'Seen-Arabic/Morning-And-Evening-Adhkar-DB'
     AND a.metadata->>'source_order' = v.source_order::text
     AND NOT (a.metadata ? 'phase17_source_classification');

  GET DIAGNOSTICS v_updated = ROW_COUNT;

  IF v_updated <> 34 THEN
    RAISE EXCEPTION 'Expected to classify 34 Adhkar rows; updated %', v_updated;
  END IF;
END
$phase17$;
