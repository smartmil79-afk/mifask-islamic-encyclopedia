# Phase 17 — Prophet reference cohort and per-reference provenance audit

**Run:** 2026-12-01 19:52 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `21b1ebcb993e6948e90719273788333cedf4e05c`  
**Pre-run PHASE17_STATUS.md blob:** `d1ab8f528af598236d5b8f07e9f1d0df8856ce81`

## Scope and schema-first review

Inspected `information_schema.columns` for `public.ie_prophets` and `public.ie_source_imports` before data queries. Confirmed:

- `ie_prophets.quran_references`, `lessons`, and `metadata` are non-null JSONB.
- `ie_prophets.source_import_id` is a nullable UUID.
- `ie_source_imports.source_manifest` is non-null JSONB.
- The manifest has nullable `content_hash`; no source hash was reconstructed.

No DDL, grants, policies, triggers, RLS changes, or data writes were made.

## Import manifest

The matching manifest is:

- ID: `766f0bf6-ae2e-46d3-8bfe-4ba482fc52ad`
- Dataset: `quran-prophets-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- Records total/imported/skipped: `25/25/0`
- Manifest `reference_count`: `25`
- Manifest note: one selected reference per entry; no translated verse text copied into this index.
- `content_hash`: NULL.

The manifest identifies MIFASK's local `ie_quran_verses` as the dataset and QuranEnc as the Arabic source. The manifest does not contain a per-reference list, source revision, or per-array-element timestamps.

## Reference-object cohort results

Live Supabase contains 25 Prophet rows and 171 reference objects.

The seven-statement SQL audit found two distinct object shapes:

| Array cohort | Objects | Exact key signature | Additional flags |
|---|---:|---|---|
| First position in each Prophet row | 25 | `ayah,label,local_reader,surah,url` | none |
| Later positions | 146 | `ayah,entry_type,label,local_reader,surah,url,verification_status` | all `reference_index_only` and `pending_review` |

The 25 first-position legacy-shaped objects are numerically consistent with the manifest's 25 selected references. This is a structural reconciliation, **not proof of exact historical chronology**: the manifest does not identify the original reference coordinates, and the JSON elements have no independent creation timestamps, revision IDs, or import IDs.

All 146 later-position objects lack independent `source_revision`, `source_import_id`, `edition`, `reviewed_by`, `reviewed_at`, `source_dataset`, and `source_url` fields. They do retain canonical Quran.com verse URLs. Their individual provenance cannot be reconstructed from the current records.

## Draft-list overlap

The row-level `metadata.draft_reference_list` is not a complete inventory of the JSON reference array:

- Total stored reference objects: 171.
- Labels also present in `draft_reference_list`: 89.
- First-position references listed there: 14 of 25.
- Later-position references listed there: 75 of 146.
- Stored references not listed in that metadata field: 82.

No attempt was made to rewrite the draft list or infer that an unlisted reference is invalid. It is treated as editorial metadata, not the authoritative reference inventory.

## Canonical Qur'an navigation

All 171 reference objects were rechecked against `public.ie_quran_verses`:

| Check | Result |
|---|---:|
| Total references | 171 |
| Canonical verse matches | 171 |
| Unresolved verses | 0 |
| Quran.com URL mismatches | 0 |
| Local reader path mismatches | 0 |
| Label mismatches | 0 |

This verifies coordinate and navigation integrity only. It does not establish that each verse is a scholarly appropriate association with the named Prophet.

## RLS

Direct catalog query: 20 public `ie_*` tables; 20 RLS enabled; 0 disabled. The historical Qur'an-import RLS restriction was not changed.

## SQL execution and repository evidence

- Audit SQL: `docs/phase17/audits/phase17-prophet-reference-cohort-and-per-reference-provenance-audit-20261201-1952.sql`
- SQL blob fetched back from GitHub: `187c54eb3f374fbb3922706f397f5a76849c1ca4`
- Seven SELECT statements were fetched from the committed file and executed individually against live Supabase: 7/7 successful.
- No database writes occurred; therefore no write-triggered database logs were expected or claimed.

## Vercel production at run start

- Current main SHA: `21b1ebcb993e6948e90719273788333cedf4e05c`.
- Deployment: `dpl_DKaLaW2eVomVzxFM4k8fzQFwwAjc`.
- Exact Git SHA match: confirmed.
- State: `READY`; target: `production`; alias error: none.
- Deployment metadata lists all three official aliases: main application, team alias, and main-branch alias.
- 24-hour runtime-error aggregation: no clusters.
- Sampled production error/fatal runtime logs for 30 minutes: no entries.

These are scoped observations, not guarantees of zero defects. Authenticated reader/CMS regression remains SSO-blocked; no bypass was attempted.

## Change boundary and next steps

Database writes=0; imports=0; DDL=0; RLS/grants/policies/triggers changed=0; Prophet rows/references/revisions changed=0; hashes or historical lineage fabricated=0.

Next:
1. Recover original source artifacts or immutable revisions for the 146 supplemental reference objects.
2. Add independent provenance only through a reviewed, revision-preserving workflow.
3. Treat `draft_reference_list` as incomplete editorial metadata, not a canonical reference inventory.
4. Preserve all current entries until qualified review; do not merge repeated coordinates solely on coordinate equality.
5. Keep all 25 Prophet entries unverified until qualified scholarly review.
