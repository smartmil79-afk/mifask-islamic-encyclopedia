-- Phase 17: Qur'an translation JSON shape, footnotes, provenance and Surah reconciliation
-- Read-only audit. The English translation is an object at translations->'en'.
-- Its footnotes member is expected to be text, not an array, as confirmed by the reader type.
-- Statement 1
select count(*) as total_verses,
 count(*) filter (where nullif(btrim(arabic),'') is null) as arabic_gaps,
 count(*) filter (where nullif(btrim(transliteration),'') is null) as database_transliteration_gaps,
 count(*) filter (where jsonb_typeof(translations->'en') is distinct from 'object') as english_object_shape_gaps,
 count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is null) as english_text_gaps,
 count(*) filter (where nullif(btrim(translations->'en'->>'edition'),'') is null) as edition_gaps,
 count(*) filter (where nullif(btrim(translations->'en'->>'version'),'') is null) as version_gaps,
 count(*) filter (where nullif(btrim(translations->'en'->>'publisher'),'') is null) as publisher_gaps,
 count(*) filter (where nullif(btrim(translations->'en'->>'source_url'),'') is null) as source_url_gaps,
 count(*) filter (where jsonb_typeof(translations->'en'->'footnotes') is distinct from 'string') as footnotes_string_shape_gaps,
 count(*) filter (where translations->'en' ? 'footnotes') as footnotes_key_present,
 count(*) filter (where nullif(btrim(translations->'en'->>'footnotes'),'') is not null) as verses_with_nonempty_footnotes
 from public.ie_quran_verses;

-- Statement 2
select jsonb_typeof(translations->'en'->'footnotes') as footnotes_type,
 count(*) as records,
 count(*) filter (where nullif(btrim(translations->'en'->>'footnotes'),'') is not null) as nonempty_records
 from public.ie_quran_verses
 group by jsonb_typeof(translations->'en'->'footnotes')
 order by footnotes_type;

-- Statement 3
select count(*) as verses,
 count(distinct translations->'en'->>'edition') as distinct_editions,
 min(translations->'en'->>'edition') as edition_value,
 count(distinct translations->'en'->>'version') as distinct_versions,
 min(translations->'en'->>'version') as version_value,
 count(distinct translations->'en'->>'publisher') as distinct_publishers,
 min(translations->'en'->>'publisher') as publisher_value,
 count(distinct translations->'en'->>'source_url') as distinct_source_urls,
 min(translations->'en'->>'source_url') as source_url_value
 from public.ie_quran_verses;

-- Statement 4
with verse_counts as (
 select surah_number, count(*)::integer as verse_rows
 from public.ie_quran_verses
 group by surah_number
)
select count(*) as surahs,
 sum(s.ayah_count) as surah_ayah_sum,
 (select count(*) from public.ie_quran_verses) as verse_rows,
 count(*) filter (where s.ayah_count is null or s.ayah_count <= 0) as invalid_surah_counts,
 count(*) filter (where nullif(btrim(s.name_arabic),'') is null) as arabic_name_gaps,
 count(*) filter (where nullif(btrim(s.name_transliteration),'') is null) as transliteration_name_gaps,
 count(*) filter (where nullif(btrim(s.name_english),'') is null) as english_name_gaps,
 count(*) filter (where nullif(btrim(s.revelation_type),'') is null) as revelation_type_gaps,
 count(*) filter (where coalesce(v.verse_rows,0) <> s.ayah_count) as per_surah_count_mismatches
 from public.ie_quran_surahs s
 left join verse_counts v on v.surah_number=s.surah_number;

-- Statement 5
select count(*) as manifest_rows,
 count(*) filter (where status='completed') as completed_batches,
 count(*) filter (where status='failed') as failed_batches,
 sum(records_total) filter (where status='completed') as completed_records_total,
 sum(records_imported) filter (where status='completed') as completed_records_imported,
 sum(records_skipped) filter (where status='completed') as completed_records_skipped,
 count(*) filter (where content_hash is null) as missing_content_hashes,
 count(*) filter (where nullif(source_manifest->>'source_hash','') is null) as missing_manifest_source_hashes,
 count(*) filter (where source_manifest->>'publisher'='English Translation - Noor International Center') as publisher_manifest_matches
 from public.ie_source_imports
 where dataset_key='quran-english-saheeh';

-- Statement 6
select count(*) as verse_rows,
 count(*) filter (where source_import_id is not null) as rows_with_import_link,
 count(*) filter (where source_import_id is null) as rows_without_import_link,
 count(*) filter (where source_import_id is not null and i.id is null) as dangling_import_links
 from public.ie_quran_verses v
 left join public.ie_source_imports i on i.id=v.source_import_id;

-- Statement 7
select count(*) as surah_rows,
 count(*) filter (where source_import_id is not null) as surahs_with_import_link,
 count(*) filter (where source_import_id is null) as surahs_without_import_link,
 count(*) filter (where source_import_id is not null and i.id is null) as dangling_import_links
 from public.ie_quran_surahs s
 left join public.ie_source_imports i on i.id=s.source_import_id;

-- Statement 8
select count(*) as ie_tables,
 count(*) filter (where c.relrowsecurity) as rls_enabled,
 count(*) filter (where not c.relrowsecurity) as rls_disabled
 from pg_class c
 join pg_namespace n on n.oid=c.relnamespace
 where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_';
