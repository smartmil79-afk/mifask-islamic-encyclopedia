-- Phase 17: Hadith source URL JSON-shape, rights metadata and book mapping audit
-- Supabase project: honsqapwikfghoubwhcf
-- Schema-first review: ie_hadiths, ie_hadith_collections and ie_source_imports.
-- Read-only SELECT statements only. No content, provenance, rights or RLS changes.

-- 1. Per-collection text, metadata, source URL and import-link coverage.
select h.collection_key,
       count(*) as rows,
       count(*) filter (where nullif(btrim(h.arabic), '') is null) as arabic_gaps,
       count(*) filter (where nullif(btrim(h.translations->>'en'), '') is null) as english_gaps,
       count(*) filter (where nullif(btrim(h.narrator), '') is null) as narrator_gaps,
       count(*) filter (where h.book_number is null) as book_number_gaps,
       count(*) filter (where h.chapter_number is null) as chapter_number_gaps,
       count(*) filter (where nullif(btrim(h.chapter_title), '') is null) as chapter_title_gaps,
       count(distinct h.hadith_number) as distinct_hadith_numbers,
       count(*) filter (where jsonb_typeof(h.translations->'en') <> 'string') as non_string_english_values,
       count(*) filter (where jsonb_typeof(h.source_refs) <> 'object') as non_object_source_refs,
       count(*) filter (where h.source_refs->>'number' is distinct from h.hadith_number) as source_number_mismatches,
       count(*) filter (where nullif(h.source_refs->>'source_url', '') is null) as missing_source_urls,
       count(*) filter (where h.source_refs->>'source_url' not like 'https://%') as non_https_source_urls,
       count(*) filter (where h.source_import_id is null) as missing_import_links,
       count(*) filter (where h.source_import_id is not null and si.id is null) as dangling_import_links
from public.ie_hadiths h
left join public.ie_source_imports si on si.id = h.source_import_id
group by h.collection_key
order by h.collection_key;

-- 2. Chapter/book mapping. This intentionally reports book_number independently; it does not infer it from chapter_number.
select collection_key,
       chapter_number,
       count(*) as rows,
       min(hadith_number::integer) filter (where hadith_number ~ '^[0-9]+$') as min_hadith_number,
       max(hadith_number::integer) filter (where hadith_number ~ '^[0-9]+$') as max_hadith_number,
       count(*) filter (where book_number is not null) as rows_with_book_number,
       count(*) filter (where nullif(btrim(chapter_title), '') is null) as missing_chapter_titles,
       count(distinct chapter_title) as distinct_chapter_titles
from public.ie_hadiths
group by collection_key, chapter_number
order by collection_key, chapter_number nulls first;

-- 3. Actual JSON object keys and key coverage in row-level provenance and metadata.
select collection_key,
       count(*) as rows,
       count(*) filter (where source_refs ? 'dataset') as dataset_key_present,
       count(*) filter (where source_refs ? 'edition') as edition_key_present,
       count(*) filter (where source_refs ? 'number') as number_key_present,
       count(*) filter (where source_refs ? 'source_url') as source_url_key_present,
       count(*) filter (where source_refs ? 'phase17_source_provenance') as source_provenance_key_present,
       count(*) filter (where source_refs ? 'chapter_id') as chapter_id_key_present,
       count(*) filter (where source_refs ? 'phase17_chapter_source') as chapter_source_key_present,
       count(*) filter (where metadata ? 'imported_at') as imported_at_key_present,
       count(*) filter (where metadata ? 'imported_from') as imported_from_key_present,
       count(*) filter (where metadata ? 'source_dataset') as source_dataset_key_present,
       count(*) filter (where metadata ? 'independent_copy') as independent_copy_key_present,
       count(*) filter (where metadata ? 'rights_review_status') as row_rights_status_key_present,
       count(*) filter (where metadata ? 'rights_scope_note') as row_rights_note_key_present
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 4. Collection-level source import manifests and their explicit rights fields.
select c.collection_key,
       c.name,
       c.author,
       c.source_import_id,
       si.source_name,
       si.source_site,
       si.source_path,
       si.dataset_key,
       si.import_version,
       si.status,
       si.records_total,
       si.records_imported,
       si.records_skipped,
       si.content_hash,
       si.source_manifest->>'source_hash' as manifest_source_hash,
       si.source_manifest->'phase17_source_rights_review' as phase17_source_rights_review,
       si.source_manifest->'phase17_source_provenance'->>'rights_scope_note' as provenance_rights_scope_note,
       array(select jsonb_object_keys(si.source_manifest) order by 1) as manifest_top_level_keys
from public.ie_hadith_collections c
left join public.ie_source_imports si on si.id = c.source_import_id
order by c.collection_key;

-- 5. Source URL scheme and source-number identity using the actual source_refs.source_url key.
select collection_key,
       count(*) as rows,
       count(*) filter (where source_refs->>'source_url' like 'https://%') as https_source_urls,
       count(*) filter (where source_refs->>'source_url' like 'http://%') as http_source_urls,
       count(*) filter (where nullif(source_refs->>'source_url', '') is null) as missing_source_urls,
       count(*) filter (where source_refs->>'number' is distinct from hadith_number) as source_number_mismatches,
       count(distinct source_refs->>'number') as distinct_source_numbers
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 6. Collection/chapter summary with numeric Hadith ordering, avoiding lexical MIN/MAX on text identifiers.
select collection_key,
       count(distinct chapter_number) filter (where chapter_number is not null) as distinct_chapter_numbers,
       min(chapter_number) as min_chapter_number,
       max(chapter_number) as max_chapter_number,
       count(*) filter (where chapter_number is null) as rows_without_chapter_number,
       count(*) filter (where book_number is not null) as rows_with_book_number,
       count(distinct book_number) filter (where book_number is not null) as distinct_book_numbers,
       count(*) filter (where book_number = chapter_number and book_number is not null) as equal_book_chapter_values
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 7. Verify every non-null collection and Hadith import relationship resolves to the expected collection manifest.
select h.collection_key,
       count(*) as hadith_rows,
       count(*) filter (where si.dataset_key = h.collection_key) as rows_with_matching_manifest_dataset,
       count(*) filter (where si.dataset_key is distinct from h.collection_key) as rows_with_dataset_mismatch,
       count(*) filter (where si.id is null) as rows_with_dangling_import
from public.ie_hadiths h
left join public.ie_source_imports si on si.id = h.source_import_id
group by h.collection_key
order by h.collection_key;

-- 8. Project-wide Encyclopedia table RLS inventory.
select count(*) as ie_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind in ('r', 'p')
  and left(c.relname, 3) = 'ie_';
