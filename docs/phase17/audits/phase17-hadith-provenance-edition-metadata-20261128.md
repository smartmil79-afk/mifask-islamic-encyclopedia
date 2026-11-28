# Phase 17 — Hadith provenance, edition and rights review

**Date:** 2026-11-28  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Status:** Read-only audit completed; no content or permissions changed.

## Scope and method

The verbose public schema inventory was inspected before querying. The audit used the actual `ie_hadiths` columns (`collection_key`, `hadith_number`, `arabic`, `translations`, `narrator`, `book_number`, `chapter_number`, `chapter_title`, `grading`, `source_refs`, `metadata`, `source_import_id`) and the actual `ie_hadith_collections` and `ie_hadith_books` schemas.

The committed read-only SQL was fetched back from GitHub and executed directly against Supabase. No DDL, grants, imports, data writes or RLS changes were made.

## Direct Supabase results

### Collection-level summary

| Field | Muwatta Malik | Riyad as-Salihin |
|---|---:|---:|
| Records | 1,858 | 1,896 |
| Distinct hadith numbers | 1,858 | 1,896 |
| Distinct source numbers | 1,858 | 1,896 |
| Hadith/source-number mismatches | 0 | 0 |
| Duplicate hadith-number groups | 0 | 0 |
| Duplicate source-number groups | 0 | 0 |
| Missing source URLs | 0 | 0 |
| Missing source numbers | 0 | 0 |
| Missing source-import links | 0 | 0 |
| Malformed `source_refs` objects | 0 | 0 |
| Malformed `metadata` objects | 0 | 0 |
| Non-empty grading records | 0 | 0 |

The two repeated source URLs are collection-level dataset pointers repeated on each row, not duplicate hadith records. Each collection has one dataset pointer and a distinct source number for every record.

### Muwatta Malik — source pointer needs normalization

- Source repository: `fawazahmed0/hadith-api`, branch/version reference `1`.
- Edition label in `source_refs`: `ara-malik/eng-malik`.
- Source host: `cdn.jsdelivr.net`.
- All 1,858 database hadith numbers match the 1,858 source numbers.
- The stored `source_url` is a composite string containing the Arabic and English edition filenames separated by ` + `; it is not one syntactically valid absolute URL. This same dataset-level pointer appears on all 1,858 rows.
- Arabic gaps: 29; English gaps: 40.
- Narrator, book number, chapter number and chapter title gaps: 1,858 each.
- Grading objects are empty on all 1,858 rows.

The repository's `LICENSE` at branch `1` is the Unlicense. However, the repository's `References.md` lists multiple upstream websites and projects, including Sunnah.com, and its contribution guide refers to source files named as scraped translations. A repository-level software/data licence does not by itself establish rights in every underlying third-party text. A public issue asks for clarification of the source and licence of the texts: https://github.com/fawazahmed0/hadith-api/issues/129. Rights for the imported Malik Arabic and English texts therefore remain unresolved.

### Riyad as-Salihin — high-priority redistribution review

- Source repository: `AhmedBaset/hadith-json`.
- Pinned commit: `70b83d6d21995bb32f8d7271cd75501be5a922a`.
- Source file: `db/by_book/other_books/riyad_assalihin.json`.
- The pinned README describes the dataset as Arabic/English hadith scraped from Sunnah.com and includes Riyad as-Salihin in its collection list.
- The pinned root `LICENSE` and `DATA_LICENSE.md` paths were not found; no explicit redistribution licence was established from that revision.
- All 1,896 database hadith numbers match the 1,896 source numbers.
- Arabic and English gaps: 0; narrator gaps: 11; book-number gaps: 1,896; chapter number/title gaps: 0.
- Grading objects are empty on all 1,896 rows.

Sunnah.com's published About page states that it does not permit scraping or mass reproduction of entire books/collections on other websites; it permits individual hadith or selections for teaching/didactic/presentation purposes. Its Developers page describes an API that requires an API key and says an offline dump may be requested.

Official policy references:
- https://sunnah.com/about
- https://sunnah.com/developers

The database metadata contains no API-key programme, offline-dump authorization, written permission or redistribution-rights field. This is a high-priority rights blocker for the existing Riyad dataset, not a legal conclusion. Do not refresh, expand or further redistribute this scraped full-collection source until the rights holder's permission or an approved source licence is established. The existing 1,896 rows were not deleted or changed in this audit; any decision about current display or replacement requires owner/legal review.

## Collection catalogue and grading

- `ie_hadith_collections`: 2 rows, one for each collection; both have names, authors, descriptions and source-import links.
- `ie_hadith_books`: 0 rows.
- Neither collection metadata object contains explicit `license`, `licence`, `rights`, `terms_url` or `redistribution_terms` keys.
- Both collections have generic provenance keys: `imported_at`, `imported_from`, `independent_copy`, `reader_api_source`, `source_dataset`.
- All 3,754 hadith grading JSON objects are empty. No grades were invented or inferred.

## Recommended controlled next steps

1. Keep both collections' rights status explicitly unresolved until the source and rights chain is documented.
2. Obtain written authorization or an approved API/offline-dump path for the Sunnah.com-derived Riyad material before any further distribution, refresh or expansion.
3. Review current display/redistribution of the existing Riyad copy with the project owner and appropriate legal adviser; do not delete records automatically.
4. Resolve the Malik source rights separately. Treat the Unlicense as repository-level evidence, not proof that every upstream Arabic/English text is freely redistributable.
5. Normalize Malik's composite source pointer only through an additive, revision-preserving data model that retains the original imported value and separates the two edition URLs. Do not silently overwrite provenance.
6. Add verified book catalogue records only from an exact, licensed source dataset. Do not invent book names or infer book numbering from chapter numbering.
7. Populate grading only from an edition-specific source that names the grader and reference; leave current grading empty until verified.
8. Backfill missing Arabic/English/narrator/chapter metadata only after exact edition matching and rights clearance.

## Audit artifact

SQL: [phase17-hadith-provenance-edition-metadata-20261128.sql](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/docs/phase17/audits/phase17-hadith-provenance-edition-metadata-20261128.sql)

The SQL audit blob after the final update is `5f4465fa684e08c0114ad6e912cdb2a1dcd828da`. The exact fetched file was executed against Supabase and returned the results above.
