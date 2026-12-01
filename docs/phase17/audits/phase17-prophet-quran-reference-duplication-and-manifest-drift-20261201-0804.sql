select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_prophets','ie_quran_verses','ie_source_imports')
order by table_name,ordinal_position;

with p as (
  select id,name,quran_references,metadata,story,lessons,source_import_id
  from public.ie_prophets
)
select count(*) as prophets,
       count(*) filter (where jsonb_array_length(quran_references)=0) as prophets_without_refs,
       sum(jsonb_array_length(quran_references)) as total_reference_entries,
       count(*) filter (where nullif(btrim(story),'') is not null) as stories_present,
       count(*) filter (where jsonb_array_length(lessons)>0) as lessons_present,
       count(*) filter (where metadata->>'verification_status'='not_scholarly_verified') as marked_not_scholarly_verified,
       count(*) filter (where metadata->>'editorial_status'='pending_editorial_review') as pending_editorial_review,
       count(*) filter (where source_import_id is not null) as linked_imports
from p;

with refs as (
  select p.id,p.name,r.value as ref,
         case when (r.value->>'surah') ~ '^[0-9]+$' then (r.value->>'surah')::int end as surah_no,
         case when (r.value->>'ayah') ~ '^[0-9]+$' then (r.value->>'ayah')::int end as ayah_no
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
),
grouped as (
  select id,name,surah_no,ayah_no,count(*) as n,count(distinct ref::text) as variants
  from refs
  group by id,name,surah_no,ayah_no
)
select count(*) filter (where n>1) as duplicate_coordinate_groups,
       coalesce(sum(n-1) filter (where n>1),0) as redundant_reference_entries,
       coalesce(sum(n-variants) filter (where n>1),0) as exact_duplicate_objects,
       count(*) filter (where n>1 and variants>1) as groups_with_distinct_variants,
       max(variants) as max_variants_per_coordinate
from grouped;

with refs as (
  select p.id,p.name,r.value as ref,
         case when (r.value->>'surah') ~ '^[0-9]+$' then (r.value->>'surah')::int end as s,
         case when (r.value->>'ayah') ~ '^[0-9]+$' then (r.value->>'ayah')::int end as a
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
)
select count(*) as total_refs,
       count(*) filter (where s is null or a is null or s not between 1 and 114 or a<1) as malformed_coordinates,
       count(*) filter (
         where s is not null and a is not null
           and not exists (
             select 1 from public.ie_quran_verses q
             where q.surah_number=s and q.ayah_number=a
           )
       ) as unresolved_canonical_verses,
       count(*) filter (where ref->>'url' is distinct from 'https://quran.com/'||s||'/'||a) as url_mismatches,
       count(*) filter (where ref->>'label' is distinct from 'Qur''an '||s||':'||a) as label_mismatches,
       count(*) filter (where ref->>'local_reader' is distinct from '/quran?surah='||s||'&ayah='||a) as local_reader_mismatches
from refs;

with refs as (
  select p.id,p.name,r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
)
select jsonb_typeof(ref) as ref_type,
       coalesce(ref->>'entry_type','primary_or_unspecified') as entry_type,
       coalesce(ref->>'verification_status','not_explicit_on_ref') as reference_verification_status,
       count(*) as records
from refs
group by 1,2,3
order by 1,2,3;

select i.id,i.dataset_key,i.import_version,i.status,
       i.records_total,i.records_imported,i.records_skipped,i.content_hash,
       i.source_manifest->>'reference_count' as manifest_reference_count,
       i.source_manifest->>'entry_type' as entry_type,
       i.source_manifest->>'editorial_status' as editorial_status,
       i.source_manifest->>'verification_status' as verification_status,
       count(p.id) as linked_prophet_rows,
       coalesce(sum(jsonb_array_length(p.quran_references)),0) as current_reference_entries
from public.ie_source_imports i
left join public.ie_prophets p on p.source_import_id=i.id
where i.dataset_key='quran-prophets-reference-index-v1'
group by i.id;

with refs as (
  select p.id,p.name,r.value as ref,
         case when (r.value->>'surah') ~ '^[0-9]+$' then (r.value->>'surah')::int end as s,
         case when (r.value->>'ayah') ~ '^[0-9]+$' then (r.value->>'ayah')::int end as a
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
),
grouped as (
  select id,name,s,a,count(*) as n
  from refs
  group by id,name,s,a
  having count(*)>1
)
select name,count(*) as duplicate_coordinate_groups,sum(n-1) as redundant_entries
from grouped
group by name
order by name;

select count(*) as prophets,
       count(*) filter (where metadata->>'editorial_status'='pending_editorial_review') as pending_editorial_review,
       count(*) filter (where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified,
       count(*) filter (where metadata->>'narrative_status'='brief_draft') as brief_draft,
       count(*) filter (where metadata->>'narrative_status'='not_provided') as narrative_not_provided,
       count(*) filter (where nullif(btrim(story),'') is not null) as story_present,
       count(*) filter (where jsonb_array_length(lessons)>0) as lessons_present
from public.ie_prophets;

select count(*) as ie_tables,
       count(*) filter (where rowsecurity) as rls_enabled,
       count(*) filter (where not rowsecurity) as rls_disabled
from pg_tables
where schemaname='public' and left(tablename,3)='ie_';

select count(*) as verses,
       count(*) filter (where nullif(btrim(arabic),'') is null) as arabic_gaps,
       count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is null) as english_gaps,
       count(*) filter (where nullif(btrim(transliteration),'') is null) as transliteration_gaps,
       count(distinct surah_number) as surahs
from public.ie_quran_verses;
