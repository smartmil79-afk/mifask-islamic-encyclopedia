# Phase 17 — Names of Allah source reconciliation

**Run:** 30 November 2026, 12:44 Africa/Lagos  
**Supabase project:** honsqapwikfghoubwhcf  
**Repository pre-run main:** 92ec2345259202588869c45da3a5b3c87072e68b

## Result

The live MIFASK table contains 99 records numbered 1–99. A field-by-field comparison against the pinned UmmahLibrary generated dataset produced **99/99 exact matches** for number, Arabic text, transliteration and English meaning. There were zero missing or extra records and zero field mismatches.

The source dataset is version 1.0.0 at UmmahLibrary commit 2e0250d136553d0363fc00b6ef247c3cfa7e2f1a, file blob 98dcec486f2bc93557eccd0ae7be9a83ab955fd9.

## Schema-first database findings

Inspected exact columns for ie_names_of_allah, ie_source_imports and ie_sources before querying. Relevant fields are:

- ie_names_of_allah: number, arabic, transliteration, meanings (JSONB), explanation, metadata (JSONB), source_import_id (nullable UUID), updated_at.
- ie_source_imports: id, source_name, source_site, source_path, dataset_key, import_version, status, records_total, records_imported, records_skipped, content_hash, notes, source_manifest and timestamps.
- ie_sources: id, source_type, title, citation, url, notes, reliability_note and created_at.

Direct Supabase results:

| Check | Result |
|---|---:|
| Records | 99 |
| Number range | 1–99 |
| Distinct numbers | 99 |
| Arabic gaps | 0 |
| Transliteration gaps | 0 |
| English meaning gaps | 0 |
| Distinct Arabic values | 99 |
| Distinct transliterations | 99 |
| Duplicate Arabic/transliteration groups | 0 |
| meanings JSONB language keys | en on 99/99 |
| Empty explanation fields | 99 |
| Missing source_import_id | 99 |
| Dangling import IDs | 0 |
| Matching import manifests | 0 |
| Matching source-catalog entries | 0 |

The empty explanation fields are source-aligned, not evidence of truncation: the pinned source generator writes description as an empty string for every name. The source dataset also writes references as empty arrays for every name; it does not supply name-specific reference citations to import.

All 99 metadata objects consistently retain:
- source: UmmahLibrary dataset, attribution to my-prayers/muslim-data (Apache-2.0)
- enumeration: 99-name traditional enumeration; list differences exist
- review_status: pending scholarly review
- verification_status: source-imported-not-scholarly-verified

This is coverage and source reconciliation, not individual scholarly verification or a claim that one traditional 99-name enumeration is universally agreed.

## Upstream source chain inspected

1. **Generated data snapshot:** UmmahLibrary/ummah-library, main commit 2e0250d136553d0363fc00b6ef247c3cfa7e2f1a.  
   Dataset: https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/datasets/asma.json  
   Blob: 98dcec486f2bc93557eccd0ae7be9a83ab955fd9.

2. **Dataset-specific attribution:** https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md  
   Blob: cff4b33253ad320f06e59a079273bb7b907d5dc7. It says the Names are from Qur'an and Sunnah, and that Arabic, transliteration and English meaning are extracted from my-prayers/muslim-data-flutter. It labels this dataset Apache-2.0 and explicitly says the English meaning wording remains pending scholar review. The UmmahLibrary repository's overall licence is AGPL-3.0; the data-specific attribution separately identifies the Asma dataset as Apache-2.0.

3. **Reproducible ingest method:** https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/scripts/ingest.ts  
   Blob: 1dceae393f4a74c832975e086dd7d7070edba215. The script downloads the SQLite asset at https://raw.githubusercontent.com/my-prayers/muslim-data-flutter/main/assets/db/muslim_db_v2.7.0.db and queries name plus name_translation for language='en'. It trims the fields, sets description to an empty string, sets references to an empty array and validates exactly 99 complete names.

4. **Underlying SQLite asset:** my-prayers/muslim-data-flutter main commit 6df43672a5306ff6e19b1e29dacfe88cf6385ccb; asset path assets/db/muslim_db_v2.7.0.db; Git blob 19fd1e4a407a2820d946d45a8fce9336e92326ed; 28,770,304 bytes.

5. **Licence evidence discrepancy:** the same upstream Flutter repository's LICENSE file is Apache License 2.0 (blob ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72), and GitHub repository metadata identifies Apache-2.0. However, its README currently says MIT. UmmahLibrary's data-specific attribution says Apache-2.0. This discrepancy should be clarified with the upstream maintainer before any new redistribution or re-import. No new import was made.

## Interpretation and safeguards

- The live values match the generated source snapshot exactly; the database has no evidence of field truncation in these four compared fields.
- Historical source_import_id and import-manifest lineage are still missing. Exact content matching a current source snapshot does not prove when or how the original database import occurred.
- Do not create a retrospective import ID, import timestamp, content hash or revision snapshot. The original ingest artifact and historical import time have not been recovered.
- Keep all 99 entries pending scholarly review and not scholarly verified. Preserve the source's enumeration caveat.
- Do not add explanations or Qur'anic/Hadith references from another source without a separate, reviewed provenance record.

## Supabase security and execution

The final eight-statement SQL audit was fetched back from GitHub and executed directly against Supabase. All statements are SELECT-only. The project-wide result is 20 public ie_* tables, 20 with RLS enabled, zero disabled; ie_names_of_allah itself has RLS enabled. Supabase health advisor returned zero lints.

No database writes occurred. No DDL, RLS, policy, grant, credential, billing or authentication changes occurred. Because there were no writes, there were no write-triggered database logs to inspect. The historical Qur'an-import RLS restriction remains untouched.

## Production health at run time

Vercel project prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE, team team_3XjjDHHVl6aENUEflRIXXWzd:

- Deployment dpl_9qdnq1odEg6737FAR11t2HvPdpUb: READY, target production, exact Git SHA 92ec2345259202588869c45da3a5b3c87072e68b, aliasError null.
- Its deployment record lists all three official aliases: main application, team alias and main-branch alias.
- Runtime error aggregation for 24 hours: no clusters.
- Production error/fatal runtime logs for the sampled 30-minute window: no entries.

These are scoped observations, not proof of zero defects. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Next steps

1. Request clarification of the MIT/Apache README-versus-LICENSE discrepancy from the upstream maintainer before further redistribution.
2. Recover the original MIFASK import artifact and timestamp before considering a source_imports manifest or source_import_id backfill.
3. Keep the 99 English meanings pending qualified scholarly review.
4. Continue Qur'an transliteration licensing, Hadith edition/rights metadata, and Prophet/Seerah/Companion review.