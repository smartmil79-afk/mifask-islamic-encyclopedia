-- Phase 17 read-only audit of Quran per-verse audio URL storage
-- Schema inspected before audit: public.ie_quran_verses.audio_urls is JSONB NOT NULL DEFAULT '{}'::jsonb

-- 1. Whole-corpus JSON shape and persisted audio URL coverage
select
  count(*) as verses,
  count(*) filter (where jsonb_typeof(audio_urls) = 'object') as object_values,
  count(*) filter (where audio_urls = '{}'::jsonb) as empty_objects,
  count(*) filter (where audio_urls = '[]'::jsonb) as empty_arrays,
  count(*) filter (where audio_urls is null) as null_values,
  count(*) filter (where jsonb_typeof(audio_urls) <> 'object') as non_object_values,
  count(*) filter (where audio_urls <> '{}'::jsonb) as nonempty_objects,
  count(*) filter (where audio_urls ? 'ar.alafasy') as alafasy_key_present
from public.ie_quran_verses;

-- 2. Per-Surah audio metadata coverage alongside actual verse row counts
select
  s.surah_number,
  s.name_transliteration,
  s.ayah_count as expected_ayah_count,
  count(v.ayah_number) as actual_verse_rows,
  count(v.ayah_number) filter (where v.audio_urls = '{}'::jsonb) as empty_audio_objects,
  count(v.ayah_number) filter (where v.audio_urls <> '{}'::jsonb) as nonempty_audio_objects
from public.ie_quran_surahs s
left join public.ie_quran_verses v on v.surah_number = s.surah_number
group by s.surah_number, s.name_transliteration, s.ayah_count
order by s.surah_number;

-- 3. Surah-to-verse count reconciliation
with per_surah as (
  select
    s.surah_number,
    s.ayah_count as expected_ayah_count,
    count(v.ayah_number) as actual_verse_rows
  from public.ie_quran_surahs s
  left join public.ie_quran_verses v on v.surah_number = s.surah_number
  group by s.surah_number, s.ayah_count
)
select
  count(*) as surahs,
  count(*) filter (where actual_verse_rows = expected_ayah_count) as matching_surahs,
  count(*) filter (where actual_verse_rows <> expected_ayah_count) as mismatched_surahs,
  sum(actual_verse_rows) as actual_verses,
  sum(expected_ayah_count) as expected_verses
from per_surah;

-- 4. Exact storage declaration for the audio metadata column
select
  column_name,
  data_type,
  is_nullable,
  column_default
from information_schema.columns
where table_schema = 'public'
  and table_name = 'ie_quran_verses'
  and column_name = 'audio_urls';
