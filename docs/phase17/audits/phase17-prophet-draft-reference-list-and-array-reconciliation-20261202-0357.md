# Phase 17 evidence report — Prophet draft-reference list and reference-array reconciliation

**Run:** 2026-12-02 03:57 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Scope and method

The live schema was inspected with Supabase `list_tables(verbose=true)` before data queries. The relevant columns are:

- `ie_prophets.quran_references`: non-null JSONB array
- `ie_prophets.metadata`: non-null JSONB object
- `ie_prophets.source_import_id`: nullable UUID foreign key to `ie_source_imports.id`
- `ie_quran_verses`: canonical composite key `(surah_number, ayah_number)`
- `ie_source_imports.source_manifest`: non-null JSONB

The committed audit SQL contains nine read-only SELECT statements. The file was fetched back from GitHub and each statement was executed individually against live Supabase. All nine returned successfully.

## Findings

### 1. Original manifest versus live reference array

The original import row is:

- ID: `766f0bf6-ae2e-46d3-8bfe-4ba482fc52ad`
- Dataset: `quran-prophets-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- Declared/imported/skipped: `25/25/0`
- Manifest `reference_count`: `25`
- Manifest note: one selected reference per entry; no translated verse text copied into this index
- `content_hash`: NULL

The 25 Prophet rows each have a non-null parent `source_import_id`, all pointing to this one import. Their row-level `metadata.source_revision` is NULL.

The live `quran_references` arrays contain 171 objects:
- 25 first-position entries, matching the manifest's declared count
- 146 later-position supplemental entries
- All 146 supplemental entries have `entry_type=reference_index_only` and `verification_status=pending_review`
- All 146 lack independent `source_revision`, `source_import_id`, `edition`, `reviewed_by`, `reviewed_at`, `source_dataset` and `source_url` fields

The shared row-level import pointer therefore does not establish individual provenance for the 146 later-position entries. No historical IDs, revisions, dates or source hashes were inferred.

### 2. Canonical Qur'an and reader-link integrity

All 171 objects have numeric coordinates and required labels/URLs. Direct comparison against `ie_quran_verses` and the established source URL pattern `https://quran.com/{surah}/{ayah}` returned:

| Check | Result |
|---|---:|
| Reference objects | 171 |
| Canonical verse matches | 171 |
| Unresolved verses | 0 |
| Malformed coordinates | 0 |
| External URL mismatches | 0 |
| Local reader path mismatches | 0 |
| Reference label mismatches | 0 |

An initial exploratory URL check used an incorrect locale/colon URL pattern and reported false mismatches. It was discarded before the audit was committed. The final check uses the manifest's actual `https://quran.com/{surah}/{ayah}` pattern and returned zero mismatches.

### 3. Repeated coordinates

Grouping by Prophet ID and normalized Surah/Ayah coordinate gives:

| Measure | Count |
|---|---:|
| Unique Prophet/verse groups | 89 |
| Singleton groups | 19 |
| Repeated groups | 70 |
| Exact-payload duplicate groups | 54 |
| Metadata-variant groups | 16 |
| Entries inside repeated groups | 152 |
| Excess entries beyond one per group | 82 |

These are structural repetitions, not proof that any reference is religiously incorrect. The 54 exact-payload groups and 16 metadata-variant groups were preserved. No entries were merged or deleted.

### 4. Draft metadata list versus reference array

The separate `metadata.draft_reference_list` arrays contain 69 distinct labels across the 25 Prophet records.

Exact single-verse-label comparison gives:
- 48 draft labels matching one or more reference labels
- 21 labels without an exact single-verse label match
- 89 raw reference objects whose labels appear in the draft list (repeated objects can match the same label)
- 82 raw reference objects whose labels are absent from the draft list

The 21 non-exact labels are not all missing verse references. Parsing the actual en-dash notation shows:
- 18 range labels and 51 single-verse labels in the full 69-entry draft list
- 17 of the 18 ranges overlap at least one selected coordinate in that Prophet's reference array
- No range is fully expanded into every verse coordinate in its span
- One range, Zakariya `Qur’an 3:38–41`, has no selected coordinate in the reference array
- Three single-verse draft labels are not in the selected reference array: Adam `2:34`, Yaqub `12:87` and `12:98`; all three coordinates exist in the canonical Qur'an verse table

This is a difference in editorial-reference granularity and inventory, not a confirmed reader defect. The draft list may represent passage-level citations while the reference array stores selected individual verse coordinates. No automatic expansion, insertion or deletion was performed.

### 5. Public Prophets reader inspection

The current `app/prophets/page.tsx` was fetched from GitHub and inspected. It reads `quran_references`, not `metadata.draft_reference_list`; groups by Surah/Ayah; deduplicates displayed external URLs; displays source-entry and source-record-variant counts; links each coordinate to the local `/quran?surah=...&ayah=...` reader; and clearly states editorial review is pending. Story and lesson drafts remain withheld.

This is source inspection only. Authenticated reader/CMS regression remains SSO-blocked and was not bypassed.

### 6. Supabase security and change boundary

The final RLS query returned 20 public `ie_*` tables, 20 RLS-enabled, zero disabled.

- Database writes: 0
- Imports/backfills: 0
- Religious content changes: 0
- DDL, grants, policy or RLS changes: 0
- Historical Qur'an-import RLS restriction: unchanged

## Production verification at run start

The latest Git-integrated production deployment was directly inspected:

- Deployment: `dpl_5TxSWHS59ZHye8ZiUE6fwGZqxWzb`
- State: `READY`
- Target: `production`
- Exact Git SHA: `b2a89023a3eeccfdeba2931b97f2def2317cd0ae`
- `aliasError`: null
- GitHub Vercel commit status for that SHA: `success`

Three direct Vercel alias lookups independently confirmed that the main application, team alias and main-branch alias all point to this deployment.

Correct-project runtime error aggregation for the preceding 24 hours returned no clusters. Sampled production error/fatal runtime logs for 30 minutes returned no entries. These are scoped observations, not a guarantee of zero defects.

## Deliverables

- Read-only SQL audit: `docs/phase17/audits/phase17-prophet-draft-reference-list-and-array-reconciliation-20261202-0357.sql`
- This evidence report: `docs/phase17/audits/phase17-prophet-draft-reference-list-and-array-reconciliation-20261202-0357.md`
- Phase status: `docs/PHASE17_STATUS.md`

## Next priorities

1. Recover the original source artifact or revision for the 146 supplemental reference objects before assigning per-reference provenance.
2. Keep the 69-entry draft list separate from the 171-object canonical reader array until an editor determines the intended relationship between passage ranges and selected verse links.
3. Preserve all 70 repeated coordinate groups pending qualified review.
4. Keep all 25 Prophet story/lesson drafts unverified.
5. Continue Qur'an transliteration rights review and the remaining Hadith, Seerah and Companion provenance work.
6. Complete authenticated reader testing only through approved SSO access.
