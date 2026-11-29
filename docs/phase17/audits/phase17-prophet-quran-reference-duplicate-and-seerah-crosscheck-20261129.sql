-- Phase 17: Prophet Qur'an-reference integrity and Seerah cross-check
-- Read-only audit. No DDL, DML, policy, grant, or RLS changes.
-- Schema inspected 2026-11-29: ie_prophets.quran_references is JSONB;
-- ie_seerah_events.source_refs is JSONB; ie_quran_verses uses
-- (surah_number, ayah_number) as the canonical verse coordinates.

-- 1. Prophet reference totals, canonical coverage, URL/reader consistency,
--    and duplicate coordinate groups.
with refs as (
  select
    p.id as prophet_id,
    p.name,
    r.value as ref,
    case when (r.value->>'surah') ~ '^[0-9]+$'
      then (r.value->>'surah')::integer end as surah_number,
    case when (r.value->>'ayah') ~ '^[0-9]+$'
      then (r.value->>'ayah')::integer end as ayah_number,
    r.value->>'url' as external_url,
    r.value->>'local_reader' as local_reader,
    r.value->>'entry_type' as entry_type,
    r.value->>'verification_status' as verification_status
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references) = 'array'
      then p.quran_references else '[]'::jsonb end
  ) as r(value)
),
checked as (
  select
    refs.*,
    v.surah_number is not null as canonical_verse_exists,
    refs.external_url = format(
      'https://quran.com/%s/%s', refs.surah_number, refs.ayah_number
    ) as external_url_matches,
    refs.local_reader = format(
      '/quran?surah=%s&ayah=%s', refs.surah_number, refs.ayah_number
    ) as local_reader_matches
  from refs
  left join public.ie_quran_verses v
    on v.surah_number = refs.surah_number
   and v.ayah_number = refs.ayah_number
),
dupes as (
  select prophet_id, surah_number, ayah_number,
         count(*) as copies,
         count(distinct ref) as distinct_json_objects
  from checked
  where surah_number is not null and ayah_number is not null
  group by prophet_id, surah_number, ayah_number
  having count(*) > 1
)
select
  (select count(*) from public.ie_prophets) as prophet_count,
  (select count(*) from refs) as total_reference_entries,
  (select count(*) from checked where canonical_verse_exists) as canonical_matches,
  (select count(*) from checked where not canonical_verse_exists) as unresolved_canonical_refs,
  (select count(*) from checked where external_url_matches is not true) as external_url_mismatches,
  (select count(*) from checked where local_reader_matches is not true) as local_reader_mismatches,
  (select count(*) from dupes) as duplicate_prophet_verse_groups,
  (select coalesce(sum(copies - 1), 0) from dupes) as duplicate_excess_entries,
  (select count(*) from dupes where distinct_json_objects = 1) as exact_duplicate_object_groups,
  (select count(*) from dupes where distinct_json_objects > 1) as metadata_variant_groups,
  (select count(*) from checked
    where entry_type = 'reference_index_only'
      and verification_status = 'pending_review') as explicitly_unreviewed_index_entries;

-- 2. Duplicate Prophet/verse coordinate detail. This deliberately does not
--    delete or collapse entries: metadata variants require editorial review.
with refs as (
  select
    p.id as prophet_id,
    p.name,
    r.value as ref,
    case when (r.value->>'surah') ~ '^[0-9]+$'
      then (r.value->>'surah')::integer end as surah_number,
    case when (r.value->>'ayah') ~ '^[0-9]+$'
      then (r.value->>'ayah')::integer end as ayah_number
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references) = 'array'
      then p.quran_references else '[]'::jsonb end
  ) as r(value)
)
select
  prophet_id,
  name,
  surah_number,
  ayah_number,
  count(*) as copies,
  count(distinct ref) as distinct_json_objects,
  array_agg(coalesce(ref->>'entry_type', 'primary_unspecified')
    order by coalesce(ref->>'entry_type', 'primary_unspecified')) as entry_types,
  array_agg(coalesce(ref->>'verification_status', 'unspecified')
    order by coalesce(ref->>'verification_status', 'unspecified')) as review_states
from refs
where surah_number is not null and ayah_number is not null
group by prophet_id, name, surah_number, ayah_number
having count(*) > 1
order by name, surah_number, ayah_number;

-- 3. Per-Prophet reference counts, preserving the distinction between
--    entries and distinct coordinates within each Prophet record.
with refs as (
  select
    p.id as prophet_id,
    p.name,
    case when (r.value->>'surah') ~ '^[0-9]+$'
      then (r.value->>'surah')::integer end as surah_number,
    case when (r.value->>'ayah') ~ '^[0-9]+$'
      then (r.value->>'ayah')::integer end as ayah_number
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references) = 'array'
      then p.quran_references else '[]'::jsonb end
  ) as r(value)
)
select
  prophet_id,
  name,
  count(*) as reference_entries,
  count(distinct (surah_number, ayah_number)) as distinct_verse_pairs
from refs
group by prophet_id, name
order by name;

-- 4. Verse coordinates referenced by more than one Prophet record.
--    Shared Qur'an verses are not treated as duplicates across entities.
with refs as (
  select
    p.id as prophet_id,
    p.name,
    case when (r.value->>'surah') ~ '^[0-9]+$'
      then (r.value->>'surah')::integer end as surah_number,
    case when (r.value->>'ayah') ~ '^[0-9]+$'
      then (r.value->>'ayah')::integer end as ayah_number
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references) = 'array'
      then p.quran_references else '[]'::jsonb end
  ) as r(value)
)
select
  surah_number,
  ayah_number,
  count(distinct prophet_id) as prophet_count,
  array_agg(distinct name order by name) as prophets
from refs
where surah_number is not null and ayah_number is not null
group by surah_number, ayah_number
having count(distinct prophet_id) > 1
order by surah_number, ayah_number;

-- 5. Seerah Qur'an-reference coordinate and local-reader integrity.
with refs as (
  select
    e.id as event_id,
    e.title,
    case when (r.value->>'surah') ~ '^[0-9]+$'
      then (r.value->>'surah')::integer end as surah_number,
    case when (r.value->>'ayah') ~ '^[0-9]+$'
      then (r.value->>'ayah')::integer end as ayah_number,
    r.value->>'url' as external_url,
    r.value->>'local_reader' as local_reader
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(e.source_refs) = 'array'
      then e.source_refs else '[]'::jsonb end
  ) as r(value)
  where r.value->>'kind' = 'quran'
)
select
  count(*) as quran_reference_entries,
  count(v.surah_number) as canonical_matches,
  count(*) - count(v.surah_number) as unresolved_references,
  count(*) filter (where refs.external_url <> format(
    'https://quran.com/%s/%s', refs.surah_number, refs.ayah_number
  )) as external_url_mismatches,
  count(*) filter (where refs.local_reader is not null
    and refs.local_reader <> format(
      '/quran?surah=%s&ayah=%s', refs.surah_number, refs.ayah_number
    )) as local_reader_mismatches,
  count(distinct event_id) as events_with_quran_refs
from refs
left join public.ie_quran_verses v
  on v.surah_number = refs.surah_number
 and v.ayah_number = refs.ayah_number;

-- 6. Prophet content/review/import coverage. This is coverage only,
--    not a claim of scholarly verification.
select
  count(*) as prophet_records,
  count(*) filter (where nullif(btrim(story), '') is not null) as populated_stories,
  count(*) filter (where jsonb_typeof(lessons) = 'array'
    and jsonb_array_length(lessons) > 0) as populated_lessons,
  count(*) filter (where metadata->>'verification_status' = 'not_scholarly_verified')
    as not_scholarly_verified,
  count(*) filter (where metadata->>'editorial_status' = 'pending_editorial_review')
    as pending_editorial_review,
  count(*) filter (where source_import_id is not null) as linked_imports,
  count(*) filter (where jsonb_typeof(quran_references) = 'array') as reference_arrays
from public.ie_prophets;

-- 7. Exact count of encyclopedia base tables with RLS enabled.
select
  count(*) as ie_table_count,
  count(*) filter (where c.relrowsecurity) as rls_enabled_count
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and c.relname like 'ie\_%' escape '\';
