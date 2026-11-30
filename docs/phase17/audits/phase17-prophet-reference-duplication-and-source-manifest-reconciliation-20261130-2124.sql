-- Phase 17: Prophet Qur'an-reference duplication and source-manifest reconciliation
-- Supabase project: honsqapwikfghoubwhcf
-- Read-only audit. Run each SELECT independently. No content, provenance, or policy writes.

-- Audit 1
select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_prophets','ie_quran_verses','ie_quran_surahs','ie_source_imports')
order by table_name,ordinal_position;

-- Audit 2
with refs as (
  select p.id,p.name,r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
), coords as (
  select id,name,ref->>'surah' as surah,ref->>'ayah' as ayah,count(*) as n
  from refs group by id,name,ref->>'surah',ref->>'ayah'
)
select
  (select count(*) from public.ie_prophets) as prophet_rows,
  (select count(*) from refs) as raw_reference_entries,
  (select count(*) from coords) as distinct_prophet_coordinates,
  (select count(*) from coords where n>1) as duplicated_coordinate_groups,
  (select coalesce(sum(n-1),0) from coords where n>1) as duplicate_surplus_entries,
  (select count(distinct id) from refs) as prophets_with_references;

-- Audit 3
with refs as (
  select p.id,p.name,r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
), coords as (
  select id,name,ref->>'surah' as surah,ref->>'ayah' as ayah,
         count(*) as n,count(distinct ref::text) as distinct_json_variants
  from refs group by id,name,ref->>'surah',ref->>'ayah'
)
select
  count(*) as duplicate_groups,
  count(*) filter(where distinct_json_variants=1) as exact_json_duplicate_groups,
  count(*) filter(where distinct_json_variants>1) as coordinate_groups_with_metadata_variants,
  max(n) as max_occurrences
from coords where n>1;

-- Audit 4
with refs as (
  select p.id,p.name,r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
), checked as (
  select *,
    case
      when (ref->>'surah') ~ '^[0-9]+$' and (ref->>'ayah') ~ '^[0-9]+$'
      then exists(
        select 1 from public.ie_quran_verses q
        where q.surah_number=(ref->>'surah')::smallint
          and q.ayah_number=(ref->>'ayah')::smallint
      )
      else false
    end as verse_exists
  from refs
)
select
  count(*) as total_entries,
  count(*) filter(where verse_exists) as canonical_verse_matches,
  count(*) filter(where not verse_exists) as unresolved_or_malformed
from checked;

-- Audit 5
with refs as (
  select r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
)
select
  count(*) as total_entries,
  count(*) filter(where coalesce(ref->>'url','') <> 'https://quran.com/'||(ref->>'surah')||'/'||(ref->>'ayah')) as url_mismatches,
  count(*) filter(where coalesce(ref->>'local_reader','') <> '/quran?surah='||(ref->>'surah')||'&ayah='||(ref->>'ayah')) as local_reader_mismatches,
  count(*) filter(where coalesce(ref->>'label','') <> 'Qur''an '||(ref->>'surah')||':'||(ref->>'ayah')) as label_mismatches,
  count(*) filter(where coalesce(ref->>'verification_status','') <> 'pending_review'
    and coalesce(ref->>'entry_type','')='reference_index_only') as pending_status_exceptions
from refs;

-- Audit 6
select
  i.dataset_key,
  i.records_total,
  i.records_imported,
  i.records_skipped,
  i.content_hash,
  i.source_manifest->>'reference_count' as manifest_reference_count,
  (select count(*) from public.ie_prophets) as current_prophet_rows,
  (select sum(jsonb_array_length(metadata->'draft_reference_list'))
   from public.ie_prophets
   where jsonb_typeof(metadata->'draft_reference_list')='array') as declared_draft_reference_list_entries,
  (select sum(jsonb_array_length(quran_references)) from public.ie_prophets) as current_reference_entries,
  (select count(*) from public.ie_prophets where source_import_id=i.id) as linked_prophet_rows
from public.ie_source_imports i
where i.dataset_key='quran-prophets-reference-index-v1';

-- Audit 7
select
  metadata->>'editorial_status' as editorial_status,
  metadata->>'narrative_status' as narrative_status,
  metadata->>'verification_status' as verification_status,
  count(*) as prophet_rows
from public.ie_prophets
group by 1,2,3
order by 1,2,3;

-- Audit 8
with refs as (
  select p.id,p.name,r.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
), ref_counts as (
  select id,count(*) as raw_entries,
         count(distinct (ref->>'surah')||':'||(ref->>'ayah')) as distinct_coordinates
  from refs group by id
), coords as (
  select id,ref->>'surah' as surah,ref->>'ayah' as ayah,count(*) as n
  from refs group by id,ref->>'surah',ref->>'ayah'
), duplicate_counts as (
  select id,sum(n-1) as duplicate_surplus
  from coords where n>1 group by id
)
select p.name,
       coalesce(r.raw_entries,0) as raw_entries,
       coalesce(r.distinct_coordinates,0) as distinct_coordinates,
       coalesce(d.duplicate_surplus,0) as duplicate_surplus
from public.ie_prophets p
left join ref_counts r on r.id=p.id
left join duplicate_counts d on d.id=p.id
order by p.name;

-- Audit 9
select c.relname as table_name,c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind in ('r','p') and left(c.relname,3)='ie_'
order by c.relname;
