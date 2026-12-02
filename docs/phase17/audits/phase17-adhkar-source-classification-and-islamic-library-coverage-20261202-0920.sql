-- Phase 17 read-only audit: Adhkar source classification, Islamic knowledge coverage and provenance.
-- Schema was inspected first. All statements are SELECT-only and were executed individually.

-- 1. Adhkar classification distribution and immutable pre-change metadata snapshots.
SELECT metadata->'phase17_source_classification'->>'source_type' AS source_type,
       metadata->'phase17_source_classification'->>'source_type_label' AS source_type_label,
       count(*) AS records,
       count(*) FILTER (WHERE jsonb_typeof(metadata->'phase17_source_classification'->'previous_metadata_snapshot')='object') AS preserved_snapshots,
       count(*) FILTER (WHERE metadata - 'phase17_source_classification' = metadata->'phase17_source_classification'->'previous_metadata_snapshot') AS exact_snapshot_matches,
       count(*) FILTER (WHERE metadata->'phase17_source_classification'->>'source_commit_sha'='39d422fb3e3a6608b47a8f4e1040543220bfd215') AS pinned_commit_matches,
       count(*) FILTER (WHERE source_import_id IS NULL) AS missing_historical_import_links
FROM public.ie_adhkar
GROUP BY 1,2
ORDER BY 1,2;

-- 2. Adhkar pinned source dataset, order, citation-array and file-blob integrity.
SELECT count(*) AS records,
       count(*) FILTER (WHERE metadata->>'source_dataset'='Seen-Arabic/Morning-And-Evening-Adhkar-DB') AS source_dataset_matches,
       count(DISTINCT metadata->>'source_order') AS distinct_source_orders,
       count(*) FILTER (WHERE jsonb_typeof(source_refs)='array' AND jsonb_array_length(source_refs)=1) AS one_string_reference,
       count(*) FILTER (WHERE metadata->'phase17_source_classification'->>'source_file_git_blob_sha1'='09605bb640c9f67c5c895926433f945b52edf420') AS pinned_file_blob_matches,
       count(*) FILTER (WHERE metadata->>'source_review_status'='pending scholarly review') AS pending_scholarly_review,
       count(*) FILTER (WHERE metadata->>'verification_status'='source-imported-not-scholarly-verified') AS not_scholarly_verified
FROM public.ie_adhkar;

-- 3. Adhkar text, transliteration, translation and external-media coverage.
SELECT count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps,
       count(*) FILTER (WHERE translations->>'en' IS NULL OR btrim(translations->>'en')='') AS english_gaps,
       count(*) FILTER (WHERE metadata->>'audio_url' IS NOT NULL AND btrim(metadata->>'audio_url')<>'') AS external_audio_references,
       count(*) FILTER (WHERE metadata->>'hadith_text' IS NOT NULL AND btrim(metadata->>'hadith_text')<>'') AS hadith_text_present,
       count(*) FILTER (WHERE metadata->>'virtue_or_context' IS NOT NULL AND btrim(metadata->>'virtue_or_context')<>'') AS context_present
FROM public.ie_adhkar;

-- 4. Names of Allah: coverage, explanation and provenance gaps.
SELECT count(*) AS records,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps,
       count(*) FILTER (WHERE meanings->>'en' IS NULL OR btrim(meanings->>'en')='') AS english_meaning_gaps,
       count(*) FILTER (WHERE explanation IS NULL OR btrim(explanation)='') AS explanation_gaps,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps,
       count(*) FILTER (WHERE metadata->>'review_status'='pending scholarly review') AS pending_scholarly_review,
       count(*) FILTER (WHERE metadata->>'verification_status'='source-imported-not-scholarly-verified') AS not_scholarly_verified
FROM public.ie_names_of_allah;

-- 5. Qur'anic Duas: text, translation, transliteration and source coverage.
SELECT count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps,
       count(*) FILTER (WHERE translations->'en'->>'text' IS NULL OR btrim(translations->'en'->>'text')='') AS english_gaps,
       count(*) FILTER (WHERE source_reference IS NULL OR btrim(source_reference)='') AS source_reference_gaps,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps
FROM public.ie_duas;

-- 6. Qur'an verse coverage and the nested English JSON object shape.
SELECT count(*) AS verses,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE translations->'en'->>'text' IS NULL OR btrim(translations->'en'->>'text')='') AS english_gaps,
       count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS db_transliteration_gaps,
       count(*) FILTER (WHERE translations->'en'->>'edition' IS NULL OR translations->'en'->>'version' IS NULL OR translations->'en'->>'publisher' IS NULL OR translations->'en'->>'source_url' IS NULL) AS translation_provenance_gaps,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en') <> 'object') AS wrong_english_json_shape
FROM public.ie_quran_verses;

-- 7. Hadith collection coverage; English translations are JSON strings, not objects.
SELECT collection_key,
       count(*) AS records,
       count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
       count(*) FILTER (WHERE translations->>'en' IS NULL OR btrim(translations->>'en')='') AS english_gaps,
       count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps,
       count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps,
       count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps,
       count(*) FILTER (WHERE jsonb_typeof(translations->'en') <> 'string') AS wrong_english_json_shape
FROM public.ie_hadiths
GROUP BY collection_key
ORDER BY collection_key;

-- 8. Prophets content and source-link coverage.
SELECT count(*) AS records,
       count(*) FILTER (WHERE story IS NULL OR btrim(story)='') AS story_gaps,
       count(*) FILTER (WHERE lessons IS NULL OR lessons='[]'::jsonb OR lessons='{}'::jsonb) AS empty_lessons,
       count(*) FILTER (WHERE quran_references IS NULL OR quran_references='[]'::jsonb OR quran_references='{}'::jsonb) AS empty_quran_references,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps,
       count(*) FILTER (WHERE metadata IS NULL OR metadata='{}'::jsonb) AS empty_metadata
FROM public.ie_prophets;

-- 9. Seerah descriptions, references and historical import links.
SELECT count(*) AS records,
       count(*) FILTER (WHERE description IS NULL OR btrim(description)='') AS description_gaps,
       count(*) FILTER (WHERE source_refs IS NULL OR source_refs='[]'::jsonb OR source_refs='{}'::jsonb) AS empty_source_refs,
       count(*) FILTER (WHERE source_import_id IS NULL) AS import_link_gaps,
       count(*) FILTER (WHERE metadata IS NULL OR metadata='{}'::jsonb) AS empty_metadata
FROM public.ie_seerah_events;

-- 10. Import registry: primary record counts and missing historical hashes.
SELECT dataset_key,status,count(*) AS import_records,
       sum(records_total) AS declared_records,
       sum(records_imported) AS imported_records,
       sum(records_skipped) AS skipped_records,
       count(*) FILTER (WHERE content_hash IS NULL OR btrim(content_hash)='') AS content_hash_gaps,
       count(*) FILTER (WHERE source_manifest->>'source_hash' IS NULL OR btrim(source_manifest->>'source_hash')='') AS manifest_hash_gaps
FROM public.ie_source_imports
GROUP BY dataset_key,status
ORDER BY dataset_key,status;

-- 11. Article revision source-snapshot coverage.
SELECT count(*) AS revisions,
       count(*) FILTER (WHERE snapshot ? 'source_ids') AS source_ids_snapshots,
       count(*) FILTER (WHERE snapshot ? 'source_links') AS source_links_snapshots,
       count(*) FILTER (WHERE NOT (snapshot ? 'content')) AS missing_content_snapshots,
       count(*) FILTER (WHERE NOT (snapshot ? 'verification_status')) AS missing_verification_snapshots
FROM public.ie_article_revisions;

-- 12. RLS coverage for all public ie_* tables.
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';
