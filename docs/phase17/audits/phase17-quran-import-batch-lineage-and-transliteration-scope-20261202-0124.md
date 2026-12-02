# Phase 17 evidence — Qur'an import batch lineage and transliteration scope

**Run:** 2026-12-02 01:24 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `80c2b346be32154e41695dd5852037f58fb4040d`  
**Pre-run PHASE17_STATUS.md blob:** `a30e8ae3ded7495fd6ad24c37b3a291e1efe4300`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Scope and schema-first inspection

Inspected live `information_schema.columns` for `ie_quran_surahs`, `ie_quran_verses` and `ie_source_imports` before the data queries.

Relevant confirmed types:
- `ie_quran_verses.surah_number`, `ayah_number`: non-null SMALLINT.
- `ie_quran_verses.transliteration`: nullable TEXT.
- `ie_quran_verses.translations`, `metadata`: non-null JSONB.
- `ie_quran_verses.source_import_id`: nullable UUID.
- `ie_quran_surahs.ayah_count`: nullable SMALLINT; `source_import_id`: nullable UUID.
- `ie_source_imports.source_manifest`: non-null JSONB; `content_hash`: nullable TEXT.

No schema, DDL, policy, grant or RLS changes.

## Repository implementation inspected

Fetched:
- `app/api/admin/quran-import/route.ts`, blob `289df2274f2674a15a93a783357ec1f49a618d21`.
- `lib/data/quran-transliteration-manifest.json`, blob `de0bbfe4d0c707d230cd357436ad1a1d5076dcd6`.

The admin import route:
- Requires a valid authenticated user and an active `ie_admins` row with role `admin`.
- Gets Surah metadata from AlQuranCloud.
- Gets Arabic text and English Saheeh translation from QuranEnc `english_saheeh`.
- Writes English translation as a nested object at `translations.en` with text, footnotes, edition, publisher, version and per-Surah source URL.
- Does not write verse transliteration; transliteration is separately runtime-fetched using the pinned manifest.
- Creates a new `ie_source_imports` row per request.
- Uses upsert conflict targets `surah_number` for Surahs and `surah_number,ayah_number` for verses. On an overlapping re-import, the upsert payload includes the new `source_import_id` and current text fields, so the existing row-level import pointer and text can be replaced. The Quran verse table has one nullable source-import FK and no per-verse revision snapshot in the inspected schema.

This is a **static re-import provenance risk**, not evidence that an overwrite has occurred in the current dataset. No re-import was attempted. A dedicated append-only per-verse source/revision ledger or an explicit guarded re-import workflow should precede any repeat import, preserving the prior edition, source batch, content and hash.

## Direct Supabase results

The committed SQL audit contains nine SELECT statements. The final SQL blob was fetched back from GitHub (`3f8d10dc0338f324df29fd294de4bf94416f6f9d`) and all nine statements were executed individually against live Supabase; all returned successfully.

### QuranEnc import ledger

- Import rows for `quran-english-saheeh`: 13.
- Completed batches: 12.
- Failed initial batch: 1, with records_total/imported/skipped all zero.
- Completed declared/imported/skipped totals: 6,236 / 6,236 / 0.
- Actual verse rows linked to completed batches: 6,236.
- Per-batch declared-versus-linked count mismatches: 0.
- Completed Surah ranges: 1–10, 11–20, 21–30, 31–40, 41–50, 51–60, 61–70, 71–80, 81–90, 91–100, 101–110 and 111–114.
- Range coverage: 12 completed batches, 114 Surahs covered, uncovered Surahs=0, overlapping Surahs=0.

The failed zero-row initial batch for Surahs 1–10 is preserved as historical evidence and is not counted as a completed batch.

### Verse and Surah integrity

| Check | Result |
|---|---:|
| Canonical verse rows | 6,236 |
| Unique Surah/Ayah coordinates | 6,236 |
| Duplicate-coordinate excess | 0 |
| Missing verse import links | 0 |
| Nested English text gaps | 0 |
| Surah rows | 114 |
| Surah import links | 114 |
| Per-Surah declared/stored count mismatches | 0 |
| Declared/stored Ayah totals | 6,236 / 6,236 |

The English text audit correctly uses `translations->'en'->>'text'`, not `translations->>'en'`.

### Transliteration coverage

- Database transliteration gaps: 6,236/6,236.
- Rows with transliteration source/edition metadata: 0.
- English translation object shape: 6,236/6,236.
- Complete English edition/version/publisher/source URL provenance: 6,236/6,236.

This is a database coverage result only. It does not mean the application lacks transliteration: the separate pinned runtime manifest is used by the reader.

### Historical QuranEnc manifest metadata

The 13 live import manifests have exactly these root keys:
- `batch`
- `publisher`
- `terms`
- `translation_key`
- `version`

Across the 13 rows:
- `content_hash` NULL: 13.
- `source_manifest.source_hash` absent: 13.
- `license_terms_url` absent: 13.
- Transliteration source/edition fields absent: 13.
- The terms note is present on all 13: “Republish unchanged, retain publisher/source/version/transcript info, and update to latest version.”
- Publisher is consistently `English Translation - Noor International Center`.
- Version is consistently `1.1.2`; translation key is `english_saheeh`.

The current repository import route includes additional manifest fields such as `license_terms_url`, `source_hash_status`, source URL and secondary-source metadata. Those fields are absent from the historical live batch manifests. This is a manifest-version/history gap; no retroactive manifest edits were made.

No source hash was fabricated from current database content. Original source response bytes were not available for historical hashing.

## Transliteration source and licensing boundary

The committed transliteration manifest identifies edition `ara-quran-la`, repository `fawazahmed0/quran-api`, ref `1`, 114 Surah files, declared total 6,236 Ayahs, and per-Surah Git blob pins. Its pinned UmmahLibrary attribution identifies the transliteration as verbatim Tanzil-derived text under CC-BY-3.0, but direct transliteration-specific confirmation remains unresolved and the required notice year range differs from Tanzil's current general text-license page.

Therefore:
- No transliteration import was performed.
- No licence clearance was inferred.
- No attribution notice or source pin was changed.
- Keep runtime transliteration separate until direct rights/notice confirmation is obtained.

## Security and production

- Supabase project status: `ACTIVE_HEALTHY`.
- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- No DDL, grants, policies, function permissions or auth changes.

Vercel:
- Production deployment: `dpl_A68sKSHRWenQh5AXnQMEwwB4w3Bp`.
- Exact Git SHA: `80c2b346be32154e41695dd5852037f58fb4040d`.
- State: READY; target: production; `aliasError=null`.
- Deployment alias inventory and independent project alias inventory both confirm the main application, team alias and main-branch alias resolve to this deployment.
- Correct project ID: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`.
- 24-hour production runtime error aggregation: no clusters.
- Sampled 30-minute production error/fatal logs: no entries.

These are scoped monitoring observations, not proof of zero defects. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Change boundary

- Supabase writes: 0.
- Imports or re-imports: 0.
- Quran text, translation, footnotes, references or editions changed: 0.
- Historical hashes or verse revisions fabricated: 0.
- DDL, grants, policies and RLS changes: 0.
- Credentials, billing changes, manual deployment promotions, alias reassignment or quota workarounds: none.
- Historical Qur'an-import RLS restriction remains untouched.

## Next steps

1. Do not re-run the Quran import over existing Surahs until per-verse source/revision preservation or a guarded re-import workflow is implemented and tested.
2. Recover original QuranEnc response artifacts before backfilling hashes or historical licence-term URLs.
3. Obtain direct transliteration-specific rights and attribution-notice clarification before storing the 6,236 runtime transliterations.
4. Preserve the current complete 6,236-verse / 114-Surah coverage and all 12 completed batch links.
5. Continue Hadith rights, Prophet/Seerah/Companion review and reviewer authorization work.
6. Perform authenticated reader regression only through approved SSO access.
