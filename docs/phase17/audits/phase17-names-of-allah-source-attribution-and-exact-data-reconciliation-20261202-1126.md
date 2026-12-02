# Phase 17 — Names of Allah source attribution and exact dataset reconciliation

**Run:** 2 December 2026, 11:26 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`

## Outcome

The 99 existing Names of Allah records were compared field-for-field against a pinned upstream `asma.json` dataset. All 99 match exactly for number, Arabic text, transliteration and English meaning. A metadata-only migration added a pinned source-attribution record and preserved the complete previous metadata object on every row.

No Arabic, transliteration, English meaning, explanation, reference, source-import ID, review status or scholarly-verification status was changed.

## Pinned source chain

- Dataset repository: [UmmahLibrary/ummah-library](https://github.com/UmmahLibrary/ummah-library)
- Dataset commit: `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`
- Dataset file: [packages/data/datasets/asma.json](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/datasets/asma.json)
- Dataset file Git blob: `98dcec486f2bc93557eccd0ae7be9a83ab955fd9`
- Dataset version: `1.0.0`
- Dataset attribution file: [packages/data/ATTRIBUTION.md](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md)
- Attribution file blob: `cff4b33253ad320f06e59a079273bb7b907d5dc7`
- Underlying data repository linked by that attribution: [my-prayers/muslim-data-flutter](https://github.com/my-prayers/muslim-data-flutter)
- The source repository's GitHub licence metadata and LICENSE file identify Apache-2.0; the LICENSE blob observed is `ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72`.

The UmmahLibrary repository itself declares AGPL-3.0, while its dataset-specific attribution declares Apache-2.0 for the 99 Names dataset. These scopes are recorded separately; attribution is not treated as scholarly verification.

The pinned UmmahLibrary ingest script identifies the upstream SQLite asset as `assets/db/muslim_db_v2.7.0.db` and queries the `name` and `name_translation` tables for English rows. At that pinned ingest-script revision, the asset URL points to the upstream repository's mutable `main` branch. The current upstream repository main commit is `6df43672a5306ff6e19b1e29dacfe88cf6385ccb`; the currently observed SQLite asset path has blob `19fd1e4a407a2820d946d45a8fce9336e92326ed`. This current blob is **not** claimed to be the exact historical asset consumed by the pinned UmmahLibrary ingest. No historical SQLite input hash was available, so none was fabricated.

## Source quality findings

The pinned `asma.json` has 99 entries. All 99 upstream `description` fields are empty and all 99 `references` arrays are empty. It therefore supplies no individual verse/Hadith citations or explanatory paragraphs for the names.

The dataset attribution says the Names originate from the Qur'an and Sunnah and explicitly leaves English meaning wording pending scholarly review. MIFASK retains that review state. No explanations or per-name citations were invented.

## Exact database comparison

| Check | Result |
|---|---:|
| Upstream names | 99 |
| Live database rows | 99 |
| Exact number/Arabic/transliteration/English meaning matches | 99/99 |
| Field mismatches | 0 |
| Number sequence | 1–99, no gaps |
| Duplicate Arabic groups | 0 |
| Duplicate transliteration groups | 0 |
| English meaning gaps | 0 |
| Arabic gaps | 0 |
| Transliteration gaps | 0 |
| Explanation gaps | 99 |
| Missing historical source-import links | 99 |

The live `meanings` field is JSONB; the correct English check is `meanings->>'en'`. All 99 rows have a non-empty English value.

## Applied metadata-only migration

- Supabase migration version: `20261202102927`
- Migration name: `phase17_reconcile_names_of_allah_source_attribution_202612021126`
- Repository migration path: `supabase/migrations/20261202102927_phase17_reconcile_names_of_allah_source_attribution_202612021126.sql`
- Result: success.
- Rows updated: 99.
- Metadata reconciliation key: `phase17_source_attribution_reconciliation`.
- Previous metadata snapshots preserved: 99/99.
- Pinned source commit matches after write: 99/99.
- Pinned dataset blob matches after write: 99/99.
- Source-import IDs backfilled: 0; all 99 remain NULL.

The metadata records the exact dataset/attribution commits and blobs, the upstream repository and SQLite-asset description, the separate licence scopes, empty upstream descriptions/references, the pending meaning review, and the unresolved historical import-link gap. The prior metadata object is retained under `previous_metadata_snapshot`.

## Live Supabase verification

The schema was inspected before the migration. `ie_names_of_allah` has `number smallint`, `arabic text`, `transliteration text`, `meanings jsonb`, `explanation text`, `metadata jsonb`, nullable `source_import_id uuid`, and `updated_at timestamptz`.

All 10 statements in the companion read-only audit SQL were executed individually against live Supabase and passed. Post-write verification confirms 99/99 metadata snapshots are exact and 99/99 remain not scholarly verified.

All 20 public `ie_*` tables remain RLS-enabled; disabled=0. Health advisor returned zero lints. The security advisor still reports 30 anon-executable and 31 authenticated-executable SECURITY DEFINER findings and an RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`. The performance advisor still reports 26 unindexed foreign keys, 18 RLS init-plan findings, nine unused-index notices and 18 multiple-permissive-policy findings. No functions, grants, policies, indexes, Auth settings or RLS settings were changed.

The post-migration PostgreSQL log query for 10:25–10:35 UTC returned no rows. This is a scoped log result, not a general assertion that the project has no errors.

## Vercel production at run start

- Verified production deployment: `dpl_B6UyvFvA8jmdJPrxmhs6yLvKZqJp`
- Exact Git commit: `e2ac98ebb41cc65bf5998b0caf892939910b1f43`
- State: READY; target: production; alias error: none.
- All three official aliases were independently listed on this deployment.
- GitHub Vercel commit status: success.
- Correct project ID: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`.
- 24-hour runtime error aggregation: no clusters.
- Sampled 30-minute production error/fatal logs: no entries.

A separate latest project deployment belongs to branch `fix/ask-si-wudu-references-and-search` and has `target=null`; it is not treated as production and does not replace the verified main-branch alias owner.

## Safety boundary

This run changed only per-row source-attribution metadata for the 99 Names records. No religious text or meaning was changed, no explanations/citations were invented, no source-import IDs or historical hashes were fabricated, and no scholarly verification was granted. No RLS/security weakening, credential use, billing change, SSO bypass, manual deployment, alias reassignment or quota workaround occurred. The historical Qur'an-import RLS issue remains untouched.
