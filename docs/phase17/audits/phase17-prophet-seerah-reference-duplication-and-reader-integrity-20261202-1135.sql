-- Phase 17 read-only audit: Prophet reference integrity and Seerah reader/provenance checks.
-- Schema was inspected first. quran_references and source_refs are JSONB arrays.
-- This audit intentionally preserves duplicate payloads and metadata variants.

with prophet_rows as (
  select p.id, p.name, p.quran_references, p.metadata
  from public.ie_prophets p
),
refs as (
  select p.id as prophet_id, p.name, e.value as payload,
         case when (e.value->>'surah') ~ '^[0-9]+$' then (e.value->>'surah')::integer end as surah_no,
         case when (e.value->>'ayah') ~ '^[0-9]+$' then (e.value->>'ayah')::integer end as ayah_no,
         e.value->>'label' as label,
         e.value->>'url' as url,
         e.value->>'local_reader' as local_reader,
         e.value->>'entry_type' as entry_type,
         e.value->>'verification_status' as ref_status
  from prophet_rows p
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(p.quran_references)='array' then p.quran_references else '[]'::jsonb end
  ) e(value)
),
prophet_ref_audit as (
  select count(*) as raw_reference_objects,
    count(distinct (prophet_id,surah_no,ayah_no)) as distinct_prophet_verse_groups,
    count(*) filter(where surah_no is null or ayah_no is null) as malformed_coordinates,
    count(*) filter(where v.surah_number is null) as unresolved_canonical_verses,
    count(*) filter(where local_reader is distinct from ('/quran?surah='||surah_no||'&ayah='||ayah_no)) as local_reader_mismatches,
    count(*) filter(where label is distinct from ('Qur''an '||surah_no||':'||ayah_no)) as label_mismatches,
    count(*) filter(where url is distinct from ('https://quran.com/'||surah_no||'/'||ayah_no)) as quran_url_mismatches,
    count(*) filter(where entry_type='reference_index_only') as explicitly_supplemental_pending,
    count(*) filter(where entry_type is null) as entries_without_entry_type,
    count(*) filter(where ref_status='pending_review') as references_marked_pending
  from refs r
  left join public.ie_quran_verses v
    on v.surah_number=r.surah_no and v.ayah_number=r.ayah_no
),
exact_duplicates as (
  select count(*) as duplicate_payload_groups, coalesce(sum(n-1),0) as exact_duplicate_excess
  from (
    select prophet_id,payload,count(*) n
    from refs
    group by prophet_id,payload
    having count(*)>1
  ) d
),
coordinate_repeats as (
  select count(*) as repeated_coordinate_groups,
    coalesce(sum(n-1),0) as repeated_coordinate_excess,
    count(*) filter(where payload_variants=1) as exact_duplicate_only_coordinate_groups,
    count(*) filter(where payload_variants>1) as metadata_variant_coordinate_groups
  from (
    select prophet_id,surah_no,ayah_no,count(*) n,count(distinct payload) payload_variants
    from refs
    group by prophet_id,surah_no,ayah_no
    having count(*)>1
  ) d
),
drafts as (
  select count(*) as draft_labels,
    count(*) filter(where btrim(value)='') as blank_draft_labels
  from prophet_rows p
  cross join lateral jsonb_array_elements_text(
    case when jsonb_typeof(p.metadata->'draft_reference_list')='array'
      then p.metadata->'draft_reference_list' else '[]'::jsonb end
  ) d(value)
),
seerah_refs as (
  select s.id,s.source_import_id,s.metadata,e.value as payload,e.value->>'kind' as kind,
    case when (e.value->>'surah') ~ '^[0-9]+$' then (e.value->>'surah')::integer end as surah_no,
    case when (e.value->>'ayah') ~ '^[0-9]+$' then (e.value->>'ayah')::integer end as ayah_no,
    e.value->>'local_reader' as local_reader,
    e.value->>'url' as url
  from public.ie_seerah_events s
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(s.source_refs)='array' then s.source_refs else '[]'::jsonb end
  ) e(value)
),
seerah_reference_audit as (
  select (select count(*) from public.ie_seerah_events) as events,
    (select count(*) from public.ie_seerah_events where source_import_id is null) as missing_import_links,
    count(*) as reference_objects,
    count(*) filter(where kind='quran') as quran_refs,
    count(*) filter(where kind='tafsir') as tafsir_refs,
    count(*) filter(where kind is null) as refs_without_kind,
    count(*) filter(where kind='quran' and v.surah_number is null) as unresolved_quran_refs,
    count(*) filter(where kind='quran' and local_reader is distinct from ('/quran?surah='||surah_no||'&ayah='||ayah_no)) as quran_reader_path_mismatches,
    count(*) filter(where kind='quran' and url is distinct from ('https://quran.com/'||surah_no||'/'||ayah_no)) as quran_url_mismatches
  from seerah_refs r
  left join public.ie_quran_verses v
    on v.surah_number=r.surah_no and v.ayah_number=r.ayah_no
),
seerah_content_status as (
  select count(*) as events,
    count(*) filter(where nullif(btrim(description),'') is not null) as events_with_description,
    count(*) filter(where metadata->>'editorial_status'='needs_editorial_review') as needs_editorial_review,
    count(*) filter(where metadata->>'verification_status'='not_scholarly_verified') as not_scholarly_verified
  from public.ie_seerah_events
),
prophet_content_status as (
  select count(*) as prophets,
    count(*) filter(where nullif(btrim(story),'') is not null) as prophets_with_story,
    count(*) filter(where jsonb_typeof(lessons)='array' and jsonb_array_length(lessons)>0) as prophets_with_lessons,
    count(*) filter(where metadata->>'verification_status'='not_scholarly_verified') as prophets_unverified
  from public.ie_prophets
)
select jsonb_build_object(
  'prophet_reference_audit',(select to_jsonb(x) from prophet_ref_audit x),
  'exact_duplicate_audit',(select to_jsonb(x) from exact_duplicates x),
  'coordinate_repeat_audit',(select to_jsonb(x) from coordinate_repeats x),
  'draft_list_audit',(select to_jsonb(x) from drafts x),
  'seerah_reference_audit',(select to_jsonb(x) from seerah_reference_audit x),
  'seerah_content_status',(select to_jsonb(x) from seerah_content_status x),
  'prophet_content_status',(select to_jsonb(x) from prophet_content_status x)
) as phase17_prophet_seerah_audit;

-- Separate RLS posture check; this statement is read-only.
select count(*) as ie_tables,
       count(*) filter(where c.relrowsecurity) as rls_enabled,
       count(*) filter(where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';
