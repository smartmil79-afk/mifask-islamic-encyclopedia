# Phase 17 — Hadith source_refs JSON shape and provenance audit

**Run:** 2026-11-30 15:12 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository main before audit artifact commits:** `3472c3c6f8ea05fbf05a09d423ad69901fd7f0f7`

## Executive result

A schema-first audit confirms that `ie_hadiths.source_refs` is a JSONB **object**, not an array. All 3,754 rows across Muwatta Malik and Riyad as-Salihin have the expected object shape, the four core provenance keys, matching source and database Hadith numbers, and HTTPS source URLs.

This corrects an earlier audit classification that counted every non-array `source_refs` value as a gap. That metric was inappropriate for the actual schema: the object is the intended representation. The count must not be described as missing source references.

## Schema and JSON shape

Inspected `information_schema.columns` before data queries.

- `ie_hadiths.source_refs`: JSONB, non-null.
- `ie_hadiths.translations`: JSONB, non-null; `translations->'en'` is a JSON string for both collections.
- `ie_hadiths.grading`: JSONB, non-null; currently an empty object on every row.
- `ie_hadiths.metadata`: JSONB, non-null; object shape on every row.
- `ie_hadith_books` contains no rows.
- `ie_hadith_collections` contains two rows, one for each collection.

## Source-reference integrity

| Collection | Rows | Object-shaped source_refs | Core keys complete | Number mismatches | Pinned Phase 17 provenance |
|---|---:|---:|---:|---:|---:|
| Muwatta Malik | 1,858 | 1,858 | 1,858 | 0 | 1,858 source-provenance objects |
| Riyad as-Salihin | 1,896 | 1,896 | 1,896 | 0 | 1,896 chapter-source objects |

The core keys are `number`, `dataset`, `edition`, and `source_url`. All 3,754 source URLs are present and HTTPS. The source number equals `hadith_number` for every row.

The JSON shape is collection-specific:

- Malik uses `source_refs.phase17_source_provenance`.
- Riyad uses `source_refs.phase17_chapter_source`.

Do not query `source_refs` as an array or treat object shape as missing provenance.

## Import-manifest lineage

Each collection has exactly one distinct import ID across its Hadith rows. Both IDs resolve to a completed `ie_source_imports` record, with no dangling links or non-completed manifests.

| Collection | Rows | Dataset key | Import version | Dangling IDs | Non-completed manifests | Non-null content hashes |
|---|---:|---|---|---:|---:|---:|
| Malik | 1,858 | `malik` | `2026-11-21` | 0 | 0 | 0 |
| Riyad | 1,896 | `riyad` | `2026-11-21` | 0 | 0 | 0 |

Every Hadith row in both collections has the five imported metadata keys: `imported_at`, `imported_from`, `source_dataset`, `independent_copy`, and `reader_api_source`.

The source import manifests have NULL `content_hash`; no hash was fabricated or backfilled.

## Text and metadata completeness

| Field gap | Malik (1,858) | Riyad (1,896) |
|---|---:|---:|
| Arabic text | 29 | 0 |
| English text | 40 | 0 |
| Narrator | 1,858 | 11 |
| Book number | 1,858 | 1,896 |
| Chapter number | 1,858 | 0 |
| Chapter title | 1,858 | 0 |
| Empty grading object | 1,858 | 1,896 |

The Malik collection has 29 Arabic gaps and 40 English gaps; all 29 Arabic gaps also have empty English text. Riyad has complete Arabic and English text in this audit, but 11 missing narrators and no populated local book-number field.

All Hadith numbers are numeric, distinct, and span 1–1,858 for Malik and 1–1,896 for Riyad. This verifies uniqueness and range; the prior chapter-level source audit separately reconciled Riyad's chapter manifest.

## Source and rights review

### Muwatta Malik — Fawaz Ahmed Hadith API

The pinned upstream revision is `df57907be35291c91ad6a6691180e22ca9920784`. Its pinned LICENSE file is present and contains the Unlicense/public-domain dedication. The upstream edition catalogue identifies the Arabic and English Malik edition authors as Unknown.

This repository-level licence is recorded as source evidence only. It does not independently establish rights to every underlying Hadith text or English translation. No replacement text or new import was made.

- [Pinned upstream LICENSE](https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/LICENSE)
- [Pinned upstream README](https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/README.md)

### Riyad as-Salihin — AhmedBaset/hadith-json

The pinned revision is `70b83d6d21995bb32f8d7271cd75501be5a922a`. Its README says the data was scraped from Sunnah.com. A LICENSE file lookup at that pinned revision returned 404; no redistribution grant is established by this repository snapshot.

- [Pinned upstream README](https://raw.githubusercontent.com/AhmedBaset/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/README.md)
- [Pinned repository LICENSE lookup](https://github.com/AhmedBaset/hadith-json/blob/70b83d6d21995bb32f8d7271cd75501be5a922a/LICENSE)

No additional Hadith text was imported. Exact rights and edition attribution remain unresolved.

## Security and production

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- Health advisor lints: 0.
- Security advisor still reports 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER findings, plus one RLS-enabled/no-policy finding on `ie_reminder_delivery_logs`. These were not changed.
- No SQL writes, DDL, grants, policies, RLS or credentials were used.
- Authenticated CMS tests remain SSO-blocked; no bypass was attempted.
- The latest Vercel deployment at the start of the audit was `dpl_AA733zdDHeWmwt6PqJbC546qwAoq`, READY, production target, exact Git SHA `3472c3c6f8ea05fbf05a09d423ad69901fd7f0f7`, with all three official aliases in its deployment inventory.
- Runtime error aggregation over 24 hours returned no clusters; production error/fatal logs over the sampled 30-minute window returned no entries. These are scoped observations.
- Alias metadata showed an existing shareable-link protection-bypass entry on the main alias. It was not used, created, renewed, exposed, or modified.

## Executed SQL

The companion `.sql` file contains eleven read-only statements. The exact file was fetched back from GitHub and each statement was executed individually against Supabase; all eleven returned successfully.

## Next priorities

1. Keep the corrected `source_refs` object shape in all future audits and readers.
2. Obtain rights-holder/edition clarification before additional Hadith redistribution or imports.
3. Investigate Malik's missing text and narrator/book/chapter metadata using licensed, edition-matched sources.
4. Find authoritative Riyad narrator metadata and resolve the local book-number mapping; do not infer it from upstream internal `bookId=13`.
5. Keep all grading objects empty until authoritative grading evidence is obtained.
6. Preserve all existing source imports and NULL content hashes; do not invent historical hashes.
7. Continue Qur'an transliteration rights and Prophet/Seerah/Companion editorial review.
8. Exercise source-aware article revisions only through approved authenticated SSO; never bypass access controls.


## Reader provenance validation and UI change

A further schema-backed audit validated the exact per-record source path that the Riyad reader now exposes.

- Riyad records with a `phase17_chapter_source` object: 1,896/1,896.
- Expected repository and pinned commit: 1,896/1,896.
- Allowlisted `introduction.json` or chapter 1–19 file paths: 1,896/1,896.
- File path agrees with the stored chapter ID: 1,896/1,896.
- Exact raw GitHub URL agrees with pinned commit plus stored path: 1,896/1,896.
- Valid 40-character Git blob SHA: 1,896/1,896.
- Selected database Hadith number falls within the recorded source range: 1,896/1,896.

All 20 chapter groups were reconciled. For every group, the live database row count equals the declared source-file record count and every record falls within the recorded database Hadith-number range. This includes the introduction group (chapter ID 0, 679 rows, database numbers 1218–1896) and chapters 1–19.

The reader now displays the upstream source chapter label, file record count, source-local ID range, database Hadith-number range and a link to the exact pinned chapter JSON. It validates the repository, commit, path allowlist, URL, blob SHA, integer fields and selected record range before rendering that link. The internal upstream `book_id=13` is not treated as a MIFASK book number.

### Build and deployment history

Two Git-integrated attempts failed before the corrected implementation was ready:

1. Deployment `dpl_J4X21AJMnu4Shvkf5kMTvLqbSH7w` on commit `8bb9ab227832cfc971d16ecd756055347050a79c` failed because the smoke script redeclared `hadithReaderFile`; this was fixed by using a distinct variable name.
2. Deployment `dpl_2L179j5W5CkajZvVJjR3kMKVNbTR` on commit `15c9bf471ab168d9f1cb2df03e0c90b244dcd67e` failed because the filename-regex smoke marker did not match the reader's regex. The reader allowlist was simplified to use `[.]json`, and the smoke marker was aligned to the exact expression.

The corrected code and smoke test are in commit `2763b7592b4b14d258742df374e1179a6f001db0`.

Successful deployment `dpl_FyL3DsUKcQnc76QpQ83yvyzb8HqF` is directly verified READY, production target, exact Git SHA `2763b7592b4b14d258742df374e1179a6f001db0`, aliasError=null. Build evidence: route/navigation smoke passed 73 internal literal links, 28 unique targets, 26 route templates, zero dynamic links skipped; Next.js compiled successfully, type validation completed, and static page generation completed 79/79. Build completed in 33 seconds.

The deployment alias inventory lists all three official aliases, and an independent lookup of the main application alias resolves to this exact deployment. Runtime error aggregation over 24 hours returned no clusters; sampled production error/fatal logs over 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

Authenticated reader tests remain SSO-blocked. The build and source-path checks do not replace a signed-in runtime test. No Supabase writes, Hadith text imports, rights changes, RLS changes, or alias reassignment occurred.
