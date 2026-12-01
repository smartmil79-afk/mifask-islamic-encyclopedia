# Phase 17 — Adhkar, Qur'anic duas and Names of Allah source reconciliation

**Run:** 2026-12-01 22:01 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub pre-run main:** `d4f3ca253515f46f4871a913ad55924eb1949113`  
**Pre-run `docs/PHASE17_STATUS.md` blob:** `a92bb171903a968bcb7c437427d41e6ffaba1099`

## Executive result

The three datasets were reconciled against their pinned upstream source files and the live Supabase records. This was a read-only content/provenance audit. No religious content, source IDs, import manifests, hashes, or editorial statuses were changed.

- **Adhkar:** all 34 live rows exactly match the pinned Seen-Arabic English dataset across Arabic, transliteration, English translation, repetition count, source citation and audio URL. The database has source-order and dataset metadata, but no historical `source_import_id`.
- **Names of Allah:** all 99 live rows exactly match the pinned UmmahLibrary `asma.json` dataset for Arabic, transliteration and English meaning. All remain pending scholarly review. The upstream dataset contains no descriptions or reference arrays, so the 99 empty database explanation fields are not missing upstream content.
- **Qur'anic duas:** all 34 imported rows match the 34 QuranEnc manifest coordinates when the actual JSON object shape is used. All 40 Dua records, including six locally curated records without import IDs, resolve to canonical Qur'an verses.
- **Qur'an translation rights:** the QuranEnc manifest's no-modification/no-addition/no-deletion republishing terms remain in force. All 40 Dua transliteration fields are still empty; no transliteration was added.

## 1. Schema-first inspection

Inspected the live definitions of:

- `ie_adhkar`
- `ie_duas`
- `ie_names_of_allah`
- `ie_source_imports`
- `ie_sources`
- `ie_quran_verses`

Important data contracts confirmed:

- `ie_adhkar.source_refs` is a JSONB array; each of the 34 rows contains one string citation, not a URL.
- `ie_adhkar.metadata` stores `source_dataset`, `source_order`, `audio_url` and `verification_status`.
- `ie_duas.metadata.quran_reference` is a JSONB **object** with numeric `surah` and `ayah` members. The correct path is `metadata->'quran_reference'->>'surah'` and `...->>'ayah'`. Do not treat `metadata->>'quran_reference'` as a plain coordinate string.
- `ie_duas.translations` is JSONB with an English value at `translations->>'en'`.
- `ie_names_of_allah.meanings` is JSONB with English meaning at `meanings->>'en'`.
- `ie_quran_verses` uses the composite key `(surah_number, ayah_number)`; it has no surrogate `id` column.

No DDL or schema change was made.

## 2. Adhkar — exact upstream reconciliation

Pinned source:

- Repository: [Seen-Arabic/Morning-And-Evening-Adhkar-DB](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB)
- Source commit: `39d422fb3e3a6608b47a8f4e1040543220bfd215` (2026-11-19)
- `en.json` blob: `09605bb640c9f67c5c895926433f945b52edf420`
- `LICENSE` blob: `c8358b2fa3a3df40e88bbcf244f5ac11ccc184dc`
- `README_EN.md` blob: `516e01ada73507805da940dc10023e70c11f6b83`

The pinned English dataset contains 34 records, with unique order values 1–34. The live database contains 34 records with the same unique source-order range.

**Exact comparison result:**

| Field | Exact matches |
|---|---:|
| Arabic text | 34/34 |
| English transliteration | 34/34 |
| English translation | 34/34 |
| Repetition count | 34/34 |
| Source citation | 34/34 |
| Audio URL, including the missing value | 34/34 |

All 34 records identify `Seen-Arabic/Morning-And-Evening-Adhkar-DB` as their source dataset and are explicitly marked `source-imported-not-scholarly-verified`. Each has one string citation in `source_refs`. Source-order values are unique and contiguous from 1 to 34.

**Audio:** 33/34 records have an audio URL; all 33 use HTTPS and none use HTTP. One source record has no audio URL, and the live row matches that absence exactly. No audio URL was invented or filled.

**Historical lineage gap:** `source_import_id` is NULL on all 34 rows. The current pinned source file and row-level source order make the content reproducible, but they do not establish the original import event, time or source revision at insertion. No retrospective import ID or hash was fabricated.

### Licensing boundary

The repository declares MIT. Its README attributes the English translation and transliteration to Hisn Muslim and Sunnah and identifies the underlying books. The repository license is recorded as upstream evidence, but this audit does not independently establish rights for every underlying translation, Hadith text or audio asset. Redistribution/commercial-use clearance for those underlying works remains a separate review item.

## 3. Names of Allah — exact source comparison

Pinned source:

- Repository: [UmmahLibrary/ummah-library](https://github.com/UmmahLibrary/ummah-library)
- Source commit: `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a` (2026-11-24)
- Dataset version: `1.0.0`
- `packages/data/datasets/asma.json` blob: `98dcec486f2bc93557eccd0ae7be9a83ab955fd9`
- `packages/data/ATTRIBUTION.md` blob: `cff4b33253ad320f06e59a079273bb7b907d5dc7`

The source dataset and database each contain 99 numbered records, covering 1–99.

| Field | Exact matches |
|---|---:|
| Arabic | 99/99 |
| Transliteration | 99/99 |
| English meaning | 99/99 |

The upstream `asma.json` has no non-empty description fields and no per-name reference arrays. The database has no non-empty `explanation` fields either. Therefore the 99 empty explanations are not a missing-field defect relative to this source dataset.

The live metadata records:

- Review status: `pending scholarly review`
- Verification status: `source-imported-not-scholarly-verified`
- Enumeration note: `99-name traditional enumeration; list differences exist`

All 99 records have English meanings, transliteration and Arabic text. All 99 have NULL `source_import_id`. No source import manifest or historical source hash was inferred.

### Attribution and review boundary

UmmahLibrary's attribution identifies the Names as sourced from Qur'an and Sunnah and says the Arabic, transliteration and English meaning were extracted from `my-prayers/muslim-data-flutter` under Apache-2.0. The exact upstream Flutter repository LICENSE was fetched at commit `6df43672a5306ff6e19b1e29dacfe88cf6385ccb`; its blob is `ee03e3ba6fcf2aa9f93e3271546b94dc204a0c72`.

The live MIFASK metadata abbreviates this origin as `my-prayers/muslim-data`. The upstream attribution identifies the Flutter repository explicitly. This wording difference is documented, not silently rewritten.

UmmahLibrary explicitly leaves English-meaning wording pending scholar review before production launch. MIFASK's 99 rows therefore remain unverified.

## 4. Qur'anic duas — manifest and canonical verse reconciliation

Live QuranEnc manifest:

- Import ID: `eb0f23f9-a120-4802-93cf-bb65a41af345`
- Dataset: `quranic-duas-english-saheeh-v1`
- Version: `1.1.2`
- Publisher: Noor International Center
- Imported: 34/34; skipped: 0
- Manifest references: 34
- `content_hash`: NULL
- `source_manifest.source_hash`: NULL

**Manifest-to-row comparison:** 34/34 exact Surah/Ayah coordinate matches; unmatched manifest references=0; invalid JSON reference shapes=0.

**Canonical Qur'an resolution:**

| Cohort | Records | Object-shaped references | Canonical verse matches | Unresolved |
|---|---:|---:|---:|---:|
| QuranEnc imported | 34 | 34 | 34 | 0 |
| Local, no import ID | 6 | 6 | 6 | 0 |
| **Total** | **40** | **40** | **40** | **0** |

The six local records remain without historical import IDs. Their coordinates resolve, but no source lineage was inferred.

All 40 Dua rows have Arabic text and English translation. All 40 transliteration fields are empty.

The import manifest records these republishing conditions: no modification, addition or deletion; clearly cite publisher/source; mention version; retain transcript information; update to the latest source version; and avoid inappropriate advertisements alongside the translation. No translation or transliteration was added or altered.

### JSON-shape audit correction

An exploratory comparison initially returned 0/34 because it compared the JSON object through the text-extraction operator. The live schema/data inspection established that `metadata->'quran_reference'` is an object. Re-running the comparison against its `surah` and `ayah` members returned 34/34. The final committed SQL uses the correct object path. The earlier 0/34 result is not a data mismatch.

## 5. Duplicate-title and security checks

- Duplicate normalized titles across `ie_adhkar` and `ie_duas`: 0.
- Public Encyclopedia tables: 20.
- RLS enabled: 20/20.
- RLS disabled: 0.

Current Supabase advisors:

- Health lints: 0.
- Security: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings; one RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`; leaked-password protection disabled.
- Performance: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy findings.

No permissions, policies, functions, indexes, authentication settings or RLS settings were changed.

## 6. SQL execution and evidence

The committed SQL file contains eight SELECT statements. It was fetched back from GitHub by blob SHA `d348b669bfb2499165299ed08545756df8cd640f` and each statement was executed individually against live Supabase. Result: **8/8 successful**.

No writes occurred, so no write-triggered log entries are claimed.

## 7. GitHub and Vercel at run start

- Repository: `smartmil79-afk/mifask-islamic-encyclopedia`
- Default branch: `main`
- Pre-run main: `d4f3ca253515f46f4871a913ad55924eb1949113`
- Pre-run status blob: `a92bb171903a968bcb7c437427d41e6ffaba1099`
- GitHub Vercel status for pre-run main: success.

Production deployment:

- ID: `dpl_5obSzRuwVhqhQdyMmU1A19ocpPHG`
- Exact Git SHA: `d4f3ca253515f46f4871a913ad55924eb1949113`
- State: READY
- Target: production
- `aliasError`: NULL

The deployment record lists all three official aliases: main application, team alias and main-branch alias. The project alias inventory and direct main-hostname lookup agree.

Vercel 24-hour runtime-error aggregation returned no clusters. Sampled production error/fatal runtime logs for 30 minutes returned no entries. These are scoped observations, not a guarantee of zero defects.

No manual deployment, promotion, alias reassignment, quota workaround or billing change was used.

## 8. Change boundary and next priorities

**This run was read-only against Supabase.** Database writes=0; imports=0; content changes=0; import IDs/hashes/revisions changed=0; DDL=0; grants/policies/RLS changes=0.

Next priorities:

1. Obtain rights-holder clarification for underlying Hisn Muslim/Sunnah translation, Hadith text and audio before treating Adhkar redistribution as cleared.
2. Preserve the exact Seen-Arabic source revision and add a new import manifest only for a genuinely new, auditable import; do not backfill historical IDs.
3. Keep all 99 Names of Allah pending scholarly review; retain the traditional-enumeration caveat.
4. Keep QuranEnc translation unchanged under its recorded republishing conditions; investigate separately licensed transliteration.
5. Recover original source artifacts before filling historical hashes.
6. Continue Hadith edition/rights, Prophet, Seerah and Companion review.
7. Complete authenticated reader/CMS tests only through approved SSO access. SSO remains a blocker; no bypass was attempted.

