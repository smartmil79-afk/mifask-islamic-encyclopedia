-- Phase 17: make article edits and their source-aware revision snapshots atomic.
-- The function is SECURITY INVOKER: existing RLS and authenticated table grants
-- continue to authorize every read, insert and update. No service-role bypass.
DO $phase17_preflight$
DECLARE
  v_duplicate_groups bigint;
BEGIN
  SELECT count(*) INTO v_duplicate_groups
  FROM (
    SELECT article_id, revision_number
    FROM public.ie_article_revisions
    GROUP BY article_id, revision_number
    HAVING count(*) > 1
  ) duplicates;

  IF v_duplicate_groups <> 0 THEN
    RAISE EXCEPTION 'Cannot add article revision uniqueness: % duplicate article/revision keys exist', v_duplicate_groups;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'ie_update_article_with_revision'
  ) THEN
    RAISE EXCEPTION 'ie_update_article_with_revision already exists; inspect before replacing';
  END IF;
END
$phase17_preflight$;

CREATE UNIQUE INDEX ie_article_revisions_article_revision_number_uidx
  ON public.ie_article_revisions (article_id, revision_number);

CREATE FUNCTION public.ie_update_article_with_revision(
  p_article_id uuid,
  p_expected_updated_at timestamp with time zone,
  p_article_payload jsonb,
  p_change_note text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $phase17$
DECLARE
  v_old public.ie_articles%ROWTYPE;
  v_new public.ie_articles%ROWTYPE;
  v_role text;
  v_actor text;
  v_content_changed boolean;
  v_bad_keys text[];
  v_source_link_count bigint;
  v_source_links jsonb;
  v_snapshot jsonb;
  v_revision_number integer;
  v_revision_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'An authenticated CMS session is required'
      USING ERRCODE = '42501';
  END IF;

  SELECT a.role
    INTO v_role
  FROM public.ie_admins AS a
  WHERE a.user_id = auth.uid()
    AND a.active IS TRUE;

  IF v_role IS NULL OR v_role NOT IN ('admin', 'editor', 'reviewer') THEN
    RAISE EXCEPTION 'An active Encyclopedia CMS role is required'
      USING ERRCODE = '42501';
  END IF;

  IF pg_catalog.jsonb_typeof(p_article_payload) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'Article payload must be a JSON object'
      USING ERRCODE = '22023';
  END IF;

  SELECT pg_catalog.array_agg(k)
    INTO v_bad_keys
  FROM pg_catalog.jsonb_object_keys(p_article_payload) AS keys(k)
  WHERE k <> ALL (ARRAY[
    'title','slug','summary','category_id','content','reference_texts',
    'status','arabic_text','featured','reviewer_name','verification_status',
    'verified_by','verified_at','verification_notes','tags','author_name',
    'reading_minutes','published_at','updated_at'
  ]::text[]);

  IF v_bad_keys IS NOT NULL THEN
    RAISE EXCEPTION 'Unsupported article payload fields: %',
      pg_catalog.array_to_string(v_bad_keys, ', ')
      USING ERRCODE = '22023';
  END IF;

  SELECT a.*
    INTO v_old
  FROM public.ie_articles AS a
  WHERE a.id = p_article_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Article not found or not visible to this CMS role'
      USING ERRCODE = 'P0002';
  END IF;

  IF p_expected_updated_at IS NULL
     OR v_old.updated_at IS DISTINCT FROM p_expected_updated_at THEN
    RAISE EXCEPTION 'Article changed since it was loaded; reload before saving'
      USING ERRCODE = '40001';
  END IF;

  v_new := pg_catalog.jsonb_populate_record(v_old, p_article_payload);

  v_content_changed :=
       v_old.title IS DISTINCT FROM v_new.title
    OR v_old.slug IS DISTINCT FROM v_new.slug
    OR v_old.summary IS DISTINCT FROM v_new.summary
    OR v_old.category_id IS DISTINCT FROM v_new.category_id
    OR v_old.content IS DISTINCT FROM v_new.content
    OR v_old.arabic_text IS DISTINCT FROM v_new.arabic_text
    OR v_old.reference_texts IS DISTINCT FROM v_new.reference_texts;

  -- Non-reviewers may retain an existing review state only when the
  -- scholarly content is unchanged. They may downgrade to unverified.
  IF v_role <> 'reviewer' AND v_new.verification_status <> 'unverified' THEN
    IF v_new.verification_status IS DISTINCT FROM v_old.verification_status
       OR v_content_changed THEN
      RAISE EXCEPTION 'Only an active reviewer may add or renew a review status or edit reviewed scholarly content'
        USING ERRCODE = '42501';
    END IF;

    v_new.reviewer_name := v_old.reviewer_name;
    v_new.verified_by := v_old.verified_by;
    v_new.verified_at := v_old.verified_at;
    v_new.verification_notes := v_old.verification_notes;
  ELSIF v_role = 'reviewer' AND v_new.verification_status = 'verified' THEN
    v_new.verified_by := COALESCE(NULLIF(auth.jwt() ->> 'email', ''), auth.uid()::text);
    v_new.verified_at := pg_catalog.clock_timestamp();
  ELSE
    v_new.verified_by := NULL;
    v_new.verified_at := NULL;
  END IF;

  IF v_new.status = 'published' AND v_old.status IS DISTINCT FROM 'published' THEN
    IF v_role NOT IN ('admin', 'reviewer') THEN
      RAISE EXCEPTION 'Only an administrator or reviewer may publish an article'
        USING ERRCODE = '42501';
    END IF;
    IF v_new.verification_status <> 'verified' THEN
      RAISE EXCEPTION 'Publication requires reviewer-verified status'
        USING ERRCODE = '23514';
    END IF;
  END IF;

  IF v_new.status = 'published'
     AND v_old.status = 'published'
     AND v_content_changed
     AND v_new.verification_status <> 'verified' THEN
    RAISE EXCEPTION 'Changes to published scholarly content require reviewer verification or a move back to review/draft'
      USING ERRCODE = '23514';
  END IF;

  IF v_new.status = 'published' THEN
    v_new.published_at := COALESCE(v_old.published_at, pg_catalog.clock_timestamp());
  ELSE
    v_new.published_at := NULL;
  END IF;

  -- Authenticated editors update the record but do not silently replace its author.
  v_new.author_name := v_old.author_name;
  v_new.updated_at := pg_catalog.clock_timestamp();

  SELECT count(*)
    INTO v_source_link_count
  FROM public.ie_article_sources AS s
  WHERE s.article_id = p_article_id;

  SELECT COALESCE(
    pg_catalog.jsonb_agg(
      pg_catalog.jsonb_build_object(
        'source_id', src.id,
        'source_type', src.source_type,
        'title', src.title,
        'citation', src.citation,
        'url', src.url,
        'notes', src.notes,
        'reliability_note', src.reliability_note,
        'source_created_at', src.created_at,
        'citation_detail', link.citation_detail
      )
      ORDER BY src.id
    ),
    '[]'::jsonb
  )
    INTO v_source_links
  FROM public.ie_article_sources AS link
  JOIN public.ie_sources AS src ON src.id = link.source_id
  WHERE link.article_id = p_article_id;

  IF pg_catalog.jsonb_array_length(v_source_links) <> v_source_link_count THEN
    RAISE EXCEPTION 'Could not capture every linked source; no article change was applied'
      USING ERRCODE = '23503';
  END IF;

  v_snapshot :=
    pg_catalog.to_jsonb(v_old)
    || pg_catalog.jsonb_build_object(
      'source_links_snapshot_version', 1,
      'source_links', v_source_links
    );

  SELECT COALESCE(pg_catalog.max(r.revision_number), 0) + 1
    INTO v_revision_number
  FROM public.ie_article_revisions AS r
  WHERE r.article_id = p_article_id;

  v_actor := COALESCE(NULLIF(auth.jwt() ->> 'email', ''), auth.uid()::text);

  INSERT INTO public.ie_article_revisions (
    article_id, revision_number, snapshot, changed_by, change_note
  )
  VALUES (
    p_article_id,
    v_revision_number,
    v_snapshot,
    v_actor,
    COALESCE(NULLIF(pg_catalog.btrim(p_change_note), ''), 'Editorial update')
  )
  RETURNING id INTO v_revision_id;

  UPDATE public.ie_articles AS a
  SET
    title = v_new.title,
    slug = v_new.slug,
    summary = v_new.summary,
    content = v_new.content,
    arabic_text = v_new.arabic_text,
    category_id = v_new.category_id,
    status = v_new.status,
    author_name = v_new.author_name,
    reviewer_name = v_new.reviewer_name,
    reading_minutes = v_new.reading_minutes,
    tags = v_new.tags,
    featured = v_new.featured,
    published_at = v_new.published_at,
    updated_at = v_new.updated_at,
    reference_texts = v_new.reference_texts,
    verification_status = v_new.verification_status,
    verified_by = v_new.verified_by,
    verified_at = v_new.verified_at,
    verification_notes = v_new.verification_notes
  WHERE a.id = p_article_id
    AND a.updated_at = p_expected_updated_at;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Article changed during save; transaction rolled back'
      USING ERRCODE = '40001';
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'article_id', p_article_id,
    'revision_id', v_revision_id,
    'revision_number', v_revision_number,
    'updated_at', v_new.updated_at,
    'source_links_captured', pg_catalog.jsonb_array_length(v_source_links)
  );
END
$phase17$;

REVOKE ALL ON FUNCTION public.ie_update_article_with_revision(uuid, timestamp with time zone, jsonb, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.ie_update_article_with_revision(uuid, timestamp with time zone, jsonb, text)
  TO authenticated;

COMMENT ON FUNCTION public.ie_update_article_with_revision(uuid, timestamp with time zone, jsonb, text)
  IS 'Atomic authenticated CMS article update with pre-change article and complete linked-source snapshot; SECURITY INVOKER and subject to existing RLS.';
