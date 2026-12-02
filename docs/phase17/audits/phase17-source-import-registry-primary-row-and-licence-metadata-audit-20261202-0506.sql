-- Phase 17: source-import registry reconciliation
-- Read-only audit. Schema was inspected before these queries.
-- Project: honsqapwikfghoubwhcf
-- Run: 2026-12-02 05:06 Africa/Lagos
-- No data, manifest, policy, or schema changes are performed.

-- 1. Confirm the audited columns and JSONB types.
SELECT table_name, column_name, data_type, udt_name, is_nullable
FROM information_schema.columns
WHERE table_schema='public'
  AND table_name IN (
    'ie_adhkar','ie_duas','ie_hadith_books','ie_hadith_collections',
    'ie_hadiths','ie_names_of_allah','ie_prophets','ie_quran_surahs',
    'ie_quran_verses','ie_seerah_events','ie_source_imports'
  )
  AND column_name IN (
    'id','source_import_id','dataset_key','status','records_total',
    'records_imported','records_skipped','content_hash','source_manifest',
    'quran_references','source_refs','translations','metadata'
  )
ORDER BY table_name, ordinal_position;

-- 2. Per-import row counts, separated by linked table.
WITH linked AS (
  SELECT source_import_id,'ie_adhkar'::text table_name,count(*)::bigint row_count
  FROM public.ie_adhkar WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_duas',count(*)::bigint
  FROM public.ie_duas WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_hadith_books',count(*)::bigint
  FROM public.ie_hadith_books WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_hadith_collections',count(*)::bigint
  FROM public.ie_hadith_collections WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_hadiths',count(*)::bigint
  FROM public.ie_hadiths WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_names_of_allah',count(*)::bigint
  FROM public.ie_names_of_allah WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_prophets',count(*)::bigint
  FROM public.ie_prophets WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_quran_surahs',count(*)::bigint
  FROM public.ie_quran_surahs WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_quran_verses',count(*)::bigint
  FROM public.ie_quran_verses WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_seerah_events',count(*)::bigint
  FROM public.ie_seerah_events WHERE source_import_id IS NOT NULL GROUP BY source_import_id
),
totals AS (
  SELECT source_import_id,
         sum(row_count)::bigint linked_rows,
         jsonb_object_agg(table_name,row_count ORDER BY table_name) table_counts
  FROM linked GROUP BY source_import_id
)
SELECT i.id,i.dataset_key,i.import_version,i.status,
       i.records_total,i.records_imported,i.records_skipped,
       COALESCE(t.linked_rows,0) linked_rows,
       COALESCE(t.table_counts,'{}'::jsonb) table_counts,
       CASE
         WHEN i.dataset_key='quran-english-saheeh'
           THEN COALESCE((t.table_counts->>'ie_quran_verses')::bigint,0)
         WHEN i.dataset_key IN ('riyad','malik')
           THEN COALESCE((t.table_counts->>'ie_hadiths')::bigint,0)
         WHEN i.dataset_key='quran-prophets-reference-index-v1'
           THEN COALESCE((t.table_counts->>'ie_prophets')::bigint,0)
         WHEN i.dataset_key='seerah-quran-reference-index-v1'
           THEN COALESCE((t.table_counts->>'ie_seerah_events')::bigint,0)
         WHEN i.dataset_key='quranic-duas-english-saheeh-v1'
           THEN COALESCE((t.table_counts->>'ie_duas')::bigint,0)
         ELSE NULL
       END AS primary_content_rows
FROM public.ie_source_imports i
LEFT JOIN totals t ON t.source_import_id=i.id
ORDER BY i.created_at,i.dataset_key;

-- 3. Registry summary; compare each dataset's primary content table,
-- not the aggregate of primary rows plus related collection/Surah/Dua rows.
WITH linked AS (
  SELECT source_import_id,'ie_duas'::text table_name,count(*)::bigint row_count
  FROM public.ie_duas WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_hadith_collections',count(*)::bigint
  FROM public.ie_hadith_collections WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_hadiths',count(*)::bigint
  FROM public.ie_hadiths WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_prophets',count(*)::bigint
  FROM public.ie_prophets WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_quran_surahs',count(*)::bigint
  FROM public.ie_quran_surahs WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_quran_verses',count(*)::bigint
  FROM public.ie_quran_verses WHERE source_import_id IS NOT NULL GROUP BY source_import_id
  UNION ALL
  SELECT source_import_id,'ie_seerah_events',count(*)::bigint
  FROM public.ie_seerah_events WHERE source_import_id IS NOT NULL GROUP BY source_import_id
),
totals AS (
  SELECT source_import_id,jsonb_object_agg(table_name,row_count) table_counts
  FROM linked GROUP BY source_import_id
)
SELECT count(*) FILTER (WHERE i.status='completed') completed_imports,
       count(*) FILTER (WHERE i.status='failed') failed_imports,
       count(*) FILTER (WHERE i.status IN ('partial','running','pending')) other_state_imports,
       count(*) FILTER (WHERE i.content_hash IS NULL OR btrim(i.content_hash)='') missing_content_hash,
       count(*) FILTER (
         WHERE NULLIF(btrim(i.source_manifest->>'source_hash'),'') IS NULL
       ) missing_manifest_source_hash,
       count(*) FILTER (
         WHERE i.status='completed'
           AND CASE
             WHEN i.dataset_key='quran-english-saheeh'
               THEN COALESCE((t.table_counts->>'ie_quran_verses')::bigint,0) <> i.records_imported
             WHEN i.dataset_key IN ('riyad','malik')
               THEN COALESCE((t.table_counts->>'ie_hadiths')::bigint,0) <> i.records_imported
             WHEN i.dataset_key='quran-prophets-reference-index-v1'
               THEN COALESCE((t.table_counts->>'ie_prophets')::bigint,0) <> i.records_imported
             WHEN i.dataset_key='seerah-quran-reference-index-v1'
               THEN COALESCE((t.table_counts->>'ie_seerah_events')::bigint,0) <> i.records_imported
             WHEN i.dataset_key='quranic-duas-english-saheeh-v1'
               THEN COALESCE((t.table_counts->>'ie_duas')::bigint,0) <> i.records_imported
             ELSE false
           END
       ) primary_count_mismatches
FROM public.ie_source_imports i
LEFT JOIN totals t ON t.source_import_id=i.id;

-- 4. Detect source_import_id values that do not resolve to a registry row.
WITH refs AS (
  SELECT 'ie_adhkar'::text table_name,source_import_id FROM public.ie_adhkar WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_duas',source_import_id FROM public.ie_duas WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_hadith_books',source_import_id FROM public.ie_hadith_books WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_hadith_collections',source_import_id FROM public.ie_hadith_collections WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_hadiths',source_import_id FROM public.ie_hadiths WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_names_of_allah',source_import_id FROM public.ie_names_of_allah WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_prophets',source_import_id FROM public.ie_prophets WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_quran_surahs',source_import_id FROM public.ie_quran_surahs WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_quran_verses',source_import_id FROM public.ie_quran_verses WHERE source_import_id IS NOT NULL
  UNION ALL SELECT 'ie_seerah_events',source_import_id FROM public.ie_seerah_events WHERE source_import_id IS NOT NULL
)
SELECT r.table_name,count(*) AS orphaned_links
FROM refs r
LEFT JOIN public.ie_source_imports i ON i.id=r.source_import_id
WHERE i.id IS NULL
GROUP BY r.table_name
ORDER BY r.table_name;

-- 5. Qur'an import batches: primary verse counts and Surah metadata counts.
SELECT i.id,
       (i.source_manifest->'batch'->>'start')::integer batch_start,
       (i.source_manifest->'batch'->>'end')::integer batch_end,
       i.status,i.records_total,i.records_imported,
       (SELECT count(*) FROM public.ie_quran_verses v WHERE v.source_import_id=i.id) actual_verse_rows,
       (SELECT count(*) FROM public.ie_quran_surahs s WHERE s.source_import_id=i.id) actual_surah_rows,
       CASE WHEN i.source_manifest ? 'batch' THEN
         (i.source_manifest->'batch'->>'end')::integer
         - (i.source_manifest->'batch'->>'start')::integer + 1
       ELSE NULL END expected_surah_rows
FROM public.ie_source_imports i
WHERE i.dataset_key='quran-english-saheeh'
ORDER BY batch_start NULLS FIRST;

-- 6. Validate completed QuranEnc batch ranges and detect overlaps.
WITH batches AS (
  SELECT id,
         (source_manifest->'batch'->>'start')::integer batch_start,
         (source_manifest->'batch'->>'end')::integer batch_end
  FROM public.ie_source_imports
  WHERE dataset_key='quran-english-saheeh'
    AND status='completed'
    AND source_manifest ? 'batch'
),
ordered AS (
  SELECT *,
         max(batch_end) OVER (
           ORDER BY batch_start,batch_end
           ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
         ) prior_max_end
  FROM batches
)
SELECT count(*) completed_batched_imports,
       count(*) FILTER (
         WHERE batch_start IS NULL OR batch_end IS NULL
            OR batch_start<1 OR batch_end>114 OR batch_end<batch_start
       ) invalid_ranges,
       count(*) FILTER (
         WHERE prior_max_end IS NOT NULL AND batch_start<=prior_max_end
       ) overlapping_ranges
FROM ordered;

-- 7. Hadith collection rows are auxiliary metadata, not primary Hadith records.
SELECT i.dataset_key,i.status,
       (SELECT count(*) FROM public.ie_hadiths h WHERE h.source_import_id=i.id) hadith_rows,
       (SELECT count(*) FROM public.ie_hadith_collections c WHERE c.source_import_id=i.id) collection_rows,
       (SELECT count(*) FROM public.ie_hadith_books b WHERE b.source_import_id=i.id) book_rows,
       i.records_imported
FROM public.ie_source_imports i
WHERE i.dataset_key IN ('malik','riyad')
ORDER BY i.dataset_key;

-- 8. Import-registry hash and licence metadata coverage.
SELECT count(*) total_imports,
       count(*) FILTER (WHERE status='completed') completed,
       count(*) FILTER (WHERE status='failed') failed,
       count(*) FILTER (WHERE content_hash IS NULL OR btrim(content_hash)='') missing_content_hash,
       count(*) FILTER (
         WHERE NULLIF(btrim(source_manifest->>'source_hash'),'') IS NULL
       ) missing_manifest_source_hash,
       count(*) FILTER (
         WHERE NULLIF(btrim(source_manifest->>'license_terms_url'),'') IS NULL
       ) missing_license_terms_url,
       count(*) FILTER (
         WHERE NULLIF(btrim(source_manifest->>'terms'),'') IS NULL
       ) missing_terms_note
FROM public.ie_source_imports;

-- 9. Identify exact import records with incomplete source/rights metadata.
SELECT dataset_key,import_version,status,records_imported,
       CASE WHEN NULLIF(btrim(source_manifest->>'license_terms_url'),'') IS NULL
            THEN 'missing' ELSE 'present' END license_terms_url_status,
       CASE WHEN NULLIF(btrim(source_manifest->>'terms'),'') IS NULL
            THEN 'missing' ELSE 'present' END terms_note_status,
       CASE WHEN NULLIF(btrim(content_hash),'') IS NULL
            THEN 'missing' ELSE 'present' END content_hash_status,
       CASE WHEN NULLIF(btrim(source_manifest->>'source_hash'),'') IS NULL
            THEN 'missing' ELSE 'present' END source_hash_status
FROM public.ie_source_imports
WHERE NULLIF(btrim(source_manifest->>'license_terms_url'),'') IS NULL
   OR NULLIF(btrim(source_manifest->>'terms'),'') IS NULL
   OR NULLIF(btrim(content_hash),'') IS NULL
   OR NULLIF(btrim(source_manifest->>'source_hash'),'') IS NULL
ORDER BY dataset_key,created_at;

-- 10. Project-wide RLS status for public Encyclopedia tables.
SELECT count(*) AS ie_tables,
       count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
       count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public'
  AND left(c.relname,3)='ie_'
  AND c.relkind='r';
