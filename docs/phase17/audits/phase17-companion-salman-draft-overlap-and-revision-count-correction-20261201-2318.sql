select table_name, ordinal_position, column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_articles','ie_article_sources','ie_sources','ie_article_revisions','ie_categories')
order by table_name, ordinal_position;

select a.id, a.slug, a.title, a.summary, a.status, a.verification_status,
       c.name as category, jsonb_typeof(a.content) as content_type,
       jsonb_array_length(a.content) as content_blocks,
       cardinality(a.reference_texts) as reference_text_count,
       (select count(*) from public.ie_article_sources x where x.article_id=a.id) as source_link_count,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id) as actual_revision_count
from public.ie_articles a
left join public.ie_categories c on c.id=a.category_id
where a.slug in ('companion-salman-al-farisi-reference-index','companion-salman-reference-index')
order by a.slug;

select a.slug, s.id as source_id, s.source_type, s.title as source_title,
       s.citation, s.url, s.notes, s.reliability_note, x.citation_detail
from public.ie_articles a
join public.ie_article_sources x on x.article_id=a.id
join public.ie_sources s on s.id=x.source_id
where a.slug in ('companion-salman-al-farisi-reference-index','companion-salman-reference-index')
order by s.url, a.slug;

select a.slug, a.title,
       (select count(*) from public.ie_article_sources x where x.article_id=a.id) as source_link_count,
       (select count(*) from public.ie_article_revisions r where r.article_id=a.id) as revision_count,
       cardinality(a.reference_texts) as reference_text_count,
       jsonb_array_length(a.content) as content_block_count,
       a.status, a.verification_status
from public.ie_articles a
where a.category_id=(select id from public.ie_categories where slug='companions')
order by a.title;

select count(*) as companion_articles,
       (select count(*) from public.ie_article_revisions r join public.ie_articles a on a.id=r.article_id
        where a.category_id=(select id from public.ie_categories where slug='companions')) as actual_revision_rows,
       (select count(*) from public.ie_articles a
        where a.category_id=(select id from public.ie_categories where slug='companions')
          and not exists(select 1 from public.ie_article_revisions r where r.article_id=a.id)) as articles_without_revisions,
       (select count(*) from public.ie_article_revisions r join public.ie_articles a on a.id=r.article_id
        where a.category_id=(select id from public.ie_categories where slug='companions')
          and r.snapshot ? 'source_links') as revisions_with_source_link_snapshots
from public.ie_articles a
where a.category_id=(select id from public.ie_categories where slug='companions');

select count(*) as duplicate_revision_number_groups
from (
  select r.article_id, r.revision_number, count(*) as row_count
  from public.ie_article_revisions r
  join public.ie_articles a on a.id=r.article_id
  where a.category_id=(select id from public.ie_categories where slug='companions')
  group by r.article_id, r.revision_number
  having count(*) > 1
) d;

select count(*) as duplicate_article_source_pairs
from (
  select x.article_id, x.source_id, count(*) as row_count
  from public.ie_article_sources x
  join public.ie_articles a on a.id=x.article_id
  where a.category_id=(select id from public.ie_categories where slug='companions')
  group by x.article_id, x.source_id
  having count(*) > 1
) d;

select count(*) as companion_articles,
       count(*) filter(where a.status='review') as review_articles,
       count(*) filter(where a.verification_status='unverified') as unverified_articles,
       count(*) filter(where a.summary is null or btrim(a.summary)='') as missing_summaries,
       count(*) filter(where jsonb_typeof(a.content)<>'array' or jsonb_array_length(a.content)=0) as invalid_content_shapes,
       count(*) filter(where cardinality(a.reference_texts)=0) as articles_without_reference_texts
from public.ie_articles a
where a.category_id=(select id from public.ie_categories where slug='companions');

select count(*) as ie_tables,
       count(*) filter(where c.relrowsecurity) as rls_enabled,
       count(*) filter(where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_';
