# Phase 17 — Names of Allah source-provenance reconciliation

**Run:** 30 November 2026, 01:43 Africa/Lagos  
**Supabase project:** honsqapwikfghoubwhcf  
**GitHub repository:** smartmil79-afk/mifask-islamic-encyclopedia  
**Pre-run main:** 0b136f1cfacd273ef6f6c0b34e43150e68b44d78

## Executive result

The 99 Names of Allah dataset's previously ambiguous source attribution has been traced to a real public repository and an exact generated dataset. A direct row-by-row comparison found **99/99 exact matches** between the live Supabase records and the pinned UmmahLibrary dataset across number, Arabic, transliteration and English meaning.

This establishes data lineage for the four compared fields. It does **not** establish scholarly verification of the meanings or unrestricted redistribution clearance. The source dataset itself has empty descriptions and references for all 99 entries, and the upstream source repository has conflicting licence statements.

No database rows were changed and no new import manifest or historical source_import_id was fabricated.

## 1. Exact source chain

### Generated dataset

- Repository: https://github.com/UmmahLibrary/ummah-library
- Inspected main commit: 2e0250d136553d0363fc00b6ef247c3cfa7e2f1a
- Dataset: packages/data/datasets/asma.json
- Dataset version: 1.0.0
- Dataset blob SHA: 98dcec486f2bc93557eccd0ae7be9a83ab955fd9
- Dataset-specific attribution file blob: cff4b33253ad320f06e59a079273bb7b907d5dc7
- Root attribution file blob: 2791275033aa36f12d179f023d341979c9c96a72
- Ingest script blob: 1dceae393f4a74c832975e086dd7d7070edba215

Pinned dataset link: https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/datasets/asma.json

The dataset-specific attribution says the Names are from the Qur'an and Sunnah and attributes Arabic, transliteration and English meaning to my-prayers/muslim-data-flutter, under Apache-2.0. The root attribution table's visible repository label omits the -flutter suffix, but its hyperlink target is the actual muslim-data-flutter repository.

### Original SQLite source

- Repository: https://github.com/my-prayers/muslim-data-flutter
- Inspected main commit: 6df43672a5306ff6e19b1e29dacfe88cf6385ccb
- Asset: assets/db/muslim_db_v2.7.0.db
- Git blob SHA: 19fd1e4a407a2820d946d45a8fce9336e92326ed
- Asset size: 28,770,304 bytes
- Upstream LICENSE blob: ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72
- Upstream README blob: 58d98e5ba2c10f3ecde6a82237afa53966db7f26
- pubspec blob: 4a19dd616f59dee99342c0a5dd526855df2ee25c

The UmmahLibrary ingest script declares the SQLite asset URL and extracts the English names with this query:

```sql
SELECT n._id AS number,
       n.name AS arabic,
       t.transliteration,
       t.translation AS meaning
FROM name n
JOIN name_translation t ON t.name_id = n._id
WHERE t.language = 'en'
ORDER BY n._id;
```

The script maps those fields into its generated asma.json. Its generated description and references fields are empty strings/arrays.

### Licence discrepancy — still requires clarification

- The pinned upstream LICENSE file begins with Apache License 2.0.
- The upstream README's License section says the Muslim Data for Flutter package is MIT.
- UmmahLibrary's dataset-specific and root attribution files both label the Names dataset Apache-2.0.
- The source data file is a SQLite asset inside the repository; the exact licence scope for that asset should be confirmed with its maintainers rather than inferred from the repository's conflicting statements.

**Rights status remains REVIEW / NOT CLEARED.** No new content was imported or redistributed in this run.

## 2. Direct Supabase comparison

The live table was queried in number order. The 99 rows were compared programmatically with the 99 records in the pinned asma.json dataset.

| Field | Exact matches |
|---|---:|
| Number | 99/99 |
| Arabic | 99/99 |
| Transliteration | 99/99 |
| English meaning | 99/99 |
| Complete four-field row | 99/99 |

No mismatches were found.

### Live table integrity

| Check | Result |
|---|---:|
| Rows | 99 |
| Number range | 1–99 |
| Distinct numbers | 99 |
| Non-empty Arabic | 99 |
| Distinct Arabic strings | 99 |
| Non-empty transliteration | 99 |
| Distinct normalized transliterations | 99 |
| Non-empty English meaning | 99 |
| Duplicate Arabic groups | 0 |
| Duplicate normalized transliteration groups | 0 |
| Empty explanation fields | 99 |
| Missing source_import_id | 99 |
| Dangling source_import_id | 0 |

The meanings column is JSONB with one key, en, on all 99 rows. The correct comparison path is meanings->>'en'.

### Source metadata shape

All 99 rows have the same four metadata keys:

- source
- enumeration
- review_status
- verification_status

The stored source string currently says “UmmahLibrary dataset; attribution points to my-prayers/muslim-data (Apache-2.0)”. That label is incomplete: the actual repository URL is my-prayers/muslim-data-flutter. No metadata update was made because the licence discrepancy still needs clarification and historical import linkage is absent.

All 99 rows remain marked pending scholarly review and source-imported-not-scholarly-verified.

The upstream generated dataset has an empty description for 99/99 entries and an empty references array for 99/99 entries. The empty Supabase explanation fields are therefore consistent with the inspected generated dataset; no meanings, explanations or references were invented.

## 3. Schema-first and security verification

Before the data audit, the exact information_schema columns were inspected for ie_names_of_allah and ie_source_imports. The names table uses:

- number: smallint, not null
- arabic: text, not null
- transliteration: text, nullable
- meanings: jsonb, not null, default {}
- explanation: text, nullable
- metadata: jsonb, not null, default {}
- source_import_id: uuid, nullable

The source-import table schema was also inspected before checking its foreign-key target.

RLS query result: 20 public ie_* tables, 20 RLS-enabled, 0 RLS-disabled.

Latest Supabase advisor snapshot:
- Health lints: 0.
- Security: 30 anonymous SECURITY DEFINER warnings, 31 authenticated SECURITY DEFINER warnings, one RLS-enabled/no-policy finding on ie_reminder_delivery_logs, and leaked-password protection disabled.
- Performance: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused indexes and 18 multiple-permissive-policy warnings.

These broader project findings were recorded without changing policies, grants, functions, indexes or authentication settings. The reminder delivery table remains default-deny.

## 4. SQL audit execution

The eight SELECT statements in the committed SQL audit were executed individually against Supabase after schema inspection. All eight returned successfully. The eighth query supplied the complete 99-row comparison extract.

SQL audit file: docs/phase17/audits/phase17-names-of-allah-source-provenance-reconciliation-20261130-0143.sql  
SQL audit commit: de4e012981ed287b50d2d2a7563c656e4ee74799

No database writes occurred, so no write-triggered log inspection was necessary.

## 5. Vercel production verification

- Project: prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE
- Deployment: dpl_9aVbDzJtSP5eTcnxLejV2g9idtiD
- State: READY
- Target: production
- Exact Git SHA: 0b136f1cfacd273ef6f6c0b34e43150e68b44d78

The main application alias, team alias and main-branch alias were independently resolved to this same READY deployment. A direct deployment lookup confirms the exact Git SHA and all three attached aliases.

Runtime error aggregation over 24 hours returned no clusters. Production error/fatal runtime logs over the sampled 30-minute window returned no entries. These are scoped observations, not a guarantee of zero defects.

## 6. Change boundary

- Database operations: SELECT-only.
- Database writes: 0.
- Content/import rows changed: 0.
- Source metadata changed: 0.
- New import manifests: 0.
- Historical hashes fabricated: 0.
- DDL, grants, RLS or policy changes: 0.
- Credentials or billing settings changed: 0.
- Deployment or alias actions: 0.

Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted. The historical Qur'an-import RLS issue remains untouched.

## 7. Next actions

1. Ask the source maintainers to resolve the MIT-versus-Apache licence discrepancy for the SQLite data asset.
2. Once rights are clear, correct the incomplete repository label in MIFASK's source metadata through an additive, revision-preserving change.
3. Recover the historical source_import_id lineage only if original import evidence is found; do not fabricate an import manifest.
4. Obtain qualified scholarly review of the 99 English meanings.
5. Add per-name Qur'an/Hadith references only from source-backed, reviewed material; the upstream dataset supplies none.
6. Continue Hadith edition/licensing work and Prophet, Seerah and Companion editorial review.
7. Complete authenticated reader/CMS regression only when approved SSO access becomes available.
