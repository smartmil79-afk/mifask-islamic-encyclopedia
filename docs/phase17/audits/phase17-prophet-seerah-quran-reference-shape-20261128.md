# Phase 17 — Prophet and Seerah Qur'an-reference shape audit

**Audit date:** 2026-11-28  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit SQL:** [phase17-prophet-seerah-quran-reference-shape-20261128.sql](./phase17-prophet-seerah-quran-reference-shape-20261128.sql)  
**Execution:** exact committed SQL fetched from GitHub and executed directly against Supabase after schema inspection.

## Executive result

The Prophet and Seerah reference fields use structured JSON objects, not strings. A previous generic JSON-type check that described the 171 Prophet references as “non-string” was not a defect finding; objects are the intended shape. This audit corrects that classification and validates the object fields against the canonical local Qur'an verse table.

### Prophet records

- Records: **25**
- Non-empty stories: **25/25**
- Non-empty lessons arrays: **25/25**
- Source-import linked: **25/25**
- Qur'an reference objects: **171**
- Object items: **171/171**
- Missing URLs, coordinates, labels or local-reader links: **0**
- Unresolved canonical verse coordinates: **0**
- Quran.com URL-coordinate mismatches: **0**
- Local reader-coordinate mismatches: **0**

The 171 references resolve against `ie_quran_verses(surah_number, ayah_number)`. This is a structural/reference-integrity check, not a scholarly verification of the associated biography prose or interpretation.

### Seerah records

- Events: **9**
- Non-empty descriptions: **9/9**
- Source-import linked: **3/9**
- Source reference objects: **14**
- Qur'an references: **11**
- Tafsir references: **3**

All 11 Qur'an references have structured Surah/ayah coordinates, URLs, labels and local-reader links. All 11 resolve to canonical local Qur'an verses; URL and local-reader coordinates match.

The remaining three references are explicitly typed `tafsir`, not `quran`. They contain source URLs and titles for abridged Tafsir Ibn Kathir pages. They are not expected to have the same coordinate keys as the Qur'an-reference objects. All three have non-empty URLs and titles.

The three Tafsir references belong to the Ahzab/Khandaq, Badr and Uhud event records. Their URLs/titles include verse ranges, but the event source object does not store a separate normalized Surah/ayah range. This is a metadata-normalization opportunity, not a broken Qur'an link. Any additive normalization should preserve the existing URL, title, kind and original reference object.

## Schema evidence

Verbose Supabase schema inspection confirmed:

- `ie_prophets.quran_references` is `jsonb`, default `[]`.
- `ie_prophets` also has `story`, `lessons`, and `source_import_id`.
- `ie_seerah_events.source_refs` is `jsonb`, default `{}`.
- `ie_seerah_events` also has `description` and `source_import_id`.
- Canonical Qur'an verse key is `ie_quran_verses(surah_number, ayah_number)`.

The actual JSON examples were inspected before writing the audit. The audit safely guards array expansion and uses the actual composite verse key.

## Direct SQL results

| Content type | Reference kind | Items | Canonical matches | Missing required fields | URL/local coordinate mismatches |
|---|---|---:|---:|---:|---:|
| Prophets | Qur'an | 171 | 171 | 0 | 0 |
| Seerah | Qur'an | 11 | 11 | 0 | 0 |
| Seerah | Tafsir | 3 | Not a verse-coordinate reference | 0 URLs/titles | Not applicable |

The exact committed audit SQL was fetched back from GitHub. Its content-record coverage section returned 25/25 Prophet stories, lessons and import links; and 9/9 Seerah descriptions, 3/9 Seerah import links and 14 Seerah source references. Its reference-shape section was separately executed and returned the grouped results above.

## Editorial and safety boundary

- All 25 Prophet records remain pending editorial review/unverified.
- All 9 Seerah records remain pending editorial review/unverified.
- No Qur'an, Tafsir or Seerah text was added or changed.
- No reference object was rewritten.
- No source-import record was fabricated.
- No database writes, DDL, RLS, policy or grant changes were performed.
- The historical Qur'an-import RLS restriction remains unchanged.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Recommended next steps

1. Preserve the current 171 Prophet and 11 Seerah Qur'an reference objects; all passed coordinate and link checks.
2. Consider additive structured range metadata for the three Seerah Tafsir references only after source/editorial review. Preserve their original `kind`, `url` and `title`.
3. Reconcile the six Seerah records without source-import links using original source artifacts; do not create historical import records from inference.
4. Keep all Prophet and Seerah content unverified until qualified editorial review.
