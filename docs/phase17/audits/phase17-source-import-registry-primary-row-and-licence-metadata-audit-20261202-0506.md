# Phase 17 — source-import registry, primary-row counts and rights-metadata audit

**Run:** 2026-12-02 05:06 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub branch before audit:** `main` at `6b1f85517e289662a11cdd244c97213e5a67b4e0`

## Scope and method

This was a schema-first, read-only reconciliation of the 18 rows in `public.ie_source_imports` against all ten public Encyclopedia content tables that expose `source_import_id`.

Before data queries, `information_schema.columns` was inspected for the exact columns and types. The audited source pointer is nullable UUID; `ie_source_imports.source_manifest` is JSONB; the registry stores `dataset_key`, `status`, `records_total`, `records_imported`, `records_skipped` and nullable `content_hash`.

The final SQL file contains ten SELECT statements. It was fetched back from GitHub and all ten statements were executed individually against live Supabase. Final SQL blob: `b2ad8e3c173121fcba94e76fcba73dbca7618d1d`.

## Results

### Registry and primary content counts

- Import registry rows: **18**.
- Completed imports: **17**.
- Failed imports: **1**.
- Partial/running/pending imports: **0**.
- Primary content-count mismatches among completed imports: **0**.
- Total primary imported records across completed imports: **10,052**.
- Orphaned `source_import_id` references across all ten audited tables: **0**.

The failed record is the initial QuranEnc English Saheeh v1.1.2 Surah 1–10 attempt. It has `records_total=0`, `records_imported=0`, and zero linked content rows. The later successful Surah 1–10 batch remains the counted completed batch.

### Why aggregate linked-row totals exceed manifest records

The import pointer is also attached to associated metadata rows. Those are not additional primary imported records:

- Each QuranEnc batch links its primary `ie_quran_verses` rows and corresponding `ie_quran_surahs` metadata rows. Across completed batches there are 6,236 primary verses and 114 Surah metadata rows.
- Six locally curated Qur'anic Dua records are linked to the exact Quran verse import batches matching their canonical verse coordinates and source text. They are additional related rows, not extra QuranEnc imported verses.
- Malik and Riyad each link their primary Hadith records plus one `ie_hadith_collections` metadata row. `ie_hadith_books` has zero rows for these imports.

Therefore, comparing the sum of every linked table row directly to `records_imported` would incorrectly report false count mismatches. The correct primary-table comparisons all match exactly.

### Quran batch coverage

- Completed QuranEnc batches: **12**.
- Valid batch ranges: **12/12**.
- Overlapping completed ranges: **0**.
- Invalid ranges: **0**.
- Actual verse rows equal each batch's `records_imported`: **12/12**.
- Actual Surah metadata rows equal the number of Surahs in each batch range: **12/12**.
- Completed ranges cover Surahs 1–114 continuously.
- The failed initial 1–10 attempt has no linked rows and is not treated as a completed overlapping range.

### Hadith sidecar reconciliation

| Dataset | Primary Hadith rows | Collection metadata rows | Book rows | Manifest imported |
|---|---:|---:|---:|---:|
| Malik | 1,858 | 1 | 0 | 1,858 |
| Riyad | 1,896 | 1 | 0 | 1,896 |

The one collection row per dataset explains why aggregate linked rows are one higher than the primary record count. It is not a duplicate Hadith.

### Source hashes and licence metadata

| Registry field | Missing |
|---|---:|
| `content_hash` | 18/18 |
| `source_manifest.source_hash` | 18/18 |
| `source_manifest.license_terms_url` | 17/18 |
| `source_manifest.terms` note | 5/18 |

The one import with a `license_terms_url` is the Quranic Dua import. The five manifests without a terms note are Malik, the Prophet index, the Quranic Dua import, Riyad and the Seerah index.

All 12 completed QuranEnc batch manifests have a terms note but lack a `license_terms_url`, despite the current importer source code now defining one. This is a historical manifest gap. The current code is not proof that the URL was recorded at the time of each historical import.

No missing licence URL, terms note, hash or historical provenance was backfilled. The original source response bytes and contemporaneous import artifacts are unavailable, and current database rows must not be hashed and presented as historical source hashes.

### RLS

Direct catalog query: **20** public `ie_*` tables, **20** with RLS enabled, **0** disabled.

## Safety boundary

- Database writes: 0.
- Imports/backfills: 0.
- DDL, grants, policy changes and RLS changes: 0.
- Religious text, translations, references and editorial verification statuses changed: 0.
- No historical hashes or licence clearance were fabricated.
- Historical Qur'an-import RLS restriction remains unchanged.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass attempted.

## Interpretation and next actions

The import registry's primary content counts are internally consistent. The previously observed aggregate row excess is explained by explicitly linked metadata sidecars and six Dua provenance links, not by duplicate primary content.

The outstanding registry weakness is source-governance metadata: all 18 imports lack source hashes, 17 lack a terms URL and five lack a terms note. Recover original source artifacts and contemporaneous licence records before making historical manifest amendments. Do not infer rights from the current importer implementation.

Continue Hadith, Prophet, Seerah, Adhkar and Names of Allah provenance work without fabricating import lineage.
