# Phase 17 — supplication provenance, rights and canonical Qur'an reference audit

**Run:** 29 November 2026, 01:36 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub branch before audit commit:** `main` at `9a4523f75c44e1b101be20391774c364e045c8ee`  
**Scope:** read-only database verification plus pinned upstream repository comparison. No content was imported or modified.

## Executive findings

1. **Adhkar:** all 34 database records map by unique `metadata.source_order` 1–34 to the pinned Seen-Arabic dataset revision `39d422fb3e3a6608b47a8f4e1040543220bfd215`. A programmatic comparison against the upstream `ar.json` and `en.json` arrays found exact NFC-normalized matches for Arabic text, English translation, transliteration and repetition count on all 34 records (34/34 in each field). This is a source-data match, not scholarly verification. All 34 remain `pending scholarly review` and `source-imported-not-scholarly-verified`; all 34 have source-reference arrays and source-order metadata, but none has an `source_import_id`.
2. The upstream repository has an MIT `LICENSE`, but its README says the English translation and transliteration come from Hisn Muslim and Sunnah.com and identifies Hisn al-Muslim as a book source. The repository licence alone does not establish that the underlying third-party text/translation rights are cleared for MIFASK redistribution. No new import or source-import manifest was created.
3. **Names of Allah:** 99/99 rows have transliteration and non-empty metadata. Their source claim is “UmmahLibrary dataset; attribution points to my-prayers/muslim-data (Apache-2.0)”, with pending scholarly review and not-scholarly-verified status. The exact GitHub repository path `my-prayers/muslim-data` returned 404, and repository search did not find that exact repository. The Apache-2.0 claim could not be independently verified. All 99 lack `source_import_id`, source URL metadata and explicit rights metadata. No substitute repository was assumed.
4. **Qur'anic supplications:** 40 rows total. Thirty-four are linked to the `quranic-duas-english-saheeh-v1` manifest. All 34 match the expected dataset key, translation version, licence-terms URL and normalized publisher; their row-level source URL is the QuranEnc host root while the manifest URL is the English Saheeh browse page, so the host comparison matches 34/34. The earlier raw-string URL/publisher comparison is a false-positive mismatch; the fields are consistent after comparing their intended scope/label.
5. The other six rows (`quran-17-24`, `quran-26-83`, `quran-26-84`, `quran-26-85`, `quran-27-19`, `quran-3-38`) are local Qur'an-reference records, not evidence of a missing QuranEnc import batch. All six coordinates resolve to canonical `ie_quran_verses` rows with Arabic and English text. Their metadata labels a local Qur'an dataset and the QuranEnc English Saheeh v1.1.2 edition, but there is no source URL, licence-terms URL or import ID. Keep them as reference-only, pending review; do not invent import lineage.
6. Transliteration remains missing for all 40 `ie_duas` rows. The 34 Adhkar records have transliteration (and exact pinned-upstream matches); all 99 Names of Allah records have transliteration.
7. All 18 import manifests still have NULL `content_hash`; all 18 also have no populated `source_manifest.source_hash`. No hashes were fabricated.

## Schema and direct Supabase evidence

The schema was inspected before SQL authoring. Confirmed fields include:
- `ie_adhkar`: `arabic`, `transliteration`, `translations` (JSONB), `source_refs` (JSONB), `metadata` (JSONB), `source_import_id`.
- `ie_duas`: `source_reference`, `translations`, `metadata`, `source_import_id`.
- `ie_names_of_allah`: `transliteration`, `meanings`, `metadata`, `source_import_id`.
- `ie_source_imports`: `source_name`, `source_site`, `source_path`, `dataset_key`, `import_version`, `content_hash`, `source_manifest`.

Direct query results:
- `ie_adhkar`: 34 records; 34 unique source orders (1–34); Arabic 34/34; English translation 34/34; transliteration 34/34; non-empty source references 34/34; Hadith text 33/34; audio URL 33/34; pending review 34/34; not scholarly verified 34/34; source-import column links 0/34.
- `ie_names_of_allah`: 99 records; transliteration 99/99; metadata 99/99; source-import links 0/99; source URL fields 0/99; explicit rights fields 0/99.
- `ie_duas`: 40 records; source-import links 34/40; transliteration 0/40. The six unlinked Qur'an-coordinate records all resolve to canonical verses; their `source_reference` and metadata review state were retained.
- QuranEnc supplication manifest: source `https://quranenc.com`, browse/licence page `https://quranenc.com/en/browse/english_saheeh`, publisher `Noor International Center`, version `1.1.2`, translation key `english_saheeh`. The 34 linked rows have matching version and terms URL; normalized publisher matches 34/34.
- `ie_quran_verses.translations->'en'` is a JSON object; canonical English text is checked at `translations->'en'->>'text'`. The six local pointers were validated against canonical Surah/Ayah coordinates.
- The dedicated import `content_hash` and manifest `source_hash` are both absent across all 18 manifests.

The exact SQL file was fetched back from GitHub and executed statement-by-statement against Supabase. All statements are SELECT-only.

## Pinned upstream evidence

- Repository: [Seen-Arabic/Morning-And-Evening-Adhkar-DB](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB)
- Exact revision: [`39d422fb3e3a6608b47a8f4e1040543220bfd215`](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/commit/39d422fb3e3a6608b47a8f4e1040543220bfd215)
- [English README at the pinned revision](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/README_EN.md)
- [MIT LICENSE at the pinned revision](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/LICENSE)
- Upstream `en.json` and `ar.json` each contain 34 records. The README attributes English translation/transliteration to Hisn Muslim and Sunnah.com and identifies Hisn al-Muslim as a book source. Rights for underlying works/translations remain a separate review item.
- Exact metadata attribution path `my-prayers/muslim-data` was not found via GitHub repository API/search. Related repositories with different names were not treated as substitutes.

## Vercel production at audit start

- Deployment `dpl_5Rtpn9mZN7bLsenv5za5D5ohuck7` directly fetched as `READY`, target `production`, exact Git SHA `9a4523f75c44e1b101be20391774c364e045c8ee`.
- All three aliases were independently resolved to that same deployment: main app, team alias, and main-branch alias.
- Build log: Next.js 15.5.29; optimized compilation successful; static generation completed 79/79; route/navigation smoke check passed (73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped). A non-blocking edge-runtime static-generation warning and npm `cache-dir` deprecation warning remain.
- Runtime error aggregation (24h): no clusters. Production error/fatal logs (30m): no entries.
- Authenticated reader/CMS regression remains SSO-blocked; no bypass attempted.

## Change boundary and next actions

- No database writes, content imports, source-import links, revisions, DDL, grants, RLS changes, credentials, billing changes or deployment/alias mutations.
- Historical Qur'an-import RLS restriction remains untouched.
- Do not create an Adhkar source-import manifest retroactively: the exact source match supports attribution but does not prove which historical import operation created the rows.
- Obtain written/clear rights for the underlying Hisn al-Muslim/Sunnah.com content before further distribution of the Adhkar dataset.
- Resolve the exact source repository/revision and Apache-2.0 claim for Names of Allah; retain all 99 records as pending/unverified.
- Keep the six local Qur'an-reference supplications distinct from the 34-record QuranEnc import; obtain explicit source/rights provenance before any new translation or import.
- Source transliteration for the 40 Duas remains unfilled; no substitute transliteration was fabricated.
