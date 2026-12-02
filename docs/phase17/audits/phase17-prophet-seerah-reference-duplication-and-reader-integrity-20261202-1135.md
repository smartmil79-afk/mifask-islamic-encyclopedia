# Phase 17 — Prophet and Seerah reference duplication and reader integrity audit

**Run:** 2 December 2026, 11:35 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`

## Outcome

A fresh schema-aware audit of all Prophet Qur'an reference arrays and Seerah source-reference arrays found no broken canonical Qur'an coordinates or local reader paths. It did find a substantial number of repeated Prophet reference payloads and metadata variants. The raw arrays were deliberately preserved: some repetitions are byte-identical payloads, while 16 coordinate groups contain metadata variants that must not be collapsed without editorial/provenance review.

## Prophet reference inventory

- Prophet records: 25.
- Raw `quran_references` objects: 171.
- Distinct Prophet/Surah/Ayah groups: 89.
- Repeated coordinate groups: 70.
- Repeated-coordinate excess objects: 82.
- Coordinate groups whose entries are all exact duplicate payloads: 54.
- Coordinate groups containing metadata variants: 16.
- Exact duplicate payload groups across Prophet arrays: 66, with 66 excess copies.
- Entries without `entry_type`: 25 (the original selected index entries).
- Explicit `reference_index_only` supplemental entries: 146.
- Supplemental references marked `pending_review`: 146.
- Draft reference labels: 69; blank labels: 0.

The 66 duplicate payload groups and 54 all-identical coordinate groups are different measures: some coordinate groups contain both a repeated payload and a distinct metadata variant. No raw reference object was deleted or rewritten.

## Qur'an coordinate and navigation checks

All 171 reference objects were checked against `ie_quran_verses` using the live schema's `surah_number` and `ayah_number` columns.

- Malformed coordinates: 0.
- Unresolved canonical Qur'an verses: 0.
- Label mismatches against the stored Surah/Ayah coordinates: 0.
- Quran.com URL mismatches: 0.
- Local `/quran?surah=…&ayah=…` path mismatches: 0.

These are structural and navigation checks only. They do not establish that every verse is a scholarly-complete or exclusive reference for the associated Prophet.

## Prophet editorial state

- Records: 25.
- Non-empty stories: 25.
- Non-empty lesson arrays: 25.
- Records marked `not_scholarly_verified`: 25.

The 146 supplemental references remain review-only. The 25 original selected references have no `entry_type` property; the audit does not reinterpret them as independently verified. No narrative, verse, citation or scholarly status was changed.

## Seerah source-reference and provenance audit

The live Seerah table contains:

- Events: 9.
- Non-empty descriptions: 9.
- Events marked `needs_editorial_review`: 9.
- Events marked `not_scholarly_verified`: 9.
- Source-reference objects: 14.
- Qur'an references: 11.
- Tafsir references: 3.
- References without a `kind`: 0.
- Qur'an references unresolved against local verses: 0.
- Qur'an local reader path mismatches: 0.
- Qur'an URL mismatches: 0.
- Events without historical `source_import_id`: 6.

The six missing source-import links remain unresolved. No unrelated import IDs were attached and no event chronology was inferred.

## Schema-first execution

The live schema was inspected before the audit. `ie_prophets.quran_references`, `ie_prophets.metadata`, `ie_seerah_events.source_refs` and `ie_seerah_events.metadata` are JSONB; the reference fields are arrays of objects. Qur'an coordinates resolve against `ie_quran_verses.surah_number` and `ayah_number`.

The first exploratory combined query incorrectly assumed a `collection` column on `ie_hadiths`. Schema introspection showed the actual column is `collection_key`; the Prophet/Seerah audit was then executed with the inspected JSON shapes and exact columns. No write was performed by either query.

All statements in the committed SQL file are read-only. The final audit SELECT and separate RLS posture SELECT were executed against live Supabase after the SQL file was fetched back from GitHub.

## Security and production

- Public `ie_*` tables with RLS enabled: 20/20.
- RLS-disabled `ie_*` tables: 0.
- No DDL, grants, policy, Auth, or RLS changes.
- No database content writes or imports.
- Historical Qur'an-import RLS restriction remains unchanged.

The current production hostname independently resolves to deployment `dpl_7KxA5c8WGXefpUjNDfuqpj9UxCYv`, exact Git SHA `8995d42eef727cc239fc86da4c95f1bc88df23c7`, state `READY`, target `production`, `aliasError=null`. Its deployment alias inventory lists all three official aliases: main application, team alias and main-branch alias.

Correct-project 24-hour runtime-error aggregation returned no clusters. Deployment-scoped 30-minute production error/fatal logs returned no entries. These are bounded observations, not a guarantee of zero defects. The Supabase unified-log schema probe and a first level-field aggregate did not succeed, so this report makes no claim that the Supabase log stream was error-free.

## Change boundary and next work

This run is a read-only content-integrity audit. It did not deduplicate, reorder, delete, or modify Prophet/Seerah references. It did not modify scripture, Hadith, stories, lessons, dates, source IDs, or editorial states.

Next:
1. Preserve the 16 metadata-variant coordinate groups until an editor can inspect the provenance.
2. Keep the 146 supplemental Prophet references pending review.
3. Recover authentic source-import evidence for the six unlinked Seerah events.
4. Keep the nine Seerah descriptions and 25 Prophet narratives unverified until qualified review.
5. Continue Qur'an transliteration licensing and Hadith text/metadata provenance work.
6. Complete authenticated reader regression only through approved SSO; do not bypass the existing SSO block.

No religious text, scholarly claim, citation, licence clearance, source hash, or verification was fabricated. No credential, billing change, manual deployment, alias reassignment, or quota workaround was used.
