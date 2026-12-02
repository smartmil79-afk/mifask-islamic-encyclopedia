-- Phase 17 read-only audit: Qur'an audio storage, transliteration runtime manifest,
-- canonical verse coverage, Prophet reference grouping, and Encyclopedia RLS.
-- Run each SELECT independently against project honsqapwikfghoubwhcf.

-- 1. Qur'an verse text, translation provenance, database transliteration and audio storage.
select count(*) as verses,
       count(*) filter (where jsonb_typeof(audio_urls)='object') as audio_object_rows,
       count(*) filter (where audio_urls='{}'::jsonb) as empty_audio_objects,
       count(*) filter (where jsonb_typeof(audio_urls)<>'object' or audio_urls is null) as malformed_audio_values,
       count(*) filter (where jsonb_typeof(audio_urls)='object' and audio_urls<>'{}'::jsonb) as rows_with_audio_urls,
       count(*) filter (where transliteration is null or btrim(transliteration)='') as transliteration_gaps,
       count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is null) as english_text_gaps,
       count(*) filter (
         where nullif(btrim(translations->'en'->>'edition'),'') is null
            or nullif(btrim(translations->'en'->>'version'),'') is null
            or nullif(btrim(translations->'en'->>'publisher'),'') is null
            or nullif(btrim(translations->'en'->>'source_url'),'') is null
       ) as english_provenance_gaps
from public.ie_quran_verses;

-- 2. Surah metadata and canonical verse-count reconciliation.
select count(*) as surahs,
       sum(ayah_count)::integer as declared_ayah_total,
       (select count(*) from public.ie_quran_verses) as stored_verses,
       count(*) filter (where ayah_count is null or ayah_count<1) as invalid_ayah_counts,
       count(*) filter (
         where nullif(btrim(name_arabic),'') is null
            or nullif(btrim(name_english),'') is null
            or nullif(btrim(name_transliteration),'') is null
       ) as surah_name_gaps
from public.ie_quran_surahs;

-- 3. Prophet reference grouping, exact duplicate payloads and canonical coordinates.
with expanded as (
  select p.id, p.name, e.value as ref,
         (e.value->>'surah')::integer as surah,
         (e.value->>'ayah')::integer as ayah
  from public.ie_prophets p
  cross join lateral jsonb_array_elements(p.quran_references) e(value)
), coordinate_groups as (
  select id,name,surah,ayah,count(*) as entries,count(distinct ref) as variants
  from expanded
  group by id,name,surah,ayah
)
select (select count(*) from expanded) as raw_reference_entries,
       (select count(*) from coordinate_groups) as distinct_prophet_verse_groups,
       (select count(*) from coordinate_groups where entries>1) as repeated_coordinate_groups,
       (select coalesce(sum(entries-1),0) from coordinate_groups where entries>1) as excess_entries,
       (select count(*) from coordinate_groups where entries>1 and variants=1) as exact_duplicate_only_groups,
       (select count(*) from coordinate_groups where entries>1 and variants>1) as metadata_variant_groups,
       (select count(*)
          from expanded e
          left join public.ie_quran_verses v
            on v.surah_number=e.surah and v.ayah_number=e.ayah
         where v.surah_number is null) as unresolved_canonical_coordinates,
       (select count(*) from expanded where surah not between 1 and 114 or ayah<1) as invalid_coordinates,
       (select count(*) from expanded where coalesce(ref->>'url','') !~ '^https://') as non_https_or_missing_urls;

-- 4. Row-level RLS posture for every public Encyclopedia table.
select count(*) as ie_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and left(c.relname,3)='ie_' and c.relkind='r';
