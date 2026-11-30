# Phase 17 — Qur'an edition, transliteration and import provenance audit

**Run:** 2026-11-30 16:04 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository baseline:** `e166419e81d9eaf2847755a7c9fd2554fba87096`  
**Audit SQL:** `phase17-quran-edition-transliteration-and-import-provenance-audit-20261130-1604.sql`  
**SQL blob:** `4021e581bae95b25afb4dd17c30eed468b8eecec`

## Executive result

The canonical Qur'an dataset remains structurally complete: 114 surahs and 6,236 verses reconcile exactly. Arabic text and the nested English Saheeh translation are complete, with edition metadata present on every verse. Transliteration is still absent on all 6,236 verse rows. The source-import manifests reconcile to twelve completed QuranEnc batches and 6,236 imported records, but historical content hashes are absent.

A plausible transliteration source chain was identified: edition `ara-quran-la` in `fawazahmed0/quran-api` identifies Tanzil as its source; the pinned UmmahLibrary attribution at commit `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a` describes that edition as a verbatim Tanzil transliteration under CC-BY-3.0. Tanzil's own text licence requires verbatim copying, attribution, a link to tanzil.net and retention of its copyright notice. However, the exact transliteration payload could not be retrieved through the GitHub file connector in this run (the file lookup returned an empty body despite returning blob metadata). Therefore row-level mapping, completeness and content identity were not established. **No transliteration was imported or written.**

## Schema-first inspection

Verbose table inspection and the first committed SQL statement confirmed the actual columns and types for:
- `ie_quran_surahs`: `surah_number`, Arabic/transliteration/English names, `ayah_count`, `metadata`, `source_import_id`.
- `ie_quran_verses`: `surah_number`, `ayah_number`, `arabic`, `transliteration`, JSONB `translations`, JSONB `audio_urls`, JSONB `metadata`, `source_import_id`.
- `ie_source_imports`: dataset/version/status, record totals, `content_hash`, JSONB `source_manifest` and timestamps.

The English translation JSON shape is an object at `translations->'en'`; the text is `translations->'en'->>'text'`. The audit deliberately does not use the incorrect scalar path `translations->>'en'`.

## Direct Supabase findings

| Check | Result |
|---|---:|
| Surah rows | 114 |
| Sum of declared ayah counts | 6,236 |
| Missing Surah Arabic names | 0 |
| Missing Surah transliterations | 0 |
| Missing Surah English names | 0 |
| Empty Surah metadata objects | 0 |
| Verse rows | 6,236 |
| Arabic verse gaps | 0 |
| English nested text gaps | 0 |
| Unexpected English payload types | 0 |
| Missing English edition | 0 |
| Missing English version | 0 |
| Missing English publisher | 0 |
| Missing English source URL | 0 |
| Missing verse transliterations | 6,236 |
| Empty per-verse audio URL objects | 6,236 |
| Missing verse import IDs | 0 |
| Surah/ayah count mismatches | 0 |
| Non-1 ayah starts | 0 |
| Max-ayah mismatches | 0 |
| Duplicate ayah-number groups within Surah | 0 |
| Actual verse total | 6,236 |

### QuranEnc English Saheeh import reconciliation

- Dataset key: `quran-english-saheeh`
- Version: `1.1.2`
- Publisher in manifest: English Translation — Noor International Center
- Completed batches: 12
- Completed records imported: 6,236
- Skipped records: 0
- Failed initial attempt: 1 manifest, 0 records imported
- Content hashes: NULL on all 13 manifests (12 successful + 1 failed)
- Verse rows with a missing/dangling/wrong-dataset/non-completed import link: 0

The twelve completed batch ranges are 1–10, 11–20, 21–30, 31–40, 41–50, 51–60, 61–70, 71–80, 81–90, 91–100, 101–110 and 111–114.

The original failed attempt records the historical PostgreSQL 42501 RLS rejection on `ie_quran_surahs`; it imported zero rows. The later successful batches remain the current provenance. The historical RLS issue is not changed or weakened.

### Existing English translation terms

The database manifests record the instruction to republish unchanged, retain publisher/source/version/transcript information and update to the latest version. QuranEnc's official terms page adds these conditions:
1. Do not modify, add to or delete from the translation.
2. Name both publisher and QuranEnc.
3. State the translation version.
4. Retain transcript/version information in the document.
5. Notify QuranEnc about translation notes.
6. Update to the latest source version.
7. Do not place inappropriate advertising alongside the translation.

The separate supplication manifest currently uses the browse page as `license_terms_url`; the provider's dedicated terms page is `https://quranenc.com/sn/home/about/terms-of-use`. This is recorded as a metadata precision issue only. No historical manifest was edited.

## Transliteration source and licensing assessment

### Candidate source chain

- Edition catalogue: `fawazahmed0/quran-api`, API tag `1`, `editions/ara-quran-la.json`.
- Edition metadata: name `ara-quran-la`, author `Quran Transliteration`, language `Arabic`, direction `ltr`, source `http://tanzil.net`.
- Edition manifest blob: `4024ab3e68a6071c9d15fddc24289c706b62e2e9`.
- The quran-api repository LICENSE is Unlicense for the repository/software; it is not treated as independent licensing evidence for third-party transliteration data.
- UmmahLibrary data attribution at pinned commit `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a` (file blob `cff4b33253ad320f06e59a079273bb7b907d5dc7`) states that `ara-quran-la` is a verbatim Latin transliteration sourced from Tanzil under CC-BY-3.0, and is fetched at runtime rather than bundled in that project.
- Tanzil's official text licence requires verbatim copies only, prohibits changing the text, requires source attribution and a link to tanzil.net, and requires the copyright notice to accompany copies.

### Important distinction

The UmmahLibrary repo-wide attribution separately describes Quran.com API v4's macron transliteration as deriving from the Quranic Arabic Corpus and not having a clean bundleable source; it remains runtime-only in that project. That is a different source path from the `ara-quran-la` Tanzil edition and must not be conflated with it.

### Import decision

**Not imported.** Although the attribution chain is promising, the exact `ara-quran-la.json` payload could not be retrieved by the GitHub connector in this run (empty content body). Consequently the following remain unverified:
- exact row count and coordinate coverage;
- exact Surah/Ayah alignment to MIFASK's 6,236 keys;
- whether all text is verbatim to the claimed Tanzil transliteration;
- exact required copyright notice to carry with the imported copy;
- whether the edition has changed since the inspected API tag.

The next safe step is to obtain the exact dataset bytes and pin the commit/blob before a read-only 6,236-key comparison. No transliteration values, hashes or edition records were fabricated.

## Audio metadata

All 6,236 `audio_urls` values are empty JSON objects. This means no per-verse audio URL is persisted in that column; it does not by itself prove the reader cannot stream audio. No audio URL or audio file was added.

## Article revision snapshot status

The live `ie_article_revisions` table has 35 historical rows. Zero currently contain `source_links_snapshot_version` or a `source_links` array. The source-aware revision code is deployed, but no authenticated CMS edit was performed in this run because SSO remains blocked. Historical snapshots were not rewritten and no synthetic test revision was inserted.

## RLS and change boundary

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- SQL statements in this audit: 8/8 executed successfully.
- Database writes: 0.
- Content/import/metadata/hash changes: 0.
- DDL, policies, grants, permissions or security-function changes: 0.
- Credentials, billing and manual deployment/alias changes: 0.

The historical Qur'an-import RLS restriction remains untouched.

## Vercel production at audit time

- Current deployment: `dpl_8sw7ifCD3JuJeC72H15jZBSCwnwW`.
- Exact Git SHA: `e166419e81d9eaf2847755a7c9fd2554fba87096`.
- State: READY; target: production; source: Git; aliasError: null.
- All three official aliases are present on the deployment: main application, team alias and main-branch alias.
- Project SSO protection is enabled; no bypass was used.
- Runtime error aggregation (24h): no clusters.
- Production error/fatal logs (sampled 30m): no entries.

These are scoped observations, not proof of zero defects. The new audit/report/status commits will trigger normal Git-integrated deployments; no manual promotion or quota bypass.

## Evidence links

- QuranEnc official terms: https://quranenc.com/sn/home/about/terms-of-use
- QuranEnc English Saheeh edition: https://quranenc.com/en/browse/english_saheeh/
- Tanzil official text licence: https://tanzil.net/docs/Text_License
- Tanzil updates: https://tanzil.net/updates/
- quran-api edition catalogue: https://github.com/fawazahmed0/quran-api/blob/1/editions.json
- UmmahLibrary pinned data attribution: https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md
- UmmahLibrary pinned repo attribution: https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/ATTRIBUTION.md

## Next priorities

1. Obtain the exact `ara-quran-la` dataset bytes from a pinned, reproducible source and compare all 6,236 coordinates before considering import.
2. Preserve the Tanzil CC-BY-3.0 notice and verbatim-only condition if the candidate is validated.
3. Keep the separate Quran.com API transliteration source path distinct; do not bundle it based on the `ara-quran-la` attribution.
4. Confirm QuranEnc's current version and terms before any translation update; do not alter the existing Saheeh text.
5. Keep authenticated CMS source-snapshot verification blocked until approved SSO access is available.
