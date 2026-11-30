# Phase 17 — Qur'anic Dua manifest and Adhkar lineage reconciliation

**Run:** 2026-11-30 05:36 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `2cb644ae1e9a5e4e610bc0bb58bdbe8d15593185`

## Executive result

All 40 `ie_duas` records resolve to canonical Qur'an verse rows and match the canonical Arabic text and complete nested English translation payload exactly. The 34 records linked to the completed QuranEnc supplication import reconcile one-to-one with all 34 coordinates in its source manifest. Six additional local-reference Dua records also match canonical Qur'an rows but have no historical import ID.

The separate `ie_adhkar` table also contains 34 records, but these are a different dataset. Their source-order values are complete and unique from 1 through 34; all 34 lack `source_import_id`, and no Adhkar-specific import manifest exists. The identical row count must not be used to associate Adhkar with the QuranEnc supplication import.

## Schema-first review

Before writing the audit SQL, verbose Supabase table metadata was inspected for `ie_source_imports`, `ie_duas`, `ie_adhkar` and `ie_quran_verses`. Confirmed:

- `ie_duas.translations` and `ie_quran_verses.translations` are JSONB.
- The English translation is a nested object at `translations->'en'`; it contains the edition payload. The comparison therefore uses the full JSON object, not `translations->>'en'`.
- Dua references are stored as an object at `metadata->'quran_reference'`, with `surah` and `ayah`.
- `ie_duas.source_import_id` and `ie_adhkar.source_import_id` are nullable UUIDs referencing `ie_source_imports.id`.
- The source import manifest is JSONB.

No schema or policy changes were made.

## QuranEnc supplication import

Manifest:

- ID: `eb0f23f9-a120-4802-93cf-bb65a41af345`
- Dataset key: `quranic-duas-english-saheeh-v1`
- Source: QuranEnc English Saheeh
- Import version: `1.1.2`
- Publisher: Noor International Center
- Status: `completed`
- Manifest totals: 34 total, 34 imported, 0 skipped
- Manifest reference array: 34 coordinates
- `content_hash`: NULL; no historical hash was inferred.

### Direct canonical comparison

| Validation | Result |
|---|---:|
| Dua rows | 40 |
| Structured Qur'an references | 40 |
| Canonical verse matches | 40 |
| Unresolved references | 0 |
| Exact Arabic matches | 40 |
| Exact nested English payload matches | 40 |
| Rows linked to the QuranEnc import | 34 |
| Additional unlinked local-reference rows | 6 |

The 34 manifest coordinates reconcile exactly to the 34 linked rows:

- Expected manifest coordinates: 34
- Actual linked rows: 34
- Manifest coordinates missing from linked rows: 0
- Linked rows absent from manifest: 0
- Duplicate coordinates among linked rows: 0

The six unlinked local-reference records are:

- `quran-17-24` — Qur'an 17:24
- `quran-26-83` — Qur'an 26:83
- `quran-26-84` — Qur'an 26:84
- `quran-26-85` — Qur'an 26:85
- `quran-27-19` — Qur'an 27:19
- `quran-3-38` — Qur'an 3:38

Each has metadata source `MIFASK local Quran dataset`, identifies QuranEnc English Saheeh v1.1.2, and matches the corresponding canonical verse. The evidence does not establish a historical import record for these six, so their nullable import IDs remain NULL.

All 40 Dua rows have Arabic and English text. Transliteration remains absent on all 40; no transliteration was fabricated or imported.

## Separate Adhkar dataset — do not conflate

Direct audit of `ie_adhkar`:

| Validation | Result |
|---|---:|
| Adhkar records | 34 |
| Missing import links | 34 |
| Numeric source-order values | 34 |
| Distinct source-order values | 34 |
| First / last source order | 1 / 34 |
| Missing source-order values | 0 |
| Matching Adhkar import manifests | 0 |

A previous source comparison matched these 34 records against the pinned `Seen-Arabic/Morning-And-Evening-Adhkar-DB` data. That source's repository-level MIT licence does not by itself establish rights to underlying Hisn al-Muslim/Sunnah.com content and translations. The underlying rights review remains open.

The QuranEnc supplication manifest is not an Adhkar manifest. No source-import ID was assigned to any Adhkar row.

## RLS

Direct project-wide check: 20 public `ie_*` tables, 20 with RLS enabled, zero disabled. No policies, grants or permissions were changed. The historical Qur'an-import RLS restriction remains untouched.

## SQL execution and diagnostics

The committed SQL file was fetched back from GitHub and its blob SHA recorded. Seven final read-only SELECT statements were executed individually against Supabase; all seven passed.

An initial local statement-splitting attempt split at a semicolon inside a SQL comment and submitted comment text as a query, causing a read-only syntax error. The runner was corrected to remove full comment lines before splitting statements. The exact committed file then executed successfully in all seven statements. No database writes occurred, so there were no write-triggered logs to inspect.

## Vercel production at this run

- Deployment: `dpl_FNQDNBKWb9Ejn38PV11rVxEVijPi`
- State: `READY`
- Target: `production`
- Exact Git SHA: `2cb644ae1e9a5e4e610bc0bb58bdbe8d15593185`
- GitHub combined Vercel status: `success`
- Main application, team and main-branch aliases were independently looked up; all resolve to this deployment.
- Runtime error aggregation for 24 hours: no clusters.
- Production error/fatal runtime logs for the sampled 30-minute window: no entries.

These are scoped observations, not proof of zero defects. The main alias has an existing shareable-link protection-bypass entry; it was not used, extended or modified.

## Change boundary

- Supabase writes: 0.
- Imports or backfills: 0.
- Dua/Adhkar/Qur'an text or metadata changes: 0.
- Source-import IDs or hashes invented: 0.
- DDL, RLS, grants or policy changes: 0.
- Credentials, billing, deployment settings or aliases changed: 0.
- Authenticated SSO bypasses: 0.

## Next priorities

1. Recover original evidence for the six local Dua rows before assigning historical import lineage.
2. Recover the original Adhkar import artifacts and rights-holder/translator permission evidence before creating a source manifest or import links.
3. Keep the 40 missing Dua transliterations unfilled until an edition-specific licensed source is established.
4. Continue Qur'an transliteration licensing, Hadith rights/metadata, and Prophet/Seerah/Companion editorial verification.
5. Complete authenticated reader/CMS tests only when approved SSO access is available.
