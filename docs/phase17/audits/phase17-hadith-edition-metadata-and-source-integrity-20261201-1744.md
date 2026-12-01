# Phase 17 — Hadith edition, metadata and source-integrity audit

**Run:** 2026-12-01 17:44 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository branch inspected:** `main`  
**Pre-audit main commit:** `eee1ac6322cea2b55beed65187a228c60729b325`  
**SQL audit:** [phase17-hadith-edition-metadata-and-source-integrity-20261201-1744.sql](./phase17-hadith-edition-metadata-and-source-integrity-20261201-1744.sql)

## Executive result

The live Hadith library contains **3,754 records** across Muwatta Malik (1,858) and Riyad as-Salihin (1,896). Both collections preserve a JSON object in `translations`, with `translations->'en'` stored as a string. All 3,754 records have an import link and non-empty source-reference and metadata objects. No duplicate non-empty Arabic/English text pairs were found by the corrected duplicate check.

The audit did **not** import or change Hadith text, narrator details, book/chapter metadata, grading, source references, import manifests, rights status, or revision history. The exact editions and redistribution rights remain unresolved, so no new Hadith material was imported.

## 1. Live coverage by collection

| Field | Muwatta Malik | Riyad as-Salihin |
|---|---:|---:|
| Records | 1,858 | 1,896 |
| Arabic text gaps | 29 | 0 |
| English text gaps | 40 | 0 |
| Narrator gaps | 1,858 | 11 |
| Book-number gaps | 1,858 | 1,896 |
| Chapter-number gaps | 1,858 | 0 |
| Chapter-title gaps | 1,858 | 0 |
| Missing import links | 0 | 0 |
| Empty grading objects | 1,858 | 1,896 |
| Empty source-reference objects | 0 | 0 |
| Empty metadata objects | 0 | 0 |

The empty grading objects are an absence of grading metadata, not evidence that the reports have a particular grade. No grading was inferred or added.

The `ie_hadith_books` table contains zero rows. Both collections currently have no populated `book_number` values, so the audit found zero populated book numbers that fail to resolve to a book row. This is missing book-structure coverage, not a broken non-null book foreign-key mapping.

## 2. JSON shape

For both collections:

- `translations` is a JSON object.
- `translations->'en'` is a JSON string.
- `grading`, `source_refs`, and `metadata` are JSON objects.

The correct English text check is `translations->>'en'`. The Qur'an translation JSON shape is different and must not be reused for Hadith.

## 3. Muwatta Malik — pinned source and limitations

The collection metadata records:

- Repository: `fawazahmed0/hadith-api`
- Pinned source revision: `df57907be35291c91ad6a6691180e22ca9920784`
- Arabic edition file: `ara-malik`, blob `cbdd5570b9f1e526199ba751a76ce7a5841262e8`
- English edition file: `eng-malik`, blob `373cfbaab4448fdb1883f5a15ebc4aa441affd84`
- Section index: 61 numbered sections covering 1,856 records; upstream numbers 958 and 1090 are recorded as unsectioned.
- The upstream edition catalog records the edition author as unknown.

The pinned repository LICENSE is recorded as **Unlicense**, but the import metadata explicitly states that this repository-level declaration does not independently establish redistribution rights for the underlying Arabic text or English translation.

The import manifest is completed (1,858 imported, zero skipped), but both `content_hash` and `source_manifest.source_hash` are NULL. No hashes were invented.

The existing per-record upstream checks in the manifest record that 29 Arabic and 40 English blank records were checked against the pinned API endpoints and the corresponding upstream text fields were empty. No replacement text was imported.

## 4. Riyad as-Salihin — pinned chapter index and limitations

The collection's existing provenance points to:

- Repository: `AhmedBaset/hadith-json`
- Pinned revision: `70b83d6d21995bb32f8d7271cd75501be5a922a`
- A 20-file chapter index (including the introduction file).
- 20 distinct chapter IDs, 20/20 file URLs, and 20/20 Git blob pins.
- Indexed record total: 1,896.
- Database numbering range: 1–1,896.

The source manifest records no repository LICENSE/LICENCE/COPYING/NOTICE file at the pinned revision and says the README describes the data as scraped from Sunnah.com. Its rights review remains **unresolved**. Do not treat this repository snapshot as granting redistribution rights.

The stored introduction comparison metadata records 679 rows: Arabic and narrator text matched exactly; English matched exactly after trimming trailing whitespace (677 raw exact, two trailing-whitespace-only differences). This is a recorded source comparison, not a fresh re-download in this run and not a rights clearance.

The import manifest is completed (1,896 imported, zero skipped), but `content_hash` and `source_manifest.source_hash` are NULL.

## 5. Duplicate and source-integrity interpretation

An initial all-row text hash grouped blank text pairs together. The corrected check excluded rows where both Arabic and English text are empty and returned no duplicate non-empty Arabic/English text pairs. No records were merged or deleted.

All 3,754 rows have non-empty `source_refs` and `metadata` objects and a non-null `source_import_id`. Those structural checks do not prove that each source reference is a complete edition-level citation or that the underlying content is licensed for redistribution.

## 6. Supabase execution and security boundary

The final nine-statement SQL file was fetched back from GitHub (blob `a13373120b1967d74b6ffec7ce21b24976af4476`) and all nine SELECT statements were executed individually against live Supabase: **9/9 passed**.

The schema was inspected before these queries. Relevant tables are `ie_hadith_collections`, `ie_hadiths`, `ie_hadith_books`, and `ie_source_imports`. All 20 public `ie_*` tables remain RLS-enabled.

No database writes, imports, DDL, grants, policies, trigger/function changes, or RLS changes occurred. The historical Qur'an-import RLS restriction remains untouched.

## 7. Production health

At the start of this audit, the latest status-document commit `eee1ac6322cea2b55beed65187a228c60729b325` had a Git-integrated Vercel production deployment `dpl_5ch5zJ2W6W24wbhWJeyZ68Exp15Z`. Direct lookup returned READY, target production, exact Git SHA, and no alias error. Resolving each of the three official aliases independently returned this same deployment:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for the previous 24 hours returned no clusters. Sampled production error/fatal logs for 30 minutes returned no entries. These are scoped observations only.

## 8. Next actions

1. Resolve the underlying text/translation rights for the pinned Malik editions before any redistribution or replacement import.
2. Obtain rights evidence for the Riyad source; keep the current rights status unresolved.
3. Add book metadata only when a source provides an exact edition-matched book index and its rights are clear.
4. Add grading or narrator metadata only when a source explicitly attributes it and its edition/provenance can be preserved.
5. Keep the 29 Arabic and 40 English Malik gaps visible; do not substitute from another edition without a documented mapping and permission.
6. Preserve the current import manifests and null hashes; reconstruct hashes only from the original exact source artifacts.
7. Continue the separate reviewer-authorization and transactional-revision remediation design without applying production changes.

**Change boundary:** database writes=0; imports=0; DDL=0; grants/policies/RLS changes=0; Hadith records or manifests modified=0; credentials/billing changes=0; SSO bypasses=0; manual Vercel promotions or alias changes=0.
