-- Phase 17: Qur'anic supplication reference-shape and reader-link audit
-- Read-only. Schema was inspected first: ie_duas.metadata is JSONB;
-- ie_quran_verses uses (surah_number, ayah_number) as its canonical key.

WITH parsed AS (
  SELECT
    id,
    title,
    metadata->'quran_reference' AS reference,
    CASE
      WHEN jsonb_typeof(metadata->'quran_reference') = 'object'
       AND (metadata->'quran_reference'->>'surah') ~ '^[0-9]+$'
       AND (metadata->'quran_reference'->>'ayah') ~ '^[0-9]+$'
      THEN (metadata->'quran_reference'->>'surah')::integer
    END AS surah_number,
    CASE
      WHEN jsonb_typeof(metadata->'quran_reference') = 'object'
       AND (metadata->'quran_reference'->>'surah') ~ '^[0-9]+$'
       AND (metadata->'quran_reference'->>'ayah') ~ '^[0-9]+$'
      THEN (metadata->'quran_reference'->>'ayah')::integer
    END AS ayah_number
  FROM public.ie_duas
)
SELECT
  count(*) AS dua_records,
  count(*) FILTER (WHERE jsonb_typeof(reference) = 'object') AS object_shaped_references,
  count(*) FILTER (WHERE p.surah_number BETWEEN 1 AND 114 AND p.ayah_number > 0) AS numeric_coordinates,
  count(v.ayah_number) AS canonical_verse_matches,
  count(*) FILTER (WHERE v.ayah_number IS NULL) AS unresolved_coordinates,
  (
    SELECT count(*)
    FROM (
      SELECT surah_number, ayah_number
      FROM parsed
      WHERE surah_number IS NOT NULL
      GROUP BY surah_number, ayah_number
      HAVING count(*) > 1
    ) duplicate_refs
  ) AS duplicate_reference_groups
FROM parsed p
LEFT JOIN public.ie_quran_verses v
  ON v.surah_number = p.surah_number
 AND v.ayah_number = p.ayah_number;

WITH parsed AS (
  SELECT
    id,
    title,
    metadata->'quran_reference' AS reference,
    CASE
      WHEN jsonb_typeof(metadata->'quran_reference') = 'object'
       AND (metadata->'quran_reference'->>'surah') ~ '^[0-9]+$'
       AND (metadata->'quran_reference'->>'ayah') ~ '^[0-9]+$'
      THEN (metadata->'quran_reference'->>'surah')::integer
    END AS surah_number,
    CASE
      WHEN jsonb_typeof(metadata->'quran_reference') = 'object'
       AND (metadata->'quran_reference'->>'surah') ~ '^[0-9]+$'
       AND (metadata->'quran_reference'->>'ayah') ~ '^[0-9]+$'
      THEN (metadata->'quran_reference'->>'ayah')::integer
    END AS ayah_number
  FROM public.ie_duas
)
SELECT
  p.id,
  p.title,
  p.reference,
  p.surah_number,
  p.ayah_number
FROM parsed p
LEFT JOIN public.ie_quran_verses v
  ON v.surah_number = p.surah_number
 AND v.ayah_number = p.ayah_number
WHERE jsonb_typeof(p.reference) IS DISTINCT FROM 'object'
   OR p.surah_number NOT BETWEEN 1 AND 114
   OR p.ayah_number IS NULL
   OR v.ayah_number IS NULL
ORDER BY p.id;
