# Phase 17 — Qur'an audio storage and reader-source audit

**Execution time:** 2026-11-29 16:16 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`

## Scope and method

This was a schema-first, read-only audit. The verbose public table inventory was inspected before querying. `public.ie_quran_verses.audio_urls` is confirmed as `jsonb NOT NULL DEFAULT '{}'::jsonb`. The reader source was fetched from GitHub `main` and inspected at blob `3ae61a5e87bd6e021ab63f635bd51d5427447d9d`.

## Direct Supabase results

- Verse rows: **6,236**.
- JSON object values: **6,236**.
- Empty JSON objects: **6,236**.
- Empty arrays: **0**.
- SQL NULL values: **0**.
- Non-object JSON values: **0**.
- Non-empty audio objects: **0**.
- Rows with an `ar.alafasy` key: **0**.
- Surahs: **114**.
- Surahs whose actual verse row count equals `ie_quran_surahs.ayah_count`: **114/114**.
- Surah verse-count mismatches: **0**.
- Total actual and expected verses: **6,236 / 6,236**.

The per-Surah query returned every Surah from 1 through 114. Each Surah's actual verse rows matched its declared ayah count, and every row in every Surah had an empty `audio_urls` object.

## Reader implementation inspected

Current `app/quran/page.tsx` calls:

`https://api.alquran.cloud/v1/ayah/{globalAyah}/ar.alafasy`

It reads `data.audio` from the API response and renders that URL in a native HTML `audio` element with controls and autoplay. The page displays attribution to Mishary Rashid Alafasy and AlQuran Cloud / Islamic Network after the URL resolves. The inspected source does not persist per-verse audio URLs to Supabase or implement an explicit application-level audio cache.

A live API lookup for Ayah 1 returned the 128 kbps primary URL and a 64 kbps secondary URL. This verifies API metadata availability, not the actual media response headers or successful playback in an authenticated browser.

## Provider documentation and rights boundary

Official AlQuran Cloud CDN documentation describes the per-ayah path pattern `https://cdn.islamic.network/quran/audio/{bitrate}/{edition}/{number}.mp3`, supports bitrates 192, 128, 64, 48, 40 and 32 kbps, and lists `ar.alafasy` as a reciter edition. It labels 128 kbps as recommended general use and 64 kbps as spoken-word standard.

Official terms, last updated **13 November 2026**, state that recitations remain copyrighted by their reciters, permit streaming/embedding/downloading for personal and educational use, note that reciters may ask for removal when audio is included in a commercial product, and request that clients cache audio on their side.

Sources:
- Terms: https://alquran.cloud/terms-and-conditions
- CDN documentation: https://alquran.cloud/cdn
- API sample: https://api.alquran.cloud/v1/ayah/1/ar.alafasy
- Current reader source: https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/app/quran/page.tsx

The MIFASK product's commercial-use classification and any reciter-specific clarification remain unresolved. The CDN MP3 URL could not be opened by the available web retrieval, so its actual `Cache-Control` / `ETag` / `Last-Modified` response headers were **not verified**. API metadata response is not a substitute for an HTTP HEAD/GET header inspection. No cache implementation, audio mirror, database URL population, or rights assumption was introduced.

## Audit SQL

`phase17-quran-audio-storage-and-reader-source-audit-20261129.sql` contains four read-only SELECT statements:
1. Whole-corpus audio JSON shape and URL-key coverage.
2. Per-Surah expected verses, actual rows, and audio metadata coverage.
3. Surah-to-verse count reconciliation.
4. Exact `audio_urls` column declaration from `information_schema.columns`.

The committed SQL was fetched back from GitHub (blob `7aa0b61259ea45e576e37eef2f489e79d6ed52ce`) and all four statements were executed directly against Supabase. All four returned the expected results above.

Two earlier exploratory read-only queries failed and were corrected before the final audit:
- `source_refs` was incorrectly assumed to exist on `ie_quran_verses`; the column is not present there.
- `jsonb_object_length(jsonb)` was unavailable in this database environment; the final audit uses the supported empty-object comparison `audio_urls <> '{}'::jsonb` instead.

Supabase unified logs for 14:45–15:20 UTC showed three pgbouncer rows and two PostgreSQL error rows, matching those two failed exploratory queries at 15:16:25.278Z and 15:16:47.410Z. No database writes occurred. No write-triggered log check was applicable.

## GitHub and production evidence

- Pre-run `main`: `847be314442c47ea57af81b6e7567acee3937636`.
- SQL audit commit: `fa5b7681f7da89046540b132f50f59da86bbc3c7`.
- The SQL file was fetched back and executed as described above.
- Current production deployment inspected: `dpl_hmio8ybZFmKKx3SLBwsr5dkz73uF`.
- State: **READY**, target: **production**.
- Exact Git SHA: `847be314442c47ea57af81b6e7567acee3937636`.
- Direct deployment lookup confirmed the SHA and all three aliases: main application, team alias and main-branch alias.
- Vercel runtime error aggregation (24h): no clusters.
- Production error/fatal runtime logs (30m): no entries returned.

These are scoped monitoring observations, not proof of zero defects. Authenticated reader/CMS testing remains SSO-blocked and was not bypassed.

## Change boundary and next steps

Supabase work was SELECT-only. No content, scripture, translations, audio URLs, import records, hashes, revision snapshots, schema, grants, RLS, policies, credentials, billing, deployment settings or aliases were changed. All 20 public `ie_*` tables were observed with RLS enabled; the historical Qur'an-import RLS restriction remains untouched.

Next:
1. Obtain any needed reciter-rights clarification for MIFASK's actual product use.
2. Perform a permitted HTTP header probe of the CDN MP3 endpoint before choosing browser/CDN cache behaviour.
3. If rights and cache behaviour are clear, consider a non-persistent reader improvement first; do not mirror audio or populate `audio_urls` without approved provenance and rights.
4. Keep authenticated reader regression blocked until approved SSO access exists.
