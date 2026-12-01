# Phase 17 — Prophet Qur'an-reference array, provenance and duplicate-integrity audit

**Run:** 1 December 2026, 18:46 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, default branch `main`  
**Pre-run main:** `fb8c056c9023b1041933044caf7054398a06eb85`  
**Pre-run status blob:** `657a864a34764db4c2f0c18f5e1785ee9e99db89`

## Executive result

The Prophet reference page currently contains 25 Prophet records and 171 raw Qur'an reference entries. The original completed import manifest declares 25 records and 25 selected references. The 171 current entries therefore include 146 supplemental entries marked `reference_index_only`; these additional array elements have no independent import manifest or per-element revision/provenance identifier.

The live page already groups entries by Surah/Ayah for presentation, deduplicates external URLs, and discloses raw source-entry and distinct-variant counts. The raw database arrays were not changed.

## Schema-first inspection

Verbose Supabase schema inspection confirmed:

- `public.ie_prophets`: `id`, `name`, `name_arabic`, `name_transliteration`, `quran_references jsonb NOT NULL`, `story`, `lessons jsonb NOT NULL`, `metadata jsonb NOT NULL`, `source_import_id uuid NULL`, `updated_at`.
- `public.ie_quran_verses`: canonical composite key `(surah_number, ayah_number)`; Arabic is non-null and translations are JSONB.
- `public.ie_source_imports`: import ID, dataset key/version/status, record counts, content hash and JSONB source manifest.
- All three inspected tables have RLS enabled. The wider public IE inventory remains 20/20 RLS-enabled.

A live sample confirmed `quran_references` is a JSON array of objects, `lessons` is an array and `metadata` is an object. No assumptions about JSON shape were made from older audit summaries.

## Direct Supabase findings

### Prophet rows and import manifest

- Prophet rows: **25**.
- Raw Qur'an reference array entries: **171**.
- Non-array reference roots: **0**.
- Non-array lesson roots: **0**.
- Non-object metadata roots: **0**.
- Missing row-level import links: **0**.
- Distinct row-level import IDs: **1**.
- All 25 rows use import ID `766f0bf6-ae2e-46d3-8bfe-4ba482fc52ad`.

The linked manifest is:

- Dataset key: `quran-prophets-reference-index-v1`.
- Version: `1.0`.
- Status: `completed`.
- Records total/imported/skipped: **25 / 25 / 0**.
- Manifest reference count: **25**.
- Entry type: `reference_index_only`.
- Content hash: NULL.
- Source manifest note: one selected reference per entry; no translated verse text copied into this index.
- Editorial status: `needs_editorial_review`.
- Verification status: `not_scholarly_verified`.

The row-level `source_import_id` links the Prophet row to the original import, but it cannot prove that every later JSON array element was part of that import. The additional 146 elements have no per-element import ID, timestamp, revision ID or source snapshot. Their historical origin cannot be established from the current manifest.

### Reference entry classification

- Original/legacy entries without `entry_type`: **25**.
- Original/legacy entries without per-reference `verification_status`: **25**.
- Supplemental `reference_index_only` entries: **146**.
- Supplemental entries explicitly marked `pending_review`: **146**.
- Every Prophet row remains `pending_editorial_review` and `not_scholarly_verified`.

The absence of a per-reference status on the 25 legacy entries is not evidence of verification. The enclosing Prophet records remain unverified.

### Canonical Qur'an reference validation

All **171/171** raw entries passed the structural and canonical checks:

| Check | Failures |
|---|---:|
| Non-object reference entries | 0 |
| Malformed Surah/Ayah coordinates | 0 |
| Coordinates absent from `ie_quran_verses` | 0 |
| External Quran.com URL mismatches | 0 |
| Display-label mismatches | 0 |
| Local-reader route mismatches | 0 |

The expected forms were checked against the stored coordinate:
- External URL: `https://quran.com/{surah}/{ayah}`
- Label: `Qur'an {surah}:{ayah}`
- Local reader: `/quran?surah={surah}&ayah={ayah}`

This proves coordinate existence and link consistency only. It does **not** establish that a verse is an appropriate scholarly reference for a Prophet, nor does it verify a story or lesson.

### Repeated coordinates

Grouping raw entries by Prophet ID and Surah/Ayah produced:

| Measure | Result |
|---|---:|
| Distinct Prophet/verse coordinate groups | 89 |
| Groups containing repeated coordinates | 70 |
| Excess entries beyond one per group | 82 |
| Groups whose repeated JSON objects are identical | 54 |
| Groups containing distinct metadata variants | 16 |
| Singleton groups | 19 |
| Raw entries belonging to duplicate groups | 152 |

These are repeated source-index coordinates, not automatically erroneous content. Some are exact duplicate JSON objects; others differ in metadata such as `entry_type` and `verification_status`. No row or array element was deleted, deduplicated or rewritten because the original per-entry lineage and revision snapshots are unavailable.

## Reader and navigation review

Current `app/prophets/page.tsx` blob: `e348040a587d3b6a5e94643ebc430e090ba237d7`.

The page:
- Groups references by `surah:ayah`.
- Displays one local reader link per coordinate.
- Deduplicates external URLs.
- Shows source-entry count and distinct source-record variant count.
- States that raw source records remain unchanged and editorial review is pending.
- Withholds story and lesson drafts from the public reference-only index.

Current `scripts/route-smoke.mjs` blob: `118ecc6655139a1187b5e6e86bbaa21564d28928`.

Existing Prophet smoke assertions already require the grouping helper, coordinate key, unique external URLs, local reader link, source-entry count, variant count, raw-source preservation notice and grouped rendering. No code change was needed in this run.

## Production health at audit time

The current verified production deployment was `dpl_9VpFYnQQaxgkms6N59JQZcfqAR1D`, READY on exact Git SHA `fb8c056c9023b1041933044caf7054398a06eb85`, target `production`, `aliasError=null`.

All three official aliases independently resolve to that deployment:
- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

GitHub's Vercel status for that SHA was `success`. Sampled production error/fatal runtime logs for the latest 30-minute window returned no entries. The separate 24-hour runtime-error aggregation endpoint returned a transient unusable-response error; no zero-cluster claim is made for that aggregation.

## Change boundary

- SQL statements: 7 read-only SELECTs.
- Supabase writes/imports/backfills: 0.
- DDL, grants, RLS, policies, functions or triggers changed: 0.
- Prophet reference arrays, metadata, stories or lessons changed: 0.
- Historical source hashes or revisions fabricated: 0.
- SSO bypasses, credentials, billing changes, manual deployment promotions or alias reassignment: none.

## Next priorities

1. Recover original source files or revision history for the 146 supplemental reference entries before attributing them to an import or editing their metadata.
2. Design per-reference provenance that records source revision, source URL, edition/version, review state and immutable revision identity for future additive changes.
3. Preserve the 82 excess repeated coordinate entries until qualified editorial review determines whether exact duplicates and metadata variants have distinct meaning.
4. Keep all 25 Prophet drafts unverified; canonical verse existence is not scholarly verification.
5. Retain the current grouped public presentation and regression assertions.
6. Continue Qur'an transliteration licensing, Hadith rights/metadata, Seerah and Companion review without incompatible imports.
7. Keep the historical Qur'an-import RLS restriction unchanged; authenticated CMS/reader tests remain SSO-blocked.
