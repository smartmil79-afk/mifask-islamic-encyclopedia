# Phase 17 — Prophet Qur'an-reference duplication and manifest drift audit

**Run:** 2026-12-01 08:04 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, default branch `main`  
**Pre-run main:** `5b610b6e625f820451e50370c42dcee77e7ec29f`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit type:** schema-first, read-only

## Executive findings

The 25 Prophet records contain **171 raw Qur'an reference entries** representing **89 distinct Prophet/Surah/Ayah coordinates**. The public Prophet index already groups references by coordinate for display; raw source records are deliberately preserved.

- Duplicate coordinate groups within Prophet records: **70**
- Redundant reference entries beyond one per coordinate: **82**
- Exact duplicate JSON objects beyond the first copy: **66**
- Duplicate-coordinate groups containing distinct source-record variants: **16**
- Prophets with at least one repeated coordinate: **24 of 25**
- Maximum source-record variants for one coordinate: **2**
- Malformed coordinates: **0**
- Coordinates not found in canonical `ie_quran_verses`: **0**
- URL, label and local-reader path mismatches: **0 each**

This is not a finding that the Qur'an verses themselves are duplicated. It is a repeated-reference issue inside the per-Prophet JSONB reference arrays.

## Schema inspected first

The live `information_schema.columns` inspection confirmed:

- `ie_prophets.quran_references`: non-null JSONB
- `ie_prophets.lessons`: non-null JSONB
- `ie_prophets.metadata`: non-null JSONB
- `ie_prophets.story`: nullable text
- `ie_prophets.source_import_id`: nullable UUID
- `ie_quran_verses.surah_number` and `ayah_number`: non-null smallint
- `ie_quran_verses.arabic`: non-null text
- `ie_quran_verses.translations`: non-null JSONB

The correct Qur'an English text path remains `translations->'en'->>'text'`.

## Prophet content and editorial state

| Measure | Live result |
|---|---:|
| Prophet rows | 25 |
| Rows with non-empty story draft | 25 |
| Rows with at least one lesson | 25 |
| Pending editorial review | 25 |
| Not scholarly verified | 25 |
| Brief narrative drafts | 21 |
| Narrative marked not provided | 4 |
| Linked to original Prophet import | 25 |
| Raw reference entries | 171 |

The 21 brief drafts and four entries marked `narrative_status=not_provided` remain editorial material only. No content was upgraded to verified or published.

## Reference-record shape and status

All 171 entries are JSON objects and contain URL, label and local-reader route fields.

| Reference type | Records |
|---|---:|
| Primary/unspecified entry type | 25 |
| `reference_index_only` | 146 |
| Explicit `pending_review` status | 146 |

All 146 expanded index-only entries are explicitly pending review. The 25 primary/unspecified entries do not carry a per-reference verification status; their parent Prophet rows remain pending review and not scholarly verified.

## Per-Prophet duplicate coordinate summary

| Prophet | Repeated coordinate groups | Redundant entries |
|---|---:|---:|
| Adam | 5 | 5 |
| Al-Yasa | 1 | 1 |
| Ayyub | 2 | 3 |
| Dawud | 3 | 3 |
| Dhul-Kifl | 1 | 1 |
| Harun | 3 | 3 |
| Hud | 3 | 4 |
| Ibrahim | 5 | 5 |
| Idris | 1 | 1 |
| Ilyas | 2 | 3 |
| Isa | 1 | 1 |
| Ishaq | 3 | 3 |
| Ismail | 3 | 3 |
| Lut | 4 | 4 |
| Musa | 4 | 5 |
| Nuh | 4 | 5 |
| Salih | 3 | 4 |
| Shuayb | 3 | 4 |
| Sulayman | 4 | 5 |
| Yahya | 3 | 4 |
| Yaqub | 3 | 4 |
| Yunus | 3 | 4 |
| Yusuf | 3 | 3 |
| Zakariya | 3 | 4 |

The 16 coordinate groups with more than one distinct JSON variant are not interchangeable with exact duplicate objects. Their extra metadata is retained as provenance evidence.

## Source manifest reconciliation

The linked source-import manifest is:

- Dataset key: `quran-prophets-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- Rows imported: 25/25
- Rows skipped: 0
- Manifest `reference_count`: 25
- Current linked Prophet rows: 25
- Current reference entries: 171
- Import `content_hash`: NULL

The manifest describes the original 25-entry reference-index import. The live Prophet rows now contain 146 additional entries explicitly marked `reference_index_only` and `pending_review`. The current array count exceeds the manifest count by 146.

No evidence in this audit establishes the exact historical revision or authoring event for those expansions. The manifest was not overwritten, and no new import ID, source hash or revision snapshot was fabricated. This is recorded as manifest/revision lineage drift requiring original artifact recovery.

## Reader/navigation source inspection

Fetched current `app/prophets/page.tsx` from main:

- Blob: `e348040a587d3b6a5e94643ebc430e090ba237d7`
- The page groups reference objects by `surah:ayah`.
- It deduplicates external URLs for display.
- It displays the number of raw source entries and distinct JSON variants.
- It leaves raw database records unchanged.
- It explicitly labels the page as a Qur'an reference index with editorial review pending.
- It withholds story and lesson drafts from public display.
- It links each reference to the local Qur'an reader and external source.

This is source-level inspection, not an authenticated browser regression. SSO-protected authenticated tests remain blocked; no bypass was attempted.

## Security and Qur'an baseline

- Public encyclopedia tables: 20
- RLS-enabled tables: 20
- RLS-disabled tables: 0
- Qur'an verses: 6,236
- Surahs: 114
- Arabic gaps: 0
- Nested English text gaps: 0
- Transliteration gaps: 6,236

No DDL, policy, grant or RLS change occurred. The historical Qur'an-import RLS restriction remains untouched.

## Change boundary

This run was read-only in Supabase. No reference arrays, story drafts, lessons, import manifests, source hashes, revisions or verification fields were modified. No duplicate was deleted or merged. No scripture, citation or scholarly claim was added.

## Next steps

1. Recover the original Prophet reference expansion artifacts and their revision history before reconciling the manifest count.
2. Preserve exact duplicate objects and distinct source variants until a reviewed additive provenance record can distinguish their origins.
3. Continue qualified editorial review of the 25 Prophet entries.
4. Keep the public page's grouped display and explicit review notice.
5. Complete authenticated reader regression only through approved SSO access.


## Follow-up clarification — narrative-status inconsistency

Four rows (Ibrahim, Musa, Nuh and Yusuf) have non-empty short story drafts and three lessons each while their metadata says `narrative_status=not_provided`. They remain pending editorial review and not scholarly verified. The live Prophet table has no CHECK constraint defining narrative status and there is no Prophet-specific revision table. No correction was applied because the status semantics and snapshot mechanism are unresolved. See `phase17-prophet-narrative-status-inconsistency-20261201-0804.md` for the read-only evidence.
