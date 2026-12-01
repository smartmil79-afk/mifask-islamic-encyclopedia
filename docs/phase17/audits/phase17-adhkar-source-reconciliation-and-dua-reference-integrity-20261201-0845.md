# Phase 17 — Adhkar source reconciliation and Qur'anic dua reference integrity

**Run:** 2026-12-01 08:45 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**MIFASK repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Upstream source repository:** `Seen-Arabic/Morning-And-Evening-Adhkar-DB`

## Executive result

A pinned-source comparison found that all 34 MIFASK Adhkar rows exactly match the current upstream English and Arabic JSON data for the fields currently represented in MIFASK. The comparison also exposed two upstream fields that were not preserved in the current MIFASK records: the source's morning/evening `type` classification on all 34 records, and non-empty `explanation_of_hadith_vocabulary` text on 15 records.

The upstream repository declares MIT, but its README attributes translation/transliteration and source material to third-party websites and named books. The repository-level MIT declaration is recorded, but it is not treated as conclusive rights clearance for every embedded text or audio asset. No content or audio was imported or changed.

## 1. Pinned upstream evidence

Repository: https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB

- Default branch: `main`
- Pinned commit inspected: `39d422fb3e3a6608b47a8f4e1040543220bfd215`
- `en.json` blob: `09605bb640c9f67c5c895926433f945b52edf420`
- `ar.json` blob: `4c7b3edf4dccf33ea9988a306d67104a2d3ab673`
- `README_EN.md` blob: `516e01ada73507805da940dc10023e70c11f6b83`
- `README.md` blob: `b551fd9614e8494af463b6107e611e03f895ee6e`
- `LICENSE` blob: `c8358b2fa3a3df40e88bbcf244f5ac11ccc184dc`

The repository LICENSE is MIT, copyright Seen Arabic 2024. The README attributes English translation/transliteration to Hisn al-Muslim and Sunnah.com and identifies additional source books by Sa'id bin Ali bin Wahf al-Qahtani and Muhammad Ismail al-Muqaddim. Those upstream attributions and the audio assets require separate rights-scope review before MIFASK treats the complete dataset as cleared for redistribution.

## 2. Exact source-to-database comparison

Supabase schema was inspected first. `ie_adhkar` contains `arabic`, `transliteration`, `translations` JSONB, `repetition`, `source_refs` JSONB, `metadata` JSONB and nullable `source_import_id`; it has no dedicated source-type or hadith-vocabulary-explanation column.

Comparison results:

| Check | Result |
|---|---:|
| Upstream English JSON records | 34 |
| Upstream Arabic JSON records | 34 |
| MIFASK `ie_adhkar` records | 34 |
| Source order range | 1–34 |
| Duplicate source-order groups | 0 |
| Missing source orders | 0 |
| Arabic JSON text mismatches | 0 |
| English-file Arabic text mismatches | 0 |
| English translation mismatches | 0 |
| Transliteration mismatches | 0 |
| Repetition/count mismatches | 0 |
| Count-description mismatches | 0 |
| Virtue/context mismatches | 0 |
| Source-reference text mismatches | 0 |
| Audio URL mismatches | 0 |
| Embedded Hadith-text mismatches | 0 |

The nine compared English-source fields are exact for all 34 records. Arabic `content` in the upstream `ar.json` also matches the MIFASK Arabic field for all 34 records. This establishes data equality against the pinned files, not scholarly verification of the content.

## 3. Source fields not preserved in the current MIFASK rows

The upstream English dataset has `type` values with the documented meaning:

- `0`: included in both morning and evening
- `1`: morning only
- `2`: evening only

Upstream distribution:

| Source type | Records |
|---|---:|
| Both | 16 |
| Morning only | 10 |
| Evening only | 8 |
| **Total** | **34** |

The MIFASK rows all use the same generic category `morning_evening`. None preserves the upstream `type` field in metadata. The current schema has no dedicated type column. This loses the source's per-record time-of-day classification and may prevent correct morning-only/evening-only filtering.

The upstream field `explanation_of_hadith_vocabulary` is non-empty on 15 records. No MIFASK row has that field in its metadata, and the current `ie_adhkar` table has no dedicated column for it. These 15 source explanations are therefore not represented in the current database records.

No backfill was made. The dataset's underlying rights and the absence of an Adhkar-specific revision table must be resolved before any content/schema change.

## 4. Import provenance gap

Live Supabase checks found:

- Adhkar records: 34.
- Rows with non-NULL `source_import_id`: 0.
- Rows with NULL `source_import_id`: 34.
- Matching `ie_source_imports` manifests: 0.
- Distinct row-level `source_dataset` labels: 1.
- Distinct source-book labels: 1.
- Source-order values: complete 1–34.
- Non-empty source-reference arrays: 34/34.
- Explicitly marked source-imported/not-scholarly-verified: 34/34.
- Marked pending scholarly review: 34/34.

Row-level metadata retains `Seen-Arabic/Morning-And-Evening-Adhkar-DB`, source order and a source-book attribution label. It does not retain the historical import commit, file blob IDs or a matching import-manifest record. The current pinned source hashes above are reproducible audit evidence, not proof of the historical import revision. No retrospective import ID or timestamp was invented.

## 5. Audio and embedded Hadith fields

- Audio URL present: 33/34.
- Audio URL absent in both source and database: 1/34 (source order 1).
- Audio hosts in the database: `www.hisnmuslim.com` 30 records; `server8.mp3quran.net` 3 records.
- Embedded Hadith text present: 33/34.
- Embedded Hadith text absent in both source and database: 1/34 (source order 1).

Audio URLs remain external references. No files were mirrored or imported, and no audio redistribution permission is inferred from the repository MIT license.

## 6. Duplicate-text finding — preserve both entries

One exact trimmed Arabic-text group contains two records:

- `morning-evening-28`, source order 28
- `morning-evening-32`, source order 32

The English translations are identical, but the source-reference payloads differ. Their distinct source positions and citations mean this is not a safe duplicate deletion. Both records remain unchanged. There are no duplicate source-order identifiers.

## 7. Qur'anic duas — separate 40-record reconciliation

The `ie_duas` table contains 40 records:

| Subset | Records | Import linkage |
|---|---:|---|
| QuranEnc English Saheeh v1.1.2 | 34 | Linked to completed import manifest |
| MIFASK local Qur'an reference index | 6 | No historical import link |
| **Total** | **40** | **34 linked / 6 unlinked** |

For all 40 rows:

- Qur'an reference objects are present.
- All 40 coordinates resolve to canonical `ie_quran_verses`.
- All 40 have source-reference text.
- English translations use the expected JSON object shape with nested `text`.
- Edition, version, publisher and source URL fields are populated.
- Transliteration is absent on all 40.
- The six local reference-index rows remain marked pending review.

The 34 linked QuranEnc rows exactly reconcile to the import manifest's 34 reference coordinates: missing manifest references=0, database coordinates absent from manifest=0, duplicate database coordinate groups=0. The import manifest reports 34/34 imported and 0 skipped. Its existing rights/edition conditions remain applicable; no modification was made.

## 8. Security and change boundary

RLS is enabled on `ie_adhkar`, `ie_duas`, `ie_source_imports` and `ie_sources`. The wider public encyclopedia baseline remains 20/20 `ie_*` tables with RLS enabled.

Final committed SQL file:
`docs/phase17/audits/phase17-adhkar-source-reconciliation-and-dua-reference-integrity-20261201-0845.sql`

The fetched-back final SQL contains 11 SELECT statements. Each statement was executed individually against the live Supabase project and passed.

Two exploratory read-only SQL drafts were corrected during analysis: one initially referenced non-existent `ie_duas.source_refs`, and another used an ambiguous unqualified `surah_number`. The schema was rechecked and the final committed 11-statement audit passed. No write query was executed.

Database writes=0; DDL=0; imports=0; content changes=0; audio changes=0; import-link changes=0; RLS/grant/policy changes=0. No credentials, billing changes, SSO bypasses or manual Vercel promotions.

## 9. Next actions

1. Keep the 34 Adhkar records review-pending and unverified.
2. Resolve whether the repository MIT declaration covers the embedded translations, Hadith texts, book-derived material and linked audio; obtain rights-holder clarification where needed.
3. Preserve source `type` and the 15 vocabulary explanations only after rights review and a revision-preserving schema design.
4. Recover historical import evidence before creating any import linkage; do not fabricate a retrospective import record.
5. Preserve both source-order 28 and 32 records until a qualified editor determines whether they represent distinct recitation contexts.
6. Keep all 40 Qur'anic duas' transliteration gaps explicit; do not invent transliteration.
7. Complete authenticated reader regression only through approved SSO access.
