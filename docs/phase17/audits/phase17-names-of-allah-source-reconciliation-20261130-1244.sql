SELECT table_name, ordinal_position, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema='public' AND table_name IN ('ie_names_of_allah','ie_source_imports','ie_sources')
ORDER BY table_name, ordinal_position;

SELECT count(*) AS records,min(number) AS min_number,max(number) AS max_number,
count(DISTINCT number) AS distinct_numbers,
count(*) FILTER (WHERE arabic IS NULL OR btrim(arabic)='') AS arabic_gaps,
count(*) FILTER (WHERE transliteration IS NULL OR btrim(transliteration)='') AS transliteration_gaps,
count(*) FILTER (WHERE meanings='{}'::jsonb OR jsonb_typeof(meanings)<>'object') AS empty_or_nonobject_meanings,
count(*) FILTER (WHERE NOT (meanings ? 'en') OR nullif(btrim(meanings->>'en'),'') IS NULL) AS english_meaning_gaps,
count(*) FILTER (WHERE explanation IS NULL OR btrim(explanation)='') AS explanation_empty,
count(DISTINCT lower(btrim(arabic))) AS distinct_arabic,
count(DISTINCT lower(btrim(transliteration))) AS distinct_transliterations
FROM public.ie_names_of_allah;

SELECT key,count(*) AS records_with_key
FROM public.ie_names_of_allah n
CROSS JOIN LATERAL jsonb_object_keys(n.meanings) AS key
GROUP BY key ORDER BY key;

SELECT metadata->>'source' AS source,
metadata->>'enumeration' AS enumeration,
metadata->>'review_status' AS review_status,
metadata->>'verification_status' AS verification_status,
count(*) AS records
FROM public.ie_names_of_allah
GROUP BY 1,2,3,4 ORDER BY records DESC;

WITH vals AS (
 SELECT 'arabic' AS field,lower(btrim(arabic)) AS normalized_value,number FROM public.ie_names_of_allah
 UNION ALL
 SELECT 'transliteration',lower(btrim(transliteration)),number FROM public.ie_names_of_allah
)
SELECT field,normalized_value,count(*) AS occurrences,array_agg(number ORDER BY number) AS record_numbers
FROM vals GROUP BY field,normalized_value HAVING count(*)>1 ORDER BY field,normalized_value;

SELECT count(*) AS records,
count(*) FILTER (WHERE n.source_import_id IS NULL) AS missing_import_links,
count(*) FILTER (WHERE n.source_import_id IS NOT NULL AND i.id IS NULL) AS dangling_import_links,
(SELECT count(*) FROM public.ie_source_imports x
 WHERE concat_ws(' ',x.source_name,x.source_site,x.source_path,x.dataset_key,x.notes) ILIKE '%my-prayers%'
    OR concat_ws(' ',x.source_name,x.source_site,x.source_path,x.dataset_key,x.notes) ILIKE '%UmmahLibrary%'
    OR concat_ws(' ',x.source_name,x.source_site,x.source_path,x.dataset_key,x.notes) ILIKE '%muslim-data%') AS matching_import_manifests,
(SELECT count(*) FROM public.ie_sources x
 WHERE concat_ws(' ',x.title,x.citation,x.url,x.notes,x.reliability_note) ILIKE '%my-prayers%'
    OR concat_ws(' ',x.title,x.citation,x.url,x.notes,x.reliability_note) ILIKE '%UmmahLibrary%'
    OR concat_ws(' ',x.title,x.citation,x.url,x.notes,x.reliability_note) ILIKE '%muslim-data%') AS matching_source_catalog_entries
FROM public.ie_names_of_allah n
LEFT JOIN public.ie_source_imports i ON i.id=n.source_import_id;

SELECT count(*) AS encyclopedia_tables,
count(*) FILTER (WHERE c.relrowsecurity) AS rls_enabled,
count(*) FILTER (WHERE NOT c.relrowsecurity) AS rls_disabled
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relkind='r' AND left(c.relname,3)='ie_';

SELECT c.relname,c.relrowsecurity
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname='public' AND c.relname='ie_names_of_allah' AND c.relkind='r';