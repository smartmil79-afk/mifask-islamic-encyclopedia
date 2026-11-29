with local_duas as (
  select id, source_reference,
         case when metadata->'quran_reference'->>'surah' ~ '^[0-9]+$'
              then (metadata->'quran_reference'->>'surah')::integer end as surah_number,
         case when metadata->'quran_reference'->>'ayah' ~ '^[0-9]+$'
              then (metadata->'quran_reference'->>'ayah')::integer end as ayah_number
  from public.ie_duas
  where source_import_id is null
)
select count(*) as local_reference_rows,
       count(*) filter (where jsonb_typeof(d.metadata->'quran_reference')='object') as object_shaped_references,
       count(*) filter (where q.surah_number is not null) as canonical_verse_matches,
       count(*) filter (where q.surah_number is null) as unresolved_coordinates,
       count(*) filter (where d.source_reference = format('Qur’an %s:%s', q.surah_number, q.ayah_number)) as source_reference_label_matches
from local_duas l
join public.ie_duas d on d.id=l.id
left join public.ie_quran_verses q
  on q.surah_number=l.surah_number and q.ayah_number=l.ayah_number;

select count(*) as imported_dua_rows,
       count(*) filter (where i.dataset_key='quranic-duas-english-saheeh-v1') as expected_dataset_key,
       count(*) filter (where i.import_version='1.1.2') as expected_import_version,
       count(*) filter (where i.status='completed' and i.records_imported=34 and i.records_skipped=0) as completed_manifest_matches,
       count(*) filter (where nullif(btrim(d.translations->'en'->>'text'),'') is not null) as nested_english_text_present,
       count(*) filter (where nullif(btrim(d.translations->'en'->>'edition'),'') is not null) as edition_present,
       count(*) filter (where nullif(btrim(d.translations->'en'->>'version'),'') is not null) as version_present,
       count(*) filter (where nullif(btrim(d.translations->'en'->>'publisher'),'') is not null) as publisher_present,
       count(*) filter (where nullif(btrim(d.translations->'en'->>'source_url'),'') is not null) as translation_source_url_present,
       count(*) filter (where nullif(btrim(d.transliteration),'') is not null) as transliteration_present
from public.ie_duas d
join public.ie_source_imports i on i.id=d.source_import_id;

select count(*) as rows,
       count(*) filter (where nullif(btrim(transliteration),'') is not null) as transliteration_present,
       count(*) filter (where meanings <> '{}'::jsonb) as meanings_nonempty,
       count(*) filter (where nullif(btrim(explanation),'') is not null) as explanation_present,
       count(*) filter (where source_import_id is not null) as import_linked,
       count(*) filter (where nullif(btrim(metadata->>'source'),'') is not null) as source_claim_present,
       count(*) filter (where nullif(btrim(metadata->>'source_url'),'') is not null) as source_url_present,
       count(distinct transliteration) as distinct_transliterations,
       count(distinct arabic) as distinct_arabic
from public.ie_names_of_allah;

select coalesce(metadata->>'source','<missing>') as source_claim,
       count(*) as rows,
       count(*) filter (where nullif(btrim(metadata->>'source_url'),'') is not null) as source_url_present,
       count(*) filter (where source_import_id is not null) as import_linked
from public.ie_names_of_allah
group by 1
order by rows desc, source_claim;

select jsonb_typeof(source_refs) as source_refs_type,
       count(*) as rows,
       count(*) filter (where source_refs <> '{}'::jsonb) as rows_with_source_refs,
       count(*) filter (where nullif(btrim(transliteration),'') is not null) as transliteration_present,
       count(*) filter (where nullif(btrim(translations->>'en'),'') is not null) as english_present,
       count(*) filter (where source_import_id is not null) as import_linked,
       count(distinct metadata->>'source_order') as distinct_source_orders,
       count(*) filter (where metadata ? 'license') as license_present,
       count(*) filter (where metadata ? 'license_url') as license_url_present,
       count(*) filter (where metadata ? 'source_url') as source_url_present
from public.ie_adhkar
group by jsonb_typeof(source_refs);

select count(*) as manifests,
       count(*) filter (where content_hash is not null) as content_hash_present,
       count(*) filter (where nullif(source_manifest->>'source_hash','') is not null) as source_hash_present,
       count(*) filter (where source_manifest ? 'license') as license_present,
       count(*) filter (where source_manifest ? 'license_url') as license_url_present
from public.ie_source_imports;

select count(*) as ie_tables,
       count(*) filter (where c.relrowsecurity) as rls_enabled,
       count(*) filter (where not c.relrowsecurity) as rls_disabled
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relkind='r' and c.relname like 'ie\_%' escape '\';
