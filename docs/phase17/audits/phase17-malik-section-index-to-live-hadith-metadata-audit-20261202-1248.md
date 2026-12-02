# Phase 17 — Malik section-index and live Hadith metadata reconciliation

**Run:** 2 December 2026, 12:48 Africa/Lagos  
**Repository pre-run main:** `f0865722713726f67735284a25a1240bb3562ab9`  
**Pre-run status blob:** `5b054838cee79b687fd2d6b0b06f4439b2c75129`  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Change type:** read-only source-backed audit; no database writes.

## Pinned source evidence

- Repository: [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api)
- Commit: `df57907be35291c91ad6a6691180e22ca9920784`
- English edition: [editions/eng-malik.json](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions/eng-malik.json), Git blob `373cfbaab4448fdb1883f5a15ebc4aa441affd84`
- Section index: [info.json](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/info.json), Git blob `df21b31d9f4ae74887f54913f5d4f23c6b34a6ae`
- Edition catalogue: [editions.json](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions.json), Git blob `99895d90a23d9b96e8cce0de1fc1b7510abc3165`
- Repository licence file: [LICENSE](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/LICENSE), Git blob `fdddb29aa445bf3d6a5d843d6dd77e10a9f99657`

The repository LICENSE declares Unlicense. However, the pinned edition catalogue lists the Arabic and English Malik editions with `author: Unknown` and an empty `source` field. The repository-level licence is therefore retained as repository provenance only; it does not independently resolve the underlying edition/translation rights. No book metadata was imported while this rights question remains unresolved.

## Schema-first findings

Inspected `ie_hadiths`, `ie_hadith_books`, `ie_hadith_collections` and `ie_source_imports` through `information_schema.columns` and table constraints.

- `ie_hadiths` has composite primary key `(collection_key, hadith_number)`; `hadith_number` is text.
- Arabic field is `arabic`; translations are JSONB and English is read as `translations->>'en'`.
- `source_refs` and `metadata` are JSONB.
- `ie_hadith_books` has composite primary key `(collection_key, book_number)`, a collection FK and a nullable source-import FK.
- `ie_hadith_collections` currently contains two collection records; `ie_hadith_books` contains zero records.
- `ie_source_imports` uses `import_version`, `records_total`, `records_imported`, `records_skipped`, `content_hash` and `source_manifest`.

Two exploratory SQL attempts initially used assumed column names (`arabic_text`, `id`, `source_version`, `record_count`) and were rejected. The schema inspection above established the correct columns; no write was attempted by those failed queries.

## Malik source section reconciliation

The pinned English edition contains 1,858 hadith records and 61 numbered sections (section 0 is the empty sentinel). Its section ranges cover 1,856 hadith numbers. The two upstream unsectioned numbers are 958 and 1090.

The live database comparison used the pinned `metadata.sections` and `metadata.section_details` JSON, comparing each live `source_refs.phase17_source_provenance.section` object by section number, title, first/last hadith range and the record's position within that range.

| Check | Result |
|---|---:|
| Pinned numbered sections | 61 |
| Distinct live sections represented | 61 |
| Live records with a section | 1,856 |
| Live records without a section | 2 |
| Unsectioned live numbers | 958, 1090 |
| Section mapping mismatches | 0 |
| Non-numeric Hadith numbers | 0 |
| Existing `ie_hadith_books` rows | 0 |

All 1,856 sectioned live records match the pinned section index. Both unsectioned records match the source index's unsectioned positions. This is a metadata/coordinate reconciliation, not a scholarly verification of Hadith text or grading.

## Existing book/chapter columns

| Collection | Records | Arabic gaps | English gaps | Narrator gaps | Book-number gaps | Chapter-number gaps | Chapter-title gaps |
|---|---:|---:|---:|---:|---:|---:|---:|
| Malik | 1,858 | 29 | 40 | 1,858 | 1,857 | 1,857 | 1,857 |
| Riyad | 1,896 | 0 | 0 | 11 | 1,896 | 0 | 0 |

For Malik, the sole populated `book_number` (Hadith 32 = 2) agrees with pinned section number 2. The sole populated chapter-number/title pair has no chapter-level source in the pinned section index. Hadith 32 currently says book 2, chapter 1, title “How to do Wudu”; the pinned source identifies section 2 as “Purity”, covering Hadith 32–145. The pinned index does not support that chapter title/number. No value was changed or propagated.

Riyad has no missing source-import links; its exact source repository rights remain separately unresolved in the collection metadata. No Riyad imports were performed.

## Import and integrity checks

- Source import registry: 18 records; 17 completed, 1 failed; 18/18 content hashes remain NULL; no empty source manifests.
- Malik import: 1,858/1,858 records imported, zero skipped.
- Riyad import: 1,896/1,896 records imported, zero skipped.
- Both Hadith collection import records have no top-level `source_manifest.version` or `source_manifest.terms` values.
- Orphaned Hadith source-import links: 0.
- All 20 public `ie_*` tables remain RLS-enabled; disabled=0.

## Decision

No `ie_hadith_books` records were inserted and no Hadith metadata was updated. Although the 61 source section titles/ranges reconcile exactly, the edition catalogue's unknown author/empty source fields leave underlying edition and translation rights unresolved. Adding them to the public database would be premature under the Phase 17 licensing constraints. The unsupported Malik 32 chapter fields remain an explicit review item.

## Production at audit time

- Latest production deployment: `dpl_8CLbBZME9dSoL1pm5CJ84f5BuHzF`
- Git SHA: `f0865722713726f67735284a25a1240bb3562ab9`
- State: `READY`, target `production`, `aliasError=null`.
- Its deployment record lists all three official aliases: main application, team alias and main-branch alias.
- 24-hour Vercel runtime error aggregation: no clusters.
- Sampled deployment-scoped 30-minute production error/fatal logs: no entries.
- Supabase project status: `ACTIVE_HEALTHY`.
- Security advisor snapshot: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings, plus leaked-password protection disabled. No grants or Auth settings were changed.

## Safety boundary

This audit is read-only. Database writes=0; imports=0; DDL/grants/policies/RLS changes=0. No source text, Hadith grading, references or chapter metadata were altered. No historical hashes or rights clearances were fabricated. The historical Qur'an-import RLS restriction remains untouched. Authenticated reader tests remain SSO-blocked; no bypass. No credentials, billing changes, manual deployment, alias reassignment or quota workaround.
