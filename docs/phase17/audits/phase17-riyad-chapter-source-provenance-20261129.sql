-- Phase 17: Riyad as-Salihin chapter-level source provenance enrichment
-- Pinned upstream commit: 70b83d6d21995bb32f8d7271cd75501be5a922a
-- Metadata-only update. No Arabic, English, narrator, grading, chapter_title,
-- chapter_number, book_number, import hash or source text is modified.
-- Rights remain unresolved: the pinned repository has no LICENSE/COPYING file
-- and its README says the data was scraped from Sunnah.com.

-- Preflight evidence (read-only; expected before this update: 1,896 rows,
-- 1,217 source chapter IDs 1-19, and 679 chapter-0 candidates with NULL source_refs.chapter_id).
SELECT
  count(*) AS total_records,
  count(*) FILTER (WHERE source_refs->>'dataset'='AhmedBaset/hadith-json') AS dataset_matches,
  count(*) FILTER (WHERE source_refs->>'edition'='db/by_book/other_books/riyad_assalihin.json @ 70b83d6d21995bb32f8d7271cd75501be5a922a') AS edition_matches,
  count(*) FILTER (WHERE source_refs->>'number'=hadith_number) AS source_number_matches,
  count(*) FILTER (WHERE source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid) AS original_manifest_links,
  count(*) FILTER (WHERE source_refs->>'chapter_id' IS NULL AND hadith_number::integer BETWEEN 1218 AND 1896) AS chapter_zero_candidates,
  count(*) FILTER (WHERE source_refs->>'chapter_id' ~ '^[1-9][0-9]*$') AS chapter_1_to_19_rows,
  count(*) FILTER (WHERE chapter_number IS DISTINCT FROM COALESCE(NULLIF(source_refs->>'chapter_id','')::integer,0)) AS chapter_number_mismatches
FROM public.ie_hadiths
WHERE collection_key='riyad';

DO $phase17$
DECLARE
  v_index jsonb := $phase17_index$[{"chapter_id":0,"file_path":"db/by_chapter/other_books/riyad_assalihin/introduction.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/introduction.json","git_blob_sha":"c8177f646a0099104680bd9fefb8410eb13cbe7b","file_size_bytes":922599,"record_count":679,"book_id":13,"db_hadith_number_first":1218,"db_hadith_number_last":1896,"source_local_id_first":1,"source_local_id_last":679},{"chapter_id":1,"file_path":"db/by_chapter/other_books/riyad_assalihin/1.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/1.json","git_blob_sha":"166ba2e546fa21bce11fd8656095bcedd177c4d6","file_size_bytes":64577,"record_count":47,"book_id":13,"db_hadith_number_first":1,"db_hadith_number_last":47,"source_local_id_first":1,"source_local_id_last":47},{"chapter_id":2,"file_path":"db/by_chapter/other_books/riyad_assalihin/2.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/2.json","git_blob_sha":"9e21b9055caa6de6e89e771c61345dc3ae8ebcd1","file_size_bytes":41648,"record_count":51,"book_id":13,"db_hadith_number_first":48,"db_hadith_number_last":98,"source_local_id_first":1,"source_local_id_last":51},{"chapter_id":3,"file_path":"db/by_chapter/other_books/riyad_assalihin/3.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/3.json","git_blob_sha":"3bef635996fd49b51de38d5fd5f24343bb570ba3","file_size_bytes":35217,"record_count":35,"book_id":13,"db_hadith_number_first":99,"db_hadith_number_last":133,"source_local_id_first":1,"source_local_id_last":35},{"chapter_id":4,"file_path":"db/by_chapter/other_books/riyad_assalihin/4.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/4.json","git_blob_sha":"6723ec25743c8759854cc29405fcd8c21b465971","file_size_bytes":28158,"record_count":31,"book_id":13,"db_hadith_number_first":134,"db_hadith_number_last":164,"source_local_id_first":1,"source_local_id_last":31},{"chapter_id":5,"file_path":"db/by_chapter/other_books/riyad_assalihin/5.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/5.json","git_blob_sha":"77ff84e965f8e593de5f431f90ab9daedef716e2","file_size_bytes":42295,"record_count":50,"book_id":13,"db_hadith_number_first":165,"db_hadith_number_last":214,"source_local_id_first":1,"source_local_id_last":50},{"chapter_id":6,"file_path":"db/by_chapter/other_books/riyad_assalihin/6.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/6.json","git_blob_sha":"6a83fa1bb2c3bafcb80ef4e1b925f6245f206960","file_size_bytes":67439,"record_count":62,"book_id":13,"db_hadith_number_first":215,"db_hadith_number_last":276,"source_local_id_first":1,"source_local_id_last":62},{"chapter_id":7,"file_path":"db/by_chapter/other_books/riyad_assalihin/7.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/7.json","git_blob_sha":"79ccb76f32583a859c8db029ba055c29a402e44f","file_size_bytes":37365,"record_count":35,"book_id":13,"db_hadith_number_first":277,"db_hadith_number_last":311,"source_local_id_first":1,"source_local_id_last":35},{"chapter_id":8,"file_path":"db/by_chapter/other_books/riyad_assalihin/8.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/8.json","git_blob_sha":"d20cd79ecc43f41fc719f6372b8865d4752f3512","file_size_bytes":250736,"record_count":277,"book_id":13,"db_hadith_number_first":312,"db_hadith_number_last":588,"source_local_id_first":1,"source_local_id_last":277},{"chapter_id":9,"file_path":"db/by_chapter/other_books/riyad_assalihin/9.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/9.json","git_blob_sha":"767265964fd4903d94d48fe69510a9e93e8c053d","file_size_bytes":2125,"record_count":3,"book_id":13,"db_hadith_number_first":589,"db_hadith_number_last":591,"source_local_id_first":1,"source_local_id_last":3},{"chapter_id":10,"file_path":"db/by_chapter/other_books/riyad_assalihin/10.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/10.json","git_blob_sha":"896386a2513183e84aa4bf7ba066ccc304704657","file_size_bytes":11434,"record_count":14,"book_id":13,"db_hadith_number_first":592,"db_hadith_number_last":605,"source_local_id_first":1,"source_local_id_last":14},{"chapter_id":11,"file_path":"db/by_chapter/other_books/riyad_assalihin/11.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/11.json","git_blob_sha":"fe54100c685b5ddba4a430980b4e50593dcb6522","file_size_bytes":89179,"record_count":91,"book_id":13,"db_hadith_number_first":606,"db_hadith_number_last":696,"source_local_id_first":1,"source_local_id_last":91},{"chapter_id":12,"file_path":"db/by_chapter/other_books/riyad_assalihin/12.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/12.json","git_blob_sha":"e49775b20ac71a1ad43ed10570e60e1d1f833b95","file_size_bytes":14905,"record_count":17,"book_id":13,"db_hadith_number_first":697,"db_hadith_number_last":713,"source_local_id_first":1,"source_local_id_last":17},{"chapter_id":13,"file_path":"db/by_chapter/other_books/riyad_assalihin/13.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/13.json","git_blob_sha":"ec1e24f02c94b549d0fc33bf979677cafc96c8a4","file_size_bytes":4155,"record_count":4,"book_id":13,"db_hadith_number_first":714,"db_hadith_number_last":717,"source_local_id_first":1,"source_local_id_last":4},{"chapter_id":14,"file_path":"db/by_chapter/other_books/riyad_assalihin/14.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/14.json","git_blob_sha":"704486c1fcb1c9f394f8fd6636dd4441269d7ebb","file_size_bytes":10897,"record_count":11,"book_id":13,"db_hadith_number_first":718,"db_hadith_number_last":728,"source_local_id_first":1,"source_local_id_last":11},{"chapter_id":15,"file_path":"db/by_chapter/other_books/riyad_assalihin/15.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/15.json","git_blob_sha":"23c6f514f9a7e22f7a977294fd78cce815f45db5","file_size_bytes":70890,"record_count":57,"book_id":13,"db_hadith_number_first":729,"db_hadith_number_last":785,"source_local_id_first":1,"source_local_id_last":57},{"chapter_id":16,"file_path":"db/by_chapter/other_books/riyad_assalihin/16.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/16.json","git_blob_sha":"60f40f87e1c298a80eea522ecd4866a36dc0c135","file_size_bytes":62209,"record_count":46,"book_id":13,"db_hadith_number_first":786,"db_hadith_number_last":831,"source_local_id_first":1,"source_local_id_last":46},{"chapter_id":17,"file_path":"db/by_chapter/other_books/riyad_assalihin/17.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/17.json","git_blob_sha":"fcf8766fb54f9e06d2fb220d00ed5421a11a7726","file_size_bytes":298465,"record_count":297,"book_id":13,"db_hadith_number_first":832,"db_hadith_number_last":1128,"source_local_id_first":1,"source_local_id_last":297},{"chapter_id":18,"file_path":"db/by_chapter/other_books/riyad_assalihin/18.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/18.json","git_blob_sha":"2e6c132e40828fce854aca1906f4a6c3502fd5f8","file_size_bytes":112672,"record_count":61,"book_id":13,"db_hadith_number_first":1129,"db_hadith_number_last":1189,"source_local_id_first":1,"source_local_id_last":61},{"chapter_id":19,"file_path":"db/by_chapter/other_books/riyad_assalihin/19.json","file_url":"https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/19.json","git_blob_sha":"e1bbf3fad7f6e1fe33f825fccae2e5c10ef619ac","file_size_bytes":34384,"record_count":28,"book_id":13,"db_hadith_number_first":1190,"db_hadith_number_last":1217,"source_local_id_first":1,"source_local_id_last":28}]$phase17_index$::jsonb;
  v_rights jsonb := $phase17_rights${"status":"unresolved","repository_license_file_found":false,"evidence":["The recursive Git tree at the pinned commit contains no LICENSE, LICENCE, COPYING or NOTICE path.","A root LICENSE contents lookup at the pinned commit returned 404.","The pinned README describes the dataset as scraped from Sunnah.com."],"restriction":"Do not treat this repository snapshot as granting redistribution rights."}$phase17_rights$::jsonb;
  v_comparison jsonb := $phase17_comparison${"introduction_chapter_id":0,"database_rows_compared":679,"source_rows":679,"arabic_exact":679,"narrator_exact":679,"english_exact_raw":677,"english_exact_after_trailing_whitespace_trim":679,"english_trailing_whitespace_only_differences":2,"database_hadith_number_range":[1218,1896],"source_local_id_range":[1,679],"note":"This comparison validates the chapter-0 mapping; it does not resolve redistribution rights."}$phase17_comparison$::jsonb;
  v_count integer;
  v_rows integer;
  v_collection_rows integer;
  v_manifest_rows integer;
  v_existing_rows integer;
  v_existing_collection integer;
  v_existing_manifest integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.ie_hadiths
  WHERE collection_key='riyad';

  IF v_count <> 1896 THEN
    RAISE EXCEPTION 'Expected 1,896 Riyad records; found %', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND source_refs->>'dataset'='AhmedBaset/hadith-json'
    AND source_refs->>'edition'='db/by_book/other_books/riyad_assalihin.json @ 70b83d6d21995bb32f8d7271cd75501be5a922a'
    AND source_refs->>'number'=hadith_number
    AND source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid;

  IF v_count <> 1896 THEN
    RAISE EXCEPTION 'Riyad source/edition/number/manifest precondition failed: %', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND source_refs->>'chapter_id' IS NULL
    AND hadith_number::integer BETWEEN 1218 AND 1896
    AND chapter_number=0
    AND source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid;

  IF v_count <> 679 THEN
    RAISE EXCEPTION 'Expected 679 chapter-0 rows; found %', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND source_refs->>'chapter_id' ~ '^[1-9][0-9]*$'
    AND chapter_number=(source_refs->>'chapter_id')::integer
    AND source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid;

  IF v_count <> 1217 THEN
    RAISE EXCEPTION 'Expected 1,217 rows mapped to chapters 1-19; found %', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND chapter_number IS DISTINCT FROM COALESCE(NULLIF(source_refs->>'chapter_id','')::integer,0);

  IF v_count <> 0 THEN
    RAISE EXCEPTION 'Existing chapter_number/source chapter ID mismatch count: %', v_count;
  END IF;

  SELECT count(*) INTO v_existing_rows
  FROM public.ie_hadiths
  WHERE collection_key='riyad'
    AND source_refs ? 'phase17_chapter_source';

  SELECT count(*) INTO v_existing_collection
  FROM public.ie_hadith_collections
  WHERE collection_key='riyad'
    AND metadata ? 'phase17_chapter_source_index';

  SELECT count(*) INTO v_existing_manifest
  FROM public.ie_source_imports
  WHERE id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid
    AND source_manifest ? 'phase17_chapter_source_index';

  IF v_existing_rows=1896 AND v_existing_collection=1 AND v_existing_manifest=1 THEN
    RETURN;
  ELSIF v_existing_rows<>0 OR v_existing_collection<>0 OR v_existing_manifest<>0 THEN
    RAISE EXCEPTION 'Partial Phase 17 Riyad chapter provenance already exists; refusing mixed update';
  END IF;

  IF (SELECT count(*) FROM public.ie_hadith_collections WHERE collection_key='riyad') <> 1 THEN
    RAISE EXCEPTION 'Expected exactly one Riyad collection row';
  END IF;

  IF (SELECT count(*) FROM public.ie_source_imports
      WHERE id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid
        AND dataset_key='riyad'
        AND status='completed'
        AND records_total=1896
        AND records_imported=1896
        AND records_skipped=0
        AND source_manifest->>'source_url'='https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_book/other_books/riyad_assalihin.json') <> 1 THEN
    RAISE EXCEPTION 'Original completed Riyad import manifest precondition failed';
  END IF;

  IF (SELECT sum((x.record_count)::integer)
      FROM jsonb_to_recordset(v_index) AS x(record_count integer)) <> 1896
     OR jsonb_array_length(v_index) <> 20 THEN
    RAISE EXCEPTION 'Pinned chapter file index must contain 20 files and 1,896 records';
  END IF;

  IF EXISTS (
    WITH expected(chapter_id, expected_count, expected_first, expected_last) AS (
      VALUES
      (0,679,1218,1896),
      (1,47,1,47),
      (2,51,48,98),
      (3,35,99,133),
      (4,31,134,164),
      (5,50,165,214),
      (6,62,215,276),
      (7,35,277,311),
      (8,277,312,588),
      (9,3,589,591),
      (10,14,592,605),
      (11,91,606,696),
      (12,17,697,713),
      (13,4,714,717),
      (14,11,718,728),
      (15,57,729,785),
      (16,46,786,831),
      (17,297,832,1128),
      (18,61,1129,1189),
      (19,28,1190,1217)
    ),
    actual AS (
      SELECT COALESCE(NULLIF(source_refs->>'chapter_id','')::integer,0) AS chapter_id,
             count(*)::integer AS actual_count,
             min(hadith_number::integer) AS actual_first,
             max(hadith_number::integer) AS actual_last
      FROM public.ie_hadiths
      WHERE collection_key='riyad'
      GROUP BY 1
    )
    SELECT 1
    FROM expected e
    LEFT JOIN actual a USING (chapter_id)
    WHERE a.actual_count IS DISTINCT FROM e.expected_count
       OR a.actual_first IS DISTINCT FROM e.expected_first
       OR a.actual_last IS DISTINCT FROM e.expected_last
  ) THEN
    RAISE EXCEPTION 'Riyad chapter group counts/ranges do not match the pinned 20-file index';
  END IF;

  WITH chapter_map AS (
    SELECT *
    FROM jsonb_to_recordset(v_index) AS x(
      chapter_id integer,
      file_path text,
      file_url text,
      git_blob_sha text,
      file_size_bytes integer,
      record_count integer,
      book_id integer,
      db_hadith_number_first integer,
      db_hadith_number_last integer,
      source_local_id_first integer,
      source_local_id_last integer
    )
  )
  UPDATE public.ie_hadiths h
  SET source_refs = COALESCE(h.source_refs,'{}'::jsonb) || jsonb_build_object(
        'chapter_id', cm.chapter_id,
        'phase17_chapter_source', jsonb_build_object(
          'repository','AhmedBaset/hadith-json',
          'commit_sha','70b83d6d21995bb32f8d7271cd75501be5a922a',
          'chapter_id',cm.chapter_id,
          'file_path',cm.file_path,
          'file_url',cm.file_url,
          'git_blob_sha',cm.git_blob_sha,
          'file_size_bytes',cm.file_size_bytes,
          'record_count',cm.record_count,
          'book_id',cm.book_id,
          'db_hadith_number_first',cm.db_hadith_number_first,
          'db_hadith_number_last',cm.db_hadith_number_last,
          'source_local_id_first',cm.source_local_id_first,
          'source_local_id_last',cm.source_local_id_last,
          'redistribution_rights_status','unresolved'
        )
      ),
      updated_at=now()
  FROM chapter_map cm
  WHERE h.collection_key='riyad'
    AND h.source_refs->>'dataset'='AhmedBaset/hadith-json'
    AND h.source_refs->>'edition'='db/by_book/other_books/riyad_assalihin.json @ 70b83d6d21995bb32f8d7271cd75501be5a922a'
    AND h.source_refs->>'number'=h.hadith_number
    AND h.source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid
    AND NOT (COALESCE(h.source_refs,'{}'::jsonb) ? 'phase17_chapter_source')
    AND (
      (cm.chapter_id=0
       AND h.source_refs->>'chapter_id' IS NULL
       AND h.chapter_number=0
       AND h.hadith_number::integer BETWEEN 1218 AND 1896)
      OR
      (cm.chapter_id BETWEEN 1 AND 19
       AND h.source_refs->>'chapter_id'=cm.chapter_id::text
       AND h.chapter_number=cm.chapter_id)
    );

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1896 THEN
    RAISE EXCEPTION 'Expected to enrich 1,896 Hadith source references; updated %', v_rows;
  END IF;

  UPDATE public.ie_hadith_collections
  SET metadata=COALESCE(metadata,'{}'::jsonb) || jsonb_build_object(
        'phase17_chapter_source_index',v_index,
        'phase17_source_rights_review',v_rights,
        'phase17_introduction_comparison',v_comparison
      ),
      updated_at=now()
  WHERE collection_key='riyad';

  GET DIAGNOSTICS v_collection_rows = ROW_COUNT;
  IF v_collection_rows <> 1 THEN
    RAISE EXCEPTION 'Expected one Riyad collection metadata update; updated %', v_collection_rows;
  END IF;

  UPDATE public.ie_source_imports
  SET source_manifest=COALESCE(source_manifest,'{}'::jsonb) || jsonb_build_object(
        'phase17_chapter_source_index',v_index,
        'phase17_source_rights_review',v_rights,
        'phase17_introduction_comparison',v_comparison
      ),
      updated_at=now()
  WHERE id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid
    AND dataset_key='riyad';

  GET DIAGNOSTICS v_manifest_rows = ROW_COUNT;
  IF v_manifest_rows <> 1 THEN
    RAISE EXCEPTION 'Expected one Riyad import manifest update; updated %', v_manifest_rows;
  END IF;

  IF (SELECT count(*) FROM public.ie_hadiths
      WHERE collection_key='riyad'
        AND source_refs ? 'phase17_chapter_source'
        AND source_refs->>'chapter_id'=chapter_number::text
        AND source_refs->'phase17_chapter_source'->>'commit_sha'='70b83d6d21995bb32f8d7271cd75501be5a922a') <> 1896 THEN
    RAISE EXCEPTION 'Post-update Riyad per-record chapter provenance verification failed';
  END IF;
END
$phase17$;

-- Postflight: expected 1,896 enriched rows, including 679 chapter_id=0 rows.
SELECT
  count(*) AS total_records,
  count(*) FILTER (WHERE source_refs ? 'phase17_chapter_source') AS rows_with_pinned_chapter_file,
  count(*) FILTER (WHERE source_refs->>'chapter_id'='0') AS introduction_chapter_rows,
  count(*) FILTER (WHERE NULLIF(source_refs->>'chapter_id','') ~ '^[1-9][0-9]*
  count(*) FILTER (WHERE source_refs->>'chapter_id' IS NULL) AS remaining_missing_chapter_ids,
  count(*) FILTER (WHERE source_refs->>'number'=hadith_number) AS source_number_matches,
  count(*) FILTER (WHERE source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid) AS original_manifest_links
FROM public.ie_hadiths
WHERE collection_key='riyad';

-- Postflight: source chapter counts and database number ranges.
SELECT
  source_refs->>'chapter_id' AS chapter_id,
  count(*) AS records,
  min(hadith_number::integer) AS first_database_number,
  max(hadith_number::integer) AS last_database_number,
  count(*) FILTER (WHERE source_refs->'phase17_chapter_source'->>'git_blob_sha' IS NULL) AS missing_file_blob_refs
FROM public.ie_hadiths
WHERE collection_key='riyad'
GROUP BY source_refs->>'chapter_id'
ORDER BY (source_refs->>'chapter_id')::integer;

-- Postflight: text and metadata gap baseline is intentionally unchanged.
SELECT
  count(*) AS records,
  count(*) FILTER (WHERE nullif(btrim(arabic),'') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->>'en'),'') IS NULL) AS english_gaps,
  count(*) FILTER (WHERE nullif(btrim(narrator),'') IS NULL) AS narrator_gaps,
  count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
  count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
  count(*) FILTER (WHERE nullif(btrim(chapter_title),'') IS NULL) AS chapter_title_gaps,
  count(*) FILTER (WHERE grading='{}'::jsonb) AS empty_grading_objects
FROM public.ie_hadiths
WHERE collection_key='riyad';

-- Postflight: historical hashes remain untouched; rights remain unresolved.
SELECT
  id,
  dataset_key,
  content_hash,
  source_manifest->>'source_hash' AS source_hash,
  source_manifest ? 'phase17_chapter_source_index' AS chapter_index_recorded
FROM public.ie_source_imports
WHERE id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid;
) AS numbered_chapter_rows,
  count(*) FILTER (WHERE source_refs->>'chapter_id' IS NULL) AS remaining_missing_chapter_ids,
  count(*) FILTER (WHERE source_refs->>'number'=hadith_number) AS source_number_matches,
  count(*) FILTER (WHERE source_import_id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid) AS original_manifest_links
FROM public.ie_hadiths
WHERE collection_key='riyad';

-- Postflight: source chapter counts and database number ranges.
SELECT
  source_refs->>'chapter_id' AS chapter_id,
  count(*) AS records,
  min(hadith_number::integer) AS first_database_number,
  max(hadith_number::integer) AS last_database_number,
  count(*) FILTER (WHERE source_refs->'phase17_chapter_source'->>'git_blob_sha' IS NULL) AS missing_file_blob_refs
FROM public.ie_hadiths
WHERE collection_key='riyad'
GROUP BY source_refs->>'chapter_id'
ORDER BY (source_refs->>'chapter_id')::integer;

-- Postflight: text and metadata gap baseline is intentionally unchanged.
SELECT
  count(*) AS records,
  count(*) FILTER (WHERE nullif(btrim(arabic),'') IS NULL) AS arabic_gaps,
  count(*) FILTER (WHERE nullif(btrim(translations->>'en'),'') IS NULL) AS english_gaps,
  count(*) FILTER (WHERE nullif(btrim(narrator),'') IS NULL) AS narrator_gaps,
  count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
  count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
  count(*) FILTER (WHERE nullif(btrim(chapter_title),'') IS NULL) AS chapter_title_gaps,
  count(*) FILTER (WHERE grading='{}'::jsonb) AS empty_grading_objects
FROM public.ie_hadiths
WHERE collection_key='riyad';

-- Postflight: historical hashes remain untouched; rights remain unresolved.
SELECT
  id,
  dataset_key,
  content_hash,
  source_manifest->>'source_hash' AS source_hash,
  source_manifest ? 'phase17_chapter_source_index' AS chapter_index_recorded
FROM public.ie_source_imports
WHERE id='d221bccf-f44c-49c9-a1ce-d3142fb003b6'::uuid;
