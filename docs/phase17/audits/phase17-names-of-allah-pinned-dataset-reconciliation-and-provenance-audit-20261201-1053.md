# Phase 17 — Names of Allah pinned-dataset reconciliation and provenance audit

**Run:** 2026-12-01 10:53 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository pre-run main:** `0768034d440ba8a604b95b46c37bd0df59313a30`  
**Scope:** read-only source and database reconciliation; no content writes.

## Executive result

The live `ie_names_of_allah` table contains 99 rows numbered 1–99. All 99 rows match the pinned UmmahLibrary `asma.json` dataset exactly for number, Arabic name, transliteration, English meaning, and the source description/explanation field. There are no missing or extra records and no field differences in that comparison.

This is a source-data consistency result only. It is **not** scholarly verification of the names, the enumeration, or the English wording.

## Pinned source and licensing evidence

- Dataset repository: [UmmahLibrary/ummah-library](https://github.com/UmmahLibrary/ummah-library)
- Pinned commit: `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`
- Dataset path: `packages/data/datasets/asma.json`
- Dataset blob: `98dcec486f2bc93557eccd0ae7be9a83ab955fd9`
- Dataset version: `1.0.0`
- Dataset declaration: names are from Qur'an and Sunnah; Arabic, transliteration and English meaning are extracted from `my-prayers/muslim-data`.
- Dataset-specific attribution in `packages/data/ATTRIBUTION.md` explicitly labels the Asma data Apache-2.0 and links to [my-prayers/muslim-data-flutter](https://github.com/my-prayers/muslim-data-flutter).
- The linked upstream repository's current `main` commit at audit time is `6df43672a5306ff6e19b1e29dacfe88cf6385ccb`; its `LICENSE` blob `ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72` begins with Apache License, Version 2.0.
- The UmmahLibrary repository itself has a root AGPL-3.0-only license. Preserve the dataset-specific Apache-2.0 attribution and the parent repository's own license notices; do not generalize the Asma dataset license to other UmmahLibrary datasets.

The source file has 99 entries. All 99 source `description` fields are empty and all 99 `references` arrays are empty. Therefore, the 99 empty database `explanation` values are **not evidence of an explanation field lost during this source import**: the pinned source itself provides no descriptions or reference entries. Additional explanations or citations require separate authoritative source research and qualified review.

## Exact source-to-database comparison

| Check | Result |
|---|---:|
| Pinned source entries | 99 |
| Live database rows | 99 |
| Missing database numbers | 0 |
| Extra database rows | 0 |
| Arabic differences | 0 |
| Transliteration differences | 0 |
| English meaning differences | 0 |
| Source description vs database explanation differences | 0 |
| Duplicate Arabic names | 0 |
| Case-insensitive duplicate transliterations | 0 |

The database has numbers 1–99 with 99 distinct values. Arabic, transliteration and non-empty English meaning are present on all rows. The `meanings` JSONB root is an object with the `en` key for all 99 records.

## Live provenance and review state

- Metadata keys present on every row: `enumeration`, `review_status`, `source`, `verification_status`.
- Current review status: `pending scholarly review` on 99/99.
- Current verification status: `source-imported-not-scholarly-verified` on 99/99.
- Enumeration note: `99-name traditional enumeration; list differences exist` on 99/99.
- `source_import_id` is NULL on 99/99 rows.
- A live search of `ie_source_imports` for Asma/Allah/Ummah source and dataset identifiers returned zero matching manifests.
- The table has no dedicated explanation-source or scholarly-reference column; its inspected columns are `number`, `arabic`, `transliteration`, `meanings` (JSONB), `explanation`, `metadata` (JSONB), `source_import_id`, and `updated_at`.

The database metadata source label uses the shortened string `my-prayers/muslim-data`; the pinned UmmahLibrary attribution links to the current repository name `my-prayers/muslim-data-flutter`. This is recorded as an attribution-name normalization opportunity, not silently rewritten. No historical import ID or timestamp was inferred.

## Direct Supabase execution

The exact SQL artifact contains nine read-only SELECT statements. It was fetched back from GitHub and each statement was executed individually against project `honsqapwikfghoubwhcf`.

Results:
1. Schema inspection: 33 column rows across `ie_names_of_allah`, `ie_source_imports`, and `ie_sources`.
2. Coverage: 99 rows, 99 distinct numbers, min 1, max 99; Arabic gaps 0; transliteration gaps 0; malformed/empty meanings 0; empty explanations 99; missing import links 99.
3. Metadata key inventory: four keys, each present on 99 rows.
4. Meaning-language inventory: English key present and non-empty on 99 rows.
5. Duplicate Arabic/transliteration groups: zero.
6. Matching historical import manifests: zero.
7. Review/verification/enumeration state: one consistent group of 99, all pending/unverified, all missing import links.
8. RLS: 20 public `ie_*` tables, 20 enabled, zero disabled.
9. Sample rows 1–3 confirm the actual source-attribution JSON and NULL import-link shape.

## Safety boundary

- Supabase writes: 0.
- Imports/backfills: 0.
- DDL/schema changes: 0.
- Grants, RLS, policies or function changes: 0.
- Content, explanations, references and historical snapshots changed: 0.
- No names, meanings, citations, scholarly claims, import IDs, or verification were fabricated.
- Historical Qur'an-import RLS restriction remains untouched.
- Authenticated reader/editor testing remains SSO-blocked; no bypass was attempted.

## Next actions

1. Recover the original historical import artifact or ingestion log before adding a source-import link to any of the 99 records.
2. Keep all 99 names pending qualified scholarly review; the source comparison does not verify theological wording or the traditional enumeration.
3. If adding explanations or Qur'anic/Hadith references, require authoritative source-level citations and a revision-preserving review path first.
4. Preserve the dataset-specific Apache-2.0 attribution alongside the parent repository's AGPL-3.0-only notice.
5. Continue Phase 17 with other content and security audits while provenance or scholarly review is pending.
