-- Phase 17: whole-library coverage and revision snapshot integrity.
-- Read-only audit. No INSERT, UPDATE, DELETE, DDL, grants, or policy changes.
-- Schema inspected 2026-11-29: ie_articles.content jsonb;
-- ie_article_revisions.snapshot jsonb; categories and source links use the
-- exact columns referenced below. Qur'an English is translations->'en'->>'text';
-- Hadith English is translations->>'en'.

select jsonb_build_object(
  'audited_at', now(),
  'categories', (
    select jsonb_agg(
      jsonb_build_object(
        'slug', c.slug,
        'name', c.name,
        'article_count', coalesce(x.n, 0)
      ) order by c.sort_order, c.slug
    )
    from public.ie_categories c
    left join (
      select category_id, count(*)::int as n
      from public.ie_articles
      group by category_id
    ) x on x.category_id = c.id
  ),
  'articles', (
    select jsonb_build_object(
      'total', count(*),
      'published', count(*) filter (where status = 'published'),
      'review', count(*) filter (where status <> 'published'),
      'verified', count(*) filter (where verification_status = 'verified'),
      'unverified', count(*) filter (where verification_status is distinct from 'verified'),
      'missing_reviewer', count(*) filter (where nullif(btrim(reviewer_name), '') is null),
      'missing_sources', count(*) filter (
        where not exists (
          select 1 from public.ie_article_sources s
          where s.article_id = ie_articles.id
        )
      )
    )
    from public.ie_articles
  ),
  'revisions', (
    select jsonb_build_object(
      'rows', count(*),
      'articles_covered', (
        select count(distinct article_id) from public.ie_article_revisions
      ),
      'articles_without_revision', (
        select count(*) from public.ie_articles a
        where not exists (
          select 1 from public.ie_article_revisions r
          where r.article_id = a.id
        )
      ),
      'latest_content_mismatch', (
        select count(*)
        from public.ie_articles a
        join lateral (
          select snapshot
          from public.ie_article_revisions r
          where r.article_id = a.id
          order by revision_number desc, created_at desc
          limit 1
        ) lr on true
        where lr.snapshot->'content' is distinct from a.content
      ),
      'latest_title_mismatch', (
        select count(*)
        from public.ie_articles a
        join lateral (
          select snapshot
          from public.ie_article_revisions r
          where r.article_id = a.id
          order by revision_number desc, created_at desc
          limit 1
        ) lr on true
        where lr.snapshot->>'title' is distinct from a.title
      )
    )
    from public.ie_article_revisions
  ),
  'quran', (
    select jsonb_build_object(
      'verses', count(*),
      'arabic_gaps', count(*) filter (where nullif(btrim(arabic), '') is null),
      'transliteration_gaps', count(*) filter (where nullif(btrim(transliteration), '') is null),
      'english_gaps', count(*) filter (
        where nullif(btrim(translations->'en'->>'text'), '') is null
      ),
      'edition_gaps', count(*) filter (
        where nullif(btrim(translations->'en'->>'edition'), '') is null
           or nullif(btrim(translations->'en'->>'version'), '') is null
           or nullif(btrim(translations->'en'->>'publisher'), '') is null
           or nullif(btrim(translations->'en'->>'source_url'), '') is null
      )
    )
    from public.ie_quran_verses
  ),
  'hadith', (
    select jsonb_agg(to_jsonb(h) order by h.collection)
    from (
      select
        collection_key as collection,
        count(*) as records,
        count(*) filter (where nullif(btrim(arabic), '') is null) as arabic_gaps,
        count(*) filter (where nullif(btrim(translations->>'en'), '') is null) as english_gaps,
        count(*) filter (where book_number is null) as missing_book_number,
        count(*) filter (where grading = '{}'::jsonb) as empty_grading
      from public.ie_hadiths
      group by collection_key
    ) h
  ),
  'source_imports', (
    select jsonb_build_object(
      'manifests', count(*),
      'missing_hashes', count(*) filter (where content_hash is null),
      'completed', count(*) filter (where status = 'completed')
    )
    from public.ie_source_imports
  ),
  'prophets', (
    select jsonb_build_object(
      'records', count(*),
      'story_gaps', count(*) filter (where nullif(btrim(story), '') is null),
      'empty_lessons', count(*) filter (where lessons = '[]'::jsonb),
      'missing_import', count(*) filter (where source_import_id is null)
    )
    from public.ie_prophets
  ),
  'seerah', (
    select jsonb_build_object(
      'records', count(*),
      'description_gaps', count(*) filter (where nullif(btrim(description), '') is null),
      'missing_import', count(*) filter (where source_import_id is null)
    )
    from public.ie_seerah_events
  )
) as phase17_audit;
