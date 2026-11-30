-- Phase 17: Names of Allah source-provenance reconciliation
-- Read-only audit. Supabase project: honsqapwikfghoubwhcf.
-- The source comparison against the pinned UmmahLibrary asma.json is performed
-- by the audit runner using the exact 99-row result from statement 8.

-- 1. Confirm exact live column definitions before interpreting JSON fields.
select table_name, column_name, data_type, udt_name, is_nullable, column_default
from information_schema.columns
where table_schema='public' and table_name in ('ie_names_of_allah','ie_source_imports')
order by table_name, ordinal_position;

-- 2. Coverage, numbering, uniqueness and empty explanation/import-link counts.
select count(*) as total_rows, min(number) as min_number, max(number) as max_number,
       count(distinct number) as distinct_numbers,
       count(*) filter (where arabic is null or btrim(arabic)='') as arabic_gaps,
       count(distinct arabic) as distinct_arabic_exact,
       count(*) filter (where transliteration is null or btrim(transliteration)='') as transliteration_gaps,
       count(distinct lower(btrim(transliteration))) filter
         (where transliteration is not null and btrim(transliteration)<>'') as distinct_transliteration_normalized,
       count(*) filter (where meanings='{}'::jsonb) as empty_meanings,
       count(*) filter (where jsonb_typeof(meanings) <> 'object') as non_object_meanings,
       count(*) filter (where meanings->>'en' is null or btrim(meanings->>'en')='') as english_meaning_gaps,
       count(*) filter (where explanation is null or btrim(explanation)='') as explanation_gaps,
       count(*) filter (where source_import_id is null) as missing_import_links
from public.ie_names_of_allah;

-- 3. Exact Arabic and normalized transliteration duplicate groups.
select 'arabic_exact' as duplicate_kind, arabic as duplicate_value, count(*) as occurrences,
       array_agg(number order by number) as record_numbers
from public.ie_names_of_allah group by arabic having count(*)>1
union all
select 'transliteration_normalized', lower(btrim(transliteration)), count(*),
       array_agg(number order by number)
from public.ie_names_of_allah
where transliteration is not null and btrim(transliteration)<>''
group by lower(btrim(transliteration)) having count(*)>1
order by 1,2;

-- 4. Verify meanings JSONB representation and language keys.
select jsonb_typeof(meanings) as meanings_type, count(*) as records,
       array_agg(distinct key order by key) as keys
from public.ie_names_of_allah
cross join lateral jsonb_object_keys(meanings) as key
group by jsonb_typeof(meanings) order by meanings_type;

-- 5. Enumerate every metadata key and its exact stored values.
select key, count(*) as records, count(distinct value) as distinct_values,
       array_agg(distinct value order by value) filter (where value is not null) as values
from public.ie_names_of_allah
cross join lateral jsonb_each_text(metadata) as e(key,value)
group by key order by key;

-- 6. Check source_import_id coverage and resolve every non-null link.
select count(*) as total_names,
       count(*) filter (where i.id is not null) as linked_to_import,
       count(*) filter (where i.id is null and n.source_import_id is not null) as dangling_import_links,
       count(*) filter (where n.source_import_id is null) as no_import_link,
       array_agg(distinct i.dataset_key) filter (where i.dataset_key is not null) as linked_datasets,
       array_agg(distinct i.status) filter (where i.status is not null) as linked_import_statuses
from public.ie_names_of_allah n
left join public.ie_source_imports i on i.id=n.source_import_id;

-- 7. RLS coverage for all public ie_* tables.
select count(*) as encyclopedia_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';

-- 8. Full row extract used for exact comparison to the pinned upstream asma.json.
select number, arabic, transliteration, meanings->>'en' as english_meaning,
       explanation, metadata, source_import_id
from public.ie_names_of_allah order by number;