select table_name,column_name,data_type,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_quran_surahs','ie_quran_verses','ie_source_imports')
order by table_name,ordinal_position;

select i.id,i.import_version,i.status,i.records_total,i.records_imported,i.records_skipped,
       (i.source_manifest->'batch'->>'start')::integer as start_surah,
       (i.source_manifest->'batch'->>'end')::integer as end_surah,
       count(v.surah_number) as linked_verse_rows
from public.ie_source_imports i
left join public.ie_quran_verses v on v.source_import_id=i.id
where i.dataset_key='quran-english-saheeh'
group by i.id,i.import_version,i.status,i.records_total,i.records_imported,i.records_skipped,
         i.source_manifest->'batch'->>'start',i.source_manifest->'batch'->>'end'
order by start_surah nulls first,i.created_at;

with batches as (
  select id,
         (source_manifest->'batch'->>'start')::integer as start_surah,
         (source_manifest->'batch'->>'end')::integer as end_surah
  from public.ie_source_imports
  where dataset_key='quran-english-saheeh' and status='completed'
    and source_manifest->'batch'->>'start' is not null
    and source_manifest->'batch'->>'end' is not null
)
select a.id as batch_a,b.id as batch_b,a.start_surah as a_start,a.end_surah as a_end,
       b.start_surah as b_start,b.end_surah as b_end
from batches a
join batches b on a.id < b.id
where a.start_surah <= b.end_surah and b.start_surah <= a.end_surah
order by a.start_surah,b.start_surah;

select i.id,i.records_imported,count(v.surah_number) as linked_verse_rows,
       i.records_imported-count(v.surah_number) as declared_minus_linked
from public.ie_source_imports i
left join public.ie_quran_verses v on v.source_import_id=i.id
where i.dataset_key='quran-english-saheeh' and i.status='completed'
group by i.id,i.records_imported
having i.records_imported<>count(v.surah_number)
order by i.created_at;

select count(*) as verse_rows,
       count(distinct (surah_number,ayah_number)) as distinct_coordinates,
       count(*)-count(distinct (surah_number,ayah_number)) as duplicate_coordinate_excess,
       count(*) filter(where source_import_id is null) as missing_import_links,
       count(*) filter(where nullif(translations->'en'->>'text','') is null) as english_text_gaps,
       count(*) filter(where transliteration is not null and btrim(transliteration)<>'') as transliteration_present,
       count(*) filter(where nullif(translations->'en'->>'edition','') is null
                         or nullif(translations->'en'->>'publisher','') is null
                         or nullif(translations->'en'->>'version','') is null
                         or nullif(translations->'en'->>'source_url','') is null) as translation_provenance_gaps
from public.ie_quran_verses;

select count(*) as surah_rows,
       count(distinct surah_number) as distinct_surahs,
       sum(ayah_count) as declared_ayah_total,
       (select count(*) from public.ie_quran_verses) as stored_ayah_total,
       count(*) filter(where source_import_id is null) as missing_import_links
from public.ie_quran_surahs;

select count(*) as quran_import_rows,
       count(*) filter(where content_hash is null) as missing_content_hashes,
       count(*) filter(where source_manifest->>'source_hash' is null) as missing_manifest_source_hashes,
       count(*) filter(where source_manifest->>'license_terms_url' is null) as missing_license_terms_urls
from public.ie_source_imports
where dataset_key='quran-english-saheeh';

select c.relname as table_name,c.relrowsecurity as rls_enabled,
       count(p.oid) as policy_count
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
left join pg_policy p on p.polrelid=c.oid
where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_'
group by c.relname,c.relrowsecurity
order by c.relname;

select 'ie_quran_verses' as table_name,
       count(*) filter(where v.source_import_id is null or i.id is null) as missing_or_invalid_import_links
from public.ie_quran_verses v
left join public.ie_source_imports i on i.id=v.source_import_id
union all
select 'ie_duas',
       count(*) filter(where d.source_import_id is null or i.id is null)
from public.ie_duas d
left join public.ie_source_imports i on i.id=d.source_import_id
union all
select 'ie_hadiths',
       count(*) filter(where h.source_import_id is null or i.id is null)
from public.ie_hadiths h
left join public.ie_source_imports i on i.id=h.source_import_id
union all
select 'ie_prophets',
       count(*) filter(where p.source_import_id is not null and i.id is null)
from public.ie_prophets p
left join public.ie_source_imports i on i.id=p.source_import_id
union all
select 'ie_seerah_events',
       count(*) filter(where s.source_import_id is not null and i.id is null)
from public.ie_seerah_events s
left join public.ie_source_imports i on i.id=s.source_import_id;
