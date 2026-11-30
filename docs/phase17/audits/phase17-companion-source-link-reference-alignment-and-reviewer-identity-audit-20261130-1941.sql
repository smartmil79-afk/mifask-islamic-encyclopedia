-- Phase 17: Companion source/reference reconciliation and reviewer-identity audit
-- Read-only SELECT statements. Relevant schemas were inspected before execution.
-- Project: honsqapwikfghoubwhcf
-- No content, revision, import, schema, RLS, grant, or policy writes are performed.

-- Statement 1
select c.slug,c.name,count(a.id)::int article_count,
 count(*) filter(where a.status='published')::int published_count,
 count(*) filter(where a.verification_status='verified')::int verified_count,
 count(*) filter(where nullif(btrim(a.reviewer_name),'') is not null)::int named_reviewer_count
from public.ie_categories c left join public.ie_articles a on a.category_id=c.id
group by c.id,c.slug,c.name order by c.slug;

-- Statement 2
select a.title,a.slug,a.status,a.verification_status,
 cardinality(a.reference_texts)::int reference_text_count,
 count(s.source_id)::int linked_source_count,
 count(*) filter(where nullif(btrim(src.citation),'') is not null)::int source_citation_count,
 count(*) filter(where nullif(btrim(s.citation_detail),'') is not null)::int citation_detail_count,
 count(*) filter(where src.url is not null and src.url ~ '^https://')::int https_source_count
from public.ie_articles a join public.ie_categories c on c.id=a.category_id
left join public.ie_article_sources s on s.article_id=a.id
left join public.ie_sources src on src.id=s.source_id
where c.slug='companions'
group by a.id,a.title,a.slug,a.status,a.verification_status,a.reference_texts order by a.title;

-- Statement 3
select count(*)::int articles,
 sum(cardinality(a.reference_texts))::int reference_text_entries,
 sum(coalesce(x.link_count,0))::int linked_source_rows,
 sum(greatest(cardinality(a.reference_texts)-coalesce(x.link_count,0),0))::int reference_entries_exceeding_links,
 count(*) filter(where cardinality(a.reference_texts)<>coalesce(x.link_count,0))::int articles_with_count_difference,
 count(*) filter(where cardinality(a.reference_texts)=0)::int articles_without_reference_text
from public.ie_articles a join public.ie_categories c on c.id=a.category_id
left join lateral (select count(*)::int link_count from public.ie_article_sources s where s.article_id=a.id) x on true
where c.slug='companions';

-- Statement 4
select count(*)::int companion_source_links,
 count(distinct s.source_id)::int distinct_sources,
 count(*) filter(where nullif(btrim(src.citation),'') is null)::int missing_source_citation,
 count(*) filter(where nullif(btrim(s.citation_detail),'') is null)::int missing_link_detail,
 count(*) filter(where src.url is null)::int missing_url,
 count(*) filter(where src.url is not null and src.url !~ '^https://')::int non_https,
 count(*) filter(where coalesce(src.reliability_note,'') ilike '%landing page only%')::int flagged_landing_pages,
 count(*) filter(where coalesce(src.reliability_note,'') ilike '%pending%' or coalesce(s.citation_detail,'') ilike '%pending%')::int pending_review_links
from public.ie_article_sources s join public.ie_articles a on a.id=s.article_id
join public.ie_categories c on c.id=a.category_id join public.ie_sources src on src.id=s.source_id
where c.slug='companions';

-- Statement 5
select distinct src.title,src.url,src.reliability_note
from public.ie_article_sources s join public.ie_articles a on a.id=s.article_id
join public.ie_categories c on c.id=a.category_id join public.ie_sources src on src.id=s.source_id
where c.slug='companions' and coalesce(src.reliability_note,'') ilike '%landing page only%'
order by src.title;

-- Statement 6
select count(*)::int revisions,
 count(*) filter(where snapshot ? 'source_links_snapshot_version')::int versioned_source_snapshots,
 count(*) filter(where jsonb_typeof(snapshot->'source_links')='array')::int snapshots_with_source_links_array,
 count(*) filter(where coalesce(jsonb_array_length(case when jsonb_typeof(snapshot->'source_links')='array' then snapshot->'source_links' else '[]'::jsonb end),0)>0)::int nonempty_source_snapshots
from public.ie_article_revisions;

-- Statement 7
select role,active,count(*)::int account_count from public.ie_admins group by role,active order by role,active;

-- Statement 8
select count(*)::int articles,
 count(*) filter(where verification_status='verified')::int verified,
 count(*) filter(where verification_status='unverified')::int unverified,
 count(*) filter(where verified_by is not null)::int with_verified_by,
 count(*) filter(where verified_at is not null)::int with_verified_at,
 count(*) filter(where status='published' and verification_status<>'verified')::int published_unverified
from public.ie_articles;

-- Statement 9
select column_name,data_type,is_nullable from information_schema.columns
where table_schema='public' and table_name='ie_admins' order by ordinal_position;

-- Statement 10
select count(*)::int total_ie_tables,
 count(*) filter(where c.relrowsecurity)::int rls_enabled,
 count(*) filter(where not c.relrowsecurity)::int rls_disabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind in ('r','p') and left(c.relname,3)='ie_';


-- Statement 11: exact policy inventory for reviewer-role records
select policyname,cmd,roles,qual,with_check
from pg_policies
where schemaname='public' and tablename='ie_admins'
order by policyname,cmd;

-- Statement 12: table grants (interpret together with RLS policies; grants alone do not bypass RLS)
select grantee,privilege_type,is_grantable
from information_schema.role_table_grants
where table_schema='public' and table_name='ie_admins'
and grantee in ('anon','authenticated','service_role')
order by grantee,privilege_type;
