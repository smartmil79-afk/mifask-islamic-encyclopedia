# Phase 17 — Qur'an import overlap guard and source-lineage audit
**Run:** 2 December 2026, 02:18 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Outcome

A code-level safeguard now refuses ordinary sequential Qur'an imports over a Surah range that already contains stored Surah metadata or verse rows. This prevents the current upsert path from silently replacing the single current `source_import_id` and translation payload for existing coordinates during a normal repeated request.

The guard is deliberately conservative: it returns HTTP 409 with code `QURAN_IMPORT_OVERLAP_BLOCKED` before fetching upstream content or creating a new import record. It does not alter existing database rows.

**Concurrency limitation:** the preflight query and subsequent writes are not one database transaction. Two simultaneous requests could both pass an empty preflight. This is not an atomic import lease and must not be described as concurrency-safe. A database-claimed range lease/transaction is still required before concurrent import execution can be considered safe. Partial imports will also be blocked for manual, revision-preserving recovery rather than blindly retried.

## GitHub changes

Pre-run main: `487c70b090f653ab923c9535698871642eae9385`  
Pre-run status blob: `dd731e5401789aa8df04374e7fe28150592ae915`

1. Updated `app/api/admin/quran-import/route.ts`:
   - New Surah-range preflight against `ie_quran_surahs`.
   - New Surah-range preflight against `ie_quran_verses`.
   - Database errors abort before import creation.
   - Existing range returns HTTP 409 and `QURAN_IMPORT_OVERLAP_BLOCKED`.
   - Checks occur before upstream requests, `ie_source_imports` insertion, and both content upserts.
   - Route commit: `3e426417995f6e568900fc85ce6ea5a1cdb8a16c`.
   - New route blob: `09e216ff090bd2cd742abc425deabfafe24e0198`.

2. Updated `scripts/route-smoke.mjs`:
   - Asserts both preflight queries and the conflict response exist.
   - Asserts both checks occur before import-record creation and content upserts.
   - Asserts the source explicitly documents that this is not an atomic concurrency lock.
   - Route-smoke commit: `1569f64f724a6de8dc4e15a6afd96bd15cd07c9b`.
   - New smoke-script blob: `6d5c31672f1f4a61ff456bba36a1710f040453cd`.

3. Added the nine-statement read-only SQL audit:
   - `docs/phase17/audits/phase17-quran-import-overlap-guard-and-source-lineage-20261202-0218.sql`
   - Commit: `08f33af5eb0f53c81ff47de5af8cd9fd24d71228`.
   - Blob: `f58fc840412318b140924378b6d11c18aa5aac7e`.

## Schema-first Supabase inspection

Inspected `information_schema.columns` for `ie_quran_surahs`, `ie_quran_verses` and `ie_source_imports` before writing the audit:
- Surah/Ayah coordinates are SMALLINT.
- `ie_quran_verses.transliteration` is nullable TEXT.
- Verse translations, metadata and source manifests are JSONB.
- Verse and Surah `source_import_id` fields are nullable UUIDs.
- `ie_source_imports.content_hash` is nullable TEXT.

The committed SQL was fetched back from GitHub and matched its recorded blob. All nine SELECT statements were executed individually against live Supabase; all nine returned successfully.

## Live Qur'an coverage and import ledger

- Qur'an verses: **6,236**.
- Distinct Surah/Ayah coordinates: **6,236**.
- Duplicate-coordinate excess: **0**.
- Missing verse import links: **0**.
- Nested English translation text gaps: **0**.
- English edition/publisher/version/source URL provenance gaps: **0**.
- Database transliteration present: **0/6,236**.
- Surahs: **114**, all distinct.
- Declared and stored Ayah totals: **6,236 / 6,236**.
- Surah import-link gaps: **0**.

The `quran-english-saheeh` ledger has 13 import rows:
- 12 completed batches.
- 1 failed initial zero-row attempt (preserved).
- Completed records total/imported/skipped: **6,236 / 6,236 / 0**.
- Each completed batch's declared imported count equals its live linked verse count.
- Completed Surah ranges: 1–10, 11–20, 21–30, 31–40, 41–50, 51–60, 61–70, 71–80, 81–90, 91–100, 101–110, 111–114.
- Completed-range overlap query: **0**.
- Completed-batch linked-count mismatch query: **0**.

## Historical manifest gaps

Across the 13 QuranEnc import rows:
- Missing `content_hash`: **13**.
- Missing manifest `source_hash`: **13**.
- Missing `license_terms_url`: **13**.

The current importer already writes a licence-terms URL and explicit unavailable-source-hash status for new manifests, but those keys are absent from all historical rows. Original response artifacts are not available, so historical hashes and manifest metadata were not fabricated or backfilled.

## Cross-dataset source-import links

Live counts at audit time:
- `ie_quran_verses`: 6,236.
- `ie_quran_surahs`: 114.
- `ie_duas`: 40.
- `ie_source_imports`: 18.
- `ie_articles`: 43.
- `ie_article_revisions`: 35.
- `ie_sources`: 56.
- `ie_article_sources`: 70.
- `ie_prophets`: 25.
- `ie_seerah_events`: 9.
- `ie_hadiths`: 3,754.

The final SQL's cross-dataset FK audit returned zero missing/invalid required import links for Qur'an verses, Duas and Hadiths, and zero invalid non-null import links for Prophets and Seerah events. Existing NULL historical lineage remains NULL; no retrospective IDs were inferred.

## RLS and security boundary

The live RLS inventory returned **20/20** public `ie_*` tables with RLS enabled and zero disabled. `ie_reminder_delivery_logs` remains RLS-enabled with zero policies; no change was made.

No database writes, imports, DDL, grants, policies, triggers or RLS changes occurred. The historical Qur'an-import RLS issue remains untouched.

## Vercel production at run start

Direct deployment lookup confirmed:
- Deployment: `dpl_F4r6Hay6xBVaVYqGN3sXiYiXS5zK`.
- State: `READY`.
- Target: `production`.
- Exact Git SHA: `487c70b090f653ab923c9535698871642eae9385`.
- Alias error: none.
- Deployment alias inventory confirmed the main application, team alias and main-branch alias.
- Correct project ID: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`.
- 24-hour runtime error aggregation: no clusters.
- Sampled 30-minute production error/fatal logs: no entries.

These are scoped observations. New route/test/audit commits trigger normal Git-integrated deployments; no manual deployment or alias operation was used.

## Test and access limitations

The repository's build-time `route-smoke.mjs` now includes static assertions for the new overlap guard. This run did not claim that the updated script or a full Next.js build had passed; the Git-integrated deployment/check results must be checked against the exact resulting commit.

Authenticated browser/CMS/reader tests remain SSO-blocked. No bypass was attempted.

## Next priorities

1. Check CI and Git-integrated Vercel build results for the exact latest commits.
2. Keep re-imports blocked for existing and partially populated ranges until an atomic, revision-preserving workflow is implemented.
3. Design a DB-claimed import-range lease or transactional import operation to close the concurrency gap.
4. Recover original QuranEnc response artifacts before historical hash backfill.
5. Resolve transliteration-specific rights before importing the 6,236 runtime transliterations.
6. Continue Hadith rights, Prophet/Seerah/Companion editorial review and reviewer-authorization hardening.
