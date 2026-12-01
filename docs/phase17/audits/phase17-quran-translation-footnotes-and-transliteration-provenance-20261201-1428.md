# Phase 17 Qur'an translation JSON shape, footnotes and transliteration provenance audit

**Execution:** 2026-12-01 14:28 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (ACTIVE_HEALTHY)  
**Repository pre-run main:** `e881710410ba003dc4057341301fa4c99f77e5c3`

## Scope and method

Inspected the live `information_schema.columns` definitions and the current reader before querying content. Confirmed `ie_quran_verses.translations` is JSONB, `transliteration` is nullable text, `source_import_id` is a nullable UUID, and `ie_source_imports.source_manifest` is JSONB. The English translation is an object at `translations->'en'`; its `text`, `edition`, `version`, `publisher`, `source_url`, and `footnotes` members are text fields.

The audit SQL is read-only and contains eight SELECT statements. The exact SQL blob was fetched back from GitHub and compared before each statement was executed individually against Supabase.

## Direct Supabase results

### Qur'an verse and translation coverage

| Check | Result |
|---|---:|
| Canonical verse rows | 6,236 |
| Arabic text gaps | 0 |
| English JSON object-shape gaps | 0 |
| English translation text gaps | 0 |
| Edition gaps | 0 |
| Version gaps | 0 |
| Publisher gaps | 0 |
| Source URL gaps | 0 |
| Database transliteration gaps | 6,236 |
| Footnotes keys present | 6,236 |
| Footnotes string-shape gaps | 0 |
| Verses with non-empty footnotes | 1,613 |
| Verses with empty footnotes | 4,623 |

All 6,236 English translation objects use one consistent edition, version, publisher and source URL:
- Edition: `english_saheeh`
- Version: `1.1.2`
- Publisher: `English Translation - Noor International Center`
- Source: `https://quranenc.com`

### Important JSON-shape correction

A preliminary exploratory count tested whether `footnotes` was an array. That expectation was wrong. Direct type aggregation and sample rows confirm `translations->'en'->'footnotes'` is a JSON string for all 6,236 verses, with 1,613 non-empty strings. This is not a missing-data defect.

The current reader type declares `footnotes?: string` and reads `footnotes:v.translations?.en?.footnotes||''`. The corrected audit uses `translations->'en'->>'footnotes'`; it does not use the incorrect array expectation.

### Surah reconciliation

| Check | Result |
|---|---:|
| Surahs | 114 |
| Sum of declared ayah counts | 6,236 |
| Verse rows | 6,236 |
| Invalid declared ayah counts | 0 |
| Arabic Surah-name gaps | 0 |
| Transliteration-name gaps | 0 |
| English-name gaps | 0 |
| Revelation-type gaps | 0 |
| Per-Surah count mismatches | 0 |

### Import provenance

For `dataset_key='quran-english-saheeh'`:
- Manifest rows: 13.
- Completed batches: 12.
- Failed zero-row initial attempt: 1.
- Completed records total/imported/skipped: 6,236 / 6,236 / 0.
- All 6,236 verse rows link to a valid import record.
- All 114 Surah rows link to a valid import record.
- Missing content hashes: 13.
- Missing manifest source hashes: 13.
- Dangling import links: 0.

No historical hash was generated or inferred. The original import files remain unavailable in this evidence set.

### RLS

The live catalog query returned 20 public `ie_*` tables, all 20 with RLS enabled and zero disabled. No policy or permission was changed. The historical Qur'an-import RLS restriction remains untouched.

## Reader and transliteration provenance

The current reader:
- Reads English text and footnotes from the nested `translations.en` object.
- Checks local Surah completeness before accepting the local dataset.
- Loads transliteration at runtime from a separate pinned manifest.
- Verifies each fetched Surah file against its Git blob SHA-1 before using it.

The current `lib/data/quran-transliteration-manifest.json` has 114 ordered Surah entries, a total ayah count of 6,236, and 40-hex-character per-Surah blob pins. The application smoke test already checks these inventory properties.

### Licensing evidence remains unresolved

The pinned UmmahLibrary attribution file at commit `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`, blob `cff4b33253ad320f06e59a079273bb7b907d5dc7`, identifies `ara-quran-la` as verbatim Tanzil transliteration under CC-BY-3.0 and supplies a 2007–2024 notice.

The official Tanzil Text License page, retrieved 2026-12-01, currently displays a 2007–2021 notice, CC-BY-3.0, verbatim-copy permission, a no-modification condition, source attribution and a link to Tanzil. It describes “Tanzil Quran text” but does not explicitly identify the `ara-quran-la` transliteration edition. Therefore the source-attribution claim and notice-year discrepancy remain documented, not treated as direct transliteration-specific clearance.

Sources:
- [Official Tanzil Text License](https://tanzil.net/docs/Text_License)
- [Pinned UmmahLibrary attribution file](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md)
- [Pinned transliteration manifest in MIFASK](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/lib/data/quran-transliteration-manifest.json)
- [Quran API edition catalogue](https://github.com/fawazahmed0/quran-api/blob/1/editions.json)

No transliteration was imported into Supabase, no notice was changed, and no rights clearance was inferred.

## Safe regression improvement

Added two source-level route-smoke assertions:
1. The reader retains `footnotes?:string`.
2. Nested footnotes continue to be read from `translations.en.footnotes`.

The existing package `prebuild` runs `scripts/route-smoke.mjs`, so Git-integrated Vercel builds will exercise these assertions. This is source/build regression coverage, not an authenticated browser test. Authenticated reader tests remain SSO-blocked and were not bypassed.

## Supabase advisor snapshot

Current warning findings include:
- 30 anonymous-executable SECURITY DEFINER functions.
- 31 authenticated-executable SECURITY DEFINER functions.
- Leaked-password protection disabled.
- 18 RLS initialization-plan warnings.
- 18 multiple-permissive-policy warnings.

No security remediation, DDL, grant, RLS or policy change was performed.

## Production at run start

Direct Vercel deployment lookup confirmed:
- Deployment: `dpl_HzQLPSS3ayw6Nz4JJNkBfkE4n7kJ`
- Exact Git SHA: `e881710410ba003dc4057341301fa4c99f77e5c3`
- State: READY
- Target: production
- Alias error: none.

Independent lookups of the main, team and main-branch aliases all resolved to that deployment. Runtime error aggregation for 24 hours returned no clusters; sampled production error/fatal logs for 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary

Supabase writes=0; imports=0; DDL=0; RLS/grants/policies changed=0; credentials/billing/aliases changed=0. Only the read-only audit, its evidence report, route-smoke assertions and Phase 17 status documentation are changed. No scripture, translation, footnote, citation, scholarly verification, source hash or licence clearance was fabricated.
