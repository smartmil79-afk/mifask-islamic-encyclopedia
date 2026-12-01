# Phase 17 — Hadith source URL, JSON shape, rights metadata and book mapping audit

**Execution:** 2026-12-01 02:27–02:29 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `8e943e51911a89be3e493d41575c92b1f153e5bf`

## Scope and schema-first review

Before data queries, the live schema was inspected with verbose `list_tables` and `information_schema.columns`.

- `ie_hadiths`: composite primary key `(collection_key, hadith_number)`; `hadith_number` is text; `arabic`, `narrator`, `chapter_title` are nullable text; `book_number` and `chapter_number` are nullable integer; `translations`, `grading`, `source_refs`, `metadata` are JSONB; `source_import_id` is nullable UUID referencing `ie_source_imports(id)`.
- `ie_hadith_collections`: collection key, display name, author, JSONB metadata and nullable source-import UUID.
- `ie_source_imports`: source name/site/path, dataset key, import version, status, record totals, nullable `content_hash`, JSONB `source_manifest`, notes and timestamps.

Observed JSON shape:
- `translations->'en'` is a JSON string for both collections; correct text check is `translations->>'en'`.
- `source_refs` is a JSON object. Its actual URL key is `source_url`, not `url`.

## Direct live Supabase findings

### Per-collection coverage

| Measure | Muwatta Malik | Riyad as-Salihin |
|---|---:|---:|
| Rows | 1,858 | 1,896 |
| Arabic gaps | 29 | 0 |
| English gaps | 40 | 0 |
| Narrator gaps | 1,858 | 11 |
| `book_number` gaps | 1,858 | 1,896 |
| `chapter_number` gaps | 1,858 | 0 |
| `chapter_title` gaps | 1,858 | 0 |
| Distinct Hadith numbers | 1,858 | 1,896 |
| English JSON type mismatches | 0 | 0 |
| Source-reference JSON type mismatches | 0 | 0 |
| Source-number mismatches | 0 | 0 |
| Missing source URLs | 0 | 0 |
| Non-HTTPS source URLs | 0 | 0 |
| Missing import links | 0 | 0 |
| Dangling import links | 0 | 0 |

All 3,754 rows have a matching source import manifest dataset key and a distinct source number matching `hadith_number`.

### Corrected source URL key

An exploratory query initially checked a non-existent `source_refs.url` key. That produced a false missing/non-HTTPS count. Inspection of the actual JSON object keys identified the correct `source_refs.source_url` key. The final audit uses only the correct key and directly verifies 1,858/1,858 Malik URLs and 1,896/1,896 Riyad URLs use HTTPS. The erroneous exploratory count is not treated as a finding.

### Row-level JSON keys

| Key | Malik | Riyad |
|---|---:|---:|
| `source_refs.dataset` | 1,858 | 1,896 |
| `source_refs.edition` | 1,858 | 1,896 |
| `source_refs.number` | 1,858 | 1,896 |
| `source_refs.source_url` | 1,858 | 1,896 |
| Malik source provenance object | 1,858 | 0 |
| Riyad chapter ID | 0 | 1,896 |
| Riyad chapter-source object | 0 | 1,896 |
| `metadata.imported_at` | 1,858 | 1,896 |
| `metadata.imported_from` | 1,858 | 1,896 |
| `metadata.source_dataset` | 1,858 | 1,896 |
| `metadata.independent_copy` | 1,858 | 1,896 |
| Row-level rights-status key | 0 | 0 |
| Row-level rights-scope-note key | 0 | 0 |

## Chapter and book mapping

### Muwatta Malik

- All 1,858 records have null `chapter_number`, null `chapter_title` and null `book_number`.
- The existing pinned source provenance identifies 61 numbered upstream sections covering 1,856 records.
- Upstream numbers 958 and 1090 are separately recorded as unsectioned.
- The pinned upstream edition catalogue reports the Arabic and English authors as Unknown.
- No book or chapter mapping was inferred or backfilled.

### Riyad as-Salihin

- `chapter_number` contains 20 IDs, 0–19.
- Chapter 0 is the source introduction/miscellany block: 679 rows, Hadith numbers 1218–1896.
- Chapters 1–19 cover Hadith numbers 1–1217.
- All 1,896 rows have chapter titles.
- All 1,896 rows have null `book_number`.
- `ie_hadith_books` remains empty (0 rows).
- `chapter_number` is a source chapter identifier and has not been copied into `book_number`; an authoritative book-number mapping is still required.

## Import manifests and rights

Both collection manifests are completed and their counts reconcile:

| Dataset | Imported | Skipped | `content_hash` | Manifest `source_hash` |
|---|---:|---:|---|---|
| Malik | 1,858 | 0 | NULL | NULL |
| Riyad | 1,896 | 0 | NULL | NULL |

- Malik manifest records repository-level Unlicense as provenance only. Its nested rights-scope note explicitly says the underlying text and translation rights are not independently established. The source edition catalogue lists the author as Unknown. This is not a redistribution clearance.
- Riyad manifest records rights status `unresolved`. The pinned repository snapshot has no LICENSE/LICENCE/COPYING/NOTICE file, and its README describes the dataset as scraped from Sunnah.com. The manifest explicitly says not to treat the repository snapshot as granting redistribution rights.
- No rights status was inferred from repository licence labels.
- No historical hashes were fabricated.

## Security and change boundary

- Project-wide public Encyclopedia tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- Eight SELECT statements from the committed SQL audit were executed individually against Supabase. The chapter-detail statement was reissued separately after the SQL statement splitter encountered a semicolon inside its comment; all eight SELECTs returned successfully.
- Database writes: 0.
- Hadith text, narrator, chapter, book, source reference, import and revision rows changed: 0.
- DDL, RLS, grants, policies, credentials, billing and deployment aliases changed: 0.
- Historical Qur'an-import RLS restriction remains untouched.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Vercel production at audit time

The current main commit `8e943e51911a89be3e493d41575c92b1f153e5bf` is deployed as `dpl_87BWgazQK4GfRHgtwnMjDV2s9mSC`, directly verified `READY`, target `production`, exact Git SHA match and `aliasError=null`.

The independent deployment alias inventory contains all three official aliases:
- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation (24 hours) returned no clusters. The sampled production error/fatal log query (30 minutes) returned no entries. These are scoped observations, not proof of zero defects.

## Next priorities

1. Obtain rights-holder/translator clarification for Malik text and translation before redistribution.
2. Keep Riyad redistribution rights unresolved until a rights-cleared edition or permission is established.
3. Preserve the 29 Arabic and 40 English Malik gaps; do not fill them from an unlicensed alternative.
4. Obtain authoritative book indexes before populating `book_number`; do not equate chapter IDs with book numbers.
5. Seek a qualified, rights-cleared source for narrator metadata.
6. Recover original source artifacts before writing historical hashes.
7. Continue approved-SSO reader regression only when access is available.
