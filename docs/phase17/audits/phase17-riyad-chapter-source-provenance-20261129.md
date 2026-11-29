# Phase 17 — Riyad as-Salihin chapter-level provenance reconciliation

**Run:** 29 November 2026, 08:07 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pinned upstream:** `AhmedBaset/hadith-json` at `70b83d6d21995bb32f8d7271cd75501be5a922a`

## Result

The Riyad as-Salihin import contains 1,896 records. Its original `source_refs.chapter_id` was absent on 679 records even though the canonical `chapter_number` was already 0 for those rows. The pinned upstream `introduction.json` explicitly defines chapter ID 0 and contains 679 records. The remaining 1,217 rows already carry chapter IDs 1–19.

All 20 pinned upstream chapter files were fetched and parsed. For every file, the actual Hadith array count matched `metadata.length`, the top-level chapter ID matched the file ID (including introduction ID 0), the book ID was 13, and every item carried the same chapter ID. Their combined record count is exactly 1,896.

## Pinned chapter-file inventory

The database global-number ranges below were independently checked against the Supabase group counts. Source-local IDs in each individual file run from 1 to the record count.

| Chapter ID | File | Records | Database number range | Git blob SHA |
|---:|---|---:|---:|---|
| 0 | `introduction.json` | 679 | 1218–1896 | `c8177f646a0099104680bd9fefb8410eb13cbe7b` |
| 1 | `1.json` | 47 | 1–47 | `166ba2e546fa21bce11fd8656095bcedd177c4d6` |
| 2 | `2.json` | 51 | 48–98 | `9e21b9055caa6de6e89e771c61345dc3ae8ebcd1` |
| 3 | `3.json` | 35 | 99–133 | `3bef635996fd49b51de38d5fd5f24343bb570ba3` |
| 4 | `4.json` | 31 | 134–164 | `6723ec25743c8759854cc29405fcd8c21b465971` |
| 5 | `5.json` | 50 | 165–214 | `77ff84e965f8e593de5f431f90ab9daedef716e2` |
| 6 | `6.json` | 62 | 215–276 | `6a83fa1bb2c3bafcb80ef4e1b925f6245f206960` |
| 7 | `7.json` | 35 | 277–311 | `79ccb76f32583a859c8db029ba055c29a402e44f` |
| 8 | `8.json` | 277 | 312–588 | `d20cd79ecc43f41fc719f6372b8865d4752f3512` |
| 9 | `9.json` | 3 | 589–591 | `767265964fd4903d94d48fe69510a9e93e8c053d` |
| 10 | `10.json` | 14 | 592–605 | `896386a2513183e84aa4bf7ba066ccc304704657` |
| 11 | `11.json` | 91 | 606–696 | `fe54100c685b5ddba4a430980b4e50593dcb6522` |
| 12 | `12.json` | 17 | 697–713 | `e49775b20ac71a1ad43ed10570e60e1d1f833b95` |
| 13 | `13.json` | 4 | 714–717 | `ec1e24f02c94b549d0fc33bf979677cafc96c8a4` |
| 14 | `14.json` | 11 | 718–728 | `704486c1fcb1c9f394f8fd6636dd4441269d7ebb` |
| 15 | `15.json` | 57 | 729–785 | `23c6f514f9a7e22f7a977294fd78cce815f45db5` |
| 16 | `16.json` | 46 | 786–831 | `60f40f87e1c298a80eea522ecd4866a36dc0c135` |
| 17 | `17.json` | 297 | 832–1128 | `fcf8766fb54f9e06d2fb220d00ed5421a11a7726` |
| 18 | `18.json` | 61 | 1129–1189 | `2e6c132e40828fce854aca1906f4a6c3502fd5f8` |
| 19 | `19.json` | 28 | 1190–1217 | `e1bbf3fad7f6e1fe33f825fccae2e5c10ef619ac` |

## Introduction chapter 0 comparison

The 679 records in the upstream introduction file map to database Hadith numbers 1218–1896 (source-local `idInBook` 1–679). A direct field-by-field comparison found:

- Arabic exact: 679/679.
- Narrator exact: 679/679.
- English exact without normalization: 677/679.
- The remaining two English differences (Hadith 1429 and 1574) are trailing whitespace only.
- English exact after trimming trailing whitespace: 679/679.

No English text was edited. The comparison evidence was stored as metadata.

## Database preflight

Before the write, direct Supabase queries returned:

| Precondition | Count |
|---|---:|
| Riyad records | 1,896 |
| Dataset identifier matches | 1,896 |
| Pinned edition identifier matches | 1,896 |
| Source number equals database Hadith number | 1,896 |
| Original source-import links | 1,896 |
| Chapter IDs 1–19 | 1,217 |
| Chapter-0 candidates | 679 |
| Existing Phase 17 chapter-file references | 0 |
| Chapter number/source chapter ID mismatches after treating missing ID as 0 | 0 |

The `ie_hadiths`, `ie_hadith_collections` and `ie_source_imports` schemas were inspected before execution. Relevant source, metadata and manifest columns are JSONB; `source_import_id` is a UUID foreign key. All three tables had RLS enabled (policy counts 2, 2 and 1 respectively).

## Additive database update and postflight

The exact SQL was committed, fetched back from GitHub and its guarded DO block executed against Supabase. The block has strict row-count, source-edition, source-number, import-link, chapter-range, group-count and partial-update guards.

Writes performed:

- `ie_hadiths.source_refs`: 1,896 rows received a `phase17_chapter_source` object containing the pinned chapter file URL, Git blob SHA, source commit, chapter ID, file size and record/range metadata. The 679 missing `chapter_id` values were set to the source-confirmed integer 0.
- `ie_hadith_collections.metadata`: one Riyad collection row received the 20-file chapter index, rights review and introduction comparison evidence.
- `ie_source_imports.source_manifest`: the original Riyad import manifest received the same chapter index and review evidence.

Postflight direct Supabase results:

| Check | Result |
|---|---:|
| Total Riyad records | 1,896 |
| Records with pinned chapter-file provenance | 1,896 |
| Chapter ID 0 / introduction | 679 |
| Chapter IDs 1–19 | 1,217 |
| Missing chapter IDs | 0 |
| Source-number matches | 1,896 |
| Original import links preserved | 1,896 |
| Chapter-number/source-ID mismatches | 0 |
| Missing per-record Git blob references | 0 |
| Collection chapter index files | 20 |
| Manifest chapter index files | 20 |

The collection and manifest both record `redistribution_rights_status=unresolved`. The historical `content_hash` and `source_manifest.source_hash` remain NULL.

## Text, metadata and rights boundary

No Arabic text, English translation, narrator, grading, book number, chapter number or chapter title was modified. No new Hadith text, grading, book catalogue record, import ID or historical hash was created.

Postflight content baseline remains:

| Field | Gaps |
|---|---:|
| Arabic | 0 |
| English | 0 |
| Narrator | 11 |
| Book number | 1,896 |
| Chapter number | 0 |
| Chapter title | 0 |
| Empty grading objects | 1,896 |

The pinned repository's recursive tree contains no LICENSE, LICENCE, COPYING or NOTICE path, and its root LICENSE lookup returned 404. Its README describes the dataset as scraped from Sunnah.com. The repository snapshot therefore does not establish redistribution rights for the underlying text or English translation. Rights remain unresolved; no text was imported or newly displayed.

## Security and logs

The three target tables remain RLS-enabled; no policy, grant, DDL or RLS setting changed. The historical Qur'an-import RLS restriction was not touched.

Supabase advisors at 07:12 UTC reported:
- Security: 30 anon-executable and 31 authenticated-executable SECURITY DEFINER findings; one RLS-enabled/no-policy reminder delivery table (default-deny); leaked-password protection disabled.
- Performance: 26 unindexed foreign keys; 18 RLS initialization-plan warnings; 9 unused indexes; 18 multiple-permissive-policy warnings.
- Health lints: 0.

After the write, the selected PostgreSQL unified-log query window (from 07:12 UTC to query time) returned no PostgreSQL log rows. An initial log query used a prohibited wildcard, and a second referenced a non-existent `log_level` field; both were read-only query errors. The corrected explicit-column query returned an empty result. This is a scoped log observation, not a claim that all database logs are error-free.

## Production evidence at run start

The latest pre-run production deployment was `dpl_3qv1Xh77dEQuWpLwfDfvpepckf9Q`, directly listed as READY/production on exact Git SHA `e5d757b5458906cdb219c3dbc43afed8158998ed`. The three official aliases (main, team, main-branch) independently resolved to that deployment. Runtime error aggregation (24h) returned no clusters; production error/fatal logs (30m) returned no entries. The new documentation commits still require exact-SHA deployment verification after Git integration.

## Limits and next steps

- Do not treat the 20 source chapter IDs as MIFASK book numbering.
- Resolve underlying Arabic/English edition identity and redistribution rights before any further Hadith text use.
- Keep the 11 missing narrator values and all 1,896 empty grading objects unresolved until exact, rights-cleared, edition-matched evidence exists.
- No authenticated reader/CMS browser tests were attempted because approved SSO access remains unavailable; no bypass was attempted.
- No manual deployment, alias reassignment, billing change, credential use or quota workaround was performed.
