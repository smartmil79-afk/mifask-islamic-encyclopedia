# Phase 17 — Riyad as-Salihin book/chapter metadata and source-manifest reconciliation

**Execution:** 2026-11-30 05:27 Africa/Lagos  
**Repository pre-run main:** `8990687407e6b9724d36620f576f1bb250506441`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** `ie_hadith_collections`, `ie_hadith_books`, `ie_hadiths`, `ie_source_imports`

## Summary

The 1,896 Riyad as-Salihin Hadith rows reconcile exactly to all 20 chapter entries in the existing source-import manifest by record count and global Hadith-number range. The upstream source uses internal `bookId=13` and `chapterId=0..19`; the current database has all 1,896 `book_number` values NULL, while `chapter_number` and `chapter_title` are populated for all 1,896 rows.

The source repository's README says the dataset was scraped from Sunnah.com. The pinned repository tree has no `LICENSE`, `LICENCE`, `COPYING` or `NOTICE` file, and the root `LICENSE` lookup returned 404. Redistribution rights therefore remain unresolved. No Hadith text, book record, chapter metadata, grading, narrator or `book_number` value was imported or backfilled.

## Pinned upstream evidence

Repository: [AhmedBaset/hadith-json](https://github.com/AhmedBaset/hadith-json)  
Pinned revision: [`70b83d6d21995bb32f8d7271cd75501be5a922a`](https://github.com/AhmedBaset/hadith-json/tree/70b83d6d21995bb32f8d7271cd75501be5a922a)

- [Pinned README](https://github.com/AhmedBaset/hadith-json/blob/70b83d6d21995bb32f8d7271cd75501be5a922a/README.md), blob `2287cce5dc2e5c306e936d067d53c7050b0e0fe8`: describes a 50,884-record Arabic/English Hadith dataset and says it was scraped from Sunnah.com.
- [Pinned `src/books.ts`](https://github.com/AhmedBaset/hadith-json/blob/70b83d6d21995bb32f8d7271cd75501be5a922a/src/books.ts), blob `820ae211e8c3e85b097456a7ce35b90a34dfc407`: defines Riyad as-Salihin with internal `id: 13`, Arabic title `رياض الصالحين`, English title “Riyad as-Salihin”, author Imam Yahya ibn Sharaf al-Nawawi, path `other_books/riyad_assalihin`, and route chapters `introduction`, `1` through `19`.
- [Pinned chapter 1 JSON](https://github.com/AhmedBaset/hadith-json/blob/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_chapter/other_books/riyad_assalihin/1.json), blob `166ba2e546fa21bce11fd8656095bcedd177c4d6`: top-level chapter id 1, bookId 13, title “The Book of Good Manners”, 47 Hadith rows; each sampled row has `chapterId: 1` and `bookId: 13`.
- Additional sampled pinned files: chapter 2 blob `9e21b9055caa6de6e89e771c61345dc3ae8ebcd1`; chapter 10 blob `896386a2513183e84aa4bf7ba066ccc304704657`; chapter 17 blob `fcf8766fb54f9e06d2fb220d00ed5421a11a7726`; chapter 19 blob `e1bbf3fad7f6e1fe33f825fccae2e5c10ef619ac`.
- The pinned recursive tree contains no `LICENSE`, `LICENCE`, `COPYING` or `NOTICE` path. A root `LICENSE` contents request returned 404. No licence was inferred from the absence of a file.

The source's internal book ID is evidence about the upstream dataset structure; it is **not automatically a local `ie_hadith_books.book_number` mapping**. That local field's intended semantics need confirmation before a backfill.

## Live Supabase results

### Collection and book-table coverage

| Collection | Existing collection metadata | Book rows | Hadith rows |
|---|---|---:|---:|
| Muwatta Malik | Name, Arabic name and author present | 0 | 1,858 |
| Riyad as-Salihin | Name, Arabic name and author present | 0 | 1,896 |

The Riyad import is `d221bccf-f44c-49c9-a1ce-d3142fb003b6`, status `completed`, with 1,896 imported, zero skipped and a 20-entry `phase17_chapter_source_index`. Its `source_hash` is NULL.

### All 20 chapter-index entries reconciled

Every manifest chapter entry matched the live database by:
- chapter identifier;
- exact record count;
- first global Hadith number; and
- last global Hadith number.

| Chapter ID | Records | Global Hadith-number range |
|---:|---:|---:|
| 0 (introduction path) | 679 | 1218–1896 |
| 1 | 47 | 1–47 |
| 2 | 51 | 48–98 |
| 3 | 35 | 99–133 |
| 4 | 31 | 134–164 |
| 5 | 50 | 165–214 |
| 6 | 62 | 215–276 |
| 7 | 35 | 277–311 |
| 8 | 277 | 312–588 |
| 9 | 3 | 589–591 |
| 10 | 14 | 592–605 |
| 11 | 91 | 606–696 |
| 12 | 17 | 697–713 |
| 13 | 4 | 714–717 |
| 14 | 11 | 718–728 |
| 15 | 57 | 729–785 |
| 16 | 46 | 786–831 |
| 17 | 297 | 832–1128 |
| 18 | 61 | 1129–1189 |
| 19 | 28 | 1190–1217 |
| **Total** | **1,896** | **1–1896, contiguous** |

The five sampled chapter files (1, 2, 10, 17 and 19) also matched their live chapter titles and record counts exactly. Every record in those sampled source files carried the expected `bookId=13` and the corresponding `chapterId`.

The chapter-0 manifest entry points to `introduction.json`, with 679 records mapped to database Hadith numbers 1218–1896. Its live `chapter_number` is 0 and its live title is “The Book of Miscellany”. The manifest preserves this non-linear source-local/global-number mapping.

### Number continuity

| Collection | Rows | Numeric IDs | Distinct | Range | Missing in range | Duplicate numeric values |
|---|---:|---:|---:|---:|---:|---:|
| Malik | 1,858 | 1,858 | 1,858 | 1–1858 | 0 | 0 |
| Riyad | 1,896 | 1,896 | 1,896 | 1–1896 | 0 | 0 |

Numeric casts were used; text `MIN`/`MAX` would sort values lexically and is not a reliable continuity check.

### Metadata gaps

| Field | Malik (1,858) | Riyad (1,896) |
|---|---:|---:|
| `book_number` missing | 1,858 | 1,896 |
| `chapter_number` missing | 1,858 | 0 |
| `chapter_title` missing | 1,858 | 0 |
| Distinct chapter numbers | 0 | 20 |
| Distinct chapter titles | 0 | 20 |
| Narrator missing | 1,858 | 11 |
| Empty grading JSON | 1,858 | 1,896 |
| Missing source-import link | 0 | 0 |

The 1,896 Riyad rows therefore have a complete 20-group chapter index but no populated local `book_number`. Both collections currently have zero rows in `ie_hadith_books`. The source's internal `bookId=13` must not be copied into local metadata until the local field mapping and rights boundary are explicitly resolved.

## Schema and RLS

The four related table schemas were inspected using verbose table metadata and `information_schema.columns` before the audit. The seven committed SQL statements were fetched back byte-for-byte and executed individually against Supabase.

RLS is enabled on all three Hadith tables:
- `ie_hadith_books`
- `ie_hadith_collections`
- `ie_hadiths`

No DDL, data writes, imports, book-number backfills, grading updates, permission changes, grants or RLS changes occurred. The historical Qur'an-import RLS restriction remains untouched.

## SQL audit

[Committed SQL audit](./phase17-riyad-hadith-book-chapter-metadata-reconciliation-20261130-0527.sql)

Seven SELECT statements passed:
1. exact schema inventory;
2. collection/book/Hadith counts;
3. Riyad import-manifest rights and chapter-index metadata;
4. all 20 manifest-to-live chapter count/range comparisons;
5. numeric Hadith-number continuity;
6. collection-level metadata gap counts; and
7. RLS state for the three Hadith tables.

## Production verification at run start

- READY production deployment: `dpl_J1BRwFANN2PMNzuvrw6k36LEtL2L`.
- Exact Git SHA: `8990687407e6b9724d36620f576f1bb250506441`.
- Main, team and main-branch aliases each resolved independently to that deployment.
- GitHub combined status: Vercel success.
- Build events: `Build Completed in /vercel/output [29s]` and `Deployment completed`.
- Runtime error clusters over 24 hours: none returned.
- Production error/fatal logs over the sampled 30 minutes: none returned.

These are scoped observations, not proof of zero defects. Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Next actions

1. Clarify the local `ie_hadith_books.book_number` semantics before using upstream `bookId=13`.
2. Resolve redistribution rights for the AhmedBaset snapshot before any additional text or metadata import.
3. Obtain authoritative narrator and grading sources; do not synthesize missing values.
4. Keep the 11 missing Riyad narrator fields and all 3,754 empty grading objects explicitly unresolved.
5. Continue the Malik chapter/narrator metadata and English translation rights audit.
6. Preserve all current Hadith rows and source-import lineage until a qualified, rights-cleared reconciliation is approved.
