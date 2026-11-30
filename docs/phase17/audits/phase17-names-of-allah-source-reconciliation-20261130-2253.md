# Phase 17 — Names of Allah source reconciliation and import-lineage audit

**Run:** 2026-11-30 22:53 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`

## Executive result

The 99 Names of Allah table was compared field-by-field against the exact pinned UmmahLibrary `asma.json` dataset. All 99 records match the source on numbering, Arabic, transliteration, English meaning, and description. No source/database field mismatches were found.

This is source reconciliation only. It is **not** individual scholarly verification of the list, the English meanings, or the enumeration.

## Pinned source chain

- Generated dataset: [UmmahLibrary `asma.json`](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/datasets/asma.json)
- UmmahLibrary commit: `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`
- Dataset version: `1.0.0`
- Dataset Git blob: `98dcec486f2bc93557eccd0ae7be9a83ab955fd9`
- Dataset attribution: [`packages/data/ATTRIBUTION.md`](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md), blob `cff4b33253ad320f06e59a079273bb7b907d5dc7`
- Original source repository: [`my-prayers/muslim-data-flutter`](https://github.com/my-prayers/muslim-data-flutter)
- Original repository revision: `6df43672a5306ff6e19b1e29dacfe88cf6385ccb`
- Original LICENSE blob: `ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72`; the fetched LICENSE text declares Apache License 2.0.
- Original SQLite asset path: `assets/db/muslim_db_v2.7.0.db`
- UmmahLibrary ingestion script blob: `1dceae393f4a74c832975e086dd7d7070edba215`

The pinned ingestion script queries SQLite tables `name` and `name_translation`, selects English rows (`language = 'en'`), orders by the source name ID, trims Arabic/transliteration/meaning, and emits `description: ""` and `references: []`. The generated dataset's own source string attributes Arabic, transliteration, and English meaning to the original repository under Apache-2.0. The upstream dataset attribution also records that the traditional 99-name enumeration has list differences and that the English wording is pending scholar review.

The upstream UmmahLibrary repository itself is AGPL-3.0; its per-dataset attribution specifically declares `asma.json` Apache-2.0. These are distinct licence scopes. Preserve the dataset-specific attribution and do not treat repository-wide AGPL as replacing it.

## Direct Supabase schema and data findings

Schema was inspected first via `information_schema.columns`. Relevant live fields:

- `number`: non-null smallint
- `arabic`: non-null text
- `transliteration`: nullable text
- `meanings`: non-null JSONB object, English stored at `meanings->>'en'`
- `explanation`: nullable text
- `metadata`: non-null JSONB object
- `source_import_id`: nullable UUID
- `updated_at`: non-null timestamptz

Coverage audit:

| Check | Result |
|---|---:|
| Database records | 99 |
| Distinct numbers | 99 |
| Number range | 1–99 |
| Arabic gaps | 0 |
| Transliteration gaps | 0 |
| English meaning gaps | 0 |
| Meanings not JSON objects | 0 |
| English meanings not strings | 0 |
| Arabic duplicate surplus | 0 |
| Transliteration duplicate surplus | 0 |
| Non-empty explanations | 0 |

## Field-by-field comparison against the pinned dataset

The exact pinned `asma.json` file was fetched from GitHub and parsed. A transient read-only SQL CTE was generated from its 99 `names` entries using `jsonb_to_recordset`, then left-joined to `public.ie_names_of_allah` by `number`.

| Compared field | Mismatches |
|---|---:|
| Number/key coverage | 0 missing database rows |
| Arabic | 0 |
| Transliteration | 0 |
| English meaning (`meanings->>'en'`) | 0 |
| Description vs. `explanation` | 0 |

Source rows=99; matched numbers=99. All 99 database rows carry the same source attribution, enumeration note, and pending-review / not-scholarly-verified metadata.

The first transient SQL attempt used `references` as a recordset column alias, which is reserved SQL syntax and returned SQLSTATE 42601. The alias was changed to `refs`; the corrected source comparison completed successfully. Both attempts were read-only and changed no data.

## Important editorial interpretation

The source dataset itself has blank descriptions and empty references for all 99 names. The empty MIFASK `explanation` values therefore match the generated source rather than indicating a failed import of explanatory text.

The source metadata explicitly says:
- enumeration: `99-name traditional enumeration; list differences exist`
- review status: `pending scholarly review`
- verification status: `source-imported-not-scholarly-verified`

Do not add explanations, Qur'an/Hadith citations, or claims about the enumeration without qualified sources and review. Do not label all 99 entries individually scholarly verified based on this dataset comparison.

## Historical import provenance gap

- Names rows with `source_import_id`: 0/99
- Names rows without `source_import_id`: 99/99
- Dangling non-null import IDs: 0
- Candidate `ie_source_imports` manifests matching `asma`, `allah`, or `names` in dataset key/name/path: 0

The current exact source match does not establish when or how the original MIFASK rows were imported. No retrospective import ID, import timestamp, content hash, or revision snapshot was created.

## RLS and change boundary

The live RLS inventory returned 20 public `ie_*` tables, all 20 with RLS enabled and zero disabled. `ie_names_of_allah` itself has RLS enabled.

Database writes=0. No content, import, hash, revision, schema, policy, grant, or security changes were made. The historical Qur'an-import RLS issue remains untouched.

## Next steps

1. Recover the original MIFASK import artifact or genuine import logs before reconstructing historical lineage.
2. Keep all 99 names pending qualified scholarly review.
3. Preserve the dataset-specific Apache-2.0 attribution and its original source chain in any future export.
4. Do not invent explanatory prose or references; the pinned source itself provides blank descriptions and empty references.
5. Continue Hadith rights/metadata, Seerah, Prophet, Companion, and Qur'an transliteration work.
6. Authenticated reader/CMS testing remains SSO-blocked; do not bypass it.

## Reproduction

The committed SQL file contains seven read-only statements for schema, coverage, JSON shape, duplicates, metadata/review status, import lineage, and project-wide RLS. The 99-row source comparison was executed as a separate transient CTE generated from the exact pinned source file; the source dataset bytes are deliberately not duplicated in the audit SQL.
