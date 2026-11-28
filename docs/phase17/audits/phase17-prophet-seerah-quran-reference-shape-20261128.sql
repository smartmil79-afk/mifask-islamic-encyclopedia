-- Phase 17: Prophet and Seerah Qur'an-reference shape/integrity audit
-- Date: 2026-11-28
-- Project: honsqapwikfghoubwhcf
-- Read-only. No INSERT, UPDATE, DELETE, DDL, grant, or policy statements.
--
-- Schema inspected before execution:
-- ie_prophets.quran_references jsonb; id/name/story/lessons/source_import_id
-- ie_seerah_events.source_refs jsonb; id/title/description/source_import_id
-- ie_quran_verses primary key (surah_number, ayah_number)
--
-- Expected JSON shapes:
-- Prophet quran_references: objects with surah, ayah, url, label, local_reader.
-- Seerah source_refs: objects with kind='quran' and those same coordinate fields,
-- or kind='tafsir' with url and title. Tafsir references are not forced into
-- a Qur'an-verse coordinate shape.

WITH refs AS (
  SELECT 'prophet'::text AS content_type,
         p.id AS record_id,
         'quran'::text AS ref_kind,
         e.ref
  FROM public.ie_prophets p
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(p.quran_references)='array'
         THEN p.quran_references ELSE '[]'::jsonb END
  ) AS e(ref)
  UNION ALL
  SELECT 'seerah'::text,
         s.id,
         coalesce(e.ref->>'kind','unknown'),
         e.ref
  FROM public.ie_seerah_events s
  CROSS JOIN LATERAL jsonb_array_elements(
    CASE WHEN jsonb_typeof(s.source_refs)='array'
         THEN s.source_refs ELSE '[]'::jsonb END
  ) AS e(ref)
),
parsed AS (
  SELECT content_type,record_id,ref_kind,ref,
         CASE WHEN (ref->>'surah') ~ '^[0-9]+$'
              THEN (ref->>'surah')::integer END AS surah_num,
         CASE WHEN (ref->>'ayah') ~ '^[0-9]+$'
              THEN (ref->>'ayah')::integer END AS ayah_num,
         ref->>'url' AS url,
         ref->>'local_reader' AS local_reader,
         ref->>'label' AS label,
         ref->>'title' AS title
  FROM refs
),
checked AS (
  SELECT p.*, q.surah_number IS NOT NULL AS verse_exists
  FROM parsed p
  LEFT JOIN public.ie_quran_verses q
    ON q.surah_number=p.surah_num
   AND q.ayah_number=p.ayah_num
)
SELECT content_type,
       ref_kind,
       count(*) AS reference_items,
       count(*) FILTER (WHERE jsonb_typeof(ref)='object') AS object_items,
       count(*) FILTER (WHERE nullif(btrim(url),'') IS NULL) AS missing_urls,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND (surah_num IS NULL OR ayah_num IS NULL)) AS quran_missing_coordinates,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND NOT coalesce(verse_exists,false)) AS quran_unresolved_canonical_verses,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND nullif(btrim(label),'') IS NULL) AS quran_missing_labels,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND nullif(btrim(local_reader),'') IS NULL) AS quran_missing_local_reader_links,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND url IS DISTINCT FROM
                             'https://quran.com/'||(ref->>'surah')||'/'||(ref->>'ayah')) AS quran_url_mismatches,
       count(*) FILTER (WHERE ref_kind='quran'
                         AND local_reader IS DISTINCT FROM
                             '/quran?surah='||(ref->>'surah')||'&ayah='||(ref->>'ayah')) AS quran_local_reader_mismatches,
       count(*) FILTER (WHERE ref_kind='tafsir'
                         AND nullif(btrim(title),'') IS NULL) AS tafsir_missing_titles
FROM checked
GROUP BY content_type,ref_kind
ORDER BY content_type,ref_kind;

-- Content-record coverage and import-link evidence.
SELECT 'prophets' AS dataset,
       count(*) AS records,
       count(*) FILTER (WHERE nullif(btrim(story),'') IS NOT NULL) AS populated_text,
       count(*) FILTER (WHERE jsonb_typeof(lessons)='array'
                         AND jsonb_array_length(lessons)>0) AS populated_lessons,
       count(*) FILTER (WHERE source_import_id IS NOT NULL) AS import_linked,
       sum(CASE WHEN jsonb_typeof(quran_references)='array'
                THEN jsonb_array_length(quran_references) ELSE 0 END) AS reference_items
FROM public.ie_prophets
UNION ALL
SELECT 'seerah',
       count(*),
       count(*) FILTER (WHERE nullif(btrim(description),'') IS NOT NULL),
       count(*) FILTER (WHERE jsonb_typeof(source_refs)='array'
                         AND jsonb_array_length(source_refs)>0),
       count(*) FILTER (WHERE source_import_id IS NOT NULL),
       sum(CASE WHEN jsonb_typeof(source_refs)='array'
                THEN jsonb_array_length(source_refs) ELSE 0 END)
FROM public.ie_seerah_events;
