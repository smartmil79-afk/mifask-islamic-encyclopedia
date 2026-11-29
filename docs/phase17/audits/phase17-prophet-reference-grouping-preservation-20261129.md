# Phase 17 — Prophet Qur'an-reference grouping and preservation audit

**Date:** 29 November 2026  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository branch at audit start:** `main`  
**Base commit:** `3427d260960d12bf5303157c1beb7e44deaa981f`

## Schema-first review

Inspected the live public schema before querying:

- `ie_prophets.quran_references`: JSONB array.
- Each reference object contains numeric `surah` and `ayah`, plus `label`, `url`, and `local_reader`.
- `ie_prophets.metadata`: JSONB editorial/review metadata.
- `ie_prophets.source_import_id`: UUID foreign key to `ie_source_imports.id`.
- `ie_quran_verses`: canonical key is `(surah_number, ayah_number)`.

All 20 public encyclopedia tables remain RLS-enabled. No schema or policy changes were made.

## Direct Supabase findings

| Measure | Result |
|---|---:|
| Prophet records | 25 |
| Raw Qur'an-reference entries | 171 |
| Unique Prophet/verse coordinates | 89 |
| Within-Prophet repeated coordinate groups | 70 |
| Excess entries beyond one per coordinate | 82 |
| Groups with distinct source-record variants | 16 |
| Groups with multiple external URLs | 0 |
| Groups with multiple local-reader paths | 0 |
| Groups with multiple labels | 0 |
| Unresolved canonical verse coordinates | 0 |
| External URL mismatches | 0 |
| Local-reader path mismatches | 0 |

The earlier detailed grouping audit classified the 70 repeated groups as 54 groups with exact repeated JSONB objects (66 excess exact copies) and 16 groups with metadata variants (16 excess entries). The new run independently reconfirmed the aggregate totals and that no repeated coordinate group changes its external URL, local-reader path, or label.

Two Qur'an coordinates are shared across different Prophet entities:

- Qur'an 21:85 — Dhul-Kifl and Idris.
- Qur'an 38:48 — Al-Yasa and Dhul-Kifl.

These cross-entity references are not within-entity duplicates and were not removed or reclassified.

## Safe reader improvement

The Prophet index currently renders every raw JSONB entry as a separate list item. The UI change groups references **within each Prophet only** by the canonical `surah:ayah` coordinate:

- one local reader link per unique coordinate;
- unique external URLs are retained (the live audit found no URL conflicts within repeated groups);
- repeated source-entry count is shown;
- distinct source-record variant count is shown;
- the page explicitly states that raw database records remain unchanged and editorial review is pending.

No database records are deleted, rewritten, merged, or reclassified. Metadata variants remain visible as counts, not silently collapsed in storage. The page continues to withhold narrative drafts and does not claim scholarly verification.

## SQL

The companion SQL file contains five read-only SELECT statements for aggregate grouping, duplicate detail, canonical coordinate/link checks, cross-entity shared coordinates, and editorial/import status. Each statement is to be fetched back from GitHub and executed directly against Supabase.

## Boundaries

- No scripture or Hadith text was added or changed.
- No Prophet reference objects were removed or rewritten.
- No revision snapshots or import hashes were fabricated.
- No RLS, policies, grants, credentials, billing, or deployment aliases were changed.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.


## Reader implementation

The Prophet reference index now groups references per Prophet by canonical `surah:ayah` coordinates. Each coordinate renders one local reader link and each unique external URL once. Repeated source-entry counts and distinct source-record variant counts are disclosed in the page. Raw JSONB records remain unchanged. The build-time route smoke script now guards this grouping and preservation contract.


## Post-commit verification

- The five SELECT statements in the committed SQL were fetched back by exact blob SHA and executed directly against Supabase. The aggregate returned 171 raw entries, 89 unique Prophet/verse coordinates, 70 repeated groups, 82 excess entries, 16 source-record variant groups, and zero conflicting URLs/local-reader links/labels. Canonical reference query returned 171 total, zero unresolved coordinates and zero URL mismatches. Cross-entity query returned Qur'an 21:85 and 38:48 only.
- Reader implementation and smoke guard are in Git commit `e623e20178e60cbdcc5e9dea1753b5809b59e88d`. Vercel deployment `dpl_9nMdWysiL6Nf3rrbCDejREyokQ6d` is READY on that exact SHA. All three official aliases were individually verified on that deployment.
- Build-time smoke passed with 73 internal literal links, 28 unique targets, 26 route templates and no dynamic hrefs skipped; Next.js compilation, type validation and static generation (79/79) completed. The existing edge-runtime static-generation warning remains.
