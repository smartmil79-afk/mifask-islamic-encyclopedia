-- Phase 17: Hadith source_refs JSON shape, source provenance, metadata and numbering audit
-- Project: honsqapwikfghoubwhcf
-- 2026-11-30 15:12 Africa/Lagos
-- Read-only SELECT statements. Schema inspected before execution.
-- Important: ie_hadiths.source_refs is a JSONB OBJECT, not an array.

-- 1. Exact collection/books schema.
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_hadith_collections','ie_hadith_books')
order by table_name, ordinal_position;

-- 2. source_refs shape and core provenance coverage.
select h.collection_key,
       count(*) as records,
       count(*) filter (where jsonb_typeof(h.source_refs)='object') as object_shape,
       count(*) filter (
         where jsonb_typeof(h.source_refs)='object'
           and h.source_refs ? 'number'
           and h.source_refs ? 'dataset'
           and h.source_refs ? 'edition'
           and h.source_refs ? 'source_url'
       ) as core_source_fields_complete,
       count(*) filter (where h.source_refs->>'number' is distinct from h.hadith_number) as number_mismatches,
       count(*) filter (where h.collection_key='malik' and h.source_refs ? 'phase17_source_provenance') as malik_provenance_objects,
       count(*) filter (where h.collection_key='riyad' and h.source_refs ? 'phase17_chapter_source') as riyad_chapter_source_objects,
       count(*) filter (where coalesce(btrim(h.source_refs->>'source_url'),'')='') as missing_source_urls,
       count(*) filter (where h.source_refs->>'source_url' not like 'https://%') as non_https_source_urls
from public.ie_hadiths h
group by h.collection_key
order by h.collection_key;

-- 3. Import-manifest lineage and hash status.
select h.collection_key,
       count(*) as records,
       count(*) filter (where i.id is null) as dangling_import_ids,
       count(*) filter (where i.status <> 'completed') as non_completed_imports,
       count(distinct h.source_import_id) as distinct_import_ids,
       string_agg(distinct i.dataset_key, ', ' order by i.dataset_key) as dataset_keys,
       string_agg(distinct i.import_version, ', ' order by i.import_version) as import_versions,
       count(*) filter (where i.content_hash is not null) as nonnull_import_hashes
from public.ie_hadiths h
left join public.ie_source_imports i on i.id=h.source_import_id
group by h.collection_key
order by h.collection_key;

-- 4. Imported source metadata shape.
select collection_key,
       count(*) as records,
       count(*) filter (where jsonb_typeof(metadata)='object' and metadata ? 'imported_at') as has_imported_at,
       count(*) filter (where jsonb_typeof(metadata)='object' and metadata ? 'imported_from') as has_imported_from,
       count(*) filter (where jsonb_typeof(metadata)='object' and metadata ? 'source_dataset') as has_source_dataset,
       count(*) filter (where jsonb_typeof(metadata)='object' and metadata ? 'independent_copy') as has_independent_copy,
       count(*) filter (where jsonb_typeof(metadata)='object' and metadata ? 'reader_api_source') as has_reader_api_source
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 5. JSONB shape of translations, English translation, grading and metadata.
select collection_key,
       count(*) as records,
       count(*) filter (where jsonb_typeof(translations)='object') as translation_objects,
       count(*) filter (where jsonb_typeof(translations->'en')='string') as english_string_shape,
       count(*) filter (where jsonb_typeof(grading)='object' and grading='{}'::jsonb) as empty_grading_objects,
       count(*) filter (where jsonb_typeof(metadata)='object') as metadata_objects,
       count(*) filter (where jsonb_typeof(source_refs)='object') as source_refs_objects
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 6. Text and editorial metadata gaps. English translation is a JSON string.
select collection_key,
       count(*) filter (where arabic is null or btrim(arabic)='') as arabic_gaps,
       count(*) filter (where coalesce(btrim(translations->>'en'),'')='') as english_gaps,
       count(*) filter (where narrator is null or btrim(narrator)='') as narrator_gaps,
       count(*) filter (where book_number is null) as book_number_gaps,
       count(*) filter (where chapter_number is null) as chapter_number_gaps,
       count(*) filter (where chapter_title is null or btrim(chapter_title)='') as chapter_title_gaps,
       count(*) filter (where grading='{}'::jsonb) as empty_grading_objects
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 7. Numeric Hadith-number uniqueness and range.
select collection_key,
       count(*) as records,
       count(distinct hadith_number) as distinct_hadith_numbers,
       count(*) filter (where hadith_number !~ '^[0-9]+$') as non_numeric_numbers,
       min(hadith_number::bigint) filter (where hadith_number ~ '^[0-9]+$') as min_number,
       max(hadith_number::bigint) filter (where hadith_number ~ '^[0-9]+$') as max_number
from public.ie_hadiths
group by collection_key
order by collection_key;

-- 8. Collection and book-index counts.
select 'collections' as kind, count(*) as records,
       count(*) filter (where source_import_id is null) as missing_import_links
from public.ie_hadith_collections
union all
select 'books', count(*),
       count(*) filter (where source_import_id is null)
from public.ie_hadith_books;

-- 9. Encyclopedia RLS baseline.
select count(*) as public_ie_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relkind='r'
  and c.relname like 'ie_%';


-- 10. Validate every Riyad chapter source against the pinned repository, commit, path, URL, blob, and selected record range.
select count(*) as records,
       count(*) filter (where jsonb_typeof(source_refs->'phase17_chapter_source')='object') as provenance_objects,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'repository'='AhmedBaset/hadith-json') as expected_repository,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'commit_sha'='70b83d6d21995bb32f8d7271cd75501be5a922a') as pinned_commit,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'file_path' ~ '^db/by_chapter/other_books/riyad_assalihin/(introduction|[1-9]|1[0-9])[.]json$') as allowlisted_paths,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'file_path' = 'db/by_chapter/other_books/riyad_assalihin/' || case when (source_refs->'phase17_chapter_source'->>'chapter_id')::integer=0 then 'introduction.json' else (source_refs->'phase17_chapter_source'->>'chapter_id') || '.json' end) as chapter_path_matches_id,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'file_url' = 'https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/' || (source_refs->'phase17_chapter_source'->>'file_path')) as exact_pinned_urls,
       count(*) filter (where source_refs->'phase17_chapter_source'->>'git_blob_sha' ~ '^[0-9a-f]{40}$') as valid_blob_shas,
       count(*) filter (where hadith_number::integer between (source_refs->'phase17_chapter_source'->>'db_hadith_number_first')::integer and (source_refs->'phase17_chapter_source'->>'db_hadith_number_last')::integer) as selected_record_ranges
from public.ie_hadiths
where collection_key='riyad';

-- 11. Compare each Riyad chapter's live row count with the declared pinned source-file record count and Hadith range.
select (source_refs->'phase17_chapter_source'->>'chapter_id')::integer as chapter_id,
       count(*) as database_records,
       max((source_refs->'phase17_chapter_source'->>'record_count')::integer) as declared_file_records,
       min((source_refs->'phase17_chapter_source'->>'db_hadith_number_first')::integer) as db_first,
       max((source_refs->'phase17_chapter_source'->>'db_hadith_number_last')::integer) as db_last,
       count(*) filter (
         where hadith_number::integer between
           (source_refs->'phase17_chapter_source'->>'db_hadith_number_first')::integer
           and (source_refs->'phase17_chapter_source'->>'db_hadith_number_last')::integer
       ) as records_inside_declared_range
from public.ie_hadiths
where collection_key='riyad'
group by 1
order by 1;
