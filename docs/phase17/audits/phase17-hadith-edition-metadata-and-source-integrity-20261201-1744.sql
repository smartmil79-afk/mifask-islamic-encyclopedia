-- Phase 17: Hadith edition, metadata, provenance and source-integrity audit
-- Read-only SELECT statements. No content, grants, policies, or schema changes.

-- 1. Collection-level pinned provenance and import linkage.
select
  c.collection_key,
  c.name,
  c.author,
  count(h.hadith_number) as hadith_count,
  c.source_import_id,
  c.metadata #>> '{phase17_source_provenance,source_repository}' as source_repository,
  c.metadata #>> '{phase17_source_provenance,source_revision}' as source_revision,
  c.metadata #>> '{phase17_source_provenance,repository_license_file,declared_license}' as declared_repository_license,
  c.metadata #>> '{phase17_source_provenance,rights_scope_note}' as rights_scope_note,
  c.metadata #>> '{phase17_source_rights_review,status}' as rights_review_status
from public.ie_hadith_collections c
left join public.ie_hadiths h on h.collection_key = c.collection_key
group by c.collection_key, c.name, c.author, c.source_import_id, c.metadata
order by c.collection_key;

-- 2. Text and bibliographic-field coverage by collection.
select
  collection_key,
  count(*) as records,
  count(*) filter (where arabic is null or btrim(arabic) = '') as arabic_gaps,
  count(*) filter (where translations->>'en' is null or btrim(translations->>'en') = '') as english_gaps,
  count(*) filter (where narrator is null or btrim(narrator) = '') as narrator_gaps,
  count(*) filter (where book_number is null) as book_number_gaps,
  count(*) filter (where chapter_number is null) as chapter_number_gaps,
  count(*) filter (where chapter_title is null or btrim(chapter_title) = '') as chapter_title_gaps,
  count(*) filter (where source_import_id is null) as import_link_gaps
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 3. Confirm the JSON contract: translations is an object and en is a string.
select
  collection_key,
  jsonb_typeof(translations) as translations_type,
  jsonb_typeof(translations->'en') as english_value_type,
  count(*) as records
from public.ie_hadiths
group by collection_key, jsonb_typeof(translations), jsonb_typeof(translations->'en')
order by collection_key, translations_type, english_value_type;

-- 4. Check JSON container types and empty grading/source/metadata objects.
select
  collection_key,
  count(*) filter (where grading is null or jsonb_typeof(grading) <> 'object') as non_object_grading,
  count(*) filter (where source_refs is null or jsonb_typeof(source_refs) <> 'object') as non_object_source_refs,
  count(*) filter (where metadata is null or jsonb_typeof(metadata) <> 'object') as non_object_metadata,
  count(*) filter (where grading = '{}'::jsonb) as empty_grading,
  count(*) filter (where source_refs = '{}'::jsonb) as empty_source_refs,
  count(*) filter (where metadata = '{}'::jsonb) as empty_metadata
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 5. Check whether book-index rows exist for either collection.
select
  c.collection_key,
  c.name,
  count(b.book_number) as book_rows,
  count(distinct h.book_number) filter (where h.book_number is not null) as distinct_hadith_book_numbers
from public.ie_hadith_collections c
left join public.ie_hadith_books b on b.collection_key = c.collection_key
left join public.ie_hadiths h on h.collection_key = c.collection_key
group by c.collection_key, c.name
order by c.collection_key;

-- 6. Detect populated Hadith book numbers that do not resolve to the book index.
select
  h.collection_key,
  count(*) filter (where h.book_number is not null and b.book_number is null) as hadith_rows_with_unmapped_book_number,
  count(distinct h.book_number) filter (where h.book_number is not null and b.book_number is null) as distinct_unmapped_book_numbers
from public.ie_hadiths h
left join public.ie_hadith_books b
  on b.collection_key = h.collection_key
 and b.book_number = h.book_number
group by h.collection_key
order by h.collection_key;

-- 7. Import-manifest status and source-hash coverage for the two imported collections.
select
  id,
  dataset_key,
  status,
  records_total,
  records_imported,
  records_skipped,
  content_hash,
  source_manifest->>'source_hash' as manifest_source_hash,
  source_manifest->'phase17_source_rights_review'->>'status' as rights_review_status
from public.ie_source_imports
where dataset_key in ('malik', 'riyad')
order by dataset_key;

-- 8. Find duplicate non-empty Arabic/English text pairs; blank rows are excluded.
with keyed as (
  select
    collection_key,
    md5(coalesce(arabic, '') || chr(31) || coalesce(translations->>'en', '')) as text_hash
  from public.ie_hadiths
  where nullif(btrim(arabic), '') is not null
     or nullif(btrim(translations->>'en'), '') is not null
)
select
  collection_key,
  count(*) as duplicate_nonempty_hash_groups,
  coalesce(sum(n - 1), 0) as excess_nonempty_rows
from (
  select collection_key, text_hash, count(*) as n
  from keyed
  group by collection_key, text_hash
  having count(*) > 1
) duplicates
group by collection_key
order by collection_key;

-- 9. Reconcile the pinned Riyad chapter-file index to the imported record total.
select
  c.collection_key,
  jsonb_array_length(c.metadata->'phase17_chapter_source_index') as source_files,
  sum((f->>'record_count')::integer) as indexed_records,
  count(distinct (f->>'chapter_id')) as distinct_chapter_ids,
  count(*) filter (where nullif(f->>'git_blob_sha', '') is null) as missing_blob_pins,
  count(*) filter (where nullif(f->>'file_url', '') is null) as missing_file_urls,
  min((f->>'db_hadith_number_first')::integer) as first_database_number,
  max((f->>'db_hadith_number_last')::integer) as last_database_number
from public.ie_hadith_collections c
cross join lateral jsonb_array_elements(c.metadata->'phase17_chapter_source_index') f
where c.collection_key = 'riyad'
group by c.collection_key, c.metadata;
