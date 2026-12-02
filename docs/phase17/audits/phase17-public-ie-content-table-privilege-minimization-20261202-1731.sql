-- Phase 17: public IE content table privilege minimization audit
-- Read-only verification statements. Execute each statement independently.
-- Project: honsqapwikfghoubwhcf
-- Applied migration: 20261202163309_phase17_minimize_public_ie_content_table_grants

-- 1. Exact target-table columns.
select table_name,column_name,data_type,is_nullable
from information_schema.columns
where table_schema='public'
  and table_name in ('ie_article_sources','ie_sources','ie_source_imports','ie_hadith_books')
order by table_name,ordinal_position;

-- 2. RLS state.
select c.relname as table_name,c.relrowsecurity as rls_enabled,c.relforcerowsecurity as rls_forced
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relname in ('ie_article_sources','ie_sources','ie_source_imports','ie_hadith_books')
order by c.relname;

-- 3. Existing policies; no policy definitions are changed by this migration.
select tablename,policyname,roles,cmd,qual,with_check
from pg_policies
where schemaname='public'
  and tablename in ('ie_article_sources','ie_sources','ie_source_imports','ie_hadith_books')
order by tablename,policyname;

-- 4. Effective table privileges after the migration.
select t.table_name,
  has_table_privilege('anon','public.'||t.table_name,'SELECT') as anon_select,
  has_table_privilege('anon','public.'||t.table_name,'INSERT') as anon_insert,
  has_table_privilege('anon','public.'||t.table_name,'UPDATE') as anon_update,
  has_table_privilege('anon','public.'||t.table_name,'DELETE') as anon_delete,
  has_table_privilege('authenticated','public.'||t.table_name,'SELECT') as authenticated_select,
  has_table_privilege('authenticated','public.'||t.table_name,'INSERT') as authenticated_insert,
  has_table_privilege('authenticated','public.'||t.table_name,'UPDATE') as authenticated_update,
  has_table_privilege('authenticated','public.'||t.table_name,'DELETE') as authenticated_delete,
  has_table_privilege('service_role','public.'||t.table_name,'SELECT') as service_select,
  has_table_privilege('service_role','public.'||t.table_name,'INSERT') as service_insert,
  has_table_privilege('service_role','public.'||t.table_name,'UPDATE') as service_update,
  has_table_privilege('service_role','public.'||t.table_name,'DELETE') as service_delete
from (values ('ie_article_sources'),('ie_sources'),('ie_source_imports'),('ie_hadith_books')) t(table_name)
order by t.table_name;

-- 5. Source catalogue and article-source relationship integrity.
select jsonb_build_object(
  'sources',(select count(*) from public.ie_sources),
  'article_source_links',(select count(*) from public.ie_article_sources),
  'orphan_links',(select count(*) from public.ie_article_sources l
    left join public.ie_articles a on a.id=l.article_id
    left join public.ie_sources s on s.id=l.source_id
    where a.id is null or s.id is null),
  'duplicate_pairs',(select count(*) from (
    select article_id,source_id from public.ie_article_sources
    group by article_id,source_id having count(*)>1
  ) d),
  'source_imports',(select count(*) from public.ie_source_imports),
  'hadith_books',(select count(*) from public.ie_hadith_books)
) as source_integrity;

-- 6. Historical article revision snapshot coverage.
select jsonb_build_object(
  'total',count(*),
  'with_source_ids',count(*) filter(where snapshot ? 'source_ids'),
  'with_source_links',count(*) filter(where snapshot ? 'source_links'),
  'duplicate_revision_keys',(select count(*) from (
    select article_id,revision_number from public.ie_article_revisions
    group by article_id,revision_number having count(*)>1
  ) d)
) as revision_integrity
from public.ie_article_revisions;

-- 7. Qur'an coverage; English translation is a nested object.
select jsonb_build_object(
  'verses',count(*),
  'arabic_gaps',count(*) filter(where arabic is null or btrim(arabic)=''),
  'english_gaps',count(*) filter(where nullif(btrim(translations->'en'->>'text'),'') is null),
  'transliteration_gaps',count(*) filter(where nullif(btrim(transliteration),'') is null),
  'edition_gaps',count(*) filter(where nullif(btrim(translations->'en'->>'edition'),'') is null),
  'version_gaps',count(*) filter(where nullif(btrim(translations->'en'->>'version'),'') is null),
  'publisher_gaps',count(*) filter(where nullif(btrim(translations->'en'->>'publisher'),'') is null),
  'source_url_gaps',count(*) filter(where nullif(btrim(translations->'en'->>'source_url'),'') is null)
) as quran_coverage
from public.ie_quran_verses;

-- 8. Hadith coverage; translations->>'en' is a string.
select collection_key,count(*) as records,
  count(*) filter(where arabic is null or btrim(arabic)='') as arabic_gaps,
  count(*) filter(where nullif(btrim(translations->>'en'),'') is null) as english_gaps,
  count(*) filter(where nullif(btrim(narrator),'') is null) as narrator_gaps,
  count(*) filter(where book_number is null) as book_number_gaps,
  count(*) filter(where chapter_number is null) as chapter_number_gaps,
  count(*) filter(where nullif(btrim(chapter_title),'') is null) as chapter_title_gaps
from public.ie_hadiths
group by collection_key order by collection_key;

-- 9. Other content and source-import hash coverage.
select jsonb_build_object(
  'prophets',(select count(*) from public.ie_prophets),
  'seerah',(select count(*) from public.ie_seerah_events),
  'names_of_allah',(select count(*) from public.ie_names_of_allah),
  'duas',(select count(*) from public.ie_duas),
  'adhkar',(select count(*) from public.ie_adhkar),
  'imports',(select count(*) from public.ie_source_imports),
  'imports_without_hash',(select count(*) from public.ie_source_imports where content_hash is null),
  'articles',(select count(*) from public.ie_articles)
) as content_counts;

-- 10. Source URL quality.
select jsonb_build_object(
  'catalog_count',count(*),
  'populated_urls',count(*) filter(where url is not null and btrim(url)<>''),
  'non_https_urls',count(*) filter(where url is not null and btrim(url)<>'' and url !~* '^https://'),
  'null_url_placeholders',count(*) filter(where url is null or btrim(url)='')
) as source_catalog_quality
from public.ie_sources;
