# Phase 17 — Muwatta Malik section provenance and placeholder reconciliation

**Run:** 29 November 2026, 04:42 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Upstream source revision:** `df57907be35291c91ad6a6691180e22ca9920784`

## Executive result

A schema-first audit found that the Muwatta Malik import has 1,858 rows, but every row's legacy `source_refs.source_url` is one composite string containing both Arabic and English edition URLs. The pinned upstream `info.json` also exposes 61 numbered sections covering 1,856 Hadith numbers; two records (958 and 1090) are explicit section-0 placeholders with empty text in both pinned Arabic and English individual endpoints.

A safe additive provenance update was applied and directly verified:

- 1,858/1,858 Hadith rows now carry a `source_refs.phase17_source_provenance` object with the pinned repository revision and distinct Arabic/English source URLs and blob SHAs.
- 1,856/1,858 rows include a source-section number, title and inclusive Hadith-number range from the pinned `info.json`.
- 2/1,858 rows are explicitly marked as upstream unsectioned empty-text placeholders (958 and 1090), with their individual pinned record URLs and blob SHAs.
- The collection metadata and import manifest each carry the same shared source-provenance pointer.
- The old composite `source_url`, original source number, edition, and source-import UUID were preserved.

This is a provenance/metadata update only. No Hadith text, narrator, grading, `book_number`, `chapter_number`, `chapter_title`, source-import ID, content hash, or source hash was changed or invented.

## Schema-first inspection

Verbose Supabase table metadata was inspected before writing. Relevant columns:

| Table | Relevant columns | RLS |
|---|---|---|
| `ie_hadiths` | `collection_key`, `hadith_number`, `book_number integer`, `chapter_number integer`, `chapter_title text`, `grading jsonb`, `source_refs jsonb`, `metadata jsonb`, `source_import_id uuid` | enabled |
| `ie_hadith_collections` | `collection_key`, `metadata jsonb`, `source_import_id uuid` | enabled |
| `ie_hadith_books` | `collection_key`, `book_number`, `name`, `metadata jsonb`, `source_import_id` | enabled |
| `ie_source_imports` | `id`, `dataset_key`, `status`, record totals, `content_hash`, `source_manifest jsonb` | enabled |

Preflight confirmed 1,858 Malik rows; all 1,858 had object-shaped source refs, source-number matches, exact `ara-malik/eng-malik` edition labels and non-null source-import IDs. The new provenance keys were absent before the update. The Malik manifest was completed with 1,858 imported, zero skipped; its `content_hash` and `source_manifest.source_hash` were NULL.

## Pinned upstream evidence

The upstream repository is [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api/tree/df57907be35291c91ad6a6691180e22ca9920784), inspected at commit `df57907be35291c91ad6a6691180e22ca9920784`.

| Artifact | Pinned path | Git blob SHA |
|---|---|---|
| Edition catalogue | [`editions.json`](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions.json) | `99895d90a23d9b96e8cce0de1fc1b7510abc3165` |
| Section index | [`info.json`](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/info.json) | `df21b31d9f4ae74887f54913f5d4f23c6b34a6ae` |
| Arabic edition | [`editions/ara-malik.json`](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-malik.json) | `cbdd5570b9f1e526199ba751a76ce7a5841262e8` |
| English edition | [`editions/eng-malik.json`](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions/eng-malik.json) | `373cfbaab4448fdb1883f5a15ebc4aa441affd84` |
| Repository licence file | [`LICENSE`](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/LICENSE) | `fdddb29aa445bf3d6a5d843d6dd77e10a9f99657` |

The pinned `editions.json` identifies both `ara-malik` and `eng-malik` as editions with sections. It lists the author as **Unknown** and leaves the source field blank for both. The repository's `References.md` contains multiple upstream references, including a Malik/Salim al-Hilali archive link, but that repository-wide list does not prove that the exact `eng-malik` file is a particular translation edition. The `CONTRIBUTING.md` also gives a scraped English Malik text file as an example original. The repository-level Unlicense is recorded as provenance, not treated as proof that every underlying text/translation is cleared for MIFASK redistribution.

## Section mapping audit

The pinned `info.json` contains 62 section keys including section 0; 61 numbered sections have inclusive ranges. Their ranges cover 1,856 Hadith numbers. The ranges do not overlap.

Direct Supabase matching against the exact 61 pinned ranges returned:

| Check | Result |
|---|---:|
| Malik rows | 1,858 |
| Numeric Hadith numbers | 1,858 |
| Exactly one pinned section match | 1,856 |
| No section match | 2 |
| Overlapping section matches | 0 |
| Existing source-reference number matches | 1,858 |
| Existing edition-label matches | 1,858 |
| Existing composite source URL rows | 1,858 |

The two gaps are Hadith numbers **958** and **1090**. Their pinned individual Arabic and English files both contain an empty `text`, section 0, and a source-side grading array. Their individual blob SHAs are:

- 958: `a0715aa2e3c4bec5cd03fd7ac1477e982c5d8f3a`
- 1090: `d1de64f1df23e249d0f2561bbbd9500ea894748b`

No grade was copied from those files. No section title was inferred for either placeholder.

## Additive Supabase change

The exact committed SQL file is:

[`phase17-malik-section-provenance-addition-20261129.sql`](./phase17-malik-section-provenance-addition-20261129.sql)

The file was fetched back from GitHub main and executed directly against Supabase. Its guarded update only targets Malik rows with the expected source-import UUID, exact source-reference number, exact edition label, and either one section match or one of the two confirmed placeholder numbers. It adds a new JSONB key; it does not overwrite legacy provenance.

Execution result:

| Target | Rows enriched |
|---|---:|
| `ie_hadiths` | 1,858 |
| `ie_hadith_collections` | 1 |
| `ie_source_imports` | 1 |

### Direct post-write verification

| Postflight check | Result |
|---|---:|
| Hadith rows with new provenance | 1,858/1,858 |
| Rows mapped to pinned section | 1,856 |
| Explicit unsectioned placeholders | 2 |
| Original source number preserved | 1,858/1,858 |
| Original edition label preserved | 1,858/1,858 |
| Legacy composite source URL preserved | 1,858/1,858 |
| Collection metadata provenance present | Yes |
| Import manifest provenance present | Yes |
| `content_hash` | Still NULL |
| `source_manifest.source_hash` | Still NULL |
| `ie_hadith_books` rows | 0 |

The database fields intentionally remain unchanged:

- `book_number`: NULL on all 1,858.
- `chapter_number`: NULL on all 1,858.
- `chapter_title`: NULL on all 1,858.
- `grading`: empty on all 1,858.
- Arabic text gaps: 29.
- English text gaps: 40.
- Narrator gaps: 1,858.

The upstream source calls these **sections**. They have not been equated with the database's separate book/chapter fields, and the empty `ie_hadith_books` table has not been populated. A future reader enhancement can consume the new `source_refs.phase17_source_provenance.section` object without changing the canonical content fields.

## Supabase logs and advisors

The project reports `ACTIVE_HEALTHY` on PostgreSQL 17.11. All 20 public `ie_*` tables remain RLS-enabled.

The health advisor returned no lints. Current security findings: 30 anon-executable and 31 authenticated-executable SECURITY DEFINER functions, plus one RLS-enabled/no-policy reminder delivery table retained as default-deny. No grants or policies were changed.

Current performance advisor counts: 26 unindexed foreign keys, 18 auth/RLS initialization-plan warnings, 9 unused-index notices, and 18 multiple-permissive-policy warnings. No advisor remediation was applied in this run.

After the write, the unified log query showed only `edge_logs` as a source in the selected window; no `postgres_logs` rows were available. One unrelated article-list GET returned HTTP 200. This is not a comprehensive database error-log result. The direct SQL write result and postflight queries succeeded.

## Deployment and access boundary

At the run's deployment snapshot:

- Vercel production deployment `dpl_HKtmdcQRnK2gYP91gm7VQrmwBLP7` was directly verified READY on commit `c327acfe4a2857c6b942547c15bbc6655550cf32`.
- The main, team and main-branch aliases all resolved to that READY deployment.
- The follow-up guard commit `50ead6140b2881f43ee1f5e2fd6f084342522770` had a Git-integrated production deployment in BUILDING state; it was not claimed READY or aliased at that snapshot.
- Runtime error aggregation (24h) returned no clusters; production error/fatal logs (30m) returned no entries.
- Authenticated reader/CMS tests remain SSO-blocked. No bypass was attempted.

## Change boundary

This run made only an additive JSONB provenance update to the 1,858 Malik Hadith rows, one collection metadata record, and one import manifest. It made no content-text, narrator, grading, book/chapter, import-ID, hash, schema, DDL, RLS, policy, grant, credential, billing, or alias change. The historical Qur'an-import RLS restriction remains untouched. No Hadith text was newly imported and no rights clearance is claimed.
