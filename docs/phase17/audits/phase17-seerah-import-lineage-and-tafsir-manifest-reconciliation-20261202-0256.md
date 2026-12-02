# Phase 17 — Seerah source-import provenance and reference-manifest reconciliation

**Run:** 2 December 2026, 02:56 Africa/Lagos  
**Project:** Supabase `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia` (`main`)

## Executive result

The nine live Seerah event records contain 11 Qur'an references and three Tafsir references. All 11 Qur'an coordinates resolve to canonical rows in `ie_quran_verses`, and all 11 local reader paths match their coordinates. However, six of the nine events have no `source_import_id`, and one of the three event-level Tafsir URLs is absent from the only Seerah import manifest.

These are provenance gaps, not evidence that the associated religious references are false. No event dates, historical import IDs, source records, or scholarly approvals were invented.

## Schema-first inspection

Inspected `information_schema.columns` for `public.ie_seerah_events`. The live shape is:

- `id`, `title`, `event_date`, `hijri_date`, `description`, `location`: text fields (event_date/hijri_date/description/location nullable).
- `source_refs`, `metadata`: non-null JSONB.
- `source_import_id`: nullable UUID.
- `updated_at`: non-null timestamptz.

The audit treats `source_refs` as a JSONB array, distinguishes `kind='quran'` from `kind='tafsir'`, and resolves Qur'an coordinates against the actual local verse table.

## Live Seerah coverage

| Measure | Live result |
|---|---:|
| Event rows | 9 |
| Non-empty descriptions | 9 |
| Missing source-import links | 6 |
| Rows with event_date | 0 |
| Rows with hijri_date | 0 |
| Editorial/verification status exceptions | 0 |
| Qur'an references | 11 |
| Tafsir references | 3 |
| Malformed Qur'an coordinates | 0 |
| Qur'an coordinates unresolved locally | 0 |
| Local-reader path mismatches | 0 |

All nine records remain marked `needs_editorial_review` and `not_scholarly_verified`. Dates remain blank; this audit did not infer chronology.

## Exact import reconciliation

The three linked event rows are:

- `quran-event-ahzab`
- `quran-event-badr`
- `quran-event-uhud`

All three point to import `2f6d9f4e-06ae-43f5-949e-2a11ea5eb332`:

- Dataset: `seerah-quran-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- Manifest records_total/imported/skipped: `3 / 3 / 0`
- Manifest Qur'an reference_count: `5`
- Manifest external_sources: `2`

The six rows without import links are:

- `quran-event-conquest`
- `quran-event-hijrah`
- `quran-event-hudaybiyyah`
- `quran-event-hunayn`
- `quran-event-isra`
- `quran-event-tabuk`

Their current source_refs and draft metadata identify Qur'an verse links and draft descriptions, but no independent source-import row or original import artifact establishes their historical ingestion. The existing three-record import manifest cannot safely be stretched to cover these six additional rows.

## Tafsir manifest discrepancy

The event rows contain three Tafsir URLs. The historical import manifest records two:

1. Uhud — Tafsir Ibn Kathir (abridged), Ali 'Imran 3:121–123.
2. Al-Ahzab/Al-Khandaq — Tafsir Ibn Kathir (abridged), Al-Ahzab 33:9–10.

The following event-level reference is present on the Badr row but absent from the manifest's `external_sources` array:

- Event: `quran-event-badr`
- URL: https://quran.com/ms/3%3A123/tafsirs/ar-tafsir-ibn-kathir
- Label: Tafsir Ibn Kathir (abridged) — 3:123

The current database row is evidence that this URL is attached to the Badr draft today. It is not proof that it was present in the original import payload. The historical manifest was not rewritten. A future correction should use an explicit, timestamped provenance amendment or a recovered original artifact, not silently backfill the historical manifest.

## Security and operational boundary

- All 20 public `ie_*` tables have RLS enabled; zero are RLS-disabled.
- No database writes, imports, DDL, grants, policies, or RLS changes were made.
- The historical Qur'an-import RLS restriction remains unchanged.
- Authenticated reader/CMS regression remains SSO-blocked; no bypass was attempted.
- Runtime log and error-aggregation APIs returned HTTP 403 during this run. This is an access failure, not evidence of zero production errors. No retry was made against the same denied endpoints.
- No manual Vercel deployment, promotion, alias reassignment, billing change, credential use, or quota workaround occurred.

## Reproducibility

The accompanying SQL file contains nine read-only SELECT statements covering the live schema, event coverage, row-to-import reconciliation, the historical manifest, reference-kind counts, canonical Qur'an resolution, local-reader path integrity, Tafsir-manifest discrepancy, and IE-table RLS status. Each statement is intended to be executed independently against the production project.

## Next actions

1. Recover original source/import artifacts for the six unlinked event rows before assigning import lineage.
2. Preserve the Badr Tafsir URL as a current event-level reference; reconcile it with the original import artifact before any historical manifest amendment.
3. Keep all nine Seerah records in editorial review and unverified state.
4. Do not infer event dates from the Qur'an references.
5. Continue source-aware revision history and reviewer-authorization remediation.
