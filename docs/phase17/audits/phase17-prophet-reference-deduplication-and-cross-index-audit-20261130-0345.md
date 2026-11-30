# Phase 17 — Prophet Qur'an-reference deduplication and cross-index audit

**Run:** 2026-11-30 03:45 Africa/Lagos  
**Supabase project:** honsqapwikfghoubwhcf  
**Repository:** smartmil79-afk/mifask-islamic-encyclopedia  
**Pre-run main:** 4673d073c5b214c7eb1354e9caf1e8038efadfbc

## Executive result

The 25 Prophet records contain 171 raw Qur'an-reference entries. These resolve to 89 distinct Prophet/Surah/Ayah coordinate pairs. The reference arrays contain repeated coordinates and exact repeated JSON objects, but the public Prophet index groups references for display while preserving raw database entries and reporting source-entry/variant counts. No records were deduplicated or deleted.

All 171 reference entries have well-formed coordinates, resolve to canonical local Qur'an verse records, and have matching external URL, label and local-reader route. All 25 Prophet rows retain non-empty story drafts, non-empty lesson arrays, valid source-import links and explicit pending-review/unverified metadata.

## Schema-first review

Inspected verbose Supabase table metadata and information_schema.columns before querying. Confirmed:

- ie_prophets.quran_references: non-null JSONB.
- ie_prophets.story: nullable text.
- ie_prophets.lessons: non-null JSONB.
- ie_prophets.metadata: non-null JSONB.
- ie_prophets.source_import_id: nullable UUID referencing ie_source_imports(id).
- ie_quran_verses canonical key: (surah_number, ayah_number).

A sample read confirmed quran_references is an array of objects with surah, ayah, label, url, local_reader, and optional entry_type / verification_status fields. The query uses guarded JSON-array expansion and numeric-regex checks before coordinate casts.

## Live Supabase results

### Reference coverage and integrity

| Check | Result |
|---|---:|
| Prophet rows | 25 |
| Non-array reference fields | 0 |
| Raw reference entries | 171 |
| Malformed coordinates | 0 |
| Canonical local verses unresolved | 0 |
| External URL mismatches | 0 |
| Label mismatches | 0 |
| Local-reader path mismatches | 0 |
| Non-HTTPS URLs | 0 |
| reference_index_only entries | 146 |
| Entries without entry_type | 25 |

### Duplicate-coordinate analysis

| Check | Result |
|---|---:|
| Unique Prophet/coordinate pairs | 89 |
| Duplicate coordinate groups within a Prophet | 70 |
| Surplus entries across those groups | 82 |
| Groups containing two entries | 58 |
| Groups containing three entries | 12 |
| Maximum entries for one Prophet/coordinate | 3 |
| Groups with one untyped base entry | 16 |
| Groups without an untyped base entry | 54 |
| Exact duplicate JSON groups | 66 |
| Exact duplicate JSON surplus entries | 66 |

The 82 surplus coordinate entries consist of 66 exact duplicate JSON copies plus 16 additional entries that share a coordinate but differ in metadata. This is a structural finding, not authorization to remove records. Historical/source provenance and editorial intent must be preserved.

### Shared coordinates across different Prophet records

Two coordinate pairs are indexed under more than one Prophet:

| Qur'an coordinate | Indexed Prophet records | Raw entries |
|---|---|---:|
| 21:85 | Dhul-Kifl, Idris | 3 |
| 38:48 | Al-Yasa, Dhul-Kifl | 2 |

The local QuranEnc English Saheeh v1.1.2 translation for 21:85 names Idrees and Dhul-Kifl; the translation for 38:48 names Elisha and Dhul-Kifl. These shared references are therefore not automatically duplicate errors. The Prophet index is explicitly a selected-reference index, not an exhaustive claim that every Prophet named in a verse has been linked from that verse. Claim-level completeness still needs editorial review.

### Editorial and provenance status

| Check | Result |
|---|---:|
| Non-empty story drafts | 25/25 |
| Non-empty lesson arrays | 25/25 |
| Historical source-import links | 25/25 |
| Pending editorial review | 25/25 |
| Marked not scholarly verified | 25/25 |
| review_required=true | 25/25 |

No story, lesson, reference, import ID, verification status or source metadata was changed.

## Reader and navigation inspection

Fetched app/prophets/page.tsx from main (blob e348040a587d3b6a5e94643ebc430e090ba237d7). The implementation:

- Groups references by Surah/Ayah for presentation.
- Deduplicates external URLs within each display group.
- Shows raw source-entry count and distinct source-record variant count.
- Preserves raw database entries.
- Displays an explicit editorial-review notice.
- Withholds story/lesson drafts from this public reference-only page.
- Routes each grouped coordinate to the local Qur'an reader.

Fetched scripts/route-smoke.mjs (blob 7f758745fbf794ff12e809700ee42ecd3e53901b). Its Prophet guard checks coordinate grouping, unique external URLs, one local reader link per coordinate, source-entry/variant disclosure and raw-source preservation. The route smoke was inspected, not executed in an authenticated browser. Authenticated reader/CMS tests remain SSO-blocked.

## SQL audit artifact and execution

Committed SQL:

docs/phase17/audits/phase17-prophet-reference-deduplication-and-cross-index-audit-20261130-0345.sql

SQL commit: 278844f3c6f945be72a58b01474784f1b1397331  
Fetched-back SQL blob: 6ca162a316e8ae23ef3066b1a5a6c89ee67b47a9

The exact committed SQL was fetched back from GitHub main. Four read-only SELECT statements were executed individually against the live Supabase project; all four returned successfully. Additional read-only queries independently confirmed duplicate counts, the two shared coordinates, the corresponding local translation records and editorial/source-link state.

An initial exploratory query failed because its CTE did not project the story column referenced by a later subquery. The CTE was corrected and the final committed four-statement audit passed. No database writes occurred.

## RLS and health

- Public encyclopedia tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- Supabase health advisor lints: 0.

No DDL, policy, grant, function, index, auth or RLS changes were made. Historical Qur'an-import RLS restriction remains untouched.

## Vercel production at run start

Direct lookup of the main application, team alias and main-branch alias all resolved to:

- Deployment: dpl_AmxQWrJuHuN626N8iM4vhZU9E51f
- State: READY
- Target: production
- Exact Git SHA: 4673d073c5b214c7eb1354e9caf1e8038efadfbc

The deployment record identifies all three aliases. Runtime error aggregation over 24 hours returned no clusters; production error/fatal runtime logs over the sampled 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary

- Supabase writes: 0.
- Imports/backfills: 0.
- Prophet/Qur'an content changes: 0.
- Reference deletions/deduplication: 0.
- DDL/RLS/grant/policy changes: 0.
- Credentials, billing, deployment settings or alias changes: 0.
- SSO bypass: none.

## Next actions

1. Keep the raw Prophet reference arrays intact until source/revision provenance and editorial intent for duplicate entries are established.
2. Review the 70 within-Prophet duplicate coordinate groups and 66 exact JSON duplicate groups without automatic deletion.
3. Confirm the two shared-coordinate associations against qualified editorial references; do not treat shared verse links as errors by default.
4. Assess whether selected-reference coverage for each Prophet is adequate; do not imply the current index is exhaustive.
5. Continue Prophet, Seerah and Companion editorial/source review, Qur'an transliteration licensing and Hadith edition/rights work.
6. Complete authenticated reader/CMS regression only when approved SSO access becomes available.
