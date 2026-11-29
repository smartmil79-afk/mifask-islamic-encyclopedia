-- Phase 17: Qur'an verse-coordinate continuity, reader completeness and provenance
-- Read-only audit. Executed statement-by-statement against Supabase project honsqapwikfghoubwhcf.
-- JSON shape verified: ie_quran_verses.translations->'en' is an object;
-- the English text path is translations->'en'->>'text'.

-- 1. Inspect the exact columns used by the reader and source reconciliation.
select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_quran_surahs','ie_quran_verses')
order by table_name,ordinal_position;

-- 2. Compare every Surah's declared ayah count with stored and distinct ayah numbers.
select s.surah_number,s.ayah_count as declared_ayah_count,
       count(v.ayah_number)::integer as stored_rows,
       count(distinct v.ayah_number)::integer as distinct_ayah_numbers,
       min(v.ayah_number) as min_ayah,max(v.ayah_number) as max_ayah
from public.ie_quran_surahs s
left join public.ie_quran_verses v on v.surah_number=s.surah_number
group by s.surah_number,s.ayah_count
order by s.surah_number;

-- 3. Check the canonical Surah index 1..114 for missing or out-of-range entries.
select count(*)::integer as declared_surahs,
       count(*) filter(where surah_number between 1 and 114)::integer as in_range_surahs,
       count(distinct surah_number)::integer as distinct_surah_numbers,
       (select count(*)::integer
        from generate_series(1,114) expected(n)
        left join public.ie_quran_surahs s on s.surah_number=expected.n
        where s.surah_number is null) as missing_surah_numbers,
       (select count(*)::integer
        from public.ie_quran_surahs s
        where s.surah_number<1 or s.surah_number>114) as out_of_range_surahs
from public.ie_quran_surahs;

-- 4. Check that every ayah number declared by each Surah has a stored verse row.
select count(*)::integer as missing_expected_ayah_numbers
from public.ie_quran_surahs s
cross join lateral generate_series(1,s.ayah_count) expected(ayah_number)
left join public.ie_quran_verses v
  on v.surah_number=s.surah_number
 and v.ayah_number=expected.ayah_number
where v.ayah_number is null;

-- 5. Check duplicate (Surah, ayah) coordinate groups.
select count(*)::integer as duplicate_coordinate_groups
from (
  select surah_number,ayah_number
  from public.ie_quran_verses
  group by surah_number,ayah_number
  having count(*)>1
) d;

-- 6. Check verse rows whose Surah number has no parent Surah record.
select count(*)::integer as orphan_verse_rows
from public.ie_quran_verses v
left join public.ie_quran_surahs s on s.surah_number=v.surah_number
where s.surah_number is null;

-- 7. Check text coverage and the exact nested English translation JSON shape.
select count(*)::integer as verses,
       count(*) filter(where nullif(btrim(arabic),'') is null)::integer as arabic_gaps,
       count(*) filter(where nullif(btrim(translations->'en'->>'text'),'') is null)::integer as english_gaps,
       count(*) filter(where jsonb_typeof(translations->'en')<>'object')::integer as wrong_english_json_shape,
       count(*) filter(where nullif(btrim(translations->'en'->>'edition'),'') is null)::integer as edition_gaps,
       count(*) filter(where nullif(btrim(translations->'en'->>'version'),'') is null)::integer as version_gaps,
       count(*) filter(where nullif(btrim(translations->'en'->>'publisher'),'') is null)::integer as publisher_gaps,
       count(*) filter(where nullif(btrim(translations->'en'->>'source_url'),'') is null)::integer as source_url_gaps,
       count(*) filter(where nullif(btrim(transliteration),'') is null)::integer as transliteration_gaps
from public.ie_quran_verses;

-- 8. Reconcile every QuranEnc import manifest to its actual linked verse rows and Surah range.
select i.id,i.status,i.records_total,i.records_imported,i.records_skipped,
       i.source_manifest->'batch'->>'start' as batch_surah_start,
       i.source_manifest->'batch'->>'end' as batch_surah_end,
       count(v.ayah_number)::integer as linked_verse_rows,
       count(distinct v.surah_number)::integer as linked_surahs,
       min(v.surah_number) as actual_min_surah,
       max(v.surah_number) as actual_max_surah
from public.ie_source_imports i
left join public.ie_quran_verses v on v.source_import_id=i.id
where i.dataset_key='quran-english-saheeh'
group by i.id,i.status,i.records_total,i.records_imported,i.records_skipped,i.source_manifest
order by (i.source_manifest->'batch'->>'start')::integer nulls first;

-- 9. Verify RLS remains enabled on every public ie_* table.
select c.relname as table_name,c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%'
order by c.relname;
