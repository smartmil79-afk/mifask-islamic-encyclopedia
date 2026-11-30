# Phase 17 — Seerah Qur'an-reference and source-manifest reconciliation

**Run:** 2026-11-30 03:18 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `03d8d300b79ff02c2e6936bddf34f4d7f5d0091b`

## Executive result

The Seerah table contains nine reference-index entries. All 11 Qur'an coordinates resolve to canonical rows in `ie_quran_verses`; every stored Qur'an URL, display label and local-reader route matches its coordinate. Three separate Tafsir links are present. Six local reference-only entries have no historical `source_import_id`. The existing three-row Seerah import manifest reconciles its five Qur'an references, but lists only two external Tafsir sources while the linked rows currently contain three distinct Tafsir URLs. This is a manifest/provenance discrepancy, not evidence that the Badr reference is invalid or when it was added.

No content, dates, chronology, import IDs or source manifests were changed.

## Schema-first inspection

Before data queries, `information_schema.columns` was inspected for `ie_seerah_events`, `ie_source_imports`, `ie_sources`, `ie_quran_surahs` and `ie_quran_verses`.

Relevant verified columns:

- `ie_seerah_events`: text `id`, `title`; nullable text `event_date`, `hijri_date`, `description`, `location`; non-null JSONB `source_refs` and `metadata`; nullable UUID `source_import_id`.
- `ie_source_imports`: UUID `id`, text `dataset_key`, `status`, integer `records_total`, `records_imported`, `records_skipped`, JSONB `source_manifest`, nullable `content_hash`.
- `ie_quran_verses`: smallint `surah_number` and `ayah_number`, non-null Arabic text, JSONB translations/metadata and nullable UUID `source_import_id`.
- `source_refs` was confirmed to be a JSONB array on all nine Seerah rows.

## Direct Supabase findings

### Event coverage and editorial state

| Check | Result |
|---|---:|
| Seerah event rows | 9 |
| Non-empty descriptions | 9 |
| Missing Gregorian/event dates | 9 |
| Missing Hijri dates | 9 |
| Missing locations | 9 |
| Rows pending editorial review | 9 |
| Rows marked not scholarly verified | 9 |
| Rows with narrative status `not_provided` | 9 |
| Rows with chronology status `not_provided` | 9 |
| Rows without historical source-import link | 6 |

The descriptions are reference-index notes, not event narratives. Dates, locations and chronology were not inferred.

### Qur'an and Tafsir references

| Reference kind | Count | Validation |
|---|---:|---|
| Qur'an | 11 | 11/11 canonical verse matches |
| Tafsir | 3 | 3 HTTPS links |
| Total | 14 | 14 HTTPS URLs |

For all 11 Qur'an references:

- Surah and ayah coordinates are numeric and resolve to `ie_quran_verses`.
- External URL equals `https://quran.com/{surah}/{ayah}`.
- Local reader path equals `/quran?surah={surah}&ayah={ayah}`.
- Display label equals the stored Qur'an coordinate.
- Distinct coordinates: 11.
- URL, label, coordinate and local-reader mismatches: zero.
- Repeated Qur'an coordinates within an event: zero.

### Per-event reference distribution

| Entry | Qur'an refs | Tafsir refs | Source-import link |
|---|---:|---:|---|
| Al-Ahzab / Al-Khandaq | 2 | 1 | Yes |
| Badr | 1 | 1 | Yes |
| Conquest | 1 | 0 | No |
| Hijrah | 1 | 0 | No |
| Al-Hudaybiyyah | 1 | 0 | No |
| Hunayn | 1 | 0 | No |
| Al-Isra’ | 1 | 0 | No |
| Tabuk expedition | 1 | 0 | No |
| Uhud | 2 | 1 | Yes |

The six unlinked local entries each have one canonical Qur'an reference and no Tafsir reference. Their missing `source_import_id` is preserved as an unresolved historical lineage field; no retrospective import ID was invented.

### Existing Seerah source-import manifest

Dataset key: `seerah-quran-reference-index-v1`  
Import ID: `2f6d9f4e-06ae-43f5-949e-2a11ea5eb332`

| Field | Manifest | Current linked rows |
|---|---:|---:|
| Records total/imported/skipped | 3 / 3 / 0 | 3 linked events |
| Qur'an reference count | 5 | 5 |
| External Tafsir source count | 2 | 3 distinct Tafsir URLs |

The manifest's `reference_count=5` matches the five Qur'an coordinates in its three linked events. However, the linked rows contain three distinct Tafsir URLs; the Badr Tafsir URL is not present in the manifest's two-element `external_sources` array. The evidence cannot determine whether the manifest omitted that URL originally or whether the event reference was added later. No manifest or event record was rewritten.

## Reader and navigation inspection

Fetched `app/seerah/page.tsx` from main, blob `41ad6679a66e86339488869bd37e0bd103cd4f4d`.

The page:

- Queries `id,title,description,source_refs,metadata`.
- Identifies itself as a Qur'an reference index.
- Displays an explicit “Reference-only index — editorial review pending” notice.
- States that event narratives and dates are not supplied.
- Renders each stored reference.
- Routes Qur'an entries to the local MIFASK reader and Tafsir entries to their external URLs.
- Does not present chronology or dates as established facts.

The route smoke source, blob `7f758745fbf794ff12e809700ee42ecd3e53901b`, includes `/seerah` and `/category/seerah` in its core route inventory. This source inspection is not an authenticated browser test; authenticated reader/CMS testing remains SSO-blocked.

## SQL audit and execution evidence

Audit SQL: `docs/phase17/audits/phase17-seerah-reference-and-manifest-reconciliation-20261130-0318.sql`  
Final SQL blob: `d14864180eeec2b75f7e024ea63de9aace94c3aa`

The SQL file was fetched back from GitHub and compared byte-for-byte before execution. Eight read-only SELECT statements were executed individually against Supabase:

1. Event coverage and editorial state.
2. Reference-kind and canonical Qur'an/local-reader integrity.
3. Per-event reference counts and canonical resolution.
4. Existing Seerah manifest reconciliation.
5. Six local reference-only rows.
6. Duplicate Qur'an coordinates within each event.
7. RLS status for the five tables used.
8. Project-wide RLS coverage across public `ie_*` base tables.

All eight final statements returned successfully. The final project-wide RLS result is 20 tables, 20 enabled, zero disabled.

### Diagnostic transparency

The first execution parser split SQL comments away from their `--` markers and caused seven read-only syntax errors (SQLSTATE 42601). The statements were then parsed by removing complete comment lines and all seven returned successfully. An additional exploratory RLS predicate used an invalid escape literal; it was corrected to `left(c.relname, 3) = 'ie_'`, and the eighth statement returned 20/20. The 02:20–02:25 UTC PostgreSQL log query confirmed the seven initial 42601 errors. No database writes occurred.

## Supabase health and security

- Project state: `ACTIVE_HEALTHY`.
- Health advisor: zero lints.
- Public encyclopedia base tables with RLS: 20/20 enabled, zero disabled.
- Security advisor: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings; one RLS-enabled/no-policy informational finding; leaked-password protection warning remains.
- Performance advisor: 26 unindexed foreign keys; 18 RLS initialization-plan warnings; nine unused-index notices; 18 multiple-permissive-policy warnings.

No RLS, grants, policies, schema, function, index or auth settings were changed. The historical Qur'an-import RLS restriction remains untouched.

## GitHub and Vercel evidence

- Pre-run main: `03d8d300b79ff02c2e6936bddf34f4d7f5d0091b`.
- SQL audit initial commit: `8c1e737d3df25feb9294c218af9e73ac6b976a5d`.
- SQL audit corrected/extended commit: `b9e2579d48f429966ec7c4c493d8da8bf7a38e34`.
- Final SQL blob: `d14864180eeec2b75f7e024ea63de9aace94c3aa`.

At run start, Vercel deployment `dpl_5JjJzSWvc1LFHy5vTnJu93fPGrBY` was directly looked up and confirmed `READY`, target `production`, exact Git SHA `03d8d300b79ff02c2e6936bddf34f4d7f5d0091b`. Its deployment record lists the main application, team and main-branch aliases. The project alias inventory independently maps all three to that deployment. GitHub's Vercel commit status is `success`.

Vercel runtime error aggregation for 24 hours returned no clusters; production error/fatal logs for the sampled 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary

- Supabase data writes: 0.
- Imports or historical import-link backfills: 0.
- DDL/schema changes: 0.
- RLS, grants or policy changes: 0.
- Religious text, event dates, chronology, source references or manifest changes: 0.
- Credential, billing, deployment-promotion or alias changes: 0.
- Authenticated reader/CMS tests: SSO-blocked; no bypass attempted.

## Next priorities

1. Recover the original evidence for the six local reference-only Seerah entries before adding any historical import lineage.
2. Reconcile the Badr Tafsir URL against the original import artifact or a genuine revision snapshot before changing the manifest.
3. Keep all nine Seerah entries reference-only and pending qualified editorial review until authoritative narratives and chronology are sourced.
4. Continue Hadith edition/licensing, Qur'an transliteration licensing and Prophet/Companion editorial work.
5. Recover original import files and CMS revision artifacts; do not fabricate hashes or snapshots.
6. Run authenticated reader/CMS regression only when approved SSO access is available.
