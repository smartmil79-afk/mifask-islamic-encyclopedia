# Phase 17 — Prophet Qur'an-reference duplicate audit and Seerah cross-check

**Execution:** 2026-11-29 09:13 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Starting GitHub main:** `d0dc7290c3b01d2dbd8be8019b8830cb603478cd`  
**Audit SQL commit:** `5a069c367d9405589cc4244906c2651b0a2fb771`  
**Fetched SQL blob:** `2d1dba1c578c13866c19746d3797676c512233f8`

## Executive result

All 171 stored Qur'an-reference entries across the 25 Prophet records resolve to canonical local Qur'an verse coordinates. Their external Quran.com URLs and MIFASK local-reader paths match the stored Surah/Ayah coordinates. The audit nevertheless found repeated references within individual Prophet arrays:

- 70 Prophet/verse coordinate groups have more than one entry.
- 82 entries are excess copies beyond one entry per Prophet/verse pair.
- 54 duplicate groups contain byte-for-byte-equivalent JSONB objects (66 excess exact-object copies).
- 16 coordinate groups contain metadata variants rather than identical objects.
- 89 distinct Prophet/verse pairs remain after coordinate-level grouping.
- Two Qur'an coordinates are intentionally shared across different Prophet records: 21:85 (Dhul-Kifl and Idris) and 38:48 (Al-Yasa and Dhul-Kifl). These are cross-entity shared references, not within-Prophet duplicates.

No reference rows were deleted, rewritten, merged, or marked verified. Exact duplicate objects may be safe candidates for a future display-layer deduplication, but the 16 metadata-variant groups require editorial review before any normalization. Preserving all raw entries is important because one may carry a different review or entry-type annotation.

## Prophet reference integrity

| Measure | Direct Supabase result |
|---|---:|
| Prophet records | 25 |
| Stored reference entries | 171 |
| Canonical verse matches | 171 |
| Unresolved canonical coordinates | 0 |
| External URL mismatches | 0 |
| Local reader path mismatches | 0 |
| Explicitly pending-review index entries | 146 |
| Prophet records with story | 25 |
| Prophet records with non-empty lessons | 25 |
| Prophet records with source import link | 25 |
| Prophet records marked not scholarly verified | 25 |
| Prophet records marked pending editorial review | 25 |

The 171/171 coordinate check establishes that each stored coordinate exists in `ie_quran_verses`. It does **not** establish that every verse is an appropriate scholarly association for the named Prophet. Event/person association remains editorially unverified.

## Duplicate classification

The duplicate query grouped by Prophet ID, Surah number and Ayah number, then compared distinct JSONB objects inside each group.

| Duplicate class | Groups | Excess entries |
|---|---:|---:|
| Exact duplicate JSONB objects | 54 | 66 |
| Same coordinates, differing metadata | 16 | 16 |
| **Total** | **70** | **82** |

The metadata-variant groups commonly mix an older reference entry with newer `reference_index_only` entries, or repeat an index entry with the same review status. These are not safe to delete automatically.

The 82 excess count is scoped to repeated coordinates inside the same Prophet record. Two additional coordinates are shared across different Prophet records and should not be collapsed across entities.

## Seerah Qur'an-reference cross-check

| Measure | Result |
|---|---:|
| Seerah events | 9 |
| Qur'an reference entries | 11 |
| Canonical local verse matches | 11 |
| Unresolved references | 0 |
| External URL mismatches | 0 |
| Local reader path mismatches | 0 |
| Events with at least one Qur'an reference | 9 |

This is a coordinate/link integrity check only. It does not verify the historical association of an event with a verse, and it does not resolve the six previously documented missing Seerah source-import relationships. Existing event metadata continues to mark editorial review as required and scholarly verification as incomplete.

## Schema and RLS inspection

Before writing the audit, the following actual columns and JSONB shapes were inspected:

- `ie_prophets.quran_references`: JSONB array.
- `ie_prophets.lessons`: JSONB array.
- `ie_prophets.metadata`: JSONB object.
- `ie_seerah_events.source_refs`: JSONB array.
- `ie_seerah_events.metadata`: JSONB object.
- `ie_quran_verses`: canonical `surah_number` and `ayah_number` columns.

Direct base-table count: 20 public `ie_*` tables; RLS enabled on all 20.

## Execution evidence

The seven SQL statements in the committed file were fetched back from GitHub and executed individually against Supabase. All seven returned successfully:

1. Prophet reference coverage, URL/path consistency and duplicate summary.
2. Full duplicate-coordinate detail.
3. Per-Prophet entry versus unique-coordinate counts.
4. Cross-Prophet shared-coordinate detail.
5. Seerah Qur'an-reference validation.
6. Prophet story/lesson/editorial/import coverage.
7. Exact encyclopedia base-table RLS count.

One earlier diagnostic attempt failed read-only with SQLSTATE 42702 due to an ambiguous `surah_number` column. The qualified query was corrected and succeeded. No database write was attempted.

## Production verification at 09:13 Africa/Lagos

The documentation deployment that had previously been listed as pending is now independently confirmed:

- Deployment: `dpl_3VQKJcVFJm8BJdyPvnoUk9ACWVDU`
- State: `READY`
- Target: `production`
- Exact Git SHA: `d0dc7290c3b01d2dbd8be8019b8830cb603478cd`
- Project: `mifask-islamic-encyclopedia-liha`

The deployment lookup and alias listing confirm all three aliases on that deployment:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for the 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary and next actions

This was a read-only database audit. No Prophet references, Seerah references, content, metadata, import relationships, revisions, schema, DDL, grants, RLS policies, credentials, billing settings or deployment aliases were changed.

Next actions:

1. Review the 16 metadata-variant duplicate groups with an editor; do not collapse them automatically.
2. Consider deduplicating exact repeated verse links at the presentation layer while preserving the original JSONB records and review annotations.
3. Keep all Prophet and Seerah drafts pending editorial review and not scholarly verified.
4. Continue the six Seerah source-import lineage investigations.
5. Complete authenticated reader/CMS testing only when approved SSO access is available; do not bypass SSO.
