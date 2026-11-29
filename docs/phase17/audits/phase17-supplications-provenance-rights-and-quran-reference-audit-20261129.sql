-- Phase 17: supplication provenance, rights and canonical Qur'an reference audit
-- Project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. Schema inspected before query authoring.
-- Important shapes: ie_quran_verses.translations->'en' is an object;
-- ie_duas.metadata.quran_reference is currently a JSON-encoded string;
-- ie_adhkar.translations->>'en' is the English translation string.

-- 1. Coverage, source-import links and editorial state across the three libraries.
select 'ie_names_of_allah' as table_name,
       count(*)::int as records,
       count(*) filter (where source_import_id is not null)::int as import_linked,
       count(*) filter (where nullif(btrim(transliteration),'') is not null)::int as transliteration_present,
       count(*) filter (where metadata <> '{}'::jsonb)::int as metadata_nonempty,
       count(*) filter (where metadata ? 'source')::int as source_label_present,
       count(*) filter (where metadata ? 'license_terms_url' or metadata ? 'licence_terms_url' or metadata ? 'license')::int as rights_fields_present
from public.ie_names_of_allah
union all
select 'ie_adhkar',
       count(*)::int,
       count(*) filter (where source_import_id is not null)::int,
       count(*) filter (where nullif(btrim(transliteration),'') is not null)::int,
       count(*) filter (where metadata <> '{}'::jsonb)::int,
       count(*) filter (where metadata ? 'source_dataset')::int,
       count(*) filter (where metadata ? 'license_terms_url' or metadata ? 'licence_terms_url' or metadata ? 'license')::int
from public.ie_adhkar
union all
select 'ie_duas',
       count(*)::int,
       count(*) filter (where source_import_id is not null)::int,
       count(*) filter (where nullif(btrim(transliteration),'') is not null)::int,
       count(*) filter (where metadata <> '{}'::jsonb)::int,
       count(*) filter (where metadata ? 'source' or metadata ? 'source_name')::int,
       count(*) filter (where metadata ? 'license_terms_url' or metadata ? 'licence_terms_url' or metadata ? 'license')::int
from public.ie_duas
order by table_name;

-- 2. Adhkar source-order and field coverage. This is not a scholarly verification.
select count(*)::int as records,
       count(distinct (metadata->>'source_order'))::int as distinct_source_orders,
       min((metadata->>'source_order')::int) as min_source_order,
       max((metadata->>'source_order')::int) as max_source_order,
       count(*) filter (where nullif(btrim(arabic),'') is not null)::int as arabic_present,
       count(*) filter (where nullif(btrim(transliteration),'') is not null)::int as transliteration_present,
       count(*) filter (where nullif(btrim(translations->>'en'),'') is not null)::int as english_translation_present,
       count(*) filter (where source_refs <> '[]'::jsonb)::int as nonempty_source_refs,
       count(*) filter (where nullif(btrim(metadata->>'hadith_text'),'') is not null)::int as hadith_text_present,
       count(*) filter (where nullif(btrim(metadata->>'audio_url'),'') is not null)::int as audio_url_present,
       count(*) filter (where metadata->>'source_review_status'='pending scholarly review')::int as pending_scholarly_review,
       count(*) filter (where metadata->>'verification_status'='source-imported-not-scholarly-verified')::int as not_scholarly_verified
from public.ie_adhkar;

-- 3. Reconcile the 34 QuranEnc supplication rows with their exact source-import manifest.
-- Source URL comparison is host-based because row metadata stores the host root while
-- the manifest stores the translation browse page. Publisher labels are normalized.
select count(*)::int as linked_duas,
       count(*) filter (where i.dataset_key='quranic-duas-english-saheeh-v1')::int as expected_dataset,
       count(*) filter (
         where split_part(regexp_replace(d.metadata->>'source_url','^https?://',''), '/', 1)
            = split_part(regexp_replace(i.source_manifest->>'source_url','^https?://',''), '/', 1)
       )::int as same_source_host,
       count(*) filter (where d.metadata->>'translation_url'=i.source_manifest->>'license_terms_url')::int as translation_url_matches_terms_url,
       count(*) filter (where d.metadata->>'license_terms_url'=i.source_manifest->>'license_terms_url')::int as license_url_matches,
       count(*) filter (where d.metadata->>'translation_version'=i.import_version)::int as version_matches,
       count(*) filter (where regexp_replace(d.metadata->>'publisher','^English Translation - ','')=i.source_manifest->>'publisher')::int as normalized_publisher_matches
from public.ie_duas d
join public.ie_source_imports i on i.id=d.source_import_id
where i.dataset_key='quranic-duas-english-saheeh-v1';

-- 4. Six local Qur'an-reference supplication records without source_import_id.
-- Confirm the coordinates resolve to canonical verses; this does not establish
-- a separate translation import or independent redistribution rights.
select d.id, d.source_reference,
       d.metadata->>'quran_reference' as metadata_quran_reference,
       v.surah_number, v.ayah_number,
       (nullif(btrim(v.arabic),'') is not null) as canonical_arabic_present,
       (nullif(btrim(v.translations->'en'->>'text'),'') is not null) as canonical_english_present,
       v.translations->'en'->>'edition' as canonical_translation_key,
       d.metadata->>'translation_edition' as dua_translation_edition,
       d.metadata->>'review_status' as review_status
from public.ie_duas d
left join public.ie_quran_verses v
  on v.surah_number=split_part(d.id,'-',2)::smallint
 and v.ayah_number=split_part(d.id,'-',3)::smallint
where d.source_import_id is null
  and d.id ~ '^quran-[0-9]+-[0-9]+$'
order by d.id;

-- 5. Names-of-Allah source attribution and review state.
select metadata->>'source' as source_claim,
       metadata->>'review_status' as review_status,
       metadata->>'verification_status' as verification_status,
       count(*)::int as records,
       count(*) filter (where source_import_id is not null)::int as import_linked,
       count(*) filter (where metadata ? 'source_url')::int as source_url_present,
       count(*) filter (where metadata ? 'license_terms_url' or metadata ? 'licence_terms_url' or metadata ? 'license')::int as rights_fields_present
from public.ie_names_of_allah
group by 1,2,3;

-- 6. Import-hash inventory: neither the dedicated field nor source_manifest.source_hash
-- is populated in the current 18-row ledger; no hash is inferred or generated here.
select count(*)::int as manifests,
       count(*) filter (where content_hash is not null)::int as content_hash_present,
       count(*) filter (where nullif(btrim(source_manifest->>'source_hash'),'') is not null)::int as manifest_source_hash_present
from public.ie_source_imports;
