# Phase 17 — Seerah Qur'an-reference manifest scope and lineage audit

**Execution date:** 29 November 2026, 12:45 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Scope:** Read-only source-lineage and canonical Qur'an-reference verification. No database writes.

## Executive findings

- The Seerah reference index contains 9 rows. Three rows are linked to the completed `seerah-quran-reference-index-v1` import manifest; six are not linked to any source-import manifest.
- All 11 Qur'an coordinates stored across the nine event rows resolve to canonical rows in `ie_quran_verses`.
- All 11 Qur'an external URL shapes and all 11 local reader paths match the stored Surah/Ayah coordinates.
- The three manifest-linked event rows contain five Qur'an references and three distinct Tafsir reference entries.
- The manifest records 3 imported event records, 5 Qur'an references, and 2 external-source URLs. A comparison found three distinct Tafsir URLs in the linked rows, one of which is not represented in the manifest's `external_sources` array.
- The six unlinked records are explicitly marked as reference-index-only, with no narrative or chronology supplied and `not_scholarly_verified` status. Each has one Qur'an reference and no Tafsir reference.
- No import IDs were inferred, no manifest was expanded, and no Seerah record was modified.

## Schema-first inspection

The verbose Supabase table inventory was inspected before SQL execution.

| Table | Relevant columns and types | RLS |
|---|---|---|
| `public.ie_seerah_events` | `id` text; `source_refs` jsonb; `metadata` jsonb; `source_import_id` uuid | Enabled |
| `public.ie_source_imports` | `id` uuid; `dataset_key` text; `source_manifest` jsonb; record counts/status | Enabled |
| `public.ie_quran_verses` | canonical primary key `(surah_number, ayah_number)` | Enabled |

The inspected foreign key is `ie_seerah_events.source_import_id -> ie_source_imports.id`. All 20 public encyclopedia tables remain RLS-enabled. No DDL, grants, policies or RLS settings were changed.

## Direct Supabase results

### Overall coverage

| Metric | Result |
|---|---:|
| Seerah events | 9 |
| Manifest-linked events | 3 |
| Events without manifest link | 6 |
| Array-shaped source_refs | 9 |
| Reference-index-only entries | 9 |
| Explicitly not scholarly verified | 9 |

### Per-event source/reference audit

| Event ID | Import linked | Qur'an refs | Tafsir refs | Canonical verse matches | URL/path mismatches |
|---|---:|---:|---:|---:|---:|
| `quran-event-ahzab` | Yes | 2 | 1 | 2 | 0 |
| `quran-event-badr` | Yes | 1 | 1 | 1 | 0 |
| `quran-event-conquest` | No | 1 | 0 | 1 | 0 |
| `quran-event-hijrah` | No | 1 | 0 | 1 | 0 |
| `quran-event-hudaybiyyah` | No | 1 | 0 | 1 | 0 |
| `quran-event-hunayn` | No | 1 | 0 | 1 | 0 |
| `quran-event-isra` | No | 1 | 0 | 1 | 0 |
| `quran-event-tabuk` | No | 1 | 0 | 1 | 0 |
| `quran-event-uhud` | Yes | 2 | 1 | 2 | 0 |
| **Total** | **3/9** | **11** | **3** | **11** | **0** |

The 11 Qur'an reference entries all matched canonical `ie_quran_verses` rows. Unresolved coordinates: 0. External Quran.com URL-shape mismatches: 0. Local reader path mismatches: 0.

These checks establish coordinate and link consistency only. They do not independently establish the historical or exegetical suitability of each event association.

## Manifest reconciliation

The existing import manifest has:

- Dataset key: `seerah-quran-reference-index-v1`
- Status: `completed`
- `records_total = 3`
- `records_imported = 3`
- `reference_count = 5`
- `external_sources` entries: 2

The three linked event rows contain five Qur'an references, matching the manifest's reference count. They also contain three distinct Tafsir URL references, while the manifest lists only two distinct external URLs.

**Unlisted Tafsir URL found in a linked event row:**

`https://quran.com/ms/3%3A123/tafsirs/ar-tafsir-ibn-kathir`

This URL is recorded on the Badr reference-index row. It is not present in the manifest's `external_sources` array. The audit classifies this as a manifest/documentation gap, not proof that the source is invalid or that the event association is scholarly verified.

No manifest mutation was made because the historical import evidence and exact provenance of the omitted URL have not been established.

## Six unlinked rows — correct interpretation

The six unlinked event rows are:

- `quran-event-conquest`
- `quran-event-hijrah`
- `quran-event-hudaybiyyah`
- `quran-event-hunayn`
- `quran-event-isra`
- `quran-event-tabuk`

Every row has:
- one Qur'an coordinate that resolves to the canonical local verse;
- a matching Quran.com URL and local reader path;
- `entry_type = quranic_event_reference_index_only`;
- `narrative_status = not_provided`;
- `chronology_status = not_provided`;
- `verification_status = not_scholarly_verified`;
- no Tafsir reference in its `source_refs` array;
- no `source_import_id`.

They are therefore classified as **local Qur'an reference-index entries without import-manifest linkage**, not as failed narrative imports. The absence of a source-import link remains a provenance limitation, but the existing three-record manifest must not be stretched to cover them.

## SQL execution evidence

The committed file `docs/phase17/audits/phase17-seerah-quran-reference-manifest-scope-20261129.sql` was fetched back from GitHub. Its six read-only SELECT statements were executed individually against the live Supabase project.

All six completed successfully. The results confirmed the overall coverage, per-event reference counts, canonical verse joins, manifest totals, the one Tafsir URL missing from the manifest, and the six reference-only unlinked rows.

No database write occurred; no write-triggered PostgreSQL log review was applicable.

## Security and operational boundaries

- All 20 public encyclopedia tables remain RLS-enabled.
- Supabase health advisor returned zero health lints.
- Security advisor continues to report 30 anon-executable and 31 authenticated-executable SECURITY DEFINER function findings, plus one RLS-enabled/no-policy reminder delivery table. The latter remains default-deny.
- No grants, RLS policies, schemas, records, import manifests or content were changed.
- Historical Qur'an-import RLS restriction remains untouched.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass attempted.

## Production evidence at run time

Vercel project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`  
Team: `team_3XjjDHHVl6aENUEflRIXXWzd`

The current production deployment was independently looked up by the main hostname and filtered by the exact pre-run Git SHA:

- Deployment: `dpl_FiSGuB4JBxXBKvq98HrVkVq8QD3n`
- State: `READY`
- Target: `production`
- Exact Git SHA: `4b44bb519b5c4d8a6252ac62195eb5e98017988c`

The deployment-specific alias listing returned all three expected aliases:
- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for the selected last hour returned no clusters. Production error/fatal logs for the selected last 30 minutes returned no entries. These are scoped observations, not a guarantee of zero defects.

The main alias record contains an expired shareable-link protection-bypass metadata entry. It was not used, extended or modified.

## Next actions

1. Ask an authorized Seerah editor to review the six reference-only event associations before adding narrative or chronology.
2. Recover original evidence for the six unlinked records if they were part of a historical import; otherwise retain their local-reference-only classification.
3. Reconcile the Badr Tafsir URL against the original import artifact before changing the manifest.
4. Keep all nine entries marked not scholarly verified until qualified review is documented.
5. Continue Qur'an transliteration/audio licensing, Hadith edition/rights, Companion review and CMS revision-history recovery.
6. Complete authenticated reader/CMS regression only when approved SSO access is available.
