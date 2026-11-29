# Phase 17 — source-import ledger and Qur'an batch reconciliation

**Run:** 2026-11-29 14:33 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub branch inspected:** `main`  
**Audit type:** read-only; no database writes

## Scope and schema-first checks

Inspected `information_schema.columns` for `public.ie_source_imports` before querying it. The exact available columns include `id`, `source_name`, `source_site`, `source_path`, `dataset_key`, `import_version`, `status`, `records_total`, `records_imported`, `records_skipped`, `content_hash`, `notes`, `source_manifest`, `started_at`, `completed_at`, `created_at`, and `updated_at`. The JSON manifest is `jsonb`. A first exploratory query used a nonexistent `dataset_name` column and returned SQLSTATE 42703; it was corrected to the inspected `dataset_key` column. No write was involved.

## Import ledger results

- Total manifests: **18**.
- Completed: **17**.
- Failed: **1**, the historical QuranEnc initial attempt with zero records imported.
- All 17 completed manifests satisfy `records_total = records_imported + records_skipped`.
- Failed attempt imported zero rows.
- All 18 have a non-empty `source_site`, `source_path`, and `import_version`.
- All 18 `source_manifest` values are JSON objects.
- All 18 `content_hash` values are NULL.
- All 18 `source_manifest.source_hash` values are absent or empty.

The missing hashes are a historical provenance gap. Original import artifacts were not recovered in this run. No hash was generated from a later fetch or represented as a historical import checksum.

### Dataset-level reconciliation

| Dataset key | Manifests | Completed | Failed | Imported | Skipped |
|---|---:|---:|---:|---:|---:|
| `malik` | 1 | 1 | 0 | 1,858 | 0 |
| `quran-english-saheeh` | 13 | 12 | 1 | 6,236 | 0 |
| `quran-prophets-reference-index-v1` | 1 | 1 | 0 | 25 | 0 |
| `quranic-duas-english-saheeh-v1` | 1 | 1 | 0 | 34 | 0 |
| `riyad` | 1 | 1 | 0 | 1,896 | 0 |
| `seerah-quran-reference-index-v1` | 1 | 1 | 0 | 3 | 0 |

## Source-import foreign-key coverage

The ten inspected content tables have **zero dangling** `source_import_id` references.

| Table | Rows | NULL import links | Dangling links |
|---|---:|---:|---:|
| `ie_quran_surahs` | 114 | 0 | 0 |
| `ie_quran_verses` | 6,236 | 0 | 0 |
| `ie_hadith_collections` | 2 | 0 | 0 |
| `ie_hadith_books` | 0 | 0 | 0 |
| `ie_hadiths` | 3,754 | 0 | 0 |
| `ie_prophets` | 25 | 0 | 0 |
| `ie_duas` | 40 | 6 | 0 |
| `ie_seerah_events` | 9 | 6 | 0 |
| `ie_adhkar` | 34 | 34 | 0 |
| `ie_names_of_allah` | 99 | 99 | 0 |

Interpretation:
- The six unlinked Dua rows remain local Qur'an-reference records; no historical import ID was inferred.
- Six Seerah records remain local reference-only entries; no historical import ID was inferred.
- The 34 Adhkar and 99 Names-of-Allah records still lack source-import links. Existing source/rights uncertainty remains; no manifest or link was fabricated.
- `ie_hadith_books` currently contains zero rows.
- Malik and Riyad each have one parent collection row and their 1,858 / 1,896 Hadith rows linked to the respective import. The parent collection row is not counted as a Hadith record.

## QuranEnc batch range and verse reconciliation

The 12 completed QuranEnc v1.1.2 manifests contain explicit `source_manifest.batch.start` and `end` Surah ranges.

- The ranges cover Surahs **1–114 exactly once**.
- Missing Surah positions: **0**.
- Overlapping batch ranges: **0**.
- Each batch has the expected number of linked Surah metadata rows.
- For every batch, `records_total`, `records_imported`, the sum of `ie_quran_surahs.ayah_count`, and the linked `ie_quran_verses` row count agree.
- Across all 12 batches: **6,236** verses imported, **0** skipped.
- The failed initial attempt is preserved separately with zero rows and does not overlap or contribute to the completed batches.

This verifies internal consistency between the stored batch manifest, Surah ayah counts, and linked verse rows. It does not recreate the unavailable original API response files or their historical hashes.

## RLS and advisor status

A direct catalog query returned **20/20** public `ie_*` base tables with RLS enabled and **0** disabled. Supabase health advisor returned no lints.

Existing security/performance notices remain unchanged, including SECURITY DEFINER execution warnings, one RLS-enabled/no-policy reminder delivery table retained as default-deny, unindexed foreign keys, RLS initialization-plan warnings, unused-index notices, and multiple-permissive-policy notices. No grants, policies, RLS settings, DDL or schema were changed.

## SQL execution

The seven SELECT statements in the committed SQL file were fetched back from GitHub and executed individually against Supabase. The first execution attempt split a semicolon inside a SQL comment and attempted to execute the trailing comment text, producing a read-only syntax error. The runner was corrected to remove comment lines before splitting; all **7/7** statements then succeeded. No database writes occurred, so no write-triggered PostgreSQL log review was required.

## Vercel production verification

Project: `mifask-islamic-encyclopedia-liha` (`prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`).

- Current deployment: `dpl_FGu4spTDmfM91cyr9XctaFTviuja`.
- State: **READY**; target: **production**.
- Exact Git SHA: `c935e1879b2c6ac7f26081e61748b0423e3885b6`.
- Deployment-specific alias listing and three independent hostname lookups all resolve to this deployment: main application, team alias, and main-branch alias.
- Build events show route/navigation smoke passed (73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped), Next.js 15.5.29 compiled successfully, static generation completed 79/79, and deployment completed.
- Non-blocking build warnings: one edge-runtime page is not statically generated; npm reports an unknown `cache-dir` configuration.
- Runtime error aggregation over the selected 24-hour window: no clusters.
- Production error/fatal runtime logs over the selected 30-minute window: no entries.

The main alias has an expired shareable-link protection-bypass metadata entry. It was not used, extended, or modified. No manual deployment, promotion, alias reassignment, quota workaround, billing change, or deployment-setting change was performed.

## Change boundary and next work

This audit adds documentation only. No source content, scripture, Hadith, import IDs, hashes, revision snapshots, rows, schema, grants, RLS, or policies were changed. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted. The historical Qur'an-import RLS issue remains untouched.

Next:
1. Recover original import artifacts before filling any historical source hashes.
2. Obtain exact source and rights evidence for Adhkar and Names-of-Allah before adding manifests or links.
3. Preserve the six local Dua and six local Seerah rows as unlinked until genuine historical provenance is found.
4. Keep transliteration and Hadith additions blocked on exact edition and redistribution-rights evidence.
5. Continue authenticated reader regression only when approved SSO access is available.
