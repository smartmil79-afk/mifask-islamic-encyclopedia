-- Phase 17 read-only verification for migration 20261202180815.
-- Run each statement independently against Supabase project honsqapwikfghoubwhcf.
-- These statements inspect privileges, policies, RLS, service-role access and row counts only.

-- 1. Exact anon/authenticated privilege matrix for all 20 IE tables.
with expected(table_name, anon_privs, auth_privs) as (
 values
 ('ie_adhkar',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_admins',array[]::text[],array['SELECT']::text[]),
 ('ie_analytics_daily',array[]::text[],array['SELECT']::text[]),
 ('ie_article_revisions',array[]::text[],array['INSERT','SELECT']::text[]),
 ('ie_article_sources',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_articles',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_categories',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_duas',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_hadith_books',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_hadith_collections',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_hadiths',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_names_of_allah',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_prophets',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_quran_surahs',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_quran_verses',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_reminder_delivery_logs',array[]::text[],array[]::text[]),
 ('ie_reminder_subscribers',array['INSERT']::text[],array['INSERT']::text[]),
 ('ie_seerah_events',array['SELECT']::text[],array['SELECT']::text[]),
 ('ie_source_imports',array[]::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[]),
 ('ie_sources',array['SELECT']::text[],array['DELETE','INSERT','SELECT','UPDATE']::text[])
),
actual as (
 select c.relname as table_name,
  array(select p from unnest(array_remove(array[
    case when has_table_privilege('anon',c.oid,'SELECT') then 'SELECT' end,
    case when has_table_privilege('anon',c.oid,'INSERT') then 'INSERT' end,
    case when has_table_privilege('anon',c.oid,'UPDATE') then 'UPDATE' end,
    case when has_table_privilege('anon',c.oid,'DELETE') then 'DELETE' end,
    case when has_table_privilege('anon',c.oid,'TRUNCATE') then 'TRUNCATE' end,
    case when has_table_privilege('anon',c.oid,'REFERENCES') then 'REFERENCES' end,
    case when has_table_privilege('anon',c.oid,'TRIGGER') then 'TRIGGER' end,
    case when has_table_privilege('anon',c.oid,'MAINTAIN') then 'MAINTAIN' end
  ],null)::text[]) p order by p) as anon_privs,
  array(select p from unnest(array_remove(array[
    case when has_table_privilege('authenticated',c.oid,'SELECT') then 'SELECT' end,
    case when has_table_privilege('authenticated',c.oid,'INSERT') then 'INSERT' end,
    case when has_table_privilege('authenticated',c.oid,'UPDATE') then 'UPDATE' end,
    case when has_table_privilege('authenticated',c.oid,'DELETE') then 'DELETE' end,
    case when has_table_privilege('authenticated',c.oid,'TRUNCATE') then 'TRUNCATE' end,
    case when has_table_privilege('authenticated',c.oid,'REFERENCES') then 'REFERENCES' end,
    case when has_table_privilege('authenticated',c.oid,'TRIGGER') then 'TRIGGER' end,
    case when has_table_privilege('authenticated',c.oid,'MAINTAIN') then 'MAINTAIN' end
  ],null)::text[]) p order by p) as auth_privs,
  c.relrowsecurity as rls_enabled
 from pg_class c join pg_namespace n on n.oid=c.relnamespace
 where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%'
)
select count(*) as checked_tables,
       count(*) filter (where e.anon_privs=a.anon_privs and e.auth_privs=a.auth_privs and a.rls_enabled) as passed_tables,
       count(*) filter (where not (e.anon_privs=a.anon_privs and e.auth_privs=a.auth_privs and a.rls_enabled)) as failed_tables
from expected e join actual a using(table_name);

-- 2. RLS and policy inventory.
select count(*) as ie_tables,
       count(*) filter (where relrowsecurity) as rls_enabled,
       count(*) filter (where not relrowsecurity) as rls_disabled,
       (select count(*) from pg_policies where schemaname='public' and tablename like 'ie_%') as policy_count
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';

-- 3. service_role retains full table privileges on all IE tables.
select count(*) as tables_checked,
       count(*) filter (where has_table_privilege('service_role',c.oid,'SELECT')
          and has_table_privilege('service_role',c.oid,'INSERT')
          and has_table_privilege('service_role',c.oid,'UPDATE')
          and has_table_privilege('service_role',c.oid,'DELETE')
          and has_table_privilege('service_role',c.oid,'TRUNCATE')
          and has_table_privilege('service_role',c.oid,'REFERENCES')
          and has_table_privilege('service_role',c.oid,'TRIGGER')
          and has_table_privilege('service_role',c.oid,'MAINTAIN')) as full_service_role_tables
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%';

-- 4. Content and provenance row counts; this migration must not change them.
select
 (select count(*) from public.ie_articles) as articles,
 (select count(*) from public.ie_article_sources) as article_source_links,
 (select count(*) from public.ie_article_revisions) as article_revisions,
 (select count(*) from public.ie_sources) as sources,
 (select count(*) from public.ie_source_imports) as imports,
 (select count(*) from public.ie_hadith_books) as hadith_books,
 (select count(*) from public.ie_hadiths where collection_key='malik') as malik_hadiths,
 (select count(*) from public.ie_hadiths where collection_key='riyad') as riyad_hadiths,
 (select count(*) from public.ie_quran_verses) as quran_verses,
 (select count(*) from public.ie_prophets) as prophets,
 (select count(*) from public.ie_seerah_events) as seerah_events,
 (select count(*) from public.ie_names_of_allah) as names_of_allah,
 (select count(*) from public.ie_duas) as duas,
 (select count(*) from public.ie_adhkar) as adhkar;

-- 5. Confirm the exact applied migration version/name.
select version, name
from supabase_migrations.schema_migrations
where version='20261202180815';

-- 6. No table ACL privileges are granted to PUBLIC on IE tables.
select count(*) as public_grant_entries
from pg_class c join pg_namespace n on n.oid=c.relnamespace
cross join lateral aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) x
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%' and x.grantee=0;

-- 7. No anon write/maintenance privilege remains outside the public signup table.
select count(*) as anon_non_signup_write_privilege_rows
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie_%'
  and c.relname <> 'ie_reminder_subscribers'
  and (has_table_privilege('anon',c.oid,'INSERT') or has_table_privilege('anon',c.oid,'UPDATE')
    or has_table_privilege('anon',c.oid,'DELETE') or has_table_privilege('anon',c.oid,'TRUNCATE')
    or has_table_privilege('anon',c.oid,'REFERENCES') or has_table_privilege('anon',c.oid,'TRIGGER')
    or has_table_privilege('anon',c.oid,'MAINTAIN'));

-- 8. Public signup remains INSERT-only; delivery logs remain service-role-only.
select
  has_table_privilege('anon','public.ie_reminder_subscribers','INSERT') as anon_signup_insert,
  has_table_privilege('anon','public.ie_reminder_subscribers','SELECT') as anon_signup_select,
  has_table_privilege('anon','public.ie_reminder_subscribers','UPDATE') as anon_signup_update,
  has_table_privilege('authenticated','public.ie_reminder_subscribers','INSERT') as auth_signup_insert,
  has_table_privilege('authenticated','public.ie_reminder_subscribers','SELECT') as auth_signup_select,
  has_table_privilege('service_role','public.ie_reminder_delivery_logs','INSERT') as service_delivery_insert,
  has_table_privilege('service_role','public.ie_reminder_delivery_logs','SELECT') as service_delivery_select,
  has_table_privilege('anon','public.ie_reminder_delivery_logs','SELECT') as anon_delivery_select,
  has_table_privilege('authenticated','public.ie_reminder_delivery_logs','SELECT') as auth_delivery_select;
