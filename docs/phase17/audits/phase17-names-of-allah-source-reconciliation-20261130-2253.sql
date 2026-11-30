-- Phase 17 — Names of Allah source reconciliation audit
-- Read-only SELECT statements. No data, schema, policy, grant, or RLS changes.
--
-- Pinned source:
-- UmmahLibrary/ummah-library
-- Commit: 2e0250d136553d0363fc00b6ef247c3cfa7e2f1a
-- Dataset: packages/data/datasets/asma.json (version 1.0.0)
-- Git blob: 98dcec486f2bc93557eccd0ae7be9a83ab955fd9
-- Dataset attribution: packages/data/ATTRIBUTION.md (Apache-2.0 for asma.json)
-- Original data repository: my-prayers/muslim-data-flutter
-- Original repository commit: 6df43672a5306ff6e19b1e29dacfe88cf6385ccb
-- LICENSE blob: ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72 (Apache License 2.0)
-- Original SQLite asset: assets/db/muslim_db_v2.7.0.db
-- Original extraction: tables name + name_translation, English rows only.
--
-- The 99 source rows were fetched from the exact pinned JSON and compared in a
-- separate transient jsonb_to_recordset query. The source payload is not copied
-- into this audit file. See the companion evidence report for exact results.

-- 1. Confirm the live table shape before interpreting fields.
select column_name, data_type, udt_name, is_nullable
from information_schema.columns
where table_schema = 'public'
  and table_name = 'ie_names_of_allah'
order by ordinal_position;

-- 2. Coverage, numbering, and required Arabic/transliteration fields.
select
  count(*) as records,
  count(distinct number) as distinct_numbers,
  min(number) as min_number,
  max(number) as max_number,
  count(*) filter (where number < 1 or number > 99) as outside_expected_range,
  count(*) filter (where arabic is null or btrim(arabic) = '') as arabic_gaps,
  count(*) filter (where transliteration is null or btrim(transliteration) = '') as transliteration_gaps
from public.ie_names_of_allah;

-- 3. Verify the meanings JSON shape and English text coverage.
select
  count(*) filter (where jsonb_typeof(meanings) <> 'object') as meanings_not_object,
  count(*) filter (where jsonb_typeof(meanings->'en') <> 'string') as english_meaning_not_string,
  count(*) filter (where meanings->>'en' is null or btrim(meanings->>'en') = '') as english_meaning_gaps,
  count(*) filter (where explanation is not null and btrim(explanation) <> '') as nonempty_explanations
from public.ie_names_of_allah;

-- 4. Detect exact duplicate Arabic names and transliterations without deleting.
select
  count(*) - count(distinct arabic) as repeated_arabic_surplus,
  count(*) - count(distinct transliteration) as repeated_transliteration_surplus
from public.ie_names_of_allah;

-- 5. Preserve the source enumeration and editorial verification boundary.
select
  metadata->>'source' as source_attribution,
  metadata->>'enumeration' as enumeration_note,
  metadata->>'review_status' as review_status,
  metadata->>'verification_status' as verification_status,
  count(*) as records
from public.ie_names_of_allah
group by 1, 2, 3, 4
order by 1, 2, 3, 4;

-- 6. Check historical import linkage and whether a corresponding manifest exists.
select
  count(*) as names_records,
  count(*) filter (where n.source_import_id is null) as missing_import_links,
  count(*) filter (where n.source_import_id is not null and i.id is null) as dangling_import_links,
  (
    select count(*)
    from public.ie_source_imports si
    where si.dataset_key ~* '(asma|allah|names)'
       or si.source_name ~* '(asma|allah|names)'
       or coalesce(si.source_path, '') ~* '(asma|allah|names)'
  ) as candidate_name_import_manifests
from public.ie_names_of_allah n
left join public.ie_source_imports i on i.id = n.source_import_id;

-- 7. Confirm the complete public Encyclopedia RLS baseline.
select
  count(*) as ie_public_tables,
  count(*) filter (where c.relrowsecurity) as rls_enabled_tables,
  count(*) filter (where not c.relrowsecurity) as rls_disabled_tables
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind in ('r', 'p')
  and left(c.relname, 3) = 'ie_';
