# Phase 17 — Hadith cross-collection provenance and numbering audit

**Run:** 2026-11-30 07:16 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** Muwatta Malik and Riyad as-Salihin only

## Executive result

Seven read-only SQL statements were fetched back from the committed SQL file and executed directly against Supabase. All seven completed successfully. The audit confirms complete numeric numbering and row-level provenance integrity for both imported collections, and an exact match between all 1,896 Riyad rows and the 20 chapter entries in its pinned source manifest.

This is a structural/provenance audit, not a Hadith authenticity or scholarly grading review. No Hadith text, metadata, import records, hashes, rights flags, or database structures were changed.

## Schema-first inspection

Before writing the audit queries, `information_schema.columns` was inspected for `ie_hadith_collections`, `ie_hadith_books`, `ie_hadiths`, and `ie_source_imports`.

Relevant confirmed shapes:

- `ie_hadiths.hadith_number`: non-null text; numeric conversion was guarded by a digits-only predicate.
- `ie_hadiths.translations`, `source_refs`, `metadata`, and `grading`: non-null JSONB.
- Both collections store English text at `translations->>'en'`; `translations->'en'` is a JSON string. The root `translations` value is an object.
- `source_refs` is a JSON object containing the source number, dataset, edition, HTTPS URL and collection-specific Phase 17 provenance.
- `source_import_id` is a nullable UUID foreign key to `ie_source_imports(id)`.
- `ie_hadith_books` has `collection_key`, integer `book_number`, optional names, JSONB metadata and a nullable import UUID. No book records were added.

## Cross-collection results

| Check | Muwatta Malik | Riyad as-Salihin |
|---|---:|---:|
| Records | 1,858 | 1,896 |
| Numeric Hadith numbers | 1,858 | 1,896 |
| Distinct numbers | 1,858 | 1,896 |
| Number range | 1–1,858 | 1–1,896 |
| Duplicate number groups | 0 | 0 |
| Missing numbers in range | 0 | 0 |
| Source number mismatches | 0 | 0 |
| Dataset-label mismatches | 0 | 0 |
| Missing/non-HTTPS source URLs | 0 | 0 |
| Missing import links | 0 | 0 |
| Non-object source_refs | 0 | 0 |
| Root translation-shape/English-key gaps | 0 | 0 |
| Missing imported_at/imported_from/source_dataset | 0 | 0 |
| Empty grading JSON objects | 1,858 | 1,896 |

Both collections therefore have continuous numeric sequences, but empty grading objects must not be mistaken for verified grading.

## Riyad chapter-manifest reconciliation

Pinned upstream repository: [AhmedBaset/hadith-json at 70b83d6d21995bb32f8d7271cd75501be5a922a](https://github.com/AhmedBaset/hadith-json/tree/70b83d6d21995bb32f8d7271cd75501be5a922a).

The manifest contains 20 chapter source entries (chapter IDs 0–19). All 20 chapter counts matched the database exactly:

- Chapter 0 introduction: 679 rows, Hadith numbers 1218–1896.
- Chapters 1–19: 1,217 rows in total, Hadith numbers 1–1217.
- Total: 1,896 rows.

For every chapter, zero row-level provenance mismatches were found across the pinned Git blob SHA, file URL, file path, file size, declared record count, source-local ID bounds, database Hadith-number bounds and commit reference. The top-level chapter ID also matches the nested chapter-source metadata.

**Rights remain unresolved:** the pinned repository has no LICENSE/LICENCE/COPYING/NOTICE file, its README describes the dataset as scraped from Sunnah.com, and the import manifest explicitly records `redistribution_rights_status=unresolved` on all 1,896 rows. The pinned README is [here](https://github.com/AhmedBaset/hadith-json/blob/70b83d6d21995bb32f8d7271cd75501be5a922a/README.md). No redistribution permission is inferred from a pinned Git revision.

## Muwatta Malik section and text findings

Pinned upstream revision: `df57907be35291c91ad6a6691180e22ca9920784`. The upstream edition catalogue records the Arabic and English authors as `Unknown`; the repository's Unlicense is preserved as repository-level provenance only and does not independently establish underlying text or translation rights. See the [pinned editions catalogue](https://github.com/fawazahmed0/hadith-api/blob/df57907be35291c91ad6a6691180e22ca9920784/editions.json).

- 1,856 records map to 61 numbered sections.
- Two records, 958 and 1090, are unsectioned and have independently documented empty-text placeholder evidence in the pinned source.
- Zero sectioned records fall outside their stored first/last Hadith-number bounds.
- Arabic text gaps: 29.
- English text gaps: 40.
- All 29 Arabic gaps also have empty English text; there are 11 additional English-only gaps.
- The two unsectioned records are a subset of the 29 both-text-empty records; they are not the only blank records.
- No replacement text or alternative edition was imported.

The Malik import manifest has 1,858/1,858 imported, zero skipped, and null content/source hashes. Its row-level provenance notes the unresolved underlying rights scope. The manifest does not contain a formal top-level rights-review status.

## Supabase advisors and security boundary

- Health advisor: zero lints.
- Security advisor: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings; one RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`.
- Performance advisor: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy findings.
- The encyclopedia's 20 public `ie_*` tables remain RLS-enabled.

No policies, grants, functions, indexes, schemas or security settings were changed. The historical Qur'an-import RLS restriction remains untouched.

## Vercel production at audit time

Direct deployment lookup confirmed `dpl_4mCjKFFxgwN2hmLZSKb14dPv8beV` was `READY`, target `production`, on Git SHA `3869077e1ba6e31f3301af84ac1acf1070a8b7ac`. The deployment's alias inventory contains the main application, team alias and main-branch alias. Runtime error aggregation for 24 hours returned no clusters; production error/fatal logs for the sampled 30-minute window returned no entries. These are scoped observations, not a guarantee of zero defects.

The new audit/report/status commits trigger normal Git-integrated deployments. No manual deployment, alias reassignment or quota workaround was used.

## SQL and Git evidence

- Audit SQL: [phase17-hadith-cross-collection-provenance-and-numbering-audit-20261130-0716.sql](./phase17-hadith-cross-collection-provenance-and-numbering-audit-20261130-0716.sql)
- Final SQL blob after round-trip verification: `5875ed688c580b0c321550b7aa6a0dac8a4211c6`.
- The file contains seven SELECT statements; all seven were executed individually after fetching the committed file back and verifying exact content.
- Initial SQL-file commit: `d4db864d89a1c14fb64156dc081f36a9113183c6`.
- Final seven-statement SQL commit: `39bbfc2819cfa75b12110a9fcc6621dd4a3e4210`.

## Change boundary and next steps

Supabase writes: **0**. Content/import rows changed: **0**. Hashes/revisions changed: **0**. DDL/RLS/grants/policies changed: **0**. Credentials/billing/aliases changed: **0**. Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

Next:
1. Obtain rights-holder/translator clarification for both collections before redistribution.
2. Preserve the 29 Malik Arabic gaps and 40 English gaps as explicit source incompleteness; do not fill them from unlicensed alternatives.
3. Seek a rights-cleared edition and qualified narrator/grading metadata source.
4. Resolve the intended local `book_number` mapping only from an authoritative collection/book index.
5. Continue authenticated reader regression only when approved SSO access is available.
