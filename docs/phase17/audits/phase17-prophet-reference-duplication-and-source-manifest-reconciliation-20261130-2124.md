# Phase 17 — Prophet Qur'an-reference duplication and source-manifest reconciliation

**Run:** 2026-11-30 21:24 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Pre-audit main:** `eeb20f083167329c73a18c046476ff264a8a3345`

## Executive result

A schema-first, read-only audit found that the 25 Prophet rows contain 171 raw Qur'an-reference entries but only 89 distinct Prophet/Surah/Ayah coordinates. There are 70 duplicated coordinate groups, representing 82 surplus entries. The current public Prophets index already groups references by Surah/Ayah for display while retaining source-entry and distinct-variant counts; raw database records were not modified.

All 171 entries resolve to canonical local Qur'an verse rows. URL, label and local-reader locators match their stored coordinates exactly. No malformed or unresolved coordinates were found.

## 1. Schema inspection

The committed SQL first reads `information_schema.columns` for `ie_prophets`, `ie_quran_verses`, `ie_quran_surahs` and `ie_source_imports`. The live schema confirms:

- `ie_prophets.quran_references` is JSONB and its sampled root shape is an array of objects.
- `ie_prophets.metadata` is JSONB.
- Prophet IDs are text; `source_import_id` is a nullable UUID.
- Canonical Qur'an coordinates are `ie_quran_verses.surah_number` and `ayah_number` (smallint).
- Import provenance is represented by `ie_source_imports.source_manifest` JSONB and `content_hash` text.

No DDL or schema change was made.

## 2. Reference inventory and duplicates

| Measure | Direct Supabase result |
|---|---:|
| Prophet rows | 25 |
| Rows with reference arrays | 25 |
| Raw reference entries | 171 |
| Distinct Prophet/Surah/Ayah coordinates | 89 |
| Duplicated coordinate groups | 70 |
| Surplus entries beyond one per coordinate | 82 |
| Exact-JSON duplicate groups | 54 |
| Coordinate groups with metadata variants | 16 |
| Maximum occurrences of one coordinate | 3 |
| Prophets with at least one reference | 25 |

The per-Prophet roll-up is preserved in the SQL audit. Examples include Adam (11 raw entries / 6 distinct coordinates / 5 surplus), Ibrahim (11 / 6 / 5), Musa (9 / 4 / 5), Nuh (9 / 4 / 5), and Muhammad (5 / 5 / 0).

The duplicate audit distinguishes exact repeated JSON objects from coordinate groups whose metadata differs. A coordinate with different metadata is not assumed to be an accidental duplicate; its variants remain preserved for editorial review.

## 3. Canonical Qur'an and reader locator integrity

| Validation | Result |
|---|---:|
| Total reference entries | 171 |
| Canonical local verse matches | 171 |
| Unresolved or malformed coordinates | 0 |
| External Quran.com URL mismatches | 0 |
| Local reader route mismatches | 0 |
| Label mismatches | 0 |
| Pending-review status exceptions | 0 |

The checks compare each numeric Surah/Ayah coordinate with the canonical local `ie_quran_verses` key, and compare the stored URL, label and `/quran?surah=…&ayah=…` path against that same coordinate.

This establishes coordinate and locator consistency, not scholarly approval of the relationship between each Prophet and each verse.

## 4. Import-manifest versus later reference expansion

The linked import manifest for `quran-prophets-reference-index-v1` reports:

- `records_total=25`
- `records_imported=25`
- `records_skipped=0`
- `source_manifest.reference_count=25`
- `content_hash=NULL`

Current database state:

- Prophet rows linked to this import: 25/25.
- Current `quran_references` entries: 171.
- Sum of `metadata.draft_reference_list` entries: 69.

The 25-reference manifest is consistent with the original 25-row reference-index import, but it does not describe the later 69-entry draft lists or 171 current raw reference entries. The audit does not infer when or by whom those later expansions occurred. The original source artifact and revision evidence are not available in this audit, so no retrospective import ID, timestamp, content hash or revision snapshot was created.

## 5. Editorial state

All 25 Prophet records remain:

- `editorial_status=pending_editorial_review`
- `verification_status=not_scholarly_verified`

Narrative metadata distribution:

| Narrative status | Rows |
|---|---:|
| brief_draft | 21 |
| not_provided | 4 |

Reference matching is not narrative verification. No Prophet story, lesson, source claim or scholarly status was changed.

## 6. Public reader behavior

The current `app/prophets/page.tsx` implementation was inspected at blob `e348040a587d3b6a5e94643ebc430e090ba237d7`.

Its `groupReferences` helper groups by the exact Surah/Ayah coordinate, deduplicates external URLs for presentation, and retains:

- `sourceEntryCount`
- `sourceRecordVariantCount`

The page explicitly states that repeated entries are grouped for readability while raw source records and metadata variants remain unchanged. It withholds story and lesson drafts pending qualified editorial review. The corresponding static route-smoke assertions are present in `scripts/route-smoke.mjs` (blob `256f6d23163b2a46795285d65ce4560878da9d44`).

This is source inspection and static regression evidence, not an authenticated browser test.

## 7. RLS and production health

The final SQL statement inventories all ordinary and partitioned public `ie_*` tables. Result: 20 tables, 20 with RLS enabled, zero disabled.

Production project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`. Direct Vercel deployment lookup confirms:

- Deployment: `dpl_5McAdvYrdKyrdnY9Y5kDdwtGgUfe`
- State: `READY`
- Target: `production`
- Exact Git SHA: `eeb20f083167329c73a18c046476ff264a8a3345`

All three official aliases independently resolve to that deployment:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for the sampled 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## 8. Change boundary and limitations

- SQL statements: 9 SELECT-only statements.
- Database writes: 0.
- Prophet/Qur'an/reference/import rows changed: 0.
- Historical revisions or import hashes changed: 0.
- DDL, grants, policies or RLS changed: 0.
- Credentials, billing, SSO or deployment aliases changed: 0.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.
- The historical Qur'an-import RLS restriction remains untouched.

## Next actions

1. Recover the original Prophet-reference expansion artifact or genuine revision snapshots before attributing the 69-entry and 171-entry expansions to a particular import or editor.
2. Keep all 25 Prophet records pending qualified editorial review and unverified.
3. Preserve raw reference variants; do not deduplicate stored JSON until a reviewer establishes which entries are redundant versus meaningful provenance variants.
4. Continue Seerah manifest/reference reconciliation and Qur'an transliteration licensing work.
5. Run authenticated reader regression only through approved SSO access.
