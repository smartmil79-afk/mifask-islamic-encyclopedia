# Phase 17 — Prophet reference canonicality and import-manifest drift

**Run:** 2026-11-30 08:56 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** read-only verification of the 25 Prophet reference-index rows against canonical local Qur'an coordinates and the original import manifest.

## Executive result

All **171** current Prophet Qur'an-reference entries across **25/25** Prophet records resolve to canonical rows in `public.ie_quran_verses`. Every reference has the required JSON object keys and exact external URL, local-reader path and label for its Surah/Ayah coordinate. There are no malformed coordinates, unresolved canonical verses, URL mismatches, local-reader mismatches or label mismatches.

The import manifest describes the original import as 25 records and 25 selected references. The current rows contain 171 reference objects and 69 entries in `metadata.draft_reference_list`. All 25 Prophet rows have `updated_at` later than the import's completion timestamp. This is consistent with post-import reference expansion, but timestamps alone do not prove which fields changed; no historical revision snapshot for this JSONB field was established in this audit.

## Schema inspected first

The exact live columns were read from `information_schema.columns` before data queries.

- `ie_prophets.quran_references`: non-null JSONB array.
- `ie_prophets.metadata`: non-null JSONB.
- `ie_prophets.source_import_id`: nullable UUID FK to `ie_source_imports(id)`.
- `ie_prophets.updated_at`: non-null timestamptz.
- `ie_quran_verses`: composite primary key `(surah_number, ayah_number)`; both coordinate columns are smallint.
- `ie_source_imports`: `dataset_key`, `source_manifest` JSONB, `records_total`, `records_imported`, `records_skipped`, `content_hash`, `completed_at`.

No DDL or schema change was made.

## Direct Supabase findings

### Reference coverage and canonicality

| Check | Result |
|---|---:|
| Prophet rows | 25 |
| Prophet rows with references | 25 |
| Raw reference entries | 171 |
| Non-object reference entries | 0 |
| Malformed/out-of-range coordinates | 0 |
| Unresolved canonical verse coordinates | 0 |
| External URL mismatches | 0 |
| Local-reader path mismatches | 0 |
| Reference-label mismatches | 0 |
| Missing required keys | 0 |

Every reference contains `surah`, `ayah`, `url`, `local_reader` and `label`. The external URL convention checked was `https://quran.com/{surah}/{ayah}`; the local route convention was `/quran?surah={surah}&ayah={ayah}`; the label convention was `Qur'an {surah}:{ayah}`.

All 25 individual Prophet rows returned canonical matches for every stored reference.

### Duplicate-coordinate classification

| Measure | Result |
|---|---:|
| Duplicate Prophet/Surah/Ayah groups | 70 |
| Entries in duplicate groups | 152 |
| Surplus entries over one per coordinate | 82 |
| Groups whose entries are all identical JSON | 54 |
| Groups with metadata variants | 16 |
| Exact duplicate surplus entries across all groups | 66 |
| Distinct-variant surplus entries | 16 |

The 66 figure is the number of exact duplicate surplus entries across all duplicate groups, **not** the number of all-identical groups. The precise group count is 54; 16 additional groups contain metadata variants. This clarifies the wording used in an earlier checkpoint. No records were deleted, merged or rewritten.

### Import-manifest timing and count

Import row:

- Dataset key: `quran-prophets-reference-index-v1`
- Import ID: `766f0bf6-ae2e-46d3-8bfe-4ba482fc52ad`
- Status: completed
- Records total/imported/skipped: 25 / 25 / 0
- Manifest `reference_count`: 25
- Manifest note: one selected reference per entry
- Current raw reference objects: 171
- Current `metadata.draft_reference_list` entries: 69
- Prophet rows updated after import completion: 25/25
- Import completed: 2026-11-22 19:54:22 UTC
- Earliest Prophet row update: 2026-11-23 09:12:03 UTC
- Latest Prophet row update: 2026-11-23 11:21:16 UTC

The 171 current reference objects are not silently relabelled as the original 25-reference import payload. The post-completion timestamps support later row updates, but without a field-level revision snapshot they do not establish precisely when or how each reference was added. No source hash was fabricated; the import's `content_hash` remains NULL.

## Reader behavior inspected

Fetched current `main` file `app/prophets/page.tsx` (blob `e348040a587d3b6a5e94643ebc430e090ba237d7`).

The page:
- groups references by Prophet/Surah/Ayah for display;
- de-duplicates external URLs within each displayed coordinate;
- displays raw source-entry count and distinct JSON-variant count when a coordinate repeats;
- retains raw database entries unchanged;
- links to the local Qur'an reader;
- displays an editorial-review warning and withholds story/lesson drafts from this public reference index.

No reader code change was necessary. This database audit establishes coordinate/link integrity only; it is not scholarly verification that every selected verse is an exhaustive or authoritative reference for the associated Prophet.

## Supabase security and health

A direct `pg_class.relrowsecurity` query confirmed **20/20** public `ie_*` tables have RLS enabled.

- Health advisor: 0 lints.
- Security advisor: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER findings; one RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`, left default-deny.
- Performance advisor: 26 unindexed foreign keys, 18 RLS initialization-plan findings, 9 unused-index notices and 18 multiple-permissive-policy findings.

No policies, grants, functions, indexes, authentication settings or RLS controls were changed.

## Vercel production at run start

Direct deployment lookup confirmed:

- Deployment: `dpl_BzKMLuqpqLAW7Asv8tcwA4Sixdn1`
- State: READY
- Target: production
- Exact Git SHA: `e5e10d7ccc60532c5ff2ee6bc1df4254a041d3f4`
- All three official aliases independently listed on that deployment: main application, team alias and main-branch alias.
- Runtime error aggregation, 24 hours: no clusters.
- Production error/fatal logs, sampled 30 minutes: no entries.

These are scoped observations, not proof of zero defects. The new audit/report/status commits trigger normal Git-integrated deployments; no manual promotion or alias reassignment was performed.

## Execution boundary

- SQL statements: 8, all SELECT-only; committed SQL was fetched back and matched byte-for-byte before execution.
- Supabase writes: 0.
- Prophet rows/references modified: 0.
- Duplicate rows merged/deleted: 0.
- Import manifests, hashes and revision snapshots modified: 0.
- DDL, grants, policies and RLS changed: 0.
- Credentials, billing and deployment aliases changed: 0.
- Historical Qur'an-import RLS restriction: untouched.
- Authenticated reader/CMS tests: still SSO-blocked; no bypass attempted.

## Next actions

1. Recover original Prophet reference-index source artifacts or field-level revision evidence before changing the manifest or claiming exact historical provenance.
2. Preserve the 70 duplicate coordinate groups for editorial disposition; assess the 16 metadata-variant groups separately from identical JSON repeats.
3. Keep all 25 Prophet entries pending qualified editorial review and not scholarly verified.
4. Continue Qur'an transliteration/licensing, Hadith edition/rights, and Seerah/Companion source verification.
5. Complete authenticated reader regression only when approved SSO access is available.
