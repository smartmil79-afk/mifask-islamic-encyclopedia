-- Phase 17 read-only audit: Adhkar, Quranic duas, and the 99 Names of Allah.
-- Schema was inspected before these SELECT statements. No writes or imports are included.

-- 1. Live content coverage and source/provenance indicators.
select 'adhkar' as dataset,
       count(*) as total,
       count(*) filter (where source_import_id is not null) as import_linked,
       count(*) filter (where nullif(btrim(arabic), '') is null) as arabic_gaps,
       count(*) filter (where nullif(btrim(transliteration), '') is null) as transliteration_gaps,
       count(*) filter (where nullif(btrim(translations->>'en'), '') is null) as english_gaps,
       count(*) filter (where jsonb_typeof(source_refs) = 'array' and jsonb_array_length(source_refs) > 0) as rows_with_source_refs,
       count(*) filter (where metadata->>'verification_status' = 'source-imported-not-scholarly-verified') as explicitly_unverified
from public.ie_adhkar
union all
select 'duas',
       count(*),
       count(*) filter (where source_import_id is not null),
       count(*) filter (where nullif(btrim(arabic), '') is null),
       count(*) filter (where nullif(btrim(transliteration), '') is null),
       count(*) filter (where nullif(btrim(translations->>'en'), '') is null),
       count(*) filter (where nullif(btrim(source_reference), '') is not null),
       count(*) filter (where metadata->>'verification_status' = 'source-imported-not-scholarly-verified')
from public.ie_duas
union all
select 'names_of_allah',
       count(*),
       count(*) filter (where source_import_id is not null),
       count(*) filter (where nullif(btrim(arabic), '') is null),
       count(*) filter (where nullif(btrim(transliteration), '') is null),
       count(*) filter (where nullif(btrim(meanings->>'en'), '') is null),
       count(*) filter (where nullif(btrim(metadata->>'source'), '') is not null),
       count(*) filter (where metadata->>'verification_status' = 'source-imported-not-scholarly-verified')
from public.ie_names_of_allah;

-- 2. Adhkar source-order, reference-array, review-state, and audio URL coverage.
select count(*) as records,
       count(*) filter (where metadata->>'source_order' ~ '^[0-9]+$') as numeric_source_orders,
       count(distinct (metadata->>'source_order')::integer) as distinct_source_orders,
       min((metadata->>'source_order')::integer) as minimum_source_order,
       max((metadata->>'source_order')::integer) as maximum_source_order,
       count(*) filter (where metadata->>'source_dataset' = 'Seen-Arabic/Morning-And-Evening-Adhkar-DB') as expected_dataset_rows,
       count(*) filter (where jsonb_typeof(source_refs) = 'array' and jsonb_array_length(source_refs) = 1) as one_string_reference_rows,
       count(*) filter (where metadata->>'verification_status' = 'source-imported-not-scholarly-verified') as explicitly_unverified,
       count(*) filter (where nullif(metadata->>'audio_url', '') is not null) as audio_urls_present,
       count(*) filter (where nullif(metadata->>'audio_url', '') is null) as audio_urls_missing,
       count(*) filter (where metadata->>'audio_url' like 'https://%') as https_audio_urls,
       count(*) filter (where metadata->>'audio_url' like 'http://%') as http_audio_urls
from public.ie_adhkar;

-- 3. QuranEnc manifest references compared using the actual JSON object shape.
with manifest_refs as (
  select id, jsonb_array_elements(source_manifest->'references') as reference
  from public.ie_source_imports
  where dataset_key = 'quranic-duas-english-saheeh-v1'
),
linked_duas as (
  select source_import_id, metadata->'quran_reference' as reference
  from public.ie_duas
  where source_import_id is not null
)
select (select count(*) from manifest_refs) as manifest_reference_count,
       (select count(*) from linked_duas) as imported_dua_count,
       (select count(*)
          from manifest_refs m
          join linked_duas d
            on d.source_import_id = m.id
           and d.reference->>'surah' = m.reference->>'surah'
           and d.reference->>'ayah' = m.reference->>'ayah') as exact_coordinate_matches,
       (select count(*)
          from manifest_refs m
         where not exists (
           select 1 from linked_duas d
            where d.source_import_id = m.id
              and d.reference->>'surah' = m.reference->>'surah'
              and d.reference->>'ayah' = m.reference->>'ayah')) as unmatched_manifest_references,
       (select count(*) from linked_duas where jsonb_typeof(reference) <> 'object' or reference is null) as invalid_reference_shapes;

-- 4. All Dua Qur'an coordinates resolved against the canonical composite key.
select case when d.source_import_id is null then 'local_unlinked' else 'quranenc_imported' end as cohort,
       count(*) as records,
       count(*) filter (where jsonb_typeof(d.metadata->'quran_reference') = 'object') as object_reference_records,
       count(v.surah_number) as canonical_verse_matches,
       count(*) filter (where v.surah_number is null) as unresolved_coordinates
from public.ie_duas d
left join public.ie_quran_verses v
  on v.surah_number = (d.metadata->'quran_reference'->>'surah')::integer
 and v.ayah_number = (d.metadata->'quran_reference'->>'ayah')::integer
group by case when d.source_import_id is null then 'local_unlinked' else 'quranenc_imported' end
order by cohort;

-- 5. Names of Allah source attribution and editorial state.
select metadata->>'source' as source_label,
       metadata->>'enumeration' as enumeration_note,
       metadata->>'review_status' as review_status,
       metadata->>'verification_status' as verification_status,
       count(*) as records,
       count(*) filter (where source_import_id is not null) as import_linked,
       count(*) filter (where nullif(btrim(meanings->>'en'), '') is not null) as english_meanings_present,
       count(*) filter (where nullif(btrim(explanation), '') is not null) as explanations_present
from public.ie_names_of_allah
group by 1,2,3,4;

-- 6. QuranEnc import manifest and exact republishing terms.
select id,
       dataset_key,
       import_version,
       status,
       records_total,
       records_imported,
       records_skipped,
       (content_hash is null) as content_hash_missing,
       source_manifest->>'source_url' as source_url,
       source_manifest->>'license_terms_url' as license_terms_url,
       source_manifest->>'publisher' as publisher,
       source_manifest->>'version' as source_version,
       source_manifest->>'republishing_terms' as republishing_terms,
       jsonb_array_length(source_manifest->'references') as manifest_reference_count,
       (source_manifest->>'source_hash' is null) as source_hash_missing
from public.ie_source_imports
where dataset_key = 'quranic-duas-english-saheeh-v1';

-- 7. Duplicate normalized titles across Adhkar and Dua datasets.
with titles as (
  select 'adhkar'::text as dataset,
         lower(regexp_replace(btrim(title), '[[:space:][:punct:]]+', '', 'g')) as normalized_title,
         id as record_id
  from public.ie_adhkar
  union all
  select 'duas',
         lower(regexp_replace(btrim(title), '[[:space:][:punct:]]+', '', 'g')),
         id
  from public.ie_duas
)
select normalized_title, count(*) as records,
       string_agg(dataset || ':' || record_id, ', ' order by dataset, record_id) as record_ids
from titles
where normalized_title <> ''
group by normalized_title
having count(*) > 1
order by normalized_title;

-- 8. Project-wide Encyclopedia RLS coverage.
select count(*) as ie_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and left(c.relname, 3) = 'ie_';
