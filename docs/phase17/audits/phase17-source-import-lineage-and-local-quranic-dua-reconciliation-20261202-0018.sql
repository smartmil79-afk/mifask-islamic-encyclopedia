select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_source_imports','ie_quran_verses','ie_quran_surahs','ie_hadiths','ie_prophets','ie_seerah_events','ie_duas','ie_adhkar','ie_names_of_allah')
  and column_name in ('id','number','source_import_id','dataset_key','content_hash','source_manifest','metadata','source_refs','translations','quran_references','surah_number','ayah_number')
order by table_name,ordinal_position;

select dataset_key,count(*)::int as import_rows,
       count(*) filter(where content_hash is null)::int as missing_content_hashes,
       sum(records_total)::int as records_total,
       sum(records_imported)::int as records_imported,
       sum(records_skipped)::int as records_skipped,
       array_agg(distinct status order by status) as statuses
from public.ie_source_imports
group by dataset_key
order by dataset_key;

select 'ie_quran_verses'::text table_name,count(*)::int records,count(source_import_id)::int linked,count(*) filter(where source_import_id is null)::int unlinked from public.ie_quran_verses
union all select 'ie_quran_surahs',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_quran_surahs
union all select 'ie_hadiths',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_hadiths
union all select 'ie_prophets',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_prophets
union all select 'ie_seerah_events',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_seerah_events
union all select 'ie_duas',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_duas
union all select 'ie_adhkar',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_adhkar
union all select 'ie_names_of_allah',count(*)::int,count(source_import_id)::int,count(*) filter(where source_import_id is null)::int from public.ie_names_of_allah
order by 1;

select 'ie_adhkar'::text table_name,'source_dataset/source_order'::text markers,count(*)::int records,
       count(*) filter(where source_import_id is null)::int unlinked,
       count(*) filter(where metadata ? 'source_dataset' and metadata ? 'source_order')::int marker_complete,
       count(*) filter(where metadata ? 'source_revision')::int source_revision_markers
from public.ie_adhkar
union all select 'ie_duas','source_dataset/quran_reference',count(*)::int,
       count(*) filter(where source_import_id is null)::int,
       count(*) filter(where metadata ? 'source_dataset' and metadata ? 'quran_reference')::int,
       count(*) filter(where metadata ? 'source_revision')::int
from public.ie_duas
union all select 'ie_names_of_allah','source/review_status',count(*)::int,
       count(*) filter(where source_import_id is null)::int,
       count(*) filter(where metadata ? 'source' and metadata ? 'review_status')::int,
       count(*) filter(where metadata ? 'source_revision')::int
from public.ie_names_of_allah
union all select 'ie_seerah_events','description_source/reference_check',count(*)::int,
       count(*) filter(where source_import_id is null)::int,
       count(*) filter(where metadata ? 'description_source' and metadata ? 'reference_check')::int,
       count(*) filter(where metadata ? 'source_revision')::int
from public.ie_seerah_events
order by 1;

select table_name,count(distinct record_id)::int records,
       count(distinct record_id) filter(where source_import_id is null)::int unlinked,
       array_agg(distinct metadata_key order by metadata_key) metadata_keys
from (
  select 'ie_adhkar'::text table_name,id::text record_id,source_import_id,jsonb_object_keys(metadata) metadata_key from public.ie_adhkar
  union all select 'ie_names_of_allah',number::text,source_import_id,jsonb_object_keys(metadata) from public.ie_names_of_allah
  union all select 'ie_duas',id,source_import_id,jsonb_object_keys(metadata) from public.ie_duas
  union all select 'ie_seerah_events',id,source_import_id,jsonb_object_keys(metadata) from public.ie_seerah_events
) x
group by table_name
order by table_name;

select x.table_name,count(*)::int linked_records,
       count(*) filter(where i.id is null)::int missing_import_fk,
       count(*) filter(where i.dataset_key<>x.expected_dataset)::int dataset_key_mismatches
from (
  select 'ie_quran_verses'::text table_name,source_import_id,'quran-english-saheeh'::text expected_dataset from public.ie_quran_verses
  union all select 'ie_quran_surahs',source_import_id,'quran-english-saheeh' from public.ie_quran_surahs
  union all select 'ie_hadiths',h.source_import_id,h.collection_key from public.ie_hadiths h
  union all select 'ie_prophets',source_import_id,'quran-prophets-reference-index-v1' from public.ie_prophets
  union all select 'ie_duas',source_import_id,
    case when metadata->>'source'='MIFASK local Quran dataset' then 'quran-english-saheeh'
         else 'quranic-duas-english-saheeh-v1' end
  from public.ie_duas
  union all select 'ie_seerah_events',source_import_id,'seerah-quran-reference-index-v1' from public.ie_seerah_events
) x
left join public.ie_source_imports i on i.id=x.source_import_id
where x.source_import_id is not null
group by x.table_name
order by x.table_name;

select dataset_key,count(distinct id)::int import_rows,
       count(distinct id) filter(where content_hash is null)::int missing_hashes,
       array_agg(distinct key order by key) manifest_keys
from public.ie_source_imports
cross join lateral jsonb_object_keys(source_manifest) key
group by dataset_key
order by dataset_key;

select count(*)::int total_duas,
       count(*) filter(where q.surah_number is null)::int unresolved_quran_refs,
       count(*) filter(where jsonb_typeof(d.metadata->'quran_reference')<>'object' or d.metadata->'quran_reference' is null)::int malformed_reference_objects
from public.ie_duas d
left join public.ie_quran_verses q
  on q.surah_number=case when (d.metadata->'quran_reference'->>'surah') ~ '^[0-9]+$' then (d.metadata->'quran_reference'->>'surah')::smallint end
 and q.ayah_number=case when (d.metadata->'quran_reference'->>'ayah') ~ '^[0-9]+$' then (d.metadata->'quran_reference'->>'ayah')::smallint end;

select count(*)::int ie_tables,
       count(*) filter(where rls_enabled)::int rls_enabled,
       count(*) filter(where not rls_enabled)::int rls_disabled,
       count(*) filter(where policy_count=0)::int no_policy_tables
from (
  select c.oid,c.relrowsecurity rls_enabled,count(p.polname)::int policy_count
  from pg_class c
  join pg_namespace n on n.oid=c.relnamespace
  left join pg_policy p on p.polrelid=c.oid
  where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%'
  group by c.oid,c.relrowsecurity
) x;

select count(*)::int local_quran_duas,
       count(*) filter(where d.source_import_id=v.source_import_id)::int exact_batch_links,
       count(*) filter(where d.arabic=v.arabic)::int exact_arabic_matches,
       count(*) filter(where d.translations->'en'=v.translations->'en')::int exact_english_objects,
       count(*) filter(where i.dataset_key='quran-english-saheeh')::int correct_quran_dataset
from public.ie_duas d
join public.ie_quran_verses v
  on v.surah_number=(d.metadata->'quran_reference'->>'surah')::smallint
 and v.ayah_number=(d.metadata->'quran_reference'->>'ayah')::smallint
join public.ie_source_imports i on i.id=d.source_import_id
where d.metadata->>'source'='MIFASK local Quran dataset';

select dataset_key,count(*)::int import_rows,
       count(*) filter(where content_hash is not null)::int populated_content_hashes,
       count(*) filter(where nullif(source_manifest->>'source_hash','') is not null)::int populated_manifest_source_hashes
from public.ie_source_imports
group by dataset_key
order by dataset_key;
