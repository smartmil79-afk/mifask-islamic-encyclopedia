select table_name,column_name,data_type,is_nullable
from information_schema.columns
where table_schema='public'
  and (
    (table_name='ie_quran_verses' and column_name in ('surah_number','ayah_number','audio_urls','source_import_id'))
    or
    (table_name='ie_quran_surahs' and column_name in ('surah_number','ayah_count','source_import_id'))
    or
    (table_name='ie_source_imports' and column_name in ('id','source_name','source_site','source_path','dataset_key','import_version','status','records_total','records_imported','records_skipped','content_hash','source_manifest'))
  )
order by table_name,ordinal_position;

select jsonb_build_object(
  'verse_rows',count(*),
  'audio_json_objects',count(*) filter (where jsonb_typeof(audio_urls)='object'),
  'empty_objects',count(*) filter (where audio_urls='{}'::jsonb),
  'nonempty_objects',count(*) filter (where audio_urls<>'{}'::jsonb),
  'null_values',count(*) filter (where audio_urls is null),
  'nonobject_values',count(*) filter (where jsonb_typeof(audio_urls)<>'object')
) as audio_storage_shape
from public.ie_quran_verses;

select coalesce(jsonb_object_agg(audio_key,record_count),'{}'::jsonb) as audio_url_key_counts
from (
  select k.audio_key,count(*) as record_count
  from public.ie_quran_verses v
  cross join lateral jsonb_object_keys(v.audio_urls) as k(audio_key)
  group by k.audio_key
) key_counts;

select jsonb_build_object(
  'surah_rows',count(*),
  'declared_ayah_total',sum(s.ayah_count),
  'actual_verse_rows',(select count(*) from public.ie_quran_verses),
  'surahs_with_count_mismatch',(
    select count(*)
    from public.ie_quran_surahs sx
    left join (
      select surah_number,count(*) as actual_count
      from public.ie_quran_verses
      group by surah_number
    ) vx on vx.surah_number=sx.surah_number
    where coalesce(vx.actual_count,0)<>sx.ayah_count
  )
) as canonical_quran_coverage
from public.ie_quran_surahs s;

select jsonb_build_object(
  'total_import_manifests',count(*),
  'missing_content_hash',count(*) filter (where content_hash is null),
  'audio_related_manifest_count',count(*) filter (
    where concat_ws(' ',source_name,source_site,source_path,dataset_key,source_manifest::text) ilike '%audio%'
  ),
  'audio_related_manifests',coalesce(
    jsonb_agg(jsonb_build_object(
      'id',id,
      'source_name',source_name,
      'dataset_key',dataset_key,
      'import_version',import_version,
      'status',status,
      'records_total',records_total,
      'records_imported',records_imported,
      'records_skipped',records_skipped,
      'content_hash',content_hash
    )) filter (
      where concat_ws(' ',source_name,source_site,source_path,dataset_key,source_manifest::text) ilike '%audio%'
    ),
    '[]'::jsonb
  )
) as audio_import_manifest_search
from public.ie_source_imports;

select jsonb_build_object(
  'surah_rows',count(*),
  'surah_rows_with_import_link',count(*) filter (where source_import_id is not null),
  'verse_rows',(select count(*) from public.ie_quran_verses),
  'verse_rows_with_import_link',(select count(*) from public.ie_quran_verses where source_import_id is not null),
  'verse_rows_with_missing_import_target',(
    select count(*)
    from public.ie_quran_verses v
    left join public.ie_source_imports i on i.id=v.source_import_id
    where v.source_import_id is not null and i.id is null
  )
) as quran_import_linkage
from public.ie_quran_surahs;

select jsonb_build_object(
  'ie_table_count',count(*),
  'rls_enabled',count(*) filter (where c.relrowsecurity),
  'rls_disabled',count(*) filter (where not c.relrowsecurity)
) as encyclopedia_rls_baseline
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relkind in ('r','p')
  and left(c.relname,3)='ie_';