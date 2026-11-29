# Phase 17 — supplication and Islamic-source provenance audit

**Run:** 2026-11-29 18:06 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Pre-run GitHub main:** `5b2668ba4703e462990a125e88728988522ca019`

## Executive result

This run performed a schema-first, read-only audit of Qur'anic supplications, the Names of Allah, Adhkar and the 18-row source-import ledger. Seven SQL statements were committed, fetched back byte-for-byte, and executed directly against Supabase. All seven returned successfully.

No content, import manifest, source link, hash, revision, schema, permission or RLS value was changed.

## Schema and JSON-shape verification

Verbose table inventory and `information_schema.columns` were inspected before writing the audit. Relevant columns are:

- `ie_duas.translations` and `ie_duas.metadata`: JSONB; `source_import_id`: nullable UUID.
- `ie_names_of_allah.meanings` and `metadata`: JSONB; `source_import_id`: nullable UUID.
- `ie_adhkar.translations`, `source_refs` and `metadata`: JSONB; `source_import_id`: nullable UUID.
- `ie_source_imports.source_manifest`: JSONB; `content_hash`: nullable text.

Fresh row inspection establishes two important shapes:

1. `ie_duas.translations->'en'` is a JSON object with `text`, `edition`, `version`, `footnotes`, `publisher` and `source_url`. The correct English-text check is `translations->'en'->>'text'`, not `translations->>'en'`.
2. `ie_duas.metadata->'quran_reference'` is a JSON object containing numeric `surah` and `ayah` members. A previous status note described this as a JSON-encoded string; that description was incorrect and is superseded by this direct schema/data check.

## Qur'anic supplications

Direct Supabase results:

| Check | Result |
|---|---:|
| Total Dua records | 40 |
| Nested English text present | 40/40 |
| Transliteration present | 0/40 |
| QuranEnc import-linked records | 34 |
| QuranEnc dataset-key matches | 34/34 |
| Import version 1.1.2 matches | 34/34 |
| Completed 34-row manifest matches | 34/34 |
| Nested edition metadata present | 34/34 |
| Nested version metadata present | 34/34 |
| Nested publisher metadata present | 34/34 |
| Nested source URL metadata present | 34/34 |

The six unlinked records are local Qur'an-reference entries:

- `quran-17-24`
- `quran-26-83`
- `quran-26-84`
- `quran-26-85`
- `quran-27-19`
- `quran-3-38`

All six have object-shaped `metadata.quran_reference` values. All six coordinates match a canonical row in `ie_quran_verses`, and all six `source_reference` labels match their stored Surah/Ayah coordinates. Unresolved coordinates: 0. No historical import IDs were inferred.

The 34 imported records use QuranEnc English Saheeh v1.1.2. No transliteration was imported because the verified import edition is English Saheeh, not a transliteration edition.

## Names of Allah — source attribution gap

| Check | Result |
|---|---:|
| Records | 99 |
| Transliteration present | 99/99 |
| Non-empty meanings JSON | 99/99 |
| Distinct Arabic values | 99 |
| Distinct transliteration values | 99 |
| Explanation text present | 0/99 |
| Source-import links | 0/99 |
| Source claim present | 99/99 |
| Source URL present | 0/99 |

All 99 records carry the same source claim: “UmmahLibrary dataset; attribution points to my-prayers/muslim-data (Apache-2.0)”. GitHub repository search for `my-prayers muslim-data` returned no repositories, and fetching `my-prayers/muslim-data/README.md` returned HTTP 404. This does not prove that the repository never existed or is unavailable privately; it means the claimed public source and Apache-2.0 licence could not be independently verified in this run.

No replacement source was guessed, no import manifest was created, and no meanings or explanations were edited. The 99 existing meanings are coverage only, not individual scholarly verification.

## Adhkar — content coverage versus rights/provenance

| Check | Result |
|---|---:|
| Records | 34 |
| `source_refs` JSON type | array |
| Non-empty source_refs | 34/34 |
| Transliteration present | 34/34 |
| English text present | 34/34 |
| Distinct source orders | 34 |
| Source-import links | 0/34 |
| Explicit licence fields | 0 |
| Licence URL fields | 0 |
| Source URL fields in row metadata | 0 |

The pinned upstream repository is `Seen-Arabic/Morning-And-Evening-Adhkar-DB`, revision `39d422fb3e3a6608b47a8f4e1040543220bfd215`. Its root LICENSE is MIT (blob `c8358b2fa3a3df40e88bbcf244f5ac11ccc184dc`). Its README (blob `516e01ada73507805da940dc10023e70c11f6b83`) separately attributes English translation and transliteration to Hisn Muslim and Sunnah.com, and identifies underlying books and authors.

The repository-level MIT licence is not treated as proof that the underlying book text, translations or Hadith materials are independently cleared for MIFASK redistribution. The 34 records were not re-imported, re-linked to a guessed manifest, or modified.

## Source-import ledger

Direct aggregate result:

| Check | Result |
|---|---:|
| Import manifests | 18 |
| `content_hash` present | 0/18 |
| `source_manifest.source_hash` present | 0/18 |
| Explicit licence field present | 0/18 |
| Explicit licence URL present | 0/18 |

Original historical import artifacts remain unavailable in the current evidence set. No historical checksums were fabricated.

## RLS and Supabase advisors

Direct catalog query: 20 public `ie_*` tables; RLS enabled 20/20; disabled 0.

Fresh Supabase security advisor findings include 30 anonymous-executable SECURITY DEFINER function warnings and one RLS-enabled/no-policy finding for `ie_reminder_delivery_logs`. That table remains default-deny. The performance advisor reports 26 unindexed foreign keys, including content-table source-import foreign keys. No grants, policies, indexes, DDL or RLS settings were changed.

## Vercel production verification

Project `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`, team `team_3XjjDHHVl6aENUEflRIXXWzd`.

- Deployment `dpl_Gckzo5xXVFPetGaafbWZwBdLy2NJ`: `READY`, target `production`.
- Exact Git SHA: `5b2668ba4703e462990a125e88728988522ca019`.
- Direct deployment lookup and exact-SHA deployment listing agree.
- The deployment alias list includes all three official application, team and main-branch aliases.
- Runtime error aggregation over 24 hours returned no clusters.
- Production error/fatal runtime logs over the selected 30-minute window returned no entries.

The main alias metadata still contains an expired shareable-link protection-bypass entry. Its expiry was `2026-11-29T14:22:22Z`, already past at the time of this audit. It was not used, extended or modified.

These are scoped observations, not proof of zero application defects.

## SQL artifact and execution evidence

SQL file: `docs/phase17/audits/phase17-supplication-and-islamic-source-provenance-audit-20261129-1806.sql`

- Initial SQL commit: `46742309620ee150d09f8389815129a3ff0afa33`.
- Corrected SQL commit: `851c37ac44f8d416597633fdf71eae7a75a44897`.
- Final SQL blob: `a397e8face3565fbb1112a99ad5e7cad648572f0`.
- The final file was fetched back byte-for-byte and all seven SELECT statements were executed individually against Supabase.
- The first draft's Dua English-text predicate used `translations->>'en'`, which only serializes the nested JSON object and is not a valid text-coverage test. It was corrected to `translations->'en'->>'text'` before the final fetch-back execution. Final nested text coverage is 34/34 imported rows.
- No write statements were included.

## Change boundary

No database writes, imports, source links, content edits, hashes, revision snapshots, schema changes, grants, RLS policies, credentials, billing changes, deployment settings or aliases were changed. The historical Qur'an-import RLS restriction remains untouched. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Next priorities

1. Obtain verifiable public source and licence evidence for the 99 Names of Allah records.
2. Resolve the underlying text/translation rights for the Adhkar dataset before adding source-import provenance.
3. Find a rights-cleared transliteration source for the 40 Dua records and Qur'an corpus; do not fill these from an unverified API edition.
4. Recover original artifacts before adding historical source/content hashes.
5. Continue Prophet, Seerah, Companion and Hadith editorial/source verification.
6. Complete authenticated reader/CMS regression only when approved SSO access becomes available.
