# Phase 17 — Qur'anic supplication reference-shape and reader regression

**Run:** 29 November 2026, 04:07 Africa/Lagos  
**Repository pre-run main:** `0d00494bc111e251c4de8c9336354967699f4988`  
**Supabase project:** `honsqapwikfghoubwhcf`

## Finding and correction

A prior Phase 17 note described `ie_duas.metadata.quran_reference` as a JSON-encoded string. A fresh direct query against the live database contradicts that description: **all 40 current Dua rows store this value as a JSON object**. The earlier string-shape note is superseded and should not be used for reader implementation decisions.

The current `app/duas/page.tsx` implementation expects an object with numeric `surah` and `ayah` members. It sorts using those members, creates local reader links from them, and supports both string and object forms for `translations.en`. This matches the live data shape.

## Schema-first verification

Verbose Supabase table metadata was inspected before querying:

- `public.ie_duas.metadata`: JSONB; `source_import_id`: UUID.
- `public.ie_quran_verses`: canonical key `(surah_number, ayah_number)`; `translations`: JSONB.
- Both tables have RLS enabled.

No schema, policy, grant or RLS changes were made.

## Direct Supabase results

A schema-aware aggregate query returned:

| Check | Result |
|---|---:|
| Dua records | 40 |
| Object-shaped Qur'an references | 40/40 |
| Numeric Surah/Ayah coordinates | 40/40 |
| Coordinates resolving to canonical Qur'an verses | 40/40 |
| Unresolved coordinates | 0 |
| Duplicate reference-coordinate groups | 0 |

The exception query returned **zero rows**. All 40 local references resolve to canonical rows in `ie_quran_verses`.

A separate coverage query reconfirmed 6,236 Qur'an verses, zero Arabic gaps, zero nested English-text gaps, 6,236 transliteration gaps and 6,236 empty persisted audio URL objects. This does not establish missing audio playback: the reader fetches recitation URLs on demand from AlQuran Cloud.

Hadith coverage remains unchanged: Malik 1,858 (29 Arabic gaps, 40 English gaps, 1,858 empty grading objects, 1,858 narrator gaps, 1,858 book-number gaps); Riyad 1,896 (zero Arabic/English gaps, 1,896 empty grading objects, 11 narrator gaps, 1,896 book-number gaps). All 18 import manifests still lack both `content_hash` and `source_manifest.source_hash`; 17 are completed and one is the historical failed zero-row attempt.

## Reader and navigation code review

Inspected:

- `app/duas/page.tsx` — object-shaped reference sorting, local Qur'an deep links, translation shape handling and QuranEnc edition notice.
- `app/quran/page.tsx` — local verse lookup uses the correct nested English path `translations?.en?.text`, local-search result mapping and online fallback.
- `scripts/route-smoke.mjs` — existing route/navigation and Qur'an/Hadith/import safety checks.

Added a static regression guard to the route smoke script so a future change that treats `metadata.quran_reference` as a string, drops the object coordinate fields, or removes the local reader link is caught during the build-time smoke check. This is a source-shape guard; the Supabase SQL audit separately verifies the live JSON values.

## Isolated test results

A non-persistent Vercel sandbox cloned the public GitHub main branch. The repository has no `package-lock.json` or npm shrinkwrap, so `npm ci` correctly refused to run. No lockfile was created or committed. Dependencies were installed in the disposable sandbox with `npm install --no-package-lock --ignore-scripts --no-audit --no-fund`.

Before the new guard was added, the existing route smoke check passed:

- 73 internal literal links scanned.
- 28 unique internal targets.
- 26 route templates.
- 0 dynamic hrefs skipped.
- Required header/footer links and category slugs passed.

TypeScript lint (`npm run lint`, which runs `tsc --noEmit`) passed with exit code 0. The new guard is to be re-run after the Git commit.

## Vercel production at run start

Direct deployment lookup confirms `dpl_9Cd1GNWvjUoVRvDf2Y8Zk5ZU76sv` is READY, target production, exact Git SHA `0d00494bc111e251c4de8c9336354967699f4988`. Independent alias lookups confirm all three official aliases resolve to that deployment:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

Supabase health advisor returned zero lints. Security advisor continues to report 30 anon-executable and 31 authenticated-executable SECURITY DEFINER functions, plus the default-deny reminder delivery table. Performance advisor continues to report 26 unindexed foreign keys, 18 RLS initialization-plan warnings, 9 unused-index notices and 18 multiple-permissive-policy warnings.

## Change boundary

This run adds a read-only SQL audit, an evidence report, and a build-time static regression guard. Supabase work is SELECT-only. No content, source, revision, import, hash, audio URL, schema, DDL, grant, RLS, policy, credential, billing, deployment-setting or alias change was made. The historical Qur'an-import RLS restriction remains untouched. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Next priorities

1. Keep the 40 Dua reference objects and their canonical matches intact; do not rewrite them as strings.
2. Continue licensed transliteration research for the 40 Duas and all 6,236 Qur'an verses.
3. Continue source-rights and edition review for Hadith and Adhkar.
4. Establish AlQuran Cloud reciter permissions and inspect CDN cache headers before considering audio caching.
5. Continue recovery of original import artifacts before adding hashes or historical import links.
6. Complete authenticated reader/CMS regression only after approved SSO access is available.


## SQL execution correction

The first execution of the committed SQL exposed an ambiguous unqualified `surah_number` reference in the aggregate because the parsed CTE was joined to `ie_quran_verses`, which has the same column names. The query failed read-only with PostgreSQL error 42702; no data was changed. The aggregate expression was corrected to qualify the parsed CTE columns as `p.surah_number` and `p.ayah_number`. The corrected SQL was committed in a follow-up commit, fetched back, and executed directly against Supabase. The final aggregate returned 40 object references, 40 numeric coordinates, 40 canonical verse matches, zero unresolved coordinates and zero duplicate reference groups; the exception query returned zero rows.


## Post-commit regression, build and CDN-header verification — 29 November 2026, 04:16 Africa/Lagos

- After the correction commit, the disposable sandbox fast-forwarded from pre-run main to a9b098a92b6ab443c44e06666af8c9d6545d8953. The updated node scripts/route-smoke.mjs passed with 73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped, and required navigation/category checks passing.
- npm run lint (tsc --noEmit) passed with exit code 0.
- npm run build passed with exit code 0 using Next.js 15.5.29. The route smoke prebuild passed; compilation succeeded; static generation completed 79/79 pages; page optimization and build traces completed. Next.js emitted the existing warning that an edge-runtime page is not statically generated; this did not fail the build.
- A non-authenticated HEAD probe for one AlQuran Cloud Alafasy audio URL returned API status 200 and CDN status 200 from cdn.islamic.network. Observed audio response headers: content-type audio/mpeg, cache-control max-age=6048000 (70 days), weak ETag, Last-Modified Mon, 17 Mar 2025 23:33:16 GMT, vary Accept-Encoding. This is one representative file probe, not a complete survey of all recitation assets. It shows the CDN already advertises long-lived browser/proxy caching for that file; no custom cache was added.
- The corrected SQL aggregate and exception query were executed separately from the fetched-back committed file. Aggregate: 40/40 object references, 40/40 numeric coordinates, 40/40 canonical verse matches, zero unresolved references, zero duplicate coordinate groups. Exception query returned an empty result.
- Final production after the correction commit: direct deployment lookup confirms dpl_7pgVWkpr3xKKvNaJmHGmKvwiP44W READY, target production, exact Git SHA a9b098a92b6ab443c44e06666af8c9d6545d8953. Independent direct lookups for the main, team and main-branch aliases all resolve to this deployment. Runtime error aggregation (24h) returned no clusters; production error/fatal logs (30m) returned no entries.
- No Supabase writes occurred. The sandbox was disposable and used no project credentials or secret environment variables.
