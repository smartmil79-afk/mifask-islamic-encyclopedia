# Phase 17 evidence report — Qur'an audio and transliteration reader regression

**Run:** 2026-12-02 08:15 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `f2cdaa0ef23db70ab62f91ac8dba3d6618f60043`  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Scope:** read-only data audit plus a narrow reader hardening and build-time regression guard.

## Findings

### Qur'an database coverage

The schema was inspected before querying. `ie_quran_verses.audio_urls` is JSONB; `transliteration` is nullable text; `translations` is JSONB. The English translation is an object, so the correct text path is `translations->'en'->>'text'`.

Live Supabase results:

| Check | Result |
|---|---:|
| Verse rows | 6,236 |
| Audio JSON objects | 6,236 |
| Empty audio objects | 6,236 |
| Malformed audio JSON values | 0 |
| Rows with stored audio URLs | 0 |
| Database transliteration gaps | 6,236 |
| English text gaps | 0 |
| English edition/version/publisher/source URL gaps | 0 |

The empty `audio_urls` objects do **not** mean the reader has no audio. The current reader requests one Alafasy recitation stream on demand from AlQuranCloud using the global ayah number and displays an audio player with reciter attribution, a terms link, and a rights-holder notice. No audio files or URLs were imported into the database.

The reader now rejects non-success HTTP responses and only accepts a parseable HTTPS audio URL before exposing the player. This is a transport-safety hardening; it does not establish redistribution rights for the recordings.

### Transliteration

The runtime manifest `lib/data/quran-transliteration-manifest.json` was parsed and checked independently:

- Edition: `ara-quran-la`, repository `fawazahmed0/quran-api`, ref `1`.
- 114 unique, sequential Surah entries.
- Manifest ayah total: 6,236.
- All 114 ayah counts are positive integers.
- All 114 source blob SHAs are valid 40-character Git blob hashes.
- Manifest source and licence URLs use HTTPS.
- The reader downloads each Surah, checks its Git blob SHA-1, validates chapter and verse coordinates, and checks the expected verse count before using the transliteration.

The manifest attributes the transliteration to Tanzil through a pinned UmmahLibrary attribution file and records a CC-BY-3.0 claim. It also explicitly states that direct transliteration-specific confirmation has **not** been obtained because the applied notice differs by year range from Tanzil's current general Text License page. The build-time guard preserves that unresolved status. No transliteration was copied into Supabase and no licence clearance was inferred.

### Prophet reference grouping

Live data contains 171 raw Prophet reference objects across 25 records, grouped into 89 distinct Prophet/verse coordinates:

- 70 coordinate groups repeat.
- 82 entries are excess repetitions beyond one entry per coordinate.
- 54 repeated groups contain only exact duplicate JSON payloads.
- 16 repeated groups contain metadata variants.
- Unresolved canonical Qur'an coordinates: 0.
- Invalid coordinates: 0.
- Missing/non-HTTPS external URLs: 0.

The public Prophet page groups references by canonical coordinate and displays entry and metadata-variant counts. Raw database objects are unchanged; duplicates were not deleted or merged.

### Surah and RLS checks

- 114 Surahs.
- Declared ayah total: 6,236.
- Stored verse rows: 6,236.
- Invalid ayah counts: 0.
- Missing Arabic, English or transliterated Surah names: 0.
- Public `ie_*` tables: 20; RLS enabled: 20; disabled: 0.

## Reader regression changes

Updated `app/quran/page.tsx` so audio playback now checks the HTTP response and parses the returned media URL before accepting it. Only an HTTPS URL is passed to the audio player.

Updated `scripts/route-smoke.mjs` to guard:
- Pinned transliteration manifest presence and JSON validity.
- 114 sequential unique Surahs and 6,236 manifest verses.
- 40-character per-Surah Git blob SHA values.
- HTTPS source and licence URLs.
- Presence of the explicit unresolved transliteration licence note and required attribution notice.
- Runtime SHA, chapter, ayah-order and unavailable-state checks.
- Alafasy audio endpoint, HTTP success check, HTTPS media URL validation, audio player, reciter attribution, audio terms and rights-holder notice.

The route smoke is a static/build-time guard. Its execution result is pending the Git-integrated Vercel build; no browser playback test is claimed. Authenticated reader tests remain SSO-blocked and were not bypassed.

## SQL audit

The four read-only statements in the paired SQL file were executed individually against live Supabase and passed. An exploratory expression using a non-existent `jsonb_object_length(jsonb)` function was corrected to compare JSONB values against the empty object `'{}'::jsonb`; no data was changed by the failed read.

## Change boundary

- Supabase writes/imports: 0.
- DDL, grants, policies or RLS changes: 0.
- Religious text or Hadith changes: 0.
- Historical source hashes, revisions or scholarly verification created: 0.
- Credentials, billing changes, SSO bypass, manual deployment/promotion or quota workaround: none.

The historical Qur'an-import RLS restriction remains untouched.


## Post-commit production build and alias verification

- Deployment: `dpl_DKJn48yryZ7QgKmPiZDoRohNdCtF`, exact Git SHA `bcf0ad786b6694323d0bb3e4c1cc8a2ddbc7f9b2`, state READY, target production, no alias error.
- Build log confirms the `prebuild` route/navigation smoke passed, TypeScript/lint stage completed without reported errors, static generation completed 79/79, and Vercel completed deployment.
- Main, team and main-branch aliases were independently resolved and all returned this exact READY deployment.
- Correct-project 24-hour runtime-error aggregation returned no clusters; deployment-scoped 30-minute production error/fatal logs returned no entries. Bounded observations only.
- A non-fatal npm `cache-dir` environment warning and an existing Next.js edge-runtime static-generation warning were observed. No build failure.
- This verification applies to the code commit only. A later docs-only follow-up deployment must be checked separately.
