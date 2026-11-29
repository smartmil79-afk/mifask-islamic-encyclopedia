-- Phase 17: Qur'an transliteration coverage and edition-rights audit
-- Schema inspected first via Supabase verbose table inventory.
-- ie_quran_verses: PK (surah_number, ayah_number); arabic/transliteration TEXT;
-- translations/audio_urls JSONB; source_import_id UUID. All statements are read-only.
-- IMPORTANT: English text is nested at translations->'en'->>'text'.

-- 1. Whole-Qur'an text, transliteration, translation metadata, audio metadata and import coverage.
select
  count(*) as total_verses,
  count(*) filter (where nullif(btrim(arabic), '') is null) as arabic_gaps,
  count(*) filter (where nullif(btrim(transliteration), '') is null) as transliteration_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'text'), '') is null) as english_text_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'edition'), '') is null) as edition_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'version'), '') is null) as version_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'publisher'), '') is null) as publisher_gaps,
  count(*) filter (where nullif(btrim(translations->'en'->>'source_url'), '') is null) as source_url_gaps,
  count(*) filter (where audio_urls = '{}'::jsonb) as empty_audio_objects,
  count(*) filter (where source_import_id is null) as missing_import_links
from public.ie_quran_verses;

-- 2. Transliteration coverage by Surah, summarized without exposing verse text.
with per_surah as (
  select
    surah_number,
    count(*) as verse_count,
    count(*) filter (where nullif(btrim(transliteration), '') is not null) as transliteration_count
  from public.ie_quran_verses
  group by surah_number
)
select
  count(*) as surahs,
  count(*) filter (where transliteration_count = 0) as surahs_with_zero_transliteration,
  count(*) filter (where transliteration_count = verse_count) as surahs_with_complete_transliteration,
  sum(verse_count) as total_verses,
  sum(transliteration_count) as transliteration_present_verses
from per_surah;

-- 3. Confirm the nested English translation object shape and field completeness.
select
  jsonb_typeof(translations->'en') as english_json_type,
  count(*) as verses,
  count(*) filter (where nullif(btrim(translations->'en'->>'text'), '') is not null) as english_text_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'edition'), '') is not null) as edition_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'version'), '') is not null) as version_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'publisher'), '') is not null) as publisher_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'source_url'), '') is not null) as source_url_present
from public.ie_quran_verses
group by jsonb_typeof(translations->'en');

-- 4. Coordinate uniqueness and source-import linkage.
select
  count(*) as verses,
  count(distinct (surah_number, ayah_number)) as distinct_coordinates,
  count(distinct source_import_id) as distinct_import_ids,
  count(*) filter (where source_import_id is null) as missing_import_links
from public.ie_quran_verses;

-- 5. Surah catalogue and declared verse totals.
select
  count(*) as surahs,
  coalesce(sum(ayah_count), 0) as declared_ayah_total,
  count(*) filter (where source_import_id is null) as missing_import_links
from public.ie_quran_surahs;

-- 6. Audio metadata JSON shape (empty object is not evidence that on-demand playback is unavailable).
select
  jsonb_typeof(audio_urls) as audio_json_type,
  count(*) as rows,
  count(*) filter (where audio_urls = '{}'::jsonb) as empty_objects,
  count(*) filter (where audio_urls = '[]'::jsonb) as empty_arrays,
  count(*) filter (where audio_urls is null) as sql_nulls
from public.ie_quran_verses
group by jsonb_typeof(audio_urls);
