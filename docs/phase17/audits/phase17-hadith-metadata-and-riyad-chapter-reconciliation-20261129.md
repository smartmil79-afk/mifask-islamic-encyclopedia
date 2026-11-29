# Phase 17 — Hadith metadata completeness and Riyad chapter reconciliation

**Execution:** 2026-11-29 16:37 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Pre-run GitHub main:** `962f0b981f8c93aae2328b6682d511bc54fc69b7`  
**Audit SQL:** [phase17-hadith-metadata-and-riyad-chapter-reconciliation-20261129.sql](./phase17-hadith-metadata-and-riyad-chapter-reconciliation-20261129.sql)

## Executive result

The two imported Hadith collections contain 3,754 records. Their numeric identifiers are complete and distinct, but substantial metadata gaps remain. The Riyad chapter source index is structurally sound: all 20 indexed chapter files match the database chapter counts and first/last Hadith numbers. The 11 Riyad records with missing narrator fields were checked against their exact pinned upstream chapter files; the upstream `english.narrator` field is also blank for all 11. No narrator values were invented or copied from unrelated references.

No database writes occurred.

## Schema-first inspection

Verbose Supabase table inspection confirmed the actual columns and types before SQL was authored:

- `ie_hadiths.translations`, `source_refs`, `metadata`, and `grading` are JSONB.
- The collection-specific English text path in both current Hadith datasets is `translations->>'en'`, a JSON string. This differs from the Qur'an translation object shape.
- `ie_hadiths.book_number`, `chapter_number`, `chapter_title`, `narrator`, and `arabic` are nullable columns.
- `ie_hadith_books` currently has zero rows.
- `ie_hadith_collections.metadata` contains the 20-entry `phase17_chapter_source_index` for Riyad.
- `source_import_id` references `ie_source_imports(id)`.
- All 20 public encyclopedia tables remain RLS-enabled.

## Direct Supabase findings

### Collection-level completeness

| Collection | Records | Arabic gaps | English gaps | Narrator gaps | Book-number gaps | Chapter-number gaps | Chapter-title gaps | Empty grading objects |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Muwatta Malik | 1,858 | 29 | 40 | 1,858 | 1,858 | 1,858 | 1,858 | 1,858 |
| Riyad as-Salihin | 1,896 | 0 | 0 | 11 | 1,896 | 0 | 0 | 1,896 |
| **Total** | **3,754** | **29** | **40** | **1,869** | **3,754** | **1,858** | **1,858** | **3,754** |

All Hadith numbers are numeric and distinct within their collection: Malik 1–1,858 and Riyad 1–1,896. The row counts equal the size of those inclusive ranges. No duplicate identifiers were detected.

Every row has a non-empty JSON object in `source_refs` and `metadata`; this does not mean the underlying editions or redistribution rights are cleared.

### Riyad narrator gaps

The 11 exact database records are:

| Hadith number | Chapter | Chapter title |
|---:|---:|---|
| 1,220 | 0 | The Book of Miscellany |
| 1,351 | 0 | The Book of Miscellany |
| 1,493 | 0 | The Book of Miscellany |
| 1,509 | 0 | The Book of Miscellany |
| 1,541 | 0 | The Book of Miscellany |
| 173 | 5 | The Book of Greetings |
| 351 | 8 | The Book of Virtues |
| 483 | 8 | The Book of Virtues |
| 964 | 17 | The Book of the Prohibited actions |
| 990 | 17 | The Book of the Prohibited actions |
| 1,084 | 17 | The Book of the Prohibited actions |

### Exact pinned upstream cross-check

The existing collection metadata pins AhmedBaset/hadith-json at revision:

`70b83d6d21995bb32f8d7271cd75501be5a922a`

The following four raw chapter files were fetched at that exact revision and parsed. Database Hadith numbers were mapped to the file-local `idInBook` using the already pinned chapter ranges:

| Pinned file | Chapter | Local IDs checked | English narrator field |
|---|---:|---|---|
| `introduction.json` | 0 | 3, 134, 276, 292, 324 | Blank for all 5 |
| `5.json` | 5 | 9 | Blank |
| `8.json` | 8 | 40, 172 | Blank for both |
| `17.json` | 17 | 133, 159, 253 | Blank for all 3 |

All 11 matched source objects contain Arabic text and English text. Their upstream `english.narrator` value is an empty string. Therefore, the current pinned source cannot fill these 11 narrator fields. A different independently identified, rights-cleared source and editorial validation would be required.

### Riyad chapter-source index reconciliation

The 20 entries in `ie_hadith_collections.metadata.phase17_chapter_source_index` were compared against actual database rows by chapter number. For every chapter, all three checks passed:

- Actual record count equals the pinned file's `record_count`.
- Actual first Hadith number equals `db_hadith_number_first`.
- Actual last Hadith number equals `db_hadith_number_last`.

Result: **20/20 chapter ranges matched**, with no count or boundary mismatch. Chapter 0 is the 679-record introduction range 1,218–1,896; chapters 1–19 cover 1–1,217.

### Book-number interpretation boundary

Riyad has 1,896 missing `book_number` values and `ie_hadith_books` has zero rows. The pinned upstream chapter index repeats source `book_id=13` across its 20 chapter files. That is a source-specific identifier and is not sufficient evidence to populate MIFASK's per-record `book_number` or create an `ie_hadith_books` catalogue entry. No such mapping was made.

### Grading metadata

All 3,754 records have an empty JSONB `grading` object. This is a metadata coverage gap only; no authenticity grade or scholarly status was inferred from it.

## Rights and provenance

- Riyad source repository: AhmedBaset/hadith-json at the pinned revision above. Previous rights investigation found no LICENSE/LICENCE/COPYING/NOTICE file at that snapshot and a root LICENSE lookup returned 404. Its README describes material scraped from Sunnah.com. Redistribution rights remain unresolved; no text or metadata was imported during this run.
- Muwatta source repository: fawazahmed0/hadith-api at pinned revision `df57907be35291c91ad6a6691180e22ca9920784`. Repository-level Unlicense is recorded as provenance only; the rights of the underlying Arabic and English works have not been independently established.
- Historical import `content_hash` is still absent for both collection manifests. No historical checksum was fabricated.

## SQL execution

The committed SQL contains five read-only SELECT statements. The exact file was fetched back from GitHub (blob `f80110abbf418b3ca8d5ae6eebea26c007049465`), comment lines were removed before statement splitting, and all five statements were executed individually against the live Supabase project. All five returned successfully.

The queries cover collection/manifest lineage, completeness counts, the exact missing-narrator list, chapter-index reconciliation, and JSONB shape.

## Security and operational status

- Supabase project status: `ACTIVE_HEALTHY`.
- Health advisor: zero lints.
- All 20 public `ie_*` tables: RLS enabled.
- No data writes, DDL, grants, policy changes, or RLS changes.
- Historical Qur'an-import RLS restriction remains untouched.
- Authenticated reader/CMS tests remain SSO-blocked; no bypass attempted.

## Vercel production at verification

Deployment `dpl_HURthdXydLVE9qc73ZaYCmKRZhDH` is `READY`, target `production`, exact Git SHA `962f0b981f8c93aae2328b6682d511bc54fc69b7`. Its deployment record lists all three official aliases, and the project alias inventory independently maps those three aliases to the same deployment:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for the sampled 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## Repository governance observation

GitHub's branch API reports that `main` is not protected and required status checks are disabled. This run did not change branch settings. It is recorded as a repository-governance follow-up, not as a Phase 17 content verification result.

## Next priorities

1. Obtain a separately licensed source for missing narrator fields and any grading metadata; do not use the same upstream source to fill values it omits.
2. Establish the semantic meaning of Riyad `book_number` from an authoritative catalogue before populating it; do not map source `book_id=13` by assumption.
3. Resolve underlying Arabic/English rights for both Hadith collections before further text imports.
4. Recover original import artifacts before adding historical hashes.
5. Continue Qur'an transliteration licensing, Prophet/Seerah/Companion editorial review, and CMS revision-history recovery.
6. Complete authenticated reader/CMS regression only after approved SSO access becomes available.
