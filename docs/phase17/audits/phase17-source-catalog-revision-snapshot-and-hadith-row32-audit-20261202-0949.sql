-- Phase 17 read-only audit: source catalogue quality, article revision snapshots and current content coverage.

-- Schema was inspected first through Supabase verbose table metadata.

-- All statements are SELECT-only. No content, permissions, policies, or schema are changed.

-- QUERY 01
SELECT count(*) AS ie_table_count, count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled, count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';

-- QUERY 02
SELECT status, verification_status, count(*) AS article_count FROM public.ie_articles GROUP BY status, verification_status ORDER BY status, verification_status;

-- QUERY 03
SELECT source_type, count(*) AS records, count(*) FILTER (WHERE url IS NULL OR btrim(url)='') AS missing_url, count(*) FILTER (WHERE notes IS NULL OR btrim(notes)='') AS missing_notes, count(*) FILTER (WHERE reliability_note IS NULL OR btrim(reliability_note)='') AS missing_reliability_note FROM public.ie_sources GROUP BY source_type ORDER BY source_type;

-- QUERY 04
SELECT lower(regexp_replace(btrim(url), '/+$', '')) AS normalized_url, count(*) AS source_records, array_agg(title ORDER BY title) AS titles FROM public.ie_sources WHERE url IS NOT NULL AND btrim(url)<>'' GROUP BY lower(regexp_replace(btrim(url), '/+$', '')) HAVING count(*)>1 ORDER BY source_records DESC, normalized_url;

-- QUERY 05
SELECT (SELECT count(*) FROM public.ie_article_sources) AS links, (SELECT count(*) FROM public.ie_articles a WHERE NOT EXISTS (SELECT 1 FROM public.ie_article_sources s WHERE s.article_id=a.id)) AS articles_without_sources, (SELECT count(*) FROM public.ie_article_sources s LEFT JOIN public.ie_articles a ON a.id=s.article_id LEFT JOIN public.ie_sources x ON x.id=s.source_id WHERE a.id IS NULL OR x.id IS NULL) AS orphan_links, (SELECT count(*) FROM (SELECT article_id,source_id,count(*) c FROM public.ie_article_sources GROUP BY article_id,source_id HAVING count(*)>1) d) AS duplicate_pairs;

-- QUERY 06
SELECT count(*) AS articles, count(*) FILTER (WHERE summary IS NULL OR btrim(summary)='') AS missing_summaries, count(*) FILTER (WHERE cardinality(reference_texts)=0) AS empty_reference_texts, count(*) FILTER (WHERE jsonb_typeof(content) NOT IN ('array','object')) AS invalid_content_shapes FROM public.ie_articles;

-- QUERY 07
SELECT count(*) AS revisions, count(DISTINCT article_id) AS articles_with_revisions, count(*) FILTER (WHERE snapshot ? 'source_ids') AS source_id_snapshots, count(*) FILTER (WHERE snapshot ? 'source_links') AS source_link_snapshots, count(*) FILTER (WHERE snapshot ? 'verification_status') AS verification_status_snapshots, count(*) FILTER (WHERE snapshot ? 'content') AS content_snapshots FROM public.ie_article_revisions;

-- QUERY 08
SELECT count(*) AS source_id_revisions, count(*) FILTER (WHERE (SELECT array_agg(value ORDER BY value) FROM jsonb_array_elements_text(r.snapshot->'source_ids') AS t(value)) = (SELECT array_agg(s.source_id::text ORDER BY s.source_id::text) FROM public.ie_article_sources s WHERE s.article_id=r.article_id)) AS exact_matches_to_current_links, count(*) FILTER (WHERE (SELECT array_agg(value ORDER BY value) FROM jsonb_array_elements_text(r.snapshot->'source_ids') AS t(value)) IS DISTINCT FROM (SELECT array_agg(s.source_id::text ORDER BY s.source_id::text) FROM public.ie_article_sources s WHERE s.article_id=r.article_id)) AS mismatches FROM public.ie_article_revisions r WHERE jsonb_typeof(r.snapshot->'source_ids')='array';

-- QUERY 09
SELECT count(*) AS duplicate_revision_number_groups FROM (SELECT article_id, revision_number FROM public.ie_article_revisions GROUP BY article_id, revision_number HAVING count(*)>1) d;

-- QUERY 10
SELECT c.slug, c.name, count(a.id) AS article_count, count(a.id) FILTER (WHERE a.verification_status='verified') AS verified_count FROM public.ie_categories c LEFT JOIN public.ie_articles a ON a.category_id=c.id GROUP BY c.id,c.slug,c.name ORDER BY c.sort_order,c.slug;

-- QUERY 11
SELECT (SELECT count(*) FROM public.ie_quran_verses) AS quran_verses, (SELECT count(*) FROM public.ie_quran_verses WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps, (SELECT count(*) FROM public.ie_quran_verses WHERE coalesce(translations->'en'->>'text','')='') AS english_gaps, (SELECT count(*) FROM public.ie_quran_verses WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps, (SELECT count(*) FROM public.ie_quran_surahs) AS surahs, (SELECT coalesce(sum(ayah_count),0) FROM public.ie_quran_surahs) AS declared_ayah_sum, (SELECT count(*) FROM (SELECT s.surah_number FROM public.ie_quran_surahs s LEFT JOIN (SELECT surah_number,count(*) AS n FROM public.ie_quran_verses GROUP BY surah_number) v ON v.surah_number=s.surah_number WHERE coalesce(v.n,0)<>s.ayah_count) m) AS surah_count_mismatches;

-- QUERY 12
SELECT (SELECT count(*) FROM public.ie_duas) AS duas, (SELECT count(*) FROM public.ie_duas WHERE transliteration IS NULL OR btrim(transliteration)='') AS dua_transliteration_gaps, (SELECT count(*) FROM public.ie_names_of_allah) AS names_of_allah, (SELECT count(*) FROM public.ie_names_of_allah WHERE transliteration IS NULL OR btrim(transliteration)='') AS names_transliteration_gaps, (SELECT count(*) FROM public.ie_names_of_allah WHERE explanation IS NULL OR btrim(explanation)='') AS names_explanation_gaps, (SELECT count(*) FROM public.ie_prophets) AS prophets, (SELECT count(*) FROM public.ie_seerah_events) AS seerah_events;

-- QUERY 13
SELECT collection_key, count(*) AS records, count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps, count(*) FILTER (WHERE coalesce(translations->>'en','')='') AS english_gaps, count(*) FILTER (WHERE narrator IS NULL OR btrim(narrator)='') AS narrator_gaps, count(*) FILTER (WHERE book_number IS NULL) AS book_number_gaps, count(*) FILTER (WHERE chapter_number IS NULL) AS chapter_number_gaps, count(*) FILTER (WHERE chapter_title IS NULL OR btrim(chapter_title)='') AS chapter_title_gaps FROM public.ie_hadiths GROUP BY collection_key ORDER BY collection_key;

-- QUERY 14
SELECT count(*) AS import_records, count(*) FILTER (WHERE status='completed') AS completed, count(*) FILTER (WHERE status='failed') AS failed, count(*) FILTER (WHERE content_hash IS NULL OR btrim(content_hash)='') AS missing_content_hashes, count(*) FILTER (WHERE coalesce(source_manifest->>'source_hash','')='') AS missing_manifest_source_hashes FROM public.ie_source_imports;

-- QUERY 15
SELECT count(*) AS adhkar_records, count(*) FILTER (WHERE metadata ? 'phase17_source_classification') AS classified, count(*) FILTER (WHERE metadata->'phase17_source_classification' ? 'previous_metadata_snapshot') AS with_previous_snapshot, count(*) FILTER (WHERE metadata->'phase17_source_classification'->>'source_commit_sha'='39d422fb3e3a6608b47a8f4e1040543220bfd215') AS pinned_source_commit, count(*) FILTER (WHERE metadata ? 'phase17_source_classification' AND metadata->'phase17_source_classification'->'previous_metadata_snapshot' = metadata - 'phase17_source_classification') AS exact_previous_metadata_match FROM public.ie_adhkar;

-- QUERY 16
SELECT id, source_type, title, citation, url, notes, reliability_note FROM public.ie_sources WHERE url IS NULL OR btrim(url)='' ORDER BY source_type,title;

-- QUERY 17
SELECT collection_key, hadith_number, book_number, chapter_number, chapter_title, length(coalesce(translations->>'en','')) AS english_length, updated_at, source_refs->'phase17_source_provenance'->'section' AS pinned_section, source_refs->'phase17_source_provenance'->'edition_files'->'english'->>'blob_sha' AS pinned_english_blob FROM public.ie_hadiths WHERE collection_key='malik' AND hadith_number='32';

-- QUERY 18
SELECT collection_key, hadith_number, updated_at FROM public.ie_hadiths WHERE updated_at >= timestamptz '2026-12-02 08:50:00+00' ORDER BY updated_at, collection_key, hadith_number;
