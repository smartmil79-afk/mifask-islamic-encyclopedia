# Phase 17 — Seerah reference integrity and import-provenance reconciliation

**Run:** 2026-12-01 13:26 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub pre-run main:** `7761a416d5567fd2aa9d770f9540ea4954120702`  
**Status file pre-run blob:** `271bd74887eeded73b9f3a256875917edc87d0ce`

## Executive result

The Seerah collection is currently a **Qur'an-reference index**, not a published narrative chronology. All nine events remain in editorial review and explicitly not scholarly verified. Their dates are intentionally absent. The live source references resolve cleanly to canonical Qur'an verses and local reader paths.

The provenance reconciliation explains the existing import manifest: it records three original event rows and five Qur'anic references. The three linked rows (Al-Ahzab, Badr and Uhud) currently contain exactly five Qur'anic references plus three separate tafsir links. Six additional index entries have no source-import link; their historical origin cannot be inferred safely.

## Schema-first inspection

Before data queries, the live schema was inspected through `information_schema.columns` and verbose Supabase table metadata.

Relevant confirmed columns:

- `ie_seerah_events`: `id`, `event_date`, `hijri_date`, `title`, `description`, `source_refs jsonb`, `metadata jsonb`, `source_import_id uuid`, `updated_at`.
- `ie_quran_verses`: composite key `(surah_number smallint, ayah_number smallint)`; Arabic is non-null; transliteration nullable; translations JSONB.
- `ie_source_imports`: UUID `id`, `dataset_key`, `import_version`, record counters, nullable `content_hash`, JSONB `source_manifest`.

No schema or policy changes were made.

## Live findings

| Measure | Result |
|---|---:|
| Seerah event records | 9 |
| Total source-reference entries | 14 |
| Qur'an references | 11 |
| Tafsir references | 3 |
| Unknown reference kinds | 0 |
| Qur'an coordinates missing/out of range | 0 |
| Canonical local verses unresolved | 0 |
| Missing local reader paths | 0 |
| Local reader path mismatches | 0 |
| Malformed Qur'an URL paths | 0 |
| External URL/coordinate mismatches | 0 |
| Duplicate event/verse groups | 0 |
| Duplicate source URLs | 0 |
| Missing source URLs | 0 |

### Import-manifest reconciliation

The linked manifest is:

- ID: `2f6d9f4e-06ae-43f5-949e-2a11ea5eb332`
- Dataset key: `seerah-quran-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- Records total/imported/skipped: `3 / 3 / 0`
- Manifest `reference_count`: `5` (Qur'an references, not all JSON source entries)
- `content_hash`: NULL

The three rows linked to this manifest are Al-Ahzab/Al-Khandaq, Badr and Uhud. Their current reference breakdown is five Qur'an references plus three tafsir links. This reconciles the manifest's five-reference field without counting tafsir URLs as Qur'an verses.

Six additional rows—Conquest, Hijrah, Al-Hudaybiyyah, Hunayn, Al-Isra' and Tabuk—have NULL `source_import_id`. They add six Qur'an references. No matching original import artifact or manifest was established for these six records. No IDs, hashes, import times or historical source claims were invented.

### Editorial and chronology controls

All nine rows have:

- `editorial_status=needs_editorial_review`
- `verification_status=not_scholarly_verified`
- `chronology_status=not_provided`
- NULL `event_date` and `hijri_date`

This is consistent with the reference-only page contract. No event dates, chronology, narrative details or scholarly verification were added.

## Public reader regression guard

The current `app/seerah/page.tsx`:

- Labels the page as a reference-only index with editorial review pending.
- Explicitly says that no event narratives or dates are supplied.
- States that the index is not scholarly verification.
- Handles `kind=tafsir` separately from Qur'an references.
- Opens canonical local reader paths for Qur'an references.
- Does not render `event.description`, `event.event_date` or `event.hijri_date`.

Added a build-time guard to `scripts/route-smoke.mjs` for those conditions. The Git-integrated Vercel build will execute this through the existing `prebuild` script. This is a source-level regression test, not an authenticated browser test.

## RLS and project health

Direct SQL check: public encyclopedia tables=20, RLS enabled=20, disabled=0.

The current Supabase issue snapshot still reports SECURITY DEFINER execution warnings (30 anon, 31 authenticated), performance warnings (18 RLS initialization-plan and 18 multiple-permissive-policy findings), and leaked-password protection disabled. No grants, functions, RLS policies or auth settings were changed. The historical Qur'an-import RLS restriction remains untouched.

## Execution evidence

- Nine read-only SQL statements were fetched from the committed audit file and executed individually against the live Supabase project.
- No database writes, imports, DDL, policy changes, grants or function changes occurred.
- The current production deployment at run start was `dpl_EMLtVDiFtnY3pRf6UYrfbJwy1fYZ`, READY on exact main SHA `7761a416d5567fd2aa9d770f9540ea4954120702`, with all three official aliases independently listed.
- Runtime error aggregation for the last 24 hours returned no clusters. The sampled production error/fatal log query for the last 30 minutes returned no entries. These are scoped observations, not proof of zero defects.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Next actions

1. Recover original source artifacts for the six index-only rows before creating any import linkage or hashes.
2. Keep all nine events reference-only, undated and unverified until qualified review is completed.
3. Preserve the distinction between Qur'an verse references and tafsir references in the CMS and reader.
4. Continue Hadith rights/metadata, Qur'an transliteration licensing, Prophet/Companion editorial review and controlled SECURITY DEFINER hardening.
