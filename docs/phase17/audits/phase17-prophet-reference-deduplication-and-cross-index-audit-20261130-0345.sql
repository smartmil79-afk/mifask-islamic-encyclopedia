with prophets as (
  select id, name, story, lessons, metadata, source_import_id, quran_references,
         jsonb_typeof(quran_references) as refs_type,
         case when jsonb_typeof(quran_references)='array'
              then jsonb_array_length(quran_references) else 0 end as refs_count
  from public.ie_prophets
),
refs as (
  select p.id as prophet_id, p.name as prophet_name, x.value as ref, x.ordinality
  from prophets p
  cross join lateral jsonb_array_elements(
    case when p.refs_type='array' then p.quran_references else '[]'::jsonb end
  ) with ordinality as x(value, ordinality)
),
normalized as (
  select prophet_id, prophet_name, ordinality, ref,
    case when coalesce(ref->>'surah','') ~ '^[0-9]+$' then (ref->>'surah')::int end as surah,
    case when coalesce(ref->>'ayah','') ~ '^[0-9]+$' then (ref->>'ayah')::int end as ayah
  from refs
),
checked as (
  select n.*,
    exists (
      select 1 from public.ie_quran_verses v
      where v.surah_number=n.surah and v.ayah_number=n.ayah
    ) as canonical_match,
    (ref->>'url' = 'https://quran.com/'||surah||'/'||ayah) as url_match,
    (ref->>'label' = 'Qur''an '||surah||':'||ayah) as label_match,
    (ref->>'local_reader' = '/quran?surah='||surah||'&ayah='||ayah) as local_reader_match
  from normalized n
)
select
  (select count(*) from prophets) as prophet_rows,
  (select count(*) from prophets where refs_type <> 'array') as non_array_reference_rows,
  (select coalesce(sum(refs_count),0) from prophets) as raw_reference_entries,
  (select count(*) from checked) as expanded_reference_entries,
  (select count(*) from checked where surah is null or ayah is null or surah not between 1 and 114 or ayah < 1) as malformed_coordinates,
  (select count(*) from checked where not canonical_match) as unresolved_canonical_verses,
  (select count(*) from checked where not coalesce(url_match,false)) as url_mismatches,
  (select count(*) from checked where not coalesce(label_match,false)) as label_mismatches,
  (select count(*) from checked where not coalesce(local_reader_match,false)) as local_reader_mismatches,
  (select count(*) from checked where coalesce(ref->>'url','') !~ '^https://') as non_https_urls,
  (select count(*) from checked where ref->>'entry_type'='reference_index_only') as reference_index_only_entries,
  (select count(*) from checked where ref->>'entry_type' is null) as untyped_entries,
  (select count(*) from prophets where nullif(btrim(story),'') is not null) as stories_present,
  (select count(*) from prophets where jsonb_typeof(lessons)='array') as lessons_are_arrays,
  (select count(*) from prophets where source_import_id is not null) as rows_with_historical_import_links,
  (select count(*) from prophets where metadata->>'editorial_status'='pending_editorial_review') as pending_editorial_review,
  (select count(*) from prophets where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified,
  (select count(*) from prophets where metadata->>'review_required'='true') as review_required;

with refs as (
  select p.id as prophet_id, p.name as prophet_name, x.value as ref,
         case when coalesce(x.value->>'surah','') ~ '^[0-9]+$' then (x.value->>'surah')::int end as surah,
         case when coalesce(x.value->>'ayah','') ~ '^[0-9]+$' then (x.value->>'ayah')::int end as ayah
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) x(value)
),
coordinate_groups as (
  select prophet_id,surah,ayah,count(*) as n,
         count(*) filter (where ref->>'entry_type'='reference_index_only') as index_only_n,
         count(*) filter (where ref->>'entry_type' is null) as untyped_n
  from refs
  where surah is not null and ayah is not null
  group by prophet_id,surah,ayah
),
exact_groups as (
  select prophet_id,ref,count(*) as n
  from refs
  group by prophet_id,ref
  having count(*)>1
)
select
  (select count(*) from coordinate_groups) as unique_prophet_coordinate_pairs,
  (select count(*) from coordinate_groups where n>1) as duplicate_coordinate_groups,
  (select coalesce(sum(n-1),0) from coordinate_groups where n>1) as duplicate_coordinate_surplus_entries,
  (select count(*) from coordinate_groups where n=2) as coordinate_groups_with_two_entries,
  (select count(*) from coordinate_groups where n=3) as coordinate_groups_with_three_entries,
  (select coalesce(max(n),0) from coordinate_groups) as max_entries_per_coordinate,
  (select count(*) from coordinate_groups where n>1 and untyped_n=1) as duplicate_groups_with_one_untyped_base,
  (select count(*) from coordinate_groups where n>1 and untyped_n=0) as duplicate_groups_without_untyped_base,
  (select count(*) from exact_groups) as exact_json_duplicate_groups,
  (select coalesce(sum(n-1),0) from exact_groups) as exact_json_duplicate_surplus_entries;

with refs as (
  select p.id as prophet_id, p.name as prophet_name, x.value as ref,
         case when coalesce(x.value->>'surah','') ~ '^[0-9]+$' then (x.value->>'surah')::int end as surah,
         case when coalesce(x.value->>'ayah','') ~ '^[0-9]+$' then (x.value->>'ayah')::int end as ayah
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) x(value)
)
select r.surah, r.ayah,
       string_agg(distinct r.prophet_name, ', ' order by r.prophet_name) as indexed_prophets,
       count(*) as raw_reference_entries,
       count(distinct r.prophet_id) as distinct_prophets,
       count(*) filter (where r.ref->>'entry_type'='reference_index_only') as reference_index_only_entries,
       v.translations->'en'->>'text' as local_english_translation,
       v.translations->'en'->>'edition' as translation_edition,
       v.translations->'en'->>'version' as translation_version
from refs r
join public.ie_quran_verses v
  on v.surah_number=r.surah and v.ayah_number=r.ayah
group by r.surah,r.ayah,v.translations
having count(distinct r.prophet_id)>1
order by r.surah,r.ayah;

select
  (select count(*) from public.ie_prophets) as prophet_rows,
  (select count(*) from public.ie_prophets where nullif(btrim(story),'') is not null) as nonempty_stories,
  (select count(*) from public.ie_prophets where jsonb_typeof(lessons)='array') as lesson_arrays,
  (select count(*) from public.ie_prophets where source_import_id is not null) as source_import_links,
  (select count(*) from public.ie_prophets where metadata->>'editorial_status'='pending_editorial_review') as pending_editorial_review,
  (select count(*) from public.ie_prophets where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified,
  (select count(*) from public.ie_prophets where metadata->>'review_required'='true') as review_required;