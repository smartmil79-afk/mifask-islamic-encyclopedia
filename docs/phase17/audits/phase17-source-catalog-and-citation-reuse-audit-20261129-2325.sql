-- Phase 17 read-only audit: source catalog provenance and article citation reuse
-- Supabase project: honsqapwikfghoubwhcf
-- Schema was inspected before these SELECT statements were authored.
-- No INSERT, UPDATE, DELETE, DDL, policy, grant, or RLS changes are included.

-- 1. Source catalog quality using source-row counts without join fan-out.
select
  (select count(*) from public.ie_sources) as catalog_sources,
  (select count(*) from public.ie_sources where url is null or btrim(url) = '') as missing_url,
  (select count(*) from public.ie_sources where url is not null and url !~* '^https://') as non_https_url,
  (select count(*) from public.ie_sources where citation is null or btrim(citation) = '') as missing_citation,
  (select count(*) from public.ie_sources where notes is null or btrim(notes) = '') as missing_notes,
  (select count(*) from public.ie_sources where reliability_note is null or btrim(reliability_note) = '') as missing_reliability_note,
  (select count(*) from public.ie_sources s where not exists (
    select 1 from public.ie_article_sources a where a.source_id = s.id
  )) as orphan_sources;

-- 2. Catalog coverage by source type.
select
  s.source_type,
  count(*) as catalog_rows,
  count(*) filter (where exists (
    select 1 from public.ie_article_sources a where a.source_id = s.id
  )) as linked_source_rows,
  count(*) filter (where not exists (
    select 1 from public.ie_article_sources a where a.source_id = s.id
  )) as orphan_source_rows
from public.ie_sources s
group by s.source_type
order by s.source_type;

-- 3. Orphan source records retained for review; no automatic deletion is appropriate.
select
  s.id, s.source_type, s.title, s.citation, s.url, s.notes, s.reliability_note, s.created_at
from public.ie_sources s
where not exists (
  select 1 from public.ie_article_sources a where a.source_id = s.id
)
order by s.source_type, s.title;

-- 4. Duplicate normalized URLs. NULL placeholders are intentionally excluded.
select
  lower(btrim(url)) as normalized_url,
  count(*) as source_rows,
  array_agg(title order by title) as titles
from public.ie_sources
where url is not null and btrim(url) <> ''
group by lower(btrim(url))
having count(*) > 1
order by source_rows desc, normalized_url;

-- 5. Sources reused by multiple articles, for claim-level editorial review.
select
  s.id, s.source_type, s.title, s.url,
  count(distinct a.article_id) as article_count,
  string_agg(distinct ar.slug, ', ' order by ar.slug) as article_slugs
from public.ie_sources s
join public.ie_article_sources a on a.source_id = s.id
join public.ie_articles ar on ar.id = a.article_id
group by s.id, s.source_type, s.title, s.url
having count(distinct a.article_id) > 1
order by article_count desc, s.title;

-- 6. Generic collection or home-page locators shared across articles.
select
  s.id, s.source_type, s.title, s.url,
  count(distinct a.article_id) as article_count,
  string_agg(distinct ar.slug, ', ' order by ar.slug) as article_slugs
from public.ie_sources s
left join public.ie_article_sources a on a.source_id = s.id
left join public.ie_articles ar on ar.id = a.article_id
where s.url is not null
  and (
    s.url ~* '^https://[^/]+/?$'
    or s.url ~* '^https://[^/]+/(bukhari|muslim)/?$'
  )
group by s.id, s.source_type, s.title, s.url
order by article_count desc, s.title;

-- 7. Article-source relationship integrity.
select
  count(*) as relationship_rows,
  count(*) filter (where a.citation_detail is null or btrim(a.citation_detail) = '') as missing_citation_detail,
  count(*) - count(distinct (a.article_id, a.source_id)) as duplicate_article_source_pairs,
  count(*) filter (where ar.id is null) as dangling_article_links,
  count(*) filter (where s.id is null) as dangling_source_links
from public.ie_article_sources a
left join public.ie_articles ar on ar.id = a.article_id
left join public.ie_sources s on s.id = a.source_id;

-- 8. Article-level source coverage and distinct linked source count.
select
  count(*) as article_count,
  count(*) filter (where not exists (
    select 1 from public.ie_article_sources a where a.article_id = ar.id
  )) as articles_without_sources,
  (select count(*) from public.ie_article_sources) as relationship_rows,
  (select count(distinct source_id) from public.ie_article_sources) as distinct_linked_sources
from public.ie_articles ar;

-- 9. RLS state for the four tables involved in this audit.
select
  c.relname as table_name,
  c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relkind = 'r'
  and c.relname in ('ie_sources', 'ie_article_sources', 'ie_articles', 'ie_article_revisions')
order by c.relname;
