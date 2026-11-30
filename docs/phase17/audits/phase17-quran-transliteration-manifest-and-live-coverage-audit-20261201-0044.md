# Phase 17 — Qur'an transliteration manifest and live coverage audit

**Run time:** 2026-12-01 00:44 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-audit main:** `e0148bd7e73ec090f5b23eb0b638c19273e563ff`  
**Pre-audit status blob:** `54a8554e8ccebc6305f60e1acb2062b966fac3d1`

## Executive finding

The 114-entry runtime transliteration manifest in MIFASK matches all 114 corresponding GitHub Contents API blob SHAs currently listed at upstream ref `1` for `fawazahmed0/quran-api/editions/ara-quran-la`. There are no missing Surah files or blob-SHA mismatches. Manifest counts total 6,236 Ayahs.

The live Supabase database still contains 6,236 canonical Qur'an verses with zero Arabic or nested English Saheeh text gaps, but all 6,236 database transliteration fields remain empty. This is expected under the current runtime-only integration; the reader fetches the source and verifies the Git blob SHA before displaying it. No transliteration text was imported into Supabase.

The transliteration-specific licensing question remains unresolved. The pinned UmmahLibrary attribution identifies this verbatim Tanzil-derived edition as CC-BY-3.0 and applies a 2007–2024 notice; Tanzil's current general Text License page displays 2007–2021 and does not explicitly identify this edition. No new redistribution or database import is approved.

## GitHub source-manifest reconciliation

- MIFASK manifest: `lib/data/quran-transliteration-manifest.json`, blob `de0bbfe4d0c707d230cd357436ad1a1d5076dcd6`.
- Edition: `ara-quran-la`.
- Upstream repository: `fawazahmed0/quran-api`.
- Upstream ref used by manifest/CDN: `1`.
- Exact directory listing: `https://api.github.com/repos/fawazahmed0/quran-api/contents/editions/ara-quran-la?ref=1`.
- The recursive repository tree endpoint returned `truncated=true`; the exact directory Contents endpoint was used instead, returning all 114 numbered `.json` files.
- Numbered source files: 114.
- Total declared Ayah count in MIFASK manifest: 6,236.
- Total upstream file size reported by GitHub: 1,214,210 bytes.
- Manifest-to-upstream blob SHA matches: 114/114.
- Missing files: 0.
- Blob SHA mismatches: 0.

This is a complete current GitHub blob-metadata reconciliation for the 114 files. It does not claim that all 114 source file bodies were downloaded again during this run; prior full content/coordinate validation remains separately documented. The reader verifies each fetched file's actual Git blob SHA and JSON/coordinate structure before rendering.

The manifest is not an immutable upstream commit pin: it uses ref `1`. Runtime hash verification prevents changed source bytes from being silently displayed, but the upstream ref can move. A future improvement is to pin an immutable upstream commit once the source owner and licensing basis are confirmed, then regenerate and independently verify the manifest.

## Schema-first Supabase inspection

Before data queries, inspected `information_schema.columns` for the exact fields used in:
- `ie_quran_verses`
- `ie_quran_surahs`
- `ie_source_imports`

Confirmed:
- `ie_quran_verses.translations` is JSONB and English text is nested at `translations->'en'->>'text'`.
- `transliteration` is nullable text.
- `audio_urls` is non-null JSONB.
- `source_import_id` is nullable UUID.
- `ie_source_imports.source_manifest` is non-null JSONB.
- `content_hash` is nullable text.
- Dataset/import status/count fields have the expected text/integer types.

No DDL, migration, grant, policy or schema change.

## Direct Supabase results

The committed SQL file contains seven read-only SELECT statements. The exact file was fetched back from GitHub (blob `a63a2681d1106ad71c86641d18ffdbefe9823da1`) and all seven statements were executed individually.

| Check | Result |
|---|---:|
| Qur'an verses | 6,236 |
| Surahs | 114 |
| Arabic text gaps | 0 |
| Nested English text gaps | 0 |
| Database transliteration gaps | 6,236 |
| Empty audio JSON objects | 6,236 |
| Non-object audio values | 0 |
| Per-Surah Ayah count/sequence mismatches | 0 |
| Verses linked to source imports | 6,236/6,236 |
| Dangling verse import links | 0 |
| Surahs linked to source imports | 114/114 |
| Source-import manifests | 18 |
| Manifests with NULL content hash | 18 |
| Encyclopedia tables with RLS | 20/20 |
| Encyclopedia tables with RLS disabled | 0 |

The source-import listing returned 12 completed QuranEnc English Saheeh v1.1.2 batches (6,236 imported, zero skipped) plus one failed zero-row initial attempt. The Prophet reference-index, Qur'anic supplication and Seerah reference-index manifests were also present. No import manifest or source-manifest JSON mentioned `ara-quran-la`; there is no transliteration import manifest.

## Seerah status cross-check

The same direct read-only Supabase run reconfirmed:
- Seerah events: 9.
- Missing event dates: 9.
- Missing Hijri dates: 9.
- Missing locations: 9.
- Missing historical source-import links: 6.

These fields remain unresolved rather than being inferred from secondary chronology. Existing source-reference work remains intact.

## Vercel production verification

- Current GitHub main at run start: `e0148bd7e73ec090f5b23eb0b638c19273e563ff`.
- Git-integrated production deployment for that exact SHA: `dpl_4RWt62jjVfc7MUkTHCyQGoJgq5MJ`.
- Direct deployment lookup: `READY`, target `production`, exact Git SHA match, `aliasError=null`.
- Deployment alias inventory lists all three official aliases: main application, team alias and main-branch alias.
- Independently resolving `mifask-islamic-encyclopedia-liha.vercel.app` returns this same deployment.
- Runtime error aggregation (24 hours): no clusters.
- Production error/fatal runtime logs (sampled 30 minutes): no entries.

These are scoped observations, not proof of zero defects. The latest documentation commit deployment is READY; the prior run's QUEUED status was stale and has now been superseded by direct deployment verification.

GitHub branch metadata reports main branch protection disabled. This was recorded as a repository governance observation; no branch-protection or workflow setting was changed.

## Change boundary

- Supabase writes: 0.
- Qur'an text/transliteration/audio data changed: 0.
- Source-import manifests or hashes changed: 0.
- DDL/RLS/grants/policies changed: 0.
- Credentials, billing, aliases or manual deployment promotions changed: 0.
- Authenticated reader tests remain SSO-blocked; no bypass.
- Historical Qur'an-import RLS restriction remains untouched.

## Next priorities

1. Obtain direct Tanzil transliteration-specific licensing clarification and reconcile the notice discrepancy.
2. Pin an immutable upstream source commit only after the rights/attribution basis is clear; then regenerate and verify all 114 manifest entries.
3. Keep runtime hash validation fail-closed; do not populate database transliteration fields until rights, provenance and edition are approved.
4. Recover original source artifacts before backfilling any of the 18 historical import hashes.
5. Continue Seerah chronology/source reconciliation without inventing dates or locations.
6. Continue Hadith rights/metadata, Prophet/Companion editorial review and approved-SSO reader regression.
