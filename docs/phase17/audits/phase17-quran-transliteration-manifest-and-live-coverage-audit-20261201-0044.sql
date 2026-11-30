select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema = 'public'
  and (table_name, column_name) in (
    ('ie_quran_verses','surah_number'),
    ('ie_quran_verses','ayah_number'),
    ('ie_quran_verses','arabic'),
    ('ie_quran_verses','transliteration'),
    ('ie_quran_verses','translations'),
    ('ie_quran_verses','audio_urls'),
    ('ie_quran_verses','source_import_id'),
    ('ie_quran_surahs','surah_number'),
    ('ie_quran_surahs','ayah_count'),
    ('ie_quran_surahs','source_import_id'),
    ('ie_source_imports','dataset_key'),
    ('ie_source_imports','status'),
    ('ie_source_imports','records_total'),
    ('ie_source_imports','records_imported'),
    ('ie_source_imports','records_skipped'),
    ('ie_source_imports','content_hash'),
    ('ie_source_imports','source_manifest')
  )
order by table_name, ordinal_position;

select
  count(*) as verse_rows,
  count(*) filter (where nullif(btrim(arabic), '') is null) as arabic_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'text'), '') is null) as english_gaps,
  count(*) filter (where nullif(btrim(transliteration), '') is null) as transliteration_gaps,
  count(*) filter (where audio_urls = '{}'::jsonb) as empty_audio_objects,
  count(*) filter (where jsonb_typeof(audio_urls) <> 'object') as non_object_audio_values
from public.ie_quran_verses;

select
  s.surah_number,
  s.ayah_count as declared_ayah_count,
  count(v.ayah_number) as stored_ayah_count,
  min(v.ayah_number) as first_ayah,
  max(v.ayah_number) as last_ayah
from public.ie_quran_surahs s
left join public.ie_quran_verses v on v.surah_number = s.surah_number
group by s.surah_number, s.ayah_count
having s.ayah_count is null
   or count(v.ayah_number) <> s.ayah_count
   or min(v.ayah_number) <> 1
   or max(v.ayah_number) <> s.ayah_count
order by s.surah_number;

select
  count(*) as verse_rows,
  count(*) filter (where source_import_id is not null) as linked_verse_rows,
  count(*) filter (where source_import_id is null) as unlinked_verse_rows,
  count(*) filter (
    where source_import_id is not null
      and not exists (select 1 from public.ie_source_imports i where i.id = ie_quran_verses.source_import_id)
  ) as dangling_import_links,
  (select count(*) from public.ie_quran_surahs) as surah_rows,
  (select count(*) from public.ie_quran_surahs where source_import_id is not null) as linked_surah_rows,
  (select count(*) from public.ie_source_imports) as total_import_manifests,
  (select count(*) from public.ie_source_imports where content_hash is null) as manifests_missing_content_hash
from public.ie_quran_verses;

select
  dataset_key,
  source_name,
  import_version,
  status,
  records_total,
  records_imported,
  records_skipped,
  content_hash,
  (source_manifest::text ilike '%ara-quran-la%') as mentions_ara_quran_la
from public.ie_source_imports
where dataset_key ilike '%quran%'
   or source_name ilike '%quran%'
   or source_manifest::text ilike '%ara-quran-la%'
order by dataset_key, created_at;

select
  count(*) as ie_table_count,
  count(*) filter (where c.relrowsecurity) as rls_enabled_count,
  count(*) filter (where not c.relrowsecurity) as rls_disabled_count
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and left(c.relname, 3) = 'ie_'
  and c.relkind in ('r','p');

select
  count(*) as seerah_event_rows,
  count(*) filter (where nullif(btrim(event_date), '') is null) as missing_event_dates,
  count(*) filter (where nullif(btrim(hijri_date), '') is null) as missing_hijri_dates,
  count(*) filter (where nullif(btrim(location), '') is null) as missing_locations,
  count(*) filter (where source_import_id is null) as unlinked_source_imports
from public.ie_seerah_events;