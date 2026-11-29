-- Phase 17: Prophet and Seerah reference integrity
-- Read-only audit. No content, provenance, chronology, or editorial state is changed.

-- 1. Prophet reference coverage, duplicate grouping, canonical verse resolution, and reader paths
with refs as (
  select p.id as prophet_id, r.value as ref,
    case when coalesce(r.value->>'surah','') ~ '^[0-9]+$' then (r.value->>'surah')::int end as surah_no,
    case when coalesce(r.value->>'ayah','') ~ '^[0-9]+$' then (r.value->>'ayah')::int end as ayah_no
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) r(value)
), duplicate_groups as (
  select prophet_id, surah_no, ayah_no, count(*) as entries
  from refs
  where surah_no is not null and ayah_no is not null
  group by prophet_id, surah_no, ayah_no
  having count(*) > 1
)
select
  (select count(*) from public.ie_prophets) as prophet_rows,
  (select count(*) from refs) as reference_entries,
  (select count(distinct prophet_id || ':' || surah_no::text || ':' || ayah_no::text)
   from refs where surah_no is not null and ayah_no is not null) as unique_prophet_coordinates,
  (select count(*) from duplicate_groups) as duplicate_coordinate_groups,
  (select coalesce(sum(entries - 1), 0) from duplicate_groups) as excess_entries_in_duplicate_groups,
  (select count(*) from refs r
   left join public.ie_quran_verses v
     on v.surah_number = r.surah_no and v.ayah_number = r.ayah_no
   where r.surah_no is null or r.ayah_no is null
      or r.surah_no not between 1 and 114 or r.ayah_no < 1
      or v.surah_number is null) as malformed_or_unresolved_references,
  (select count(*) from refs
   where ref ? 'local_reader'
     and ref->>'local_reader' <> '/quran?surah=' || surah_no::text || '&ayah=' || ayah_no::text) as local_reader_mismatches,
  (select count(*) from refs
   where ref ? 'url' and coalesce(ref->>'url','') !~ '^https://') as non_https_urls;

-- 2. Seerah reference integrity: distinguish Qur'an coordinates from titled Tafsir links
with refs as (
  select e.id as event_id, r.value as ref,
    case when coalesce(r.value->>'surah','') ~ '^[0-9]+$' then (r.value->>'surah')::int end as surah_no,
    case when coalesce(r.value->>'ayah','') ~ '^[0-9]+$' then (r.value->>'ayah')::int end as ayah_no
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(e.source_refs)='array' then e.source_refs else '[]'::jsonb end
  ) r(value)
)
select
  (select count(*) from public.ie_seerah_events) as seerah_rows,
  count(*) as source_reference_entries,
  count(*) filter (where ref->>'kind'='quran') as quran_reference_entries,
  count(*) filter (where ref->>'kind'='tafsir') as tafsir_reference_entries,
  count(*) filter (where surah_no is not null and ayah_no is not null) as quran_coordinate_entries,
  count(*) filter (where (surah_no is null) <> (ayah_no is null)) as partial_quran_coordinates,
  count(*) filter (where surah_no is not null and (surah_no not between 1 and 114 or ayah_no < 1)) as out_of_range_coordinates,
  count(*) filter (where surah_no is not null and v.surah_number is null) as unresolved_canonical_verses,
  count(*) filter (where ref ? 'local_reader' and surah_no is not null
    and ref->>'local_reader' <> '/quran?surah=' || surah_no::text || '&ayah=' || ayah_no::text) as local_reader_mismatches,
  count(*) filter (where ref ? 'url' and coalesce(ref->>'url','') !~ '^https://') as non_https_urls,
  count(*) filter (where nullif(ref->>'url','') is not null
    and split_part(split_part(ref->>'url','/',3),':',1)='quran.com') as quran_com_urls
from refs r
left join public.ie_quran_verses v
  on v.surah_number = r.surah_no and v.ayah_number = r.ayah_no;

-- 3. Seerah descriptions, chronology fields, import links, and review state
select
  count(*) as event_rows,
  count(*) filter (where nullif(btrim(description),'') is not null) as descriptions_present,
  count(*) filter (where nullif(btrim(event_date),'') is not null) as event_dates_present,
  count(*) filter (where nullif(btrim(hijri_date),'') is not null) as hijri_dates_present,
  count(*) filter (where source_import_id is not null) as source_import_linked,
  count(*) filter (where jsonb_typeof(source_refs)='array') as source_refs_arrays,
  count(*) filter (where metadata->>'editorial_status'='needs_editorial_review') as needs_editorial_review,
  count(*) filter (where metadata->>'description_status'='quran_based_draft') as quran_based_drafts,
  count(*) filter (where metadata->>'chronology_status'='not_provided') as chronology_not_provided,
  count(*) filter (where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified
from public.ie_seerah_events;

-- 4. Prophet narrative and editorial state
select
  count(*) as prophet_rows,
  count(*) filter (where nullif(btrim(story),'') is not null) as stories_present,
  count(*) filter (where jsonb_typeof(lessons)='array' and jsonb_array_length(lessons)>0) as lessons_nonempty,
  count(*) filter (where source_import_id is not null) as source_import_linked,
  count(*) filter (where jsonb_typeof(quran_references)='array') as quran_reference_arrays,
  count(*) filter (where metadata->>'editorial_status'='pending_editorial_review') as pending_editorial_review,
  count(*) filter (where metadata->>'narrative_status'='brief_draft') as brief_drafts,
  count(*) filter (where metadata->>'narrative_status'='not_provided') as narrative_not_provided,
  count(*) filter (where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified
from public.ie_prophets;

-- 5. Seerah reference-kind inventory
select
  coalesce(r.value->>'kind','(missing)') as reference_kind,
  count(*) as reference_count,
  count(*) filter (where r.value ? 'surah' and r.value ? 'ayah') as has_quran_coordinates,
  count(*) filter (where nullif(r.value->>'url','') is not null) as has_external_url
from public.ie_seerah_events e
cross join lateral jsonb_array_elements(
  case when jsonb_typeof(e.source_refs)='array' then e.source_refs else '[]'::jsonb end
) r(value)
group by coalesce(r.value->>'kind','(missing)')
order by reference_kind;

-- 6. Encyclopedia table RLS posture
select
  count(*) as ie_base_tables,
  count(*) filter (where c.relrowsecurity) as rls_enabled,
  count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and left(c.relname,3)='ie_' and c.relkind='r';
