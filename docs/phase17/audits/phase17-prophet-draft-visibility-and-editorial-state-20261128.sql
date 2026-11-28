-- Phase 17: Prophet draft visibility and editorial-state audit
-- Read-only. Schema inspected from public.ie_prophets before execution.
-- Confirms narrative drafts exist but remain unverified and are not selected
-- by the public reference-index page. No content or metadata is modified.

SELECT
  count(*) AS prophet_records,
  count(*) FILTER (WHERE NULLIF(btrim(story), '') IS NOT NULL) AS stories_present,
  count(*) FILTER (
    WHERE CASE
      WHEN jsonb_typeof(lessons) = 'array' THEN jsonb_array_length(lessons) > 0
      ELSE false
    END
  ) AS nonempty_lesson_arrays,
  count(*) FILTER (WHERE metadata->>'editorial_status' = 'pending_editorial_review') AS pending_editorial_review,
  count(*) FILTER (WHERE metadata->>'verification_status' = 'not_scholarly_verified') AS not_scholarly_verified,
  count(*) FILTER (WHERE metadata->>'narrative_status' = 'brief_draft') AS brief_draft_narratives,
  count(*) FILTER (WHERE metadata->>'narrative_status' = 'not_provided') AS reference_only_narratives,
  count(*) FILTER (WHERE source_import_id IS NOT NULL) AS source_import_linked
FROM public.ie_prophets;

SELECT
  metadata->>'editorial_status' AS editorial_status,
  metadata->>'verification_status' AS verification_status,
  metadata->>'narrative_status' AS narrative_status,
  count(*) AS records
FROM public.ie_prophets
GROUP BY metadata->>'editorial_status', metadata->>'verification_status', metadata->>'narrative_status'
ORDER BY editorial_status, verification_status, narrative_status;
