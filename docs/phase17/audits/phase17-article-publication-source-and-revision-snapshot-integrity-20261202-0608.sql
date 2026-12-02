-- Phase 17 read-only audit
-- Article publication state, public-read query behavior, source links and revision snapshots
-- Schema was inspected before these queries. No writes are included.

select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions')
order by table_name,ordinal_position;

select c.slug as category,a.status,a.verification_status,count(*)::int as articles
from public.ie_articles a
left join public.ie_categories c on c.id=a.category_id
group by c.slug,a.status,a.verification_status
order by c.slug,a.status,a.verification_status;

select count(*)::int as total_articles,
       count(*) filter(where nullif(btrim(summary),'') is null)::int as missing_summaries,
       count(*) filter(where jsonb_typeof(content)<>'array')::int as non_array_content,
       count(*) filter(where coalesce(cardinality(reference_texts),0)=0)::int as no_reference_text_entries
from public.ie_articles;

select count(*)::int as article_source_links,
       count(distinct article_id)::int as linked_articles,
       count(*) filter(where nullif(btrim(citation_detail),'') is null)::int as blank_citation_details,
       count(*)-count(distinct (article_id,source_id)) as duplicate_article_source_pairs,
       count(*) filter(where not exists(select 1 from public.ie_articles a where a.id=ie_article_sources.article_id))::int as orphan_article_links,
       count(*) filter(where not exists(select 1 from public.ie_sources s where s.id=ie_article_sources.source_id))::int as orphan_source_links
from public.ie_article_sources;

select source_type,count(*)::int as sources,
       count(*) filter(where url is null or btrim(url)='')::int as missing_urls,
       count(*) filter(where url is not null and url !~* '^https://')::int as non_https_urls,
       count(*) filter(where nullif(btrim(notes),'') is null)::int as missing_notes,
       count(*) filter(where nullif(btrim(reliability_note),'') is null)::int as missing_reliability_notes
from public.ie_sources
group by source_type
order by source_type;

select lower(regexp_replace(btrim(url),'[?#].*$','')) as normalized_url,
       count(*)::int as records,
       array_agg(title order by title) as titles
from public.ie_sources
where url is not null and btrim(url)<>''
group by lower(regexp_replace(btrim(url),'[?#].*$',''))
having count(*)>1
order by records desc,normalized_url;

select count(*)::int as revisions,
       count(distinct article_id)::int as articles_with_revisions,
       (select count(*) from public.ie_articles a where not exists(select 1 from public.ie_article_revisions r where r.article_id=a.id))::int as articles_without_revisions,
       count(*) filter(where jsonb_typeof(snapshot)<>'object')::int as non_object_snapshots,
       count(*) filter(where snapshot ? 'source_links')::int as snapshots_with_source_links,
       count(*) filter(where snapshot ? 'sources')::int as snapshots_with_sources,
       count(*) filter(where snapshot ? 'content')::int as snapshots_with_content,
       count(*) filter(where snapshot ? 'verification_status')::int as snapshots_with_verification_status
from public.ie_article_revisions;

select a.slug,a.title,c.slug as category,a.status,a.verification_status,a.published_at,
       a.reviewer_name,a.verified_by,a.verified_at,a.verification_notes,
       (select count(*) from public.ie_article_sources x where x.article_id=a.id)::int as source_links,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id)::int as revisions
from public.ie_articles a
left join public.ie_categories c on c.id=a.category_id
where a.status='published'
order by a.slug;

select s.id,s.title,s.citation,s.url,s.notes,s.reliability_note,
       (select count(*) from public.ie_article_sources x where x.source_id=s.id)::int as linked_articles
from public.ie_sources s
where s.url is null or btrim(s.url)=''
order by s.source_type,s.title;

select count(*)::int as articles,
       count(*) filter(where not exists(select 1 from public.ie_article_sources x where x.article_id=a.id))::int as articles_without_sources,
       count(*) filter(where status='published')::int as published,
       count(*) filter(where status='review')::int as in_review
from public.ie_articles a;

select p.oid::regprocedure::text as signature,
       p.prosecdef as security_definer,
       p.proconfig as function_settings,
       pg_get_functiondef(p.oid) as definition
from pg_proc p
join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname='ie_search_published_articles';

select count(*) filter(where c.relname like 'ie_%')::int as ie_tables,
       count(*) filter(where c.relname like 'ie_%' and c.relrowsecurity)::int as ie_tables_rls_enabled,
       count(*) filter(where c.relname like 'ie_%' and not c.relrowsecurity)::int as ie_tables_rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r';
