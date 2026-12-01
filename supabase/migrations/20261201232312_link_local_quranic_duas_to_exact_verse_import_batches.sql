DO $phase17$
DECLARE
  v_candidates integer;
  v_updated integer;
BEGIN
  SELECT count(*)::integer
    INTO v_candidates
  FROM public.ie_duas AS d
  JOIN public.ie_quran_verses AS v
    ON v.surah_number = (d.metadata->'quran_reference'->>'surah')::smallint
   AND v.ayah_number = (d.metadata->'quran_reference'->>'ayah')::smallint
  JOIN public.ie_source_imports AS i
    ON i.id = v.source_import_id
  WHERE d.id IN (
    'quran-17-24',
    'quran-26-83',
    'quran-26-84',
    'quran-26-85',
    'quran-27-19',
    'quran-3-38'
  )
    AND d.source_import_id IS NULL
    AND d.metadata->>'source' = 'MIFASK local Quran dataset'
    AND d.metadata->>'translation_edition' = 'QuranEnc English Saheeh v1.1.2'
    AND d.arabic = v.arabic
    AND d.translations->'en' = v.translations->'en'
    AND i.dataset_key = 'quran-english-saheeh';

  IF v_candidates <> 6 THEN
    RAISE EXCEPTION 'Phase 17 source-link guard expected 6 exact local Quranic dua matches; found %', v_candidates;
  END IF;

  UPDATE public.ie_duas AS d
     SET source_import_id = v.source_import_id,
         updated_at = now()
    FROM public.ie_quran_verses AS v
    JOIN public.ie_source_imports AS i
      ON i.id = v.source_import_id
   WHERE v.surah_number = (d.metadata->'quran_reference'->>'surah')::smallint
     AND v.ayah_number = (d.metadata->'quran_reference'->>'ayah')::smallint
     AND d.id IN (
       'quran-17-24',
       'quran-26-83',
       'quran-26-84',
       'quran-26-85',
       'quran-27-19',
       'quran-3-38'
     )
     AND d.source_import_id IS NULL
     AND d.metadata->>'source' = 'MIFASK local Quran dataset'
     AND d.metadata->>'translation_edition' = 'QuranEnc English Saheeh v1.1.2'
     AND d.arabic = v.arabic
     AND d.translations->'en' = v.translations->'en'
     AND i.dataset_key = 'quran-english-saheeh';

  GET DIAGNOSTICS v_updated = ROW_COUNT;
  IF v_updated <> 6 THEN
    RAISE EXCEPTION 'Phase 17 source-link guard expected to update 6 dua rows; updated %', v_updated;
  END IF;
END;
$phase17$;
