select id,name,story,jsonb_array_length(lessons) as lesson_count,metadata->>'narrative_status' as narrative_status,metadata->>'editorial_status' as editorial_status,metadata->>'verification_status' as verification_status from public.ie_prophets where metadata->>'narrative_status'='not_provided' order by id;

select tablename from pg_tables where schemaname='public' and left(tablename,3)='ie_' and tablename ilike '%revision%' order by tablename;

select conname,pg_get_constraintdef(oid) as definition from pg_constraint where conrelid='public.ie_prophets'::regclass order by conname;
