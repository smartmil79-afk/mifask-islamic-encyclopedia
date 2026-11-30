# Phase 17 — Qur'an audio provider terms and storage audit

**Run time:** 2026-11-30 23:54 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-audit main:** `16f1597a4b3ba9b60fc93a7667acf5d4b3751f8e`

## Executive finding

The current Qur'an reader obtains Mishary Rashid Alafasy ayah audio URLs at playback time from AlQuran Cloud and renders the returned URL in an HTML audio element. The live Supabase `ie_quran_verses.audio_urls` JSONB column contains an empty object for all 6,236 verses. There is no audio-related source-import manifest among the 18 current import rows.

The current page contains reciter/provider attribution and links to the provider's terms. It does not contain an explicit application-level audio cache or local audio persistence mechanism. Browser/CDN cache behavior was not established by this source inspection.

The provider's current terms (last updated 13 November 2026) state that recitations remain copyrighted by reciters, permit streaming/embedding/downloading for personal and educational use, state that reciters may ask for removal when recordings are included in a commercial product, and request that clients cache audio on their side. MIFASK's applicable commercial-use classification and any reciter-specific written permission were not established in this audit. No commercial-use clearance is claimed.

## Schema-first inspection

Before the data audit, the live schema was inspected through verbose Supabase table metadata and `information_schema.columns`.

Confirmed columns:

- `ie_quran_verses.audio_urls`: JSONB, NOT NULL.
- `ie_quran_verses.source_import_id`: UUID, nullable.
- `ie_quran_surahs.source_import_id`: UUID, nullable.
- `ie_source_imports.content_hash`: text, nullable.
- `ie_source_imports.source_manifest`: JSONB, NOT NULL.
- `ie_source_imports` includes source name/site/path, dataset key, import version, status and record totals.

No DDL, migration, policy, grant or RLS changes were made.

## Direct Supabase results

The committed SQL audit contains seven read-only SELECT statements. The exact file was fetched back from GitHub before execution; all seven statements executed successfully.

| Check | Result |
|---|---:|
| Qur'an verse rows | 6,236 |
| `audio_urls` JSON objects | 6,236 |
| Empty `audio_urls` objects | 6,236 |
| Non-empty `audio_urls` objects | 0 |
| NULL `audio_urls` values | 0 |
| Non-object audio values | 0 |
| Distinct audio URL keys | 0 |
| Surah rows | 114 |
| Declared Surah ayah total | 6,236 |
| Surah count mismatches | 0 |
| Surahs linked to an import | 114/114 |
| Verses linked to an import | 6,236/6,236 |
| Dangling verse import links | 0 |
| Total import manifests | 18 |
| Manifests with NULL content hash | 18 |
| Audio-related import manifests found | 0 |
| Encyclopedia tables | 20 |
| RLS-enabled encyclopedia tables | 20 |
| RLS-disabled encyclopedia tables | 0 |

The absence of audio URLs in this column is a storage/provenance finding. It does not mean that audio playback is unavailable: the reader currently resolves audio URLs at runtime from the external API.

## Application implementation inspected

File: `app/quran/page.tsx`  
Fetched Git blob: `764313db9b03ccdabcd61f73bdcd153083415160`

The current `playAyah` handler:

1. Converts the selected Surah/Ayah coordinate into the global ayah number.
2. Requests `https://api.alquran.cloud/v1/ayah/{globalAyah}/ar.alafasy`.
3. Reads `data.audio` from the API response.
4. Sets the returned URL as the source of an HTML `audio` element.

The rendered audio attribution names Mishary Rashid Alafasy and AlQuran Cloud / Islamic Network, and links to the provider's terms. No use of `ie_quran_verses.audio_urls` or explicit local audio cache/persistence was found in this page. This is a file-scoped observation, not a claim about every browser/CDN cache layer.

A live API sample for global ayah 1 returned edition identifier `ar.alafasy`, display name `Alafasy`, and an audio URL under the provider's documented CDN path.

## Provider documentation and rights boundary

Official AlQuran Cloud terms: https://alquran.cloud/terms-and-conditions

The page was retrieved on 2026-11-30 and states that it was last updated 13 November 2026. Relevant terms, paraphrased:

- Recitations remain copyrighted by their respective reciters.
- Streaming, embedding and downloading are permitted for personal and educational use.
- Reciters may ask for removal when recordings are used in a commercial product.
- API/CDN clients are asked to cache audio on their side.
- The service is provided without warranty.

Official CDN documentation: https://legacy.alquran.cloud/cdn

It documents ayah audio URLs in the form `https://cdn.islamic.network/quran/audio/{bitrate}/{edition}/{number}.mp3`, identifies `ar.alafasy` as an example edition, and specifies global ayah numbers 1–6,236.

The live API sample was checked at: https://api.alquran.cloud/v1/ayah/1/ar.alafasy

No separate written permission from the reciter, estate or other recording rights holder was obtained. The provider terms are not treated as proof that every underlying recording has been separately licensed for all commercial use cases.

## Decisions and safe next steps

1. Keep the existing stream-only integration and visible attribution; do not mirror, bulk-download or redistribute audio based on an assumed commercial licence.
2. Determine MIFASK's applicable commercial/monetization classification before relying on the personal/educational-use wording for a commercial offering.
3. If needed, obtain clarification from AlQuran Cloud and/or the relevant reciter/rights holder for the intended MIFASK use.
4. Check actual response cache headers in an approved browser/network test before designing an application-level cache. The current source code does not establish browser/CDN cache behavior.
5. Do not populate `audio_urls` or create an audio import manifest until the source, edition, cache policy, rights basis and reproducible provenance are documented.
6. Keep the historical 18 import hashes NULL until original source artifacts are recovered; no retrospective hashes were invented.

## Production verification at run start

- Current main: `16f1597a4b3ba9b60fc93a7667acf5d4b3751f8e`.
- Production deployment: `dpl_GkbrwJxssXwap5haeCA8Bn1uzDVN`.
- Deployment state: READY; target: production; Git SHA matches main; aliasError is null.
- Deployment alias inventory lists the main application alias, team alias and main-branch alias.
- Runtime error aggregation (24 hours): no clusters.
- Production error/fatal runtime logs (sampled 30 minutes): no entries.
- Supabase health advisor: zero health lints.

These are scoped observations, not proof of zero defects. The new audit/report/status commits trigger ordinary Git-integrated deployments; no manual promotion or alias reassignment is performed.

## Change boundary

- Supabase writes: 0.
- Audio files or URLs imported: 0.
- Source-import manifests or hashes changed: 0.
- DDL, RLS, grants or policies changed: 0.
- Credentials, billing or deployment aliases changed: 0.
- Authenticated reader testing remains SSO-blocked; no bypass attempted.
- Historical Qur'an-import RLS restriction remains untouched.
