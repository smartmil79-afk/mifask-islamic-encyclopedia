-- Phase 17: Companion citation specificity and source-revision integrity audit
-- Date: 2026-12-02 13:45 Africa/Lagos
-- Project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. Execute each statement separately.
-- No article, source, revision, policy, grant, or RLS changes are performed.
-- Schema was inspected with Supabase list_tables(verbose=true) before this audit.

-- Audit 1
select c.slug as category_slug,c.name as category_name,
       count(*) article_count,
       count(*) filter(where a.status='published') published_count,
       count(*) filter(where a.status='review') review_count,
       count(*) filter(where a.verification_status='verified') verified_count,
       count(*) filter(where a.verification_status<>'verified' or a.verification_status is null) unverified_count,
       count(*) filter(where nullif(btrim(a.summary),'') is null) missing_summary_count,
       count(*) filter(where jsonb_typeof(a.content)<>'array' or jsonb_array_length(case when jsonb_typeof(a.content)='array' then a.content else '[]'::jsonb end)=0) invalid_content_count,
       count(*) filter(where coalesce(cardinality(a.reference_texts),0)=0) missing_reference_text_count
from public.ie_articles a
left join public.ie_categories c on c.id=a.category_id
group by c.slug,c.name order by c.slug;

-- Audit 2
select a.slug,a.title,a.status,a.verification_status,
       coalesce(cardinality(a.reference_texts),0) reference_text_count,
       (select count(*) from public.ie_article_sources x where x.article_id=a.id) source_link_count,
       (select count(*) from public.ie_article_sources x where x.article_id=a.id and nullif(btrim(x.citation_detail),'') is null) blank_citation_detail_count,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id) revision_count,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id and r.snapshot ? 'source_ids') revisions_with_source_ids,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id and r.snapshot ? 'source_links') revisions_with_source_links
from public.ie_articles a join public.ie_categories c on c.id=a.category_id
where c.slug='companions' order by a.title;

-- Audit 3
with companion as (
 select a.id,a.slug,a.title from public.ie_articles a
 join public.ie_categories c on c.id=a.category_id where c.slug='companions'
), links as (
 select c.id,c.slug,s.id source_id,s.source_type,s.title source_title,s.url,
        x.citation_detail,s.citation,s.reliability_note
 from companion c join public.ie_article_sources x on x.article_id=c.id
 join public.ie_sources s on s.id=x.source_id
)
select (select count(*) from companion) article_count,
       count(*) source_link_count,count(distinct source_id) distinct_source_records,
       count(*) filter(where source_type='quran') quran_links,
       count(*) filter(where source_type='hadith') hadith_links,
       count(*) filter(where source_type in ('website','scholar','book')) secondary_source_links,
       count(*) filter(where url ~* '^https://(www\.)?quran\.com/?$' or url ~* '^https://(www\.)?sunnah\.com/(bukhari|muslim|riyadussalihin)/?$') generic_collection_landing_links,
       count(*) filter(where citation_detail ilike '%pending%') explicitly_pending_links,
       count(*) filter(where reliability_note ilike '%pending%' or reliability_note ilike '%require%') source_notes_with_review_caveat
from links;

-- Audit 4
select s.source_type,count(*) link_count,count(distinct s.id) distinct_source_records,
       count(*) filter(where s.url is null or btrim(s.url)='') missing_url_links,
       count(*) filter(where s.url ~* '^https://(www\.)?quran\.com/?$' or s.url ~* '^https://(www\.)?sunnah\.com/(bukhari|muslim|riyadussalihin)/?$') generic_landing_links,
       count(*) filter(where nullif(btrim(x.citation_detail),'') is null) blank_citation_details
from public.ie_articles a join public.ie_categories c on c.id=a.category_id and c.slug='companions'
join public.ie_article_sources x on x.article_id=a.id
join public.ie_sources s on s.id=x.source_id
group by s.source_type order by s.source_type;

-- Audit 5
with per_article as (
 select a.id,a.slug,a.title,count(x.source_id) link_count,
        count(*) filter(where x.source_id is not null and
          (s.url ~* '^https://(www\.)?quran\.com/?$' or
           s.url ~* '^https://(www\.)?sunnah\.com/(bukhari|muslim|riyadussalihin)/?$')) generic_count
 from public.ie_articles a join public.ie_categories c on c.id=a.category_id and c.slug='companions'
 left join public.ie_article_sources x on x.article_id=a.id
 left join public.ie_sources s on s.id=x.source_id
 group by a.id,a.slug,a.title
)
select slug,title,link_count,generic_count from per_article
where link_count>0 and generic_count=link_count order by slug;

-- Audit 6
select a.slug,a.title,s.id source_id,s.source_type,s.title source_title,s.citation,s.url,
       x.citation_detail,s.reliability_note
from public.ie_articles a join public.ie_categories c on c.id=a.category_id and c.slug='companions'
join public.ie_article_sources x on x.article_id=a.id
join public.ie_sources s on s.id=x.source_id
where a.slug='companions-abu-bakr-introduction' order by s.source_type;

-- Audit 7
select s.id,s.source_type,s.title,s.citation,s.url,s.notes,s.reliability_note,
       count(x.article_id) linked_article_count
from public.ie_sources s left join public.ie_article_sources x on x.source_id=s.id
where s.url='https://quran.com/9/40'
group by s.id,s.source_type,s.title,s.citation,s.url,s.notes,s.reliability_note;

-- Audit 8
select a.slug,a.title,c.slug category_slug,x.citation_detail
from public.ie_sources s join public.ie_article_sources x on x.source_id=s.id
join public.ie_articles a on a.id=x.article_id join public.ie_categories c on c.id=a.category_id
where s.id='5395f1a3-6690-42f1-9322-598d24a1755d' order by a.slug;

-- Audit 9
select s.id,s.source_type,s.title,s.citation,s.url,s.notes,s.reliability_note,
       count(x.article_id) linked_article_count
from public.ie_sources s left join public.ie_article_sources x on x.source_id=s.id
where s.url='https://sunnah.com/bukhari:4663'
   or s.title ilike '%Bukhari 4663%' or s.citation ilike '%Bukhari 4663%'
group by s.id,s.source_type,s.title,s.citation,s.url,s.notes,s.reliability_note;

-- Audit 10
with companion as (
 select a.id from public.ie_articles a join public.ie_categories c on c.id=a.category_id
 where c.slug='companions'
), revision_source as (
 select r.id,r.article_id,r.revision_number,r.snapshot,
        case when jsonb_typeof(r.snapshot->'source_ids')='array' then r.snapshot->'source_ids' else '[]'::jsonb end snap_ids
 from public.ie_article_revisions r join companion c on c.id=r.article_id
), current_ids as (
 select c.id article_id,
        coalesce(jsonb_agg(to_jsonb(x.source_id::text) order by x.source_id)
          filter(where x.source_id is not null),'[]'::jsonb) ids
 from companion c left join public.ie_article_sources x on x.article_id=c.id group by c.id
)
select count(*) revision_count,
       count(*) filter(where r.snapshot ? 'source_ids') revisions_with_source_ids,
       count(*) filter(where r.snapshot ? 'source_links') revisions_with_source_links,
       count(*) filter(where r.snapshot ? 'source_ids' and r.snap_ids=ci.ids) exact_current_source_id_matches,
       count(*) filter(where r.snapshot ? 'source_ids' and r.snap_ids<>ci.ids) source_id_snapshot_differences
from revision_source r join current_ids ci on ci.article_id=r.article_id;

-- Audit 11
select count(*) companion_links,
       count(*) filter(where s.id is null) orphan_source_links,
       count(*) filter(where s.url is null or btrim(s.url)='') links_to_missing_url_sources,
       count(*) filter(where nullif(btrim(x.citation_detail),'') is null) blank_citation_details,
       count(*)-count(distinct (x.article_id,x.source_id)) duplicate_article_source_pairs
from public.ie_articles a join public.ie_categories c on c.id=a.category_id and c.slug='companions'
join public.ie_article_sources x on x.article_id=a.id
left join public.ie_sources s on s.id=x.source_id;

-- Audit 12
select t.tgname trigger_name,c.relname table_name,pg_get_triggerdef(t.oid) trigger_definition
from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in ('ie_articles','ie_article_sources','ie_article_revisions')
and not t.tgisinternal order by c.relname,t.tgname;

-- Audit 13
select tablename,policyname,cmd,roles,qual,with_check
from pg_policies where schemaname='public'
and tablename in ('ie_articles','ie_sources','ie_article_sources','ie_article_revisions')
order by tablename,policyname;

-- Audit 14
select count(*) ie_table_count,
       count(*) filter(where c.relrowsecurity) rls_enabled_count,
       count(*) filter(where not c.relrowsecurity) rls_disabled_count
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';
