-- Phase 17: Seerah source-import provenance and reference-manifest reconciliation
-- Read-only audit. No content, provenance, dates, policies, or permissions are modified.
-- Run each SELECT independently against the production Supabase project.

-- 1. Confirm the live Seerah table shape before interpreting JSONB fields.
select column_name, data_type, udt_name, is_nullable
from information_schema.columns
where table_schema='public' and table_name='ie_seerah_events'
order by ordinal_position;

-- 2. Count event coverage, source-import lineage, date fields, and review-state exceptions.
select
  count(*) as events,
  count(*) filter (where source_import_id is null) as missing_import_links,
  count(*) filter (where nullif(btrim(description),'') is null) as description_gaps,
  count(*) filter (where event_date is not null) as dated_events,
  count(*) filter (where hijri_date is not null) as hijri_dated_events,
  count(*) filter (
    where metadata->>'verification_status' <> 'not_scholarly_verified'
       or metadata->>'editorial_status' <> 'needs_editorial_review'
  ) as status_exceptions
from public.ie_seerah_events;

-- 3. Reconcile every event to its exact linked import, if one exists.
select
  e.id, e.title, e.source_import_id,
  i.dataset_key, i.import_version, i.status as import_status,
  i.records_total, i.records_imported, i.records_skipped,
  i.source_manifest->>'reference_count' as manifest_reference_count,
  jsonb_array_length(coalesce(i.source_manifest->'external_sources','[]'::jsonb)) as manifest_external_source_count
from public.ie_seerah_events e
left join public.ie_source_imports i on i.id=e.source_import_id
order by e.id;

-- 4. Inspect the complete manifest for the only Seerah reference-index import.
select
  i.id, i.dataset_key, i.import_version, i.status,
  i.records_total, i.records_imported, i.records_skipped,
  i.source_manifest
from public.ie_source_imports i
where i.dataset_key='seerah-quran-reference-index-v1';

-- 5. Count source-reference kinds without treating Tafsir pages as Qur'an verses.
with refs as (
  select e.id, jsonb_array_elements(e.source_refs) as r
  from public.ie_seerah_events e
  where jsonb_typeof(e.source_refs)='array'
)
select r->>'kind' as reference_kind, count(*) as reference_count, count(distinct id) as event_count
from refs
group by r->>'kind'
order by r->>'kind';

-- 6. Resolve all Qur'an-kind references against canonical local verse coordinates.
with refs as (
  select e.id, r
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(e.source_refs)='array' then e.source_refs else '[]'::jsonb end
  ) r
  where r->>'kind'='quran'
),
parsed as (
  select
    id, r,
    case when coalesce(r->>'surah','') ~ '^[0-9]+$' then (r->>'surah')::integer end as surah_no,
    case when coalesce(r->>'ayah','') ~ '^[0-9]+$' then (r->>'ayah')::integer end as ayah_no
  from refs
)
select
  count(*) as quran_refs,
  count(*) filter (where surah_no is null or ayah_no is null) as malformed_coordinates,
  count(*) filter (
    where surah_no is not null and ayah_no is not null
      and not exists (
        select 1 from public.ie_quran_verses v
        where v.surah_number=surah_no and v.ayah_number=ayah_no
      )
  ) as unresolved_local_verses
from parsed;

-- 7. Verify that each Qur'an reference's local reader path matches its coordinates.
with refs as (
  select e.id, r
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(e.source_refs)='array' then e.source_refs else '[]'::jsonb end
  ) r
  where r->>'kind'='quran'
),
parsed as (
  select
    id, r,
    case when coalesce(r->>'surah','') ~ '^[0-9]+$' then (r->>'surah')::integer end as surah_no,
    case when coalesce(r->>'ayah','') ~ '^[0-9]+$' then (r->>'ayah')::integer end as ayah_no
  from refs
)
select
  count(*) as quran_refs,
  count(*) filter (
    where r->>'local_reader' is distinct from
      ('/quran?surah=' || surah_no::text || '&ayah=' || ayah_no::text)
  ) as local_reader_mismatches
from parsed;

-- 8. Identify Tafsir references stored on events but absent from the historical import manifest.
with tafsir as (
  select e.id, e.title, r->>'url' as url, r->>'title' as reference_title
  from public.ie_seerah_events e
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(e.source_refs)='array' then e.source_refs else '[]'::jsonb end
  ) r
  where r->>'kind'='tafsir'
),
manifest_urls as (
  select distinct x->>'url' as url
  from public.ie_source_imports i
  cross join lateral jsonb_array_elements(
    case when jsonb_typeof(i.source_manifest->'external_sources')='array'
      then i.source_manifest->'external_sources' else '[]'::jsonb end
  ) x
  where i.dataset_key='seerah-quran-reference-index-v1'
)
select t.id, t.title, t.url, t.reference_title
from tafsir t
where not exists (select 1 from manifest_urls m where m.url=t.url)
order by t.id;

-- 9. Verify RLS remains enabled across all public IE tables.
select
  count(*) filter (where c.relrowsecurity) as rls_enabled_ie_tables,
  count(*) filter (where not c.relrowsecurity) as rls_disabled_ie_tables,
  count(*) as total_ie_tables
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie\_%' escape '\';
