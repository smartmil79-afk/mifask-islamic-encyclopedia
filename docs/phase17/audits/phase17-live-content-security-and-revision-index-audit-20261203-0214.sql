-- Phase 17 read-only audit: current content, RLS, SECURITY DEFINER grants, and revision indexes
-- Project: honsqapwikfghoubwhcf
-- Executed: 2026-12-03 02:14 Africa/Lagos
-- No writes are performed by this file.

select 'quran' as dataset, count(*)::int as records,
       count(*) filter (where nullif(btrim(arabic),'') is null)::int as arabic_gaps,
       count(*) filter (where nullif(btrim(translations->'en'->>'text'),'') is null)::int as english_gaps,
       count(*) filter (where nullif(btrim(transliteration),'') is null)::int as transliteration_gaps
from public.ie_quran_verses
union all
select collection_key, count(*)::int,
       count(*) filter (where nullif(btrim(arabic),'') is null)::int,
       count(*) filter (where nullif(btrim(translations->>'en'),'') is null)::int,
       count(*) filter (where nullif(btrim(narrator),'') is null)::int
from public.ie_hadiths group by collection_key;

select (select count(*) from public.ie_prophets) as prophets,
       (select count(*) from public.ie_seerah_events) as seerah,
       (select count(*) from public.ie_articles) as articles,
       (select count(*) from public.ie_sources) as sources,
       (select count(*) from public.ie_article_sources) as article_source_links,
       (select count(*) from public.ie_article_revisions) as revisions,
       (select count(*) from public.ie_source_imports) as imports,
       (select count(*) from public.ie_hadith_books) as hadith_books;

select count(*) filter (where c.relrowsecurity)::int as rls_enabled,
       count(*) filter (where not c.relrowsecurity)::int as rls_disabled
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';

select i.indexrelid::regclass::text as index_name,
       pg_get_indexdef(i.indexrelid) as definition,
       c.conname as backing_constraint, c.contype as constraint_type
from pg_index i
left join pg_constraint c on c.conindid=i.indexrelid
where i.indrelid='public.ie_article_revisions'::regclass
order by 1;

select p.oid::regprocedure::text as function_name, p.prosecdef as security_definer,
       coalesce(array_to_string(p.proconfig,','),'') as config,
       has_function_privilege('anon',p.oid,'EXECUTE') as anon_exec,
       has_function_privilege('authenticated',p.oid,'EXECUTE') as authenticated_exec,
       pg_get_functiondef(p.oid) as definition
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.prosecdef
  and p.proname in ('admin_adjust_wallet','admin_delete_user','admin_set_suspended','pay_for_ad','request_withdrawal')
order by 1;
