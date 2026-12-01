select table_name,column_name,data_type,udt_name,is_nullable from information_schema.columns where table_schema='public' and table_name in ('ie_articles','ie_article_revisions','ie_admins') order by table_name,ordinal_position;

select c.relname as table_name,c.relrowsecurity as rls_enabled from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and c.relname in ('ie_articles','ie_article_revisions','ie_admins') order by c.relname;

select schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check from pg_policies where schemaname='public' and tablename in ('ie_articles','ie_article_revisions','ie_admins') order by tablename,policyname;

select grantee,table_name,privilege_type,is_grantable from information_schema.role_table_grants where table_schema='public' and table_name in ('ie_articles','ie_article_revisions','ie_admins') and grantee in ('anon','authenticated','service_role') order by table_name,grantee,privilege_type;

select p.proname,p.prosecdef as security_definer,p.proconfig,pg_get_userbyid(p.proowner) as owner,position('ie_admins' in pg_get_functiondef(p.oid))>0 as references_admin_table,position('auth.uid' in pg_get_functiondef(p.oid))>0 as checks_auth_uid,position('auth.jwt' in pg_get_functiondef(p.oid))>0 as checks_auth_jwt,position('verified_by' in pg_get_functiondef(p.oid))>0 as references_verified_by,position('reviewer_name' in pg_get_functiondef(p.oid))>0 as references_reviewer_name,pg_get_functiondef(p.oid) as function_definition from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='ie_articles_verification_guard';

select c.relname as table_name,t.tgname as trigger_name,pg_get_triggerdef(t.oid,true) as trigger_definition from pg_trigger t join pg_class c on c.oid=t.tgrelid join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('ie_articles','ie_article_revisions') and not t.tgisinternal order by c.relname,t.tgname;

select status,verification_status,count(*) as articles,count(*) filter(where nullif(btrim(coalesce(verified_by,'')),'') is not null) as with_verified_by,count(*) filter(where verified_at is not null) as with_verified_at,count(*) filter(where nullif(btrim(coalesce(reviewer_name,'')),'') is not null) as with_reviewer_name from public.ie_articles group by status,verification_status order by status,verification_status;

select active,role,count(*) as accounts from public.ie_admins group by active,role order by active desc,role;

select count(*) as ie_tables,count(*) filter(where c.relrowsecurity) as rls_enabled,count(*) filter(where not c.relrowsecurity) as rls_disabled from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relkind='r' and left(c.relname,3)='ie_';
