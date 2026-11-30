# Phase 17 — Adhkar source reconciliation and Qur'anic dua reference audit

**Execution:** 30 November 2026, 22:10 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit SQL:** [`docs/phase17/audits/phase17-adhkar-source-reconciliation-and-dua-reference-audit-20261130-2210.sql`](./phase17-adhkar-source-reconciliation-and-dua-reference-audit-20261130-2210.sql)

## Scope and schema-first review

Inspected the live columns in `ie_duas`, `ie_adhkar`, and `ie_source_imports` before querying data. Confirmed that `ie_duas` has a scalar text `source_reference` column and JSONB `translations` / `metadata`; it does **not** have `source_refs`. Confirmed that `ie_adhkar` has JSONB-array `source_refs`, JSONB `translations` / `metadata`, and nullable UUID `source_import_id`. The source-import table contains `dataset_key`, import counts, nullable `content_hash`, and JSONB `source_manifest`.

No DDL, migration, policy, grant, or database write was performed.

## 1. Adhkar source snapshot comparison

The database identifies all 34 rows as `Seen-Arabic/Morning-And-Evening-Adhkar-DB`, with unique `source_order` values 1–34. I fetched the upstream `en.json` at tag `v1.0.2` and compared it against all 34 Supabase rows by source order.

| Upstream artifact | Ref / blob |
|---|---|
| Repository | [Seen-Arabic/Morning-And-Evening-Adhkar-DB](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB) |
| Data tag | `v1.0.2` |
| `en.json` blob | `09605bb640c9f67c5c895926433f945b52edf420` |
| `LICENSE` blob | `c8358b2fa3a3df40e88bbcf244f5ac11ccc184dc` |
| `README_EN.md` blob | `8899a0f1de531f186f2c444a2c26777722a48f9b` |

All 34 upstream entries and 34 database rows matched exactly on the compared fields: Arabic content, English translation, transliteration, repetition count, count description, textual source, hadith text, virtue/context, audio URL, and source-dataset label. Mismatches=0; missing source orders=0.

The upstream repository's LICENSE and README declare MIT. The README attributes English translation/transliteration to Hisn Muslim and Sunnah and names the underlying Hisn al-Muslim and commentary works. The pinned MIT declaration is useful licence evidence for the dataset repository, but MIFASK retains those source attributions and does not treat the repository licence as scholarly verification or as proof that every third-party underlying text has separately confirmed rights.

## 2. Duplicate-content finding — preserved

One normalized Arabic-text duplicate group exists: database records `morning-evening-28` and `morning-evening-32`, source orders 28 and 32. The same Arabic text also appears at both source orders in the fetched upstream file.

These are **not identical complete records**: the upstream entries differ in repetition count, count description, virtue/context, source citation, type, audio URL, and associated hadith text. The matching fields are Arabic content, English translation, transliteration, and vocabulary explanation. This is an upstream repeated-text case with different contextual metadata, not a safe candidate for automatic row deletion. Both records were preserved.

## 3. Supabase Adhkar coverage and provenance

| Check | Direct result |
|---|---:|
| Adhkar rows | 34 |
| Arabic gaps | 0 |
| Transliteration gaps | 0 |
| Category gaps | 0 |
| Unique source orders | 34 (1–34) |
| Non-empty textual source references | 34/34 |
| Rows labelled with the upstream dataset | 34/34 |
| Rows marked pending scholarly review | 34/34 |
| Rows marked not scholarly verified | 34/34 |
| Rows missing `source_import_id` | 34 |
| Matching Adhkar import manifest in `ie_source_imports` | 0 |

The `source_refs` values are one-element arrays of non-empty textual citations, not structured objects with URL/title/locator keys. That matches the upstream `source` field's textual-reference model, but limits machine navigation to exact source pages.

Although the current tagged source snapshot matches the database across the compared fields, the original MIFASK import manifest is absent and the database does not pin the source tag/blob. I did **not** retroactively assign an import ID, import date, content hash, or revision. The source match is a present-day reconciliation, not proof that v1.0.2 was the historical import revision.

## 4. Qur'anic supplications

| Check | Direct result |
|---|---:|
| Dua rows | 40 |
| Arabic gaps | 0 |
| Transliteration gaps | 40 |
| Non-empty scalar source references | 40 |
| Rows linked to the completed QuranEnc import | 34 |
| Rows without an import link | 6 |
| Translation JSON shape | Object for all 40 |
| `metadata.quran_reference` JSON shape | Object for all 40 |

The 34 linked rows point to the completed QuranEnc English Saheeh v1.1.2 manifest (34 imported, 0 skipped; publisher Noor International Center). Its recorded `license_terms_url` currently points to the translation browse page rather than the dedicated terms page. This metadata discrepancy remains unmodified pending a controlled correction.

The six local/reference-only rows have `source_import_id` NULL. Each has a JSON-object Qur'an coordinate, a pending review status, and a scalar source label. All six coordinates resolve to a canonical row in `ie_quran_verses`; Arabic and nested English text are present; each scalar source label matches the stored Surah/Ayah metadata. These six rows remain pending review. No import lineage was inferred.

The 40 transliteration gaps remain a real reader-coverage gap. The 34-row QuranEnc English Saheeh source used here is a translation dataset, not a transliteration source; no transliteration was fabricated or imported.

## 5. Security and project integrity

The direct project-wide inventory returned 20 public `ie_*` tables, all 20 with RLS enabled and zero disabled. The historical Qur'an-import RLS restriction remains untouched.

## 6. Change boundary

- SQL statements fetched back from GitHub and executed individually: 9/9 successful, read-only.
- Supabase writes: 0.
- Adhkar / dua text or metadata changes: 0.
- Import-manifest or `source_import_id` backfills: 0.
- Historical hashes / revisions created: 0.
- DDL, RLS, grants, policies, auth, credentials, billing, or Vercel aliases changed: 0.
- Authenticated reader/CMS tests remain SSO-blocked; no bypass attempted.

## Next actions

1. Recover the original Adhkar import artifact/manifest before assigning historical `source_import_id` values or hashes.
2. Keep both source-order 28 and 32 records until a qualified reviewer decides whether their distinct contextual metadata is intentional.
3. Keep all 34 Adhkar records in pending scholarly review / not scholarly verified status.
4. Correct the QuranEnc supplication manifest's terms URL only through a reviewed, additive metadata change with before/after evidence.
5. Source and license a separate transliteration edition before filling the 40 dua transliteration gaps.
6. Preserve the six local Qur'anic dua entries as unlinked historical records until their original provenance is recovered.
