-- Phase 17: additive, source-backed Muwatta Malik section provenance.
-- This records only pinned upstream metadata and source file pointers.
-- It does NOT change Hadith Arabic/English text, grading, narrator, book_number,
-- chapter_number, chapter_title, source_import_id, content_hash, or source_hash.
-- Existing source_refs.source_url (the legacy composite value) is preserved.
-- Upstream revision: df57907be35291c91ad6a6691180e22ca9920784
-- Repository-level licence file: https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/LICENSE (Unlicense).
-- Underlying translation/text rights are not determined by this metadata update.

WITH source_sections(section_number, section_title, first_hadith, last_hadith) AS (
  VALUES
(1, $section$The Times of Prayer$section$, 1, 31),
(2, $section$Purity$section$, 32, 145),
(3, $section$Prayer$section$, 146, 221),
(4, $section$Forgetfulness in Prayer$section$, 222, 224),
(5, $section$Jumu'a$section$, 225, 245),
(6, $section$Prayer in Ramadan$section$, 246, 253),
(7, $section$Tahajjud$section$, 254, 286),
(8, $section$Prayer in Congregation$section$, 287, 325),
(9, $section$Shortening the Prayer$section$, 326, 427),
(10, $section$The Two 'Ids$section$, 428, 440),
(11, $section$The Fear Prayer$section$, 441, 444),
(12, $section$The Eclipse Prayer$section$, 445, 448),
(13, $section$Asking for Rain$section$, 449, 454),
(14, $section$The Qibla$section$, 455, 469),
(15, $section$The Qur'an$section$, 470, 519),
(16, $section$Burials$section$, 520, 577),
(17, $section$Zakat$section$, 578, 629),
(18, $section$Fasting$section$, 630, 689),
(19, $section$I'tikaf in Ramadan$section$, 690, 704),
(20, $section$Hajj$section$, 705, 957),
(21, $section$Jihad$section$, 959, 1008),
(22, $section$Vows and Oaths$section$, 1009, 1027),
(23, $section$Sacrificial Animals$section$, 1028, 1041),
(24, $section$Slaughtering Animals$section$, 1042, 1051),
(25, $section$Game$section$, 1052, 1066),
(26, $section$The 'Aqiqa$section$, 1067, 1073),
(27, $section$Fara'id$section$, 1074, 1089),
(28, $section$Marriage$section$, 1091, 1149),
(29, $section$Divorce$section$, 1150, 1271),
(30, $section$Suckling$section$, 1272, 1289),
(31, $section$Business Transactions$section$, 1290, 1385),
(32, $section$Qirad$section$, 1386, 1387),
(33, $section$Sharecropping$section$, 1388, 1389),
(34, $section$Renting Land$section$, 1390, 1394),
(35, $section$Pre-emption in Property$section$, 1395, 1398),
(36, $section$Judgements$section$, 1399, 1454),
(37, $section$Wills and Testaments$section$, 1455, 1463),
(38, $section$Setting Free and Wala'$section$, 1464, 1488),
(39, $section$The Mukatab$section$, 1489, 1496),
(40, $section$The Mudabbar$section$, 1497, 1499),
(41, $section$Hudud$section$, 1500, 1536),
(42, $section$Drinks$section$, 1537, 1551),
(43, $section$Blood-Money$section$, 1552, 1595),
(44, $section$The Oath of Qasama$section$, 1596, 1597),
(45, $section$Madina$section$, 1598, 1622),
(46, $section$The Decree$section$, 1623, 1632),
(47, $section$Good Character$section$, 1633, 1650),
(48, $section$Dress$section$, 1651, 1670),
(49, $section$The Description of the Prophet, may Allah Bless Him and Grant Him Peace$section$, 1671, 1710),
(50, $section$The Evil Eye$section$, 1711, 1729),
(51, $section$Hair$section$, 1730, 1746),
(52, $section$Visions$section$, 1747, 1755),
(53, $section$Greetings$section$, 1756, 1762),
(54, $section$General Subjects$section$, 1763, 1807),
(55, $section$The Oath of Allegiance$section$, 1808, 1810),
(56, $section$Speech$section$, 1811, 1838),
(57, $section$Jahannam$section$, 1839, 1840),
(58, $section$Sadaqa$section$, 1841, 1855),
(59, $section$Knowledge$section$, 1856, 1856),
(60, $section$The Supplication of the Unjustly Wronged$section$, 1857, 1857),
(61, $section$The Names of the Prophet, may Allah Bless Him and Grant Him Peace$section$, 1858, 1858)
),
malik_rows AS (
  SELECT
    h.collection_key,
    h.hadith_number,
    CASE WHEN h.hadith_number ~ '^[0-9]+$' THEN h.hadith_number::integer END AS hadith_no,
    h.source_refs,
    h.source_import_id
  FROM public.ie_hadiths AS h
  WHERE h.collection_key = 'malik'
),
mapped AS (
  SELECT
    r.collection_key,
    r.hadith_number,
    r.source_refs,
    r.source_import_id,
    count(s.section_number)::integer AS section_match_count,
    min(s.section_number) AS section_number,
    min(s.section_title) AS section_title,
    min(s.first_hadith) AS first_hadith,
    min(s.last_hadith) AS last_hadith
  FROM malik_rows AS r
  LEFT JOIN source_sections AS s
    ON r.hadith_no BETWEEN s.first_hadith AND s.last_hadith
  GROUP BY r.collection_key, r.hadith_number, r.source_refs, r.source_import_id
),
shared_provenance AS (
  SELECT jsonb_build_object(
    'source_repository', 'fawazahmed0/hadith-api',
    'source_revision', 'df57907be35291c91ad6a6691180e22ca9920784',
    'edition_catalog', jsonb_build_object(
      'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions.json',
      'blob_sha', '99895d90a23d9b96e8cce0de1fc1b7510abc3165'
    ),
    'edition_files', jsonb_build_object(
      'arabic', jsonb_build_object(
        'edition', 'ara-malik',
        'language', 'Arabic',
        'author_in_upstream_catalog', 'Unknown',
        'has_sections', true,
        'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-malik.json',
        'blob_sha', 'cbdd5570b9f1e526199ba751a76ce7a5841262e8'
      ),
      'english', jsonb_build_object(
        'edition', 'eng-malik',
        'language', 'English',
        'author_in_upstream_catalog', 'Unknown',
        'has_sections', true,
        'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/eng-malik.json',
        'blob_sha', '373cfbaab4448fdb1883f5a15ebc4aa441affd84'
      )
    ),
    'section_index', jsonb_build_object(
      'path', 'info.json',
      'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/info.json',
      'blob_sha', 'df21b31d9f4ae74887f54913f5d4f23c6b34a6ae',
      'numbered_sections', 61,
      'covered_hadith_numbers', 1856,
      'unsectioned_upstream_numbers', jsonb_build_array(958, 1090)
    ),
    'repository_license_file', jsonb_build_object(
      'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/LICENSE',
      'blob_sha', 'fdddb29aa445bf3d6a5d843d6dd77e10a9f99657',
      'declared_license', 'Unlicense'
    ),
    'rights_scope_note', 'Repository-level Unlicense is recorded as provenance only; underlying text and translation rights are not independently established by this metadata update.'
  ) AS value
),
updated_hadith AS (
  UPDATE public.ie_hadiths AS h
  SET source_refs = coalesce(h.source_refs, '{}'::jsonb) ||
    jsonb_build_object(
      'phase17_source_provenance',
      p.value || jsonb_build_object(
        'section_status',
        CASE WHEN m.section_match_count = 1
          THEN 'matched_to_pinned_section_index'
          ELSE 'upstream_unsectioned_empty_text_placeholder'
        END,
        'section',
        CASE WHEN m.section_match_count = 1 THEN
          jsonb_build_object(
            'number', m.section_number,
            'title', m.section_title,
            'first_hadith_number', m.first_hadith,
            'last_hadith_number', m.last_hadith
          )
        ELSE NULL END,
        'placeholder_evidence',
        CASE WHEN m.section_match_count = 0 THEN
          jsonb_build_object(
            'upstream_section_number', 0,
            'arabic_text_empty_in_pinned_source', true,
            'english_text_empty_in_pinned_source', true,
            'arabic_record', jsonb_build_object(
              'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-malik/' || h.hadith_number || '.json',
              'blob_sha', CASE h.hadith_number
                WHEN '958' THEN 'a0715aa2e3c4bec5cd03fd7ac1477e982c5d8f3a'
                WHEN '1090' THEN 'd1de64f1df23e249d0f2561bbbd9500ea894748b'
                ELSE NULL END
            ),
            'english_record', jsonb_build_object(
              'url', 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/eng-malik/' || h.hadith_number || '.json',
              'blob_sha', CASE h.hadith_number
                WHEN '958' THEN 'a0715aa2e3c4bec5cd03fd7ac1477e982c5d8f3a'
                WHEN '1090' THEN 'd1de64f1df23e249d0f2561bbbd9500ea894748b'
                ELSE NULL END
            )
          )
        ELSE NULL END
      )
    )
  FROM mapped AS m
  CROSS JOIN shared_provenance AS p
  WHERE h.collection_key = m.collection_key
    AND h.hadith_number = m.hadith_number
    AND (m.section_match_count = 1 OR (m.section_match_count = 0 AND m.hadith_number IN ('958', '1090')))
    AND m.source_import_id = '320df361-c563-4b5f-a438-4ede05a82b4e'::uuid
    AND m.source_refs->>'number' = m.hadith_number
    AND m.source_refs->>'edition' = 'ara-malik/eng-malik'
    AND NOT (coalesce(h.source_refs, '{}'::jsonb) ? 'phase17_source_provenance')
  RETURNING 1
),
updated_collection AS (
  UPDATE public.ie_hadith_collections AS c
  SET metadata = coalesce(c.metadata, '{}'::jsonb) ||
    jsonb_build_object('phase17_source_provenance', p.value)
  FROM shared_provenance AS p
  WHERE c.collection_key = 'malik'
    AND c.source_import_id = '320df361-c563-4b5f-a438-4ede05a82b4e'::uuid
    AND NOT (coalesce(c.metadata, '{}'::jsonb) ? 'phase17_source_provenance')
  RETURNING 1
),
updated_manifest AS (
  UPDATE public.ie_source_imports AS i
  SET source_manifest = coalesce(i.source_manifest, '{}'::jsonb) ||
    jsonb_build_object('phase17_source_provenance', p.value)
  FROM shared_provenance AS p
  WHERE i.id = '320df361-c563-4b5f-a438-4ede05a82b4e'::uuid
    AND i.dataset_key = 'malik'
    AND i.status = 'completed'
    AND i.records_total = 1858
    AND i.records_imported = 1858
    AND i.records_skipped = 0
    AND NOT (coalesce(i.source_manifest, '{}'::jsonb) ? 'phase17_source_provenance')
  RETURNING 1
)
SELECT
  (SELECT count(*) FROM updated_hadith)::integer AS hadith_rows_enriched,
  (SELECT count(*) FROM updated_collection)::integer AS collection_rows_enriched,
  (SELECT count(*) FROM updated_manifest)::integer AS import_manifests_enriched;
