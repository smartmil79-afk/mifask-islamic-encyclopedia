-- Phase 17: QuranEnc English translation footnote and republication audit
-- Read-only SELECT statements. Schema and JSON shapes were inspected before this audit.
-- Project: honsqapwikfghoubwhcf
-- Expected source edition: english_saheeh, stored import version 1.1.2.
-- Do not treat the source_manifest.terms summary as a formal SPDX licence identifier.

-- 1. Corpus-level translation metadata and footnote shape.
select
  count(*) as verse_rows,
  count(*) filter (where jsonb_typeof(translations->'en')='object') as english_object_rows,
  count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is not null) as english_text_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'edition'),'') is not null) as edition_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'version'),'') is not null) as version_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'publisher'),'') is not null) as publisher_present,
  count(*) filter (where nullif(btrim(translations->'en'->>'source_url'),'') is not null) as source_url_present,
  count(*) filter (where (translations->'en') ? 'footnotes') as footnotes_key_present,
  count(*) filter (where jsonb_typeof(translations->'en'->'footnotes')='string') as footnotes_string_rows,
  count(*) filter (where nullif(btrim(translations->'en'->>'footnotes'),'') is not null) as nonempty_footnote_text,
  count(*) filter (where nullif(btrim(translations->'en'->>'footnotes'),'') is null) as empty_footnote_text,
  count(distinct translations->'en'->>'edition') as distinct_editions,
  count(distinct translations->'en'->>'version') as distinct_versions,
  count(distinct translations->'en'->>'publisher') as distinct_publishers,
  count(distinct translations->'en'->>'source_url') as distinct_source_urls
from public.ie_quran_verses;

-- 2. Numeric footnote marker/text alignment. Footnotes are stored as text, not arrays.
select
  count(*) as total_verses,
  count(*) filter (where translations->'en'->>'text' ~ E'\\[[0-9]+\\]') as text_with_numeric_footnote_markers,
  count(*) filter (where nullif(btrim(translations->'en'->>'footnotes'),'') is not null) as nonempty_footnote_text,
  count(*) filter (
    where translations->'en'->>'text' ~ E'\\[[0-9]+\\]'
      and nullif(btrim(translations->'en'->>'footnotes'),'') is null
  ) as marker_without_footnote_text,
  count(*) filter (
    where not (translations->'en'->>'text' ~ E'\\[[0-9]+\\]')
      and nullif(btrim(translations->'en'->>'footnotes'),'') is not null
  ) as footnote_text_without_marker,
  sum(length(translations->'en'->>'footnotes')) as total_footnote_characters
from public.ie_quran_verses;

-- 3. Per-Surah verse-count and edition/source consistency exceptions only.
select
  s.surah_number,
  s.ayah_count,
  count(v.*) as actual_verses,
  count(distinct v.translations->'en'->>'edition') as editions,
  count(distinct v.translations->'en'->>'version') as versions,
  count(distinct v.translations->'en'->>'publisher') as publishers,
  count(distinct v.translations->'en'->>'source_url') as source_urls
from public.ie_quran_surahs s
left join public.ie_quran_verses v on v.surah_number=s.surah_number
group by s.surah_number,s.ayah_count
having count(v.*)<>s.ayah_count
   or count(distinct v.translations->'en'->>'edition')<>1
   or count(distinct v.translations->'en'->>'version')<>1
   or count(distinct v.translations->'en'->>'publisher')<>1
   or count(distinct v.translations->'en'->>'source_url')<>1
order by s.surah_number;

-- 4. Completed QuranEnc batch-to-verse reconciliation.
select
  i.source_manifest->>'batch' as manifest_batch,
  i.id as source_import_id,
  i.records_total,
  i.records_imported,
  i.records_skipped,
  count(v.surah_number) as linked_verse_rows,
  min(v.surah_number) as first_surah,
  max(v.surah_number) as last_surah,
  count(distinct v.surah_number) as distinct_surahs,
  count(distinct v.translations->'en'->>'edition') as editions,
  count(distinct v.translations->'en'->>'version') as versions,
  count(distinct v.translations->'en'->>'publisher') as publishers,
  count(distinct v.translations->'en'->>'source_url') as source_urls
from public.ie_source_imports i
left join public.ie_quran_verses v on v.source_import_id=i.id
where i.dataset_key='quran-english-saheeh'
  and i.status='completed'
group by i.id,i.source_manifest,i.records_total,i.records_imported,i.records_skipped
order by min(v.surah_number),i.id;

-- 5. Source-manifest terms and explicit licence-field coverage.
select
  status,
  count(*) as manifest_rows,
  count(*) filter (where nullif(btrim(source_manifest->>'terms'),'') is not null) as terms_summary_present,
  count(*) filter (where nullif(btrim(source_manifest->>'license'),'') is not null) as formal_license_identifier_present,
  count(*) filter (where nullif(btrim(source_manifest->>'license_url'),'') is not null) as license_url_present,
  count(*) filter (where source_manifest ? 'publisher') as publisher_key_present,
  count(*) filter (where source_manifest ? 'version') as version_key_present,
  count(*) filter (where source_manifest ? 'translation_key') as translation_key_present,
  sum(records_imported) as imported_records
from public.ie_source_imports
where dataset_key='quran-english-saheeh'
group by status
order by status;

-- 6. Exact manifest key inventory for the QuranEnc dataset.
select k.key_name, count(*) as manifest_count
from public.ie_source_imports i
cross join lateral jsonb_object_keys(i.source_manifest) as k(key_name)
where i.dataset_key='quran-english-saheeh'
group by k.key_name
order by k.key_name;
