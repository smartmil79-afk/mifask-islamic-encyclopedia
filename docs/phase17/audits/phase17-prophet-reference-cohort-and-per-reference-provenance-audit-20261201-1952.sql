-- Phase 17: Prophet reference cohort and per-reference provenance audit
-- Read-only SELECT statements. No content, revisions, permissions, or schema are changed.
-- Supabase project: honsqapwikfghoubwhcf

-- 1. Confirm the exact schema used by this audit.
select table_name, column_name, data_type, udt_name, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name in ('ie_source_imports', 'ie_prophets')
order by table_name, ordinal_position;

-- 2. Reconcile the Prophet import manifest.
select id, source_name, source_site, source_path, dataset_key, import_version,
       status, records_total, records_imported, records_skipped, content_hash,
       source_manifest
from public.ie_source_imports
where dataset_key = 'quran-prophets-reference-index-v1'
order by created_at;

-- 3. Compare reference object shapes by array position.
with refs as (
  select p.id, e.ordinality, e.value as ref,
         (select string_agg(k, ',' order by k)
          from jsonb_object_keys(e.value) k) as key_signature
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references)
    with ordinality as e(value, ordinality)
)
select case when ordinality = 1 then 'first_position' else 'later_position' end as cohort,
       key_signature,
       count(*) as records,
       count(*) filter (where ref->>'entry_type' = 'reference_index_only') as reference_index_only,
       count(*) filter (where ref->>'verification_status' = 'pending_review') as pending_review
from refs
group by 1, 2
order by 1, 2;

-- 4. Check independent provenance/review fields on later-position references.
with refs as (
  select e.value as ref
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references)
    with ordinality as e(value, ordinality)
  where e.ordinality > 1
)
select count(*) as supplemental_records,
       count(*) filter (where not (ref ? 'source_revision')) as missing_source_revision,
       count(*) filter (where not (ref ? 'source_import_id')) as missing_source_import_id,
       count(*) filter (where not (ref ? 'edition')) as missing_edition,
       count(*) filter (where not (ref ? 'reviewed_by')) as missing_reviewed_by,
       count(*) filter (where not (ref ? 'reviewed_at')) as missing_reviewed_at,
       count(*) filter (where not (ref ? 'source_dataset')) as missing_source_dataset,
       count(*) filter (where not (ref ? 'source_url')) as missing_source_url_field,
       count(*) filter (where ref ? 'url') as has_canonical_quran_url
from refs;

-- 5. Revalidate all stored coordinates, Quran.com URLs, labels and local reader paths.
with refs as (
  select p.id, e.ordinality, e.value as ref,
         case when (e.value->>'surah') ~ '^[0-9]+$'
              then (e.value->>'surah')::integer end as surah_num,
         case when (e.value->>'ayah') ~ '^[0-9]+$'
              then (e.value->>'ayah')::integer end as ayah_num
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references)
    with ordinality as e(value, ordinality)
)
select count(*) as total_references,
       count(q.surah_number) as canonical_verse_matches,
       count(*) filter (where q.surah_number is null) as unresolved_canonical_verses,
       count(*) filter (
         where ref->>'url' <> 'https://quran.com/' || surah_num::text || '/' || ayah_num::text
       ) as external_url_mismatches,
       count(*) filter (
         where ref->>'local_reader' <> '/quran?surah=' || surah_num::text || '&ayah=' || ayah_num::text
       ) as local_reader_mismatches,
       count(*) filter (
         where ref->>'label' <> 'Qur''an ' || surah_num::text || ':' || ayah_num::text
       ) as label_mismatches
from refs
left join public.ie_quran_verses q
  on q.surah_number = refs.surah_num
 and q.ayah_number = refs.ayah_num;

-- 6. Measure overlap with the row-level draft_reference_list without treating it as a full inventory.
with refs as (
  select p.id, e.ordinality, e.value as ref,
         p.metadata->'draft_reference_list' as draft_list
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references)
    with ordinality as e(value, ordinality)
)
select count(*) as total_references,
       count(*) filter (where ordinality = 1) as first_position_references,
       count(*) filter (where ordinality > 1) as later_position_references,
       count(*) filter (where exists (
         select 1
         from jsonb_array_elements_text(coalesce(draft_list, '[]'::jsonb)) d(value)
         where replace(d.value, chr(8217), chr(39)) = ref->>'label'
       )) as references_listed_in_draft_metadata,
       count(*) filter (where ordinality = 1 and exists (
         select 1
         from jsonb_array_elements_text(coalesce(draft_list, '[]'::jsonb)) d(value)
         where replace(d.value, chr(8217), chr(39)) = ref->>'label'
       )) as first_position_listed_in_draft_metadata
from refs;

-- 7. Confirm current RLS coverage for public IE tables.
select count(*) as ie_public_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and left(c.relname, 3) = 'ie_';
