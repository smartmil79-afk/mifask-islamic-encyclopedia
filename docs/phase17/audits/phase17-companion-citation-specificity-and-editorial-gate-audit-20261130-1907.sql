-- Phase 17 Companion citation specificity and editorial-gate audit
-- Read-only SELECT statements. No content, source, revision, policy or schema changes.

select c.id, c.slug, c.name,
       count(a.id)::int as article_count,
       count(*) filter (where a.verification_status = 'verified')::int as verified_count,
       count(*) filter (where a.status = 'published')::int as published_count
from public.ie_categories c
left join public.ie_articles a on a.category_id = c.id
group by c.id, c.slug, c.name
order by c.sort_order, c.name;

select a.id, a.slug, a.title, a.status, a.verification_status,
       a.author_name, a.reviewer_name,
       count(x.source_id)::int as source_link_count,
       count(x.source_id) filter (where nullif(btrim(x.citation_detail), '') is null)::int as citation_detail_gaps
from public.ie_articles a
join public.ie_categories c on c.id = a.category_id
left join public.ie_article_sources x on x.article_id = a.id
where c.slug = 'companions'
group by a.id, a.slug, a.title, a.status, a.verification_status, a.author_name, a.reviewer_name
order by a.title;

select s.source_type,
       count(*)::int as links,
       count(distinct s.id)::int as distinct_sources,
       count(*) filter (where nullif(btrim(s.url), '') is null)::int as url_gaps,
       count(*) filter (where s.url !~ '^https://')::int as non_https,
       count(*) filter (where nullif(btrim(s.citation), '') is null)::int as citation_gaps,
       count(*) filter (where coalesce(s.reliability_note, '') ilike '%landing page%')::int as landing_page_flags
from public.ie_articles a
join public.ie_categories c on c.id = a.category_id
join public.ie_article_sources x on x.article_id = a.id
join public.ie_sources s on s.id = x.source_id
where c.slug = 'companions'
group by s.source_type
order by s.source_type;

select a.slug, s.title as source_title, s.source_type, s.url, s.citation, s.reliability_note
from public.ie_articles a
join public.ie_categories c on c.id = a.category_id
join public.ie_article_sources x on x.article_id = a.id
join public.ie_sources s on s.id = x.source_id
where c.slug = 'companions'
  and (coalesce(s.reliability_note, '') ilike '%landing page%'
       or s.url in ('https://quran.com', 'https://sunnah.com/', 'https://sunnah.com/bukhari')
       or nullif(btrim(s.citation), '') is null)
order by a.slug, s.title;

select count(*)::int as revision_count,
       count(*) filter (where snapshot ? 'source_links_snapshot_version')::int as source_snapshot_version_count,
       count(*) filter (where jsonb_typeof(snapshot->'source_links') = 'array')::int as source_links_array_count,
       count(*) filter (
         where jsonb_typeof(snapshot->'source_links') = 'array'
           and jsonb_array_length(snapshot->'source_links') > 0
       )::int as nonempty_source_snapshots,
       min(created_at) as first_revision_at,
       max(created_at) as latest_revision_at
from public.ie_article_revisions;

select count(*)::int as companion_articles,
       count(*) filter (where reviewer_name is null or btrim(reviewer_name) = '')::int as missing_reviewer,
       count(*) filter (where verification_status = 'verified')::int as verified,
       count(*) filter (where status = 'published' and verification_status <> 'verified')::int as published_unverified
from public.ie_articles
where category_id = (select id from public.ie_categories where slug = 'companions');

select count(*)::int as ie_table_count,
       count(*) filter (where c.relrowsecurity)::int as rls_enabled_count,
       count(*) filter (where not c.relrowsecurity)::int as rls_disabled_count
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind in ('r', 'p')
  and left(c.relname, 3) = 'ie_';
