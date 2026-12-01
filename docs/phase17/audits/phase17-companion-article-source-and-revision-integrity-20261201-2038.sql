-- Phase 17: Companion article content, source and revision integrity audit
-- Generated: 2026-12-01 20:38 Africa/Lagos
-- Project: honsqapwikfghoubwhcf
-- Read-only SELECT statements only. No article/source/revision writes.
-- Schema-first findings: ie_articles.content is JSONB; reference_texts is text[];
-- ie_article_sources.citation_detail is text; ie_sources.url/notes/reliability_note are text;
-- ie_article_revisions.snapshot is JSONB. Do not cast article content to text.

-- 1. Confirm the exact relevant column contract.
select table_name,column_name,data_type,udt_name,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_categories','ie_articles','ie_sources','ie_article_sources','ie_article_revisions')
  and column_name in ('slug','name','category_id','status','verification_status','content','reference_texts','source_type','title','citation','url','notes','reliability_note','article_id','source_id','citation_detail','snapshot','revision_number','changed_by','change_note')
order by table_name,ordinal_position;

-- 2. Companion editorial state and reviewer identity coverage.
select a.status,a.verification_status,count(*)::int as articles,
       count(*) filter(where a.reviewer_name is not null or a.verified_by is not null or a.verified_at is not null)::int as reviewer_fields_populated,
       count(*) filter(where a.summary is null or btrim(a.summary)='')::int as missing_summaries
from public.ie_articles a
join public.ie_categories c on c.id=a.category_id
where c.slug='companions'
group by a.status,a.verification_status
order by a.status,a.verification_status;

-- 3. Confirm the stored JSONB article-body contract and text-array reference coverage.
select count(*)::int as companion_articles,
       count(*) filter(where jsonb_typeof(a.content)='array')::int as array_content_articles,
       count(*) filter(where jsonb_typeof(a.content) is distinct from 'array')::int as non_array_content_articles,
       sum(case when jsonb_typeof(a.content)='array' then jsonb_array_length(a.content) else 0 end)::int as total_content_blocks,
       count(*) filter(where jsonb_typeof(a.content)='array' and exists(
         select 1 from jsonb_array_elements(a.content) e(value) where jsonb_typeof(e.value)<>'string'
       ))::int as articles_with_non_string_blocks,
       count(*) filter(where jsonb_typeof(a.content)='array' and exists(
         select 1 from jsonb_array_elements_text(a.content) e(value) where btrim(e.value)=''
       ))::int as articles_with_empty_blocks,
       sum(cardinality(a.reference_texts))::int as total_reference_text_entries,
       count(*) filter(where cardinality(a.reference_texts)=0)::int as articles_without_reference_texts
from public.ie_articles a
join public.ie_categories c on c.id=a.category_id
where c.slug='companions';

-- 4. Companion linked-source completeness by source type.
select s.source_type,count(*)::int as links,count(distinct s.id)::int as distinct_source_records,
       count(*) filter(where s.url is null or btrim(s.url)='')::int as missing_urls,
       count(*) filter(where s.url is not null and s.url !~* '^https://')::int as non_https,
       count(*) filter(where s.citation is null or btrim(s.citation)='')::int as missing_source_citations,
       count(*) filter(where x.citation_detail is null or btrim(x.citation_detail)='')::int as missing_link_citation_details,
       count(*) filter(where s.notes is null or btrim(s.notes)='')::int as missing_source_notes,
       count(*) filter(where s.reliability_note is null or btrim(s.reliability_note)='')::int as missing_reliability_notes
from public.ie_articles a
join public.ie_categories c on c.id=a.category_id
join public.ie_article_sources x on x.article_id=a.id
left join public.ie_sources s on s.id=x.source_id
where c.slug='companions'
group by s.source_type
order by s.source_type;

-- 5. Companion source domains; counts are link counts, not independent sources.
select case when s.url is null or btrim(s.url)='' then '[missing URL]'
            else lower(split_part(regexp_replace(s.url,'^https?://',''), '/',1)) end as domain,
       s.source_type,count(*)::int as links,count(distinct a.id)::int as articles
from public.ie_articles a
join public.ie_categories c on c.id=a.category_id
join public.ie_article_sources x on x.article_id=a.id
left join public.ie_sources s on s.id=x.source_id
where c.slug='companions'
group by 1,2
order by links desc,domain;

-- 6. Rights/copyright and paraphrase/review notes; this is a text-flag inventory, not legal clearance.
select s.source_type,count(distinct s.id)::int as sources,
       count(distinct s.id) filter(where lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%all rights reserved%' or lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%copyright%' or lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%permission%')::int as explicit_rights_or_copyright_notes,
       count(distinct s.id) filter(where lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%paraphrase%')::int as paraphrase_notes,
       count(distinct s.id) filter(where lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%pending%' or lower(coalesce(s.notes,'')||' '||coalesce(s.reliability_note,''))
         like '%review%')::int as review_pending_notes
from public.ie_articles a
join public.ie_categories c on c.id=a.category_id
join public.ie_article_sources x on x.article_id=a.id
join public.ie_sources s on s.id=x.source_id
where c.slug='companions'
group by s.source_type
order by s.source_type;

-- 7. Companion revision coverage and source-link snapshot presence.
select count(*)::int as companion_articles,
       count(*) filter(where revisions>0)::int as articles_with_revisions,
       count(*) filter(where revisions=0)::int as articles_without_revisions,
       sum(revisions)::int as total_revisions,
       count(*) filter(where source_link_snapshots>0)::int as articles_with_source_link_snapshots
from (
  select a.id,count(r.id)::int as revisions,
         count(r.id) filter(where r.snapshot ? 'source_links')::int as source_link_snapshots
  from public.ie_articles a
  join public.ie_categories c on c.id=a.category_id
  left join public.ie_article_revisions r on r.article_id=a.id
  where c.slug='companions'
  group by a.id
) x;

-- 8. Normalized duplicate URL groups in the source catalog; preserve section-specific records.
select lower(regexp_replace(url,'[?#].*$','')) as normalized_url,
       count(*)::int as source_records,
       jsonb_agg(jsonb_build_object('id',id,'title',title,'source_type',source_type)) as records
from public.ie_sources
where url is not null and btrim(url)<>''
group by 1
having count(*)>1
order by count(*) desc,1;

-- 9. Encyclopedia table RLS inventory.
select count(*)::int as ie_tables,
       count(*) filter(where c.relrowsecurity)::int as rls_enabled,
       count(*) filter(where not c.relrowsecurity)::int as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_';
