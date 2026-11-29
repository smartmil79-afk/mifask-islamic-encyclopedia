# Phase 17 evidence report — source-import linkage and Qur'an audio storage

**Execution:** 2026-11-29 03:16 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Pre-run GitHub main:** `08bc17261be29813ba23e431589abaecb8f51f93`

## Scope and method

The public schema was inspected with verbose table metadata before querying. The relevant tables expose `source_import_id` UUID columns and foreign keys to `ie_source_imports(id)`. The Qur'an verse table exposes `audio_urls jsonb`. All 20 public `ie_*` tables reported RLS enabled; the project status is `ACTIVE_HEALTHY`.

The read-only SQL audit is `phase17-source-import-linkage-and-quran-audio-storage-20261129.sql`, blob `97ebc232d3d2551d88af5643c0932cec29cb9d8e`, committed as `6818f54ab613ff844abcecdb192e5353d75b7bd9`. It was fetched back from GitHub and byte-for-byte compared with the authored SQL before all three SELECT statements were executed directly against Supabase.

## Source-import relationship coverage

| Table | Rows | Linked | Unlinked | Dangling |
|---|---:|---:|---:|---:|
| `ie_quran_surahs` | 114 | 114 | 0 | 0 |
| `ie_quran_verses` | 6,236 | 6,236 | 0 | 0 |
| `ie_hadith_collections` | 2 | 2 | 0 | 0 |
| `ie_hadith_books` | 0 | 0 | 0 | 0 |
| `ie_hadiths` | 3,754 | 3,754 | 0 | 0 |
| `ie_adhkar` | 34 | 0 | 34 | 0 |
| `ie_duas` | 40 | 34 | 6 | 0 |
| `ie_names_of_allah` | 99 | 0 | 99 | 0 |
| `ie_seerah_events` | 9 | 3 | 6 | 0 |
| `ie_prophets` | 25 | 25 | 0 | 0 |

All non-null import references resolve to a manifest. No dangling references were found. The foreign keys remain unchanged. Missing import links are provenance gaps, not permission to infer or backfill historical import IDs.

## Qur'an audio storage versus reader behavior

The direct query found:

- `ie_quran_verses`: 6,236 rows.
- `audio_urls` JSON type: object for all 6,236 rows.
- Empty JSON objects: 6,236.
- Empty arrays: 0.
- JSON nulls: 0.

This means the database does not persist per-verse audio URLs. It does **not** mean the reader has no audio playback.

The current `app/quran/page.tsx` on main (blob `3ae61a5e87bd6e021ab63f635bd51d5427447d9d`) requests the global ayah audio at `https://api.alquran.cloud/v1/ayah/{globalAyah}/ar.alafasy`, consumes the returned `data.audio` URL, and renders an HTML audio player. Once a URL is returned, the reader displays attribution to Mishary Rashid Alafasy and AlQuran Cloud / Islamic Network, plus a link to the provider terms. The inspected code contains no explicit application-level audio cache or persisted audio URL write.

Therefore, the empty JSON objects are classified as **no locally persisted audio URL metadata; playback is on-demand via provider API**. No DB backfill was proposed.

## Provider terms and licensing boundary

AlQuran Cloud's official terms page, last updated 13 November 2026, says the website/API/audio CDN are free and keyless; recitations remain copyrighted by their reciters; streaming, embedding and downloading are permitted for personal and educational use; in a commercial product, a reciter may request removal; and the service asks clients to cache audio to reduce repeated requests.

Source: https://alquran.cloud/terms-and-conditions

MIFASK's commercial/non-commercial deployment status and the applicable reciter rights should be confirmed before treating the stream as cleared for a commercial offering. The code currently credits the reciter/provider and links to terms, but this is not a separate licence from the reciter. The next technical check is whether CDN response cache headers satisfy the provider's caching request; do not bulk mirror or persist recordings without a clear rights basis.

## Import manifest reconciliation

| Dataset key | Status | Manifests | Records imported | Records skipped |
|---|---|---:|---:|---:|
| `quran-english-saheeh` | completed | 12 | 6,236 | 0 |
| `quran-english-saheeh` | failed | 1 | 0 | 0 |
| `quran-prophets-reference-index-v1` | completed | 1 | 25 | 0 |
| `quranic-duas-english-saheeh-v1` | completed | 1 | 34 | 0 |
| `seerah-quran-reference-index-v1` | completed | 1 | 3 | 0 |
| `malik` | completed | 1 | 1,858 | 0 |
| `riyad` | completed | 1 | 1,896 | 0 |

All 18 manifests lack both `content_hash` and `source_manifest.source_hash`. The original source files are not available in the current evidence set, so no hashes were fabricated. The failed zero-row QuranEnc attempt remains separately recorded; the 12 successful batches account for 6,236 imported verses.

## Production verification at audit time

Vercel project `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE` in team `team_3XjjDHHVl6aENUEflRIXXWzd` reported latest production deployment `dpl_HKKp6nQ6YPSzqzRkDrLgpuav5Mkd` as READY, exact Git SHA `08bc17261be29813ba23e431589abaecb8f51f93`. Direct deployment lookup confirmed READY/production and the exact Git source. Independent alias lookups for the main, team and main-branch domains each resolved to that deployment.

Runtime error aggregation (24h) returned no clusters; production error/fatal runtime logs (30m) returned no entries. Supabase health advisor returned no lints. These are scoped observations, not proof of zero defects.

## Change boundary

This run added a read-only SQL audit, evidence report and status-document update to GitHub. Supabase operations were SELECT-only. No content, source-import, revision, audio URL, migration, schema, grant, RLS, policy, credential, billing, deployment-setting or alias mutation occurred. The historical Qur'an-import RLS issue remains untouched. Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Next priorities

1. Confirm MIFASK's commercial-use classification and obtain any needed reciter-rights clarification.
2. Check AlQuran Cloud CDN cache headers before deciding whether a compliant cache is needed.
3. Keep audio URLs out of the database unless there is a source-backed, justified metadata requirement; the current on-demand reader path is documented.
4. Recover genuine import evidence for 34 Adhkar, 99 Names of Allah, six local Dua records and six Seerah events; never infer manifest IDs.
5. Recover original source artifacts before populating any import hashes.
6. Continue Hadith rights/edition review and authenticated reader regression only when approved SSO access is available.
