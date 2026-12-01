# Phase 17 — source-import lineage and local Qur'anic Dua reconciliation
**Execution:** 2026-12-02 00:18 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`

## Outcome

A narrow, source-backed provenance repair was applied to six locally curated Qur'anic Dua index rows. Before the change, each row had a valid `metadata.quran_reference` but a NULL `source_import_id`. All six rows were matched to the exact canonical Qur'an verse and its existing QuranEnc batch import before any write.

The migration changed only `ie_duas.source_import_id` and `updated_at`. Arabic text and the entire nested English translation object were compared for exact equality before the write and rechecked afterwards. No translation, footnote, title, reference, edition, or scholarly-review field was changed.

## Exact six-row repair

| Dua record | Qur'an reference | Existing QuranEnc batch import |
|---|---:|---|
| `quran-17-24` | 17:24 | `0ef58f05-e62b-4be8-a7d3-6b76e6524151` |
| `quran-26-83` | 26:83 | `786d6772-7995-4155-95e5-91eb1cc2cf81` |
| `quran-26-84` | 26:84 | `786d6772-7995-4155-95e5-91eb1cc2cf81` |
| `quran-26-85` | 26:85 | `786d6772-7995-4155-95e5-91eb1cc2cf81` |
| `quran-27-19` | 27:19 | `786d6772-7995-4155-95e5-91eb1cc2cf81` |
| `quran-3-38` | 3:38 | `8566299c-94ee-444a-bfb4-fa9835a467b2` |

Pre-write guard: exactly six distinct candidate rows; six exact Arabic matches; six exact full `translations->'en'` JSON object matches; six matching `quran-english-saheeh` import records; six rows marked `MIFASK local Quran dataset`.

The migration aborts unless it finds and updates exactly six rows. It did so successfully. Post-write verification returned all six IDs, the expected batch IDs, dataset key `quran-english-saheeh`, version `1.1.2`, and exact Arabic/English equality for every row.

## Current source-import linkage

| Content table | Records | Linked | Unlinked |
|---|---:|---:|---:|
| `ie_quran_verses` | 6,236 | 6,236 | 0 |
| `ie_quran_surahs` | 114 | 114 | 0 |
| `ie_hadiths` | 3,754 | 3,754 | 0 |
| `ie_prophets` | 25 | 25 | 0 |
| `ie_duas` | 40 | 40 | 0 |
| `ie_seerah_events` | 9 | 3 | 6 |
| `ie_adhkar` | 34 | 0 | 34 |
| `ie_names_of_allah` | 99 | 0 | 99 |

All linked rows in the audited content tables resolve to an existing import and the expected dataset key; dataset-key mismatches=0.

The 34 QuranEnc-imported Dua records retain their existing `quranic-duas-english-saheeh-v1` import link. The six locally curated records now point to the exact Quran verse batch from which their unchanged Arabic and English text was copied.

## Remaining lineage gaps — deliberately not fabricated

- **Adhkar (34):** all 34 rows have `metadata.source_dataset` and `metadata.source_order`, but no row-level import FK or source-revision marker. Their previously pinned source comparison is not converted into a retrospective import record.
- **Names of Allah (99):** all 99 have source-attribution and review-status metadata, but no row-level import FK or source-revision marker. No historical import is invented.
- **Seerah (6):** six local reference-only rows remain without import FKs. All nine events retain description-source and reference-check metadata, but no source-revision markers. The three previously imported entries remain linked.
- **All 18 existing `ie_source_imports` rows:** `content_hash` is NULL, and no populated `source_manifest.source_hash` was found. Original source files/bytes are not available for trustworthy retrospective hashing. No hashes were generated from current database rows or invented.

The source-import registry still has 18 records across six dataset keys: 13 Quran English Saheeh batches (12 completed plus the historical failed zero-row attempt), one Prophet reference index, one Qur'anic Dua import, one Seerah reference index, one Malik import, and one Riyad import. Declared imported totals remain 6,236 Quran verses, 25 Prophet index records, 34 QuranEnc Dua records, 3 Seerah index records, 1,858 Malik records and 1,896 Riyad records; skipped totals are zero.

## Schema, JSON shape and security checks

- Schema inspected before migration: `ie_duas.source_import_id` is nullable UUID with FK to `ie_source_imports(id)`; `metadata` and `translations` are JSONB. `translations->'en'` is an object for these Qur'an records, not a plain string.
- `ie_duas` has no non-internal triggers. Its FK uses `ON DELETE SET NULL`.
- The existing `ie_duas` RLS policy is public SELECT only. The migration was a controlled, versioned database migration; it did not add client write access or change RLS/policies.
- All 20 public `ie_*` tables remain RLS-enabled; zero RLS-disabled tables. One RLS-enabled table, `ie_reminder_delivery_logs`, has no policy; this was not changed.
- All 40 Dua `metadata.quran_reference` objects resolve to canonical `ie_quran_verses` rows; malformed reference objects=0; unresolved references=0.
- The migration is recorded remotely as version `20261201232312`, name `link_local_quranic_duas_to_exact_verse_import_batches`.
- Post-write verification: 40/40 Dua rows now have import links; 34 remain linked to the QuranEnc Dua dataset and six are linked to their exact Quran verse batches. Post-write PostgreSQL log query for the selected interval returned no rows.

## Read-only audit SQL

`docs/phase17/audits/phase17-source-import-lineage-and-local-quranic-dua-reconciliation-20261202-0018.sql`

All 11 SELECT statements in that committed audit were executed individually against live Supabase after the migration and returned successfully. The audit includes schema contract, import registry, linkage counts, marker coverage, metadata-key inventory, dataset-key matching, manifest-key inventory, Qur'an reference resolution, RLS coverage, exact local Dua batch matching, and hash coverage.

## Safety boundary

- Six provenance FK values repaired using exact existing verse-to-batch relationships.
- No scripture or translation text changed.
- No new import records or source hashes created.
- No imports, duplicate merges, deletions, DDL, grants, RLS changes, policy changes, reviewer changes or scholarly verification changes.
- No credential use, billing changes, SSO bypass, manual Vercel promotion, alias reassignment or quota workaround.
- Historical Qur'an-import RLS issue remains untouched.

## Next priorities

1. Recover original pinned source bytes for Adhkar and Names of Allah before adding any import IDs or hashes.
2. Recover provenance for the six local Seerah reference-only entries without inventing retrospective imports.
3. Continue Qur'an transliteration and Hadith redistribution-rights review.
4. Preserve all drafts as review/unverified and continue authenticated testing only through approved SSO.
5. Continue reviewer authorization and source-aware article revision hardening.
