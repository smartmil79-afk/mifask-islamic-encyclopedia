-- Phase 17: Seerah source-import lineage and Qur'an reader-reference integrity
-- Run date: 2026-12-02 16:11 Africa/Lagos
-- Project: honsqapwikfghoubwhcf
-- Read-only audit. Schema was inspected with Supabase verbose table metadata first.
-- No DDL, DML, grants, policies, or RLS changes are included.

-- 1. Resolve every Seerah event's import ID to its exact import record.
select
  e.id,
  e.title,
  e.source_import_id,
  i.dataset_key,
  i.import_version,
  i.status as import_status,
  i.records_total,
  i.records_imported
from public.ie_seerah_events e
left join public.ie_source_imports i on i.id = e.source_import_id
order by e.id;

-- 2. Verify every Seerah Qur'an coordinate against the local canonical verse table,
-- and verify both external Quran.com URL and local reader route.
with refs as (
  select
    e.id as event_id,
    e.title,
    r,
    case when (r->>'surah') ~ '^[0-9]{1,3}$'
      then (r->>'surah')::integer end as surah_number,
    case when (r->>'ayah') ~ '^[0-9]{1,3}$'
      then (r->>'ayah')::integer end as ayah_number
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(e.source_refs) r
  where jsonb_typeof(e.source_refs) = 'array'
    and r->>'kind' = 'quran'
)
select
  count(*) as quran_reference_count,
  count(*) filter (where surah_number between 1 and 114 and ayah_number > 0) as numeric_coordinate_count,
  count(*) filter (
    where exists (
      select 1
      from public.ie_quran_verses q
      where q.surah_number = refs.surah_number
        and q.ayah_number = refs.ayah_number
    )
  ) as resolved_local_verses,
  count(*) filter (
    where r->>'url' = concat('https://quran.com/', surah_number, '/', ayah_number)
  ) as canonical_url_matches,
  count(*) filter (
    where r->>'local_reader' = concat('/quran?surah=', surah_number, '&ayah=', ayah_number)
  ) as local_reader_matches
from refs;

-- 3. Classify Seerah references and check HTTPS URL presence.
select
  r->>'kind' as reference_kind,
  count(*) as reference_count,
  count(*) filter (where coalesce(r->>'url', '') !~ '^https://') as non_https_or_missing_urls
from public.ie_seerah_events e
cross join lateral jsonb_array_elements(e.source_refs) r
group by r->>'kind'
order by r->>'kind';

-- 4. Confirm all Seerah entries remain drafts/review and unverified.
select
  count(*) as events,
  count(*) filter (where metadata->>'editorial_status' = 'needs_editorial_review') as needs_editorial_review,
  count(*) filter (where metadata->>'verification_status' = 'not_scholarly_verified') as not_scholarly_verified,
  count(*) filter (where metadata->>'narrative_status' = 'not_provided') as narrative_not_provided,
  count(*) filter (where metadata->>'chronology_status' = 'not_provided') as chronology_not_provided
from public.ie_seerah_events;

-- 5. Inspect the only matching Seerah import record and its manifest.
select
  id,
  source_name,
  dataset_key,
  import_version,
  status,
  records_total,
  records_imported,
  records_skipped,
  content_hash,
  source_manifest
from public.ie_source_imports
where dataset_key ilike '%seerah%'
   or source_name ilike '%seerah%'
order by created_at;

-- 6. Validate Prophet Qur'an reference coordinates against local canonical verses.
with refs as (
  select
    p.id as prophet_id,
    r,
    case when (r->>'surah') ~ '^[0-9]{1,3}$'
      then (r->>'surah')::integer end as surah_number,
    case when (r->>'ayah') ~ '^[0-9]{1,3}$'
      then (r->>'ayah')::integer end as ayah_number
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references) r
  where jsonb_typeof(p.quran_references) = 'array'
)
select
  count(*) as reference_objects,
  count(*) filter (where surah_number between 1 and 114 and ayah_number > 0) as numeric_coordinates,
  count(*) filter (
    where exists (
      select 1
      from public.ie_quran_verses q
      where q.surah_number = refs.surah_number
        and q.ayah_number = refs.ayah_number
    )
  ) as resolved_local_verses
from refs;

-- 7. Confirm Seerah source_refs shape and source-import-link coverage.
select
  jsonb_typeof(source_refs) as source_refs_type,
  count(*) as event_count,
  count(*) filter (where source_import_id is null) as missing_import_links,
  count(*) filter (where source_refs = '{}'::jsonb or source_refs = '[]'::jsonb) as empty_reference_values
from public.ie_seerah_events
group by jsonb_typeof(source_refs);

-- 8. Recheck RLS across all public IE tables without changing policies.
select
  count(*) as public_ie_tables,
  count(*) filter (where c.relrowsecurity) as rls_enabled,
  count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and c.relname like 'ie\\_%' escape '\\';
