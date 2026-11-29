-- Phase 17: source-import ledger and foreign-key reconciliation
-- Read-only audit. No data, schema, grants, policies, or RLS changes.

-- 1. Manifest completeness by dataset. Missing hashes are reported, never inferred.
select
  dataset_key,
  count(*) as manifest_count,
  count(*) filter (where status = 'completed') as completed_count,
  count(*) filter (where status = 'failed') as failed_count,
  sum(records_total) as records_total_sum,
  sum(records_imported) as records_imported_sum,
  sum(records_skipped) as records_skipped_sum,
  count(*) filter (where content_hash is null) as null_content_hash_count,
  count(*) filter (where nullif(btrim(source_site), '') is null) as missing_source_site_count,
  count(*) filter (where nullif(btrim(source_path), '') is null) as missing_source_path_count,
  count(*) filter (where nullif(btrim(import_version), '') is null) as missing_version_count,
  count(*) filter (where jsonb_typeof(source_manifest) <> 'object') as non_object_manifest_count,
  count(*) filter (where nullif(btrim(source_manifest ->> 'source_hash'), '') is null) as missing_manifest_source_hash_count
from public.ie_source_imports
group by dataset_key
order by dataset_key;

-- 2. Null and dangling source_import_id counts across the ten content tables.
with link_counts as (
  select 'ie_quran_surahs'::text as table_name, count(*) as total_rows,
         count(*) filter (where s.source_import_id is null) as null_links,
         count(*) filter (where s.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = s.source_import_id
         )) as dangling_links
  from public.ie_quran_surahs s
  union all
  select 'ie_quran_verses', count(*),
         count(*) filter (where v.source_import_id is null),
         count(*) filter (where v.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = v.source_import_id
         ))
  from public.ie_quran_verses v
  union all
  select 'ie_hadith_collections', count(*),
         count(*) filter (where c.source_import_id is null),
         count(*) filter (where c.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = c.source_import_id
         ))
  from public.ie_hadith_collections c
  union all
  select 'ie_hadith_books', count(*),
         count(*) filter (where b.source_import_id is null),
         count(*) filter (where b.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = b.source_import_id
         ))
  from public.ie_hadith_books b
  union all
  select 'ie_hadiths', count(*),
         count(*) filter (where h.source_import_id is null),
         count(*) filter (where h.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = h.source_import_id
         ))
  from public.ie_hadiths h
  union all
  select 'ie_prophets', count(*),
         count(*) filter (where p.source_import_id is null),
         count(*) filter (where p.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = p.source_import_id
         ))
  from public.ie_prophets p
  union all
  select 'ie_duas', count(*),
         count(*) filter (where d.source_import_id is null),
         count(*) filter (where d.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = d.source_import_id
         ))
  from public.ie_duas d
  union all
  select 'ie_seerah_events', count(*),
         count(*) filter (where e.source_import_id is null),
         count(*) filter (where e.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = e.source_import_id
         ))
  from public.ie_seerah_events e
  union all
  select 'ie_adhkar', count(*),
         count(*) filter (where a.source_import_id is null),
         count(*) filter (where a.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = a.source_import_id
         ))
  from public.ie_adhkar a
  union all
  select 'ie_names_of_allah', count(*),
         count(*) filter (where n.source_import_id is null),
         count(*) filter (where n.source_import_id is not null and not exists (
           select 1 from public.ie_source_imports i where i.id = n.source_import_id
         ))
  from public.ie_names_of_allah n
)
select table_name, total_rows, null_links, dangling_links
from link_counts
order by table_name;

-- 3. Per-manifest linked row counts. Manifest record totals describe each dataset's
-- imported records; parent collection and Surah metadata rows are shown separately.
select
  i.id,
  i.dataset_key,
  i.import_version,
  i.status,
  i.records_total,
  i.records_imported,
  i.records_skipped,
  i.content_hash,
  (select count(*) from public.ie_quran_verses v where v.source_import_id = i.id) as quran_verse_rows,
  (select count(*) from public.ie_quran_surahs s where s.source_import_id = i.id) as quran_surah_rows,
  (select count(*) from public.ie_hadiths h where h.source_import_id = i.id) as hadith_rows,
  (select count(*) from public.ie_hadith_collections c where c.source_import_id = i.id) as hadith_collection_rows,
  (select count(*) from public.ie_prophets p where p.source_import_id = i.id) as prophet_rows,
  (select count(*) from public.ie_duas d where d.source_import_id = i.id) as dua_rows,
  (select count(*) from public.ie_seerah_events e where e.source_import_id = i.id) as seerah_rows,
  (select count(*) from public.ie_adhkar a where a.source_import_id = i.id) as adhkar_rows,
  (select count(*) from public.ie_names_of_allah n where n.source_import_id = i.id) as names_of_allah_rows
from public.ie_source_imports i
order by i.dataset_key, i.created_at, i.id;

-- 4. QuranEnc batch reconciliation. The failed zero-row attempt is kept distinct
-- from the 12 completed batches; this does not synthesize historical file hashes.
select
  count(*) as quranenc_manifest_count,
  count(*) filter (where status = 'completed') as completed_batch_count,
  count(*) filter (where status = 'failed') as failed_attempt_count,
  sum(records_total) filter (where status = 'completed') as completed_records_total,
  sum(records_imported) filter (where status = 'completed') as completed_records_imported,
  sum(records_skipped) filter (where status = 'completed') as completed_records_skipped,
  sum(records_imported) filter (where status = 'failed') as failed_attempt_imported
from public.ie_source_imports
where dataset_key = 'quran-english-saheeh';

-- 5. Encyclopedia-table RLS status.
select
  count(*) as ie_base_tables,
  count(*) filter (where c.relrowsecurity) as rls_enabled_tables,
  count(*) filter (where not c.relrowsecurity) as rls_disabled_tables
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and left(c.relname, 3) = 'ie_';


-- 6. QuranEnc completed batch ranges must partition Surahs 1 through 114 exactly once.
with batch_ranges as (
  select id,
         (source_manifest->'batch'->>'start')::integer as start_surah,
         (source_manifest->'batch'->>'end')::integer as end_surah
  from public.ie_source_imports
  where dataset_key = 'quran-english-saheeh'
    and status = 'completed'
),
expected as (
  select generate_series(1, 114)::integer as surah_number
),
coverage as (
  select e.surah_number, count(b.id) as batch_matches
  from expected e
  left join batch_ranges b
    on e.surah_number between b.start_surah and b.end_surah
  group by e.surah_number
)
select
  count(*) as expected_surahs,
  count(*) filter (where batch_matches = 1) as exactly_one_batch,
  count(*) filter (where batch_matches = 0) as missing_from_batches,
  count(*) filter (where batch_matches > 1) as overlapping_batch_ranges,
  min(surah_number) as first_surah,
  max(surah_number) as last_surah
from coverage;

-- 7. Each QuranEnc batch must reconcile to its Surah ayah totals and linked verse rows.
with batches as (
  select id,
         (source_manifest->'batch'->>'start')::integer as start_surah,
         (source_manifest->'batch'->>'end')::integer as end_surah,
         records_total,
         records_imported,
         records_skipped
  from public.ie_source_imports
  where dataset_key = 'quran-english-saheeh'
    and status = 'completed'
)
select
  b.start_surah,
  b.end_surah,
  (b.end_surah - b.start_surah + 1) as expected_surah_count,
  count(distinct s.surah_number) as linked_surah_rows,
  sum(s.ayah_count) as surah_ayah_sum,
  b.records_total,
  b.records_imported,
  b.records_skipped,
  (select count(*) from public.ie_quran_verses v where v.source_import_id = b.id) as linked_verse_rows
from batches b
left join public.ie_quran_surahs s
  on s.source_import_id = b.id
group by b.id, b.start_surah, b.end_surah, b.records_total, b.records_imported, b.records_skipped
order by b.start_surah;
