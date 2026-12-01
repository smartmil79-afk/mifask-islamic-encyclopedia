# Phase 17 — Article revision attribution and history continuity audit

**Run:** 2026-12-01 06:37 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `48594e17d2ff58a6a82e569fc76bd0f0dc7dbba9`  
**Initial SQL file commit:** recorded in Git history before correction  
**Corrected SQL commit:** `52c790a6d8ab5f264f151300815c643a52e878a1`  
**Corrected SQL blob:** `d96539e85c930758f441cb77a2411d5db2675c76`  
**Supabase project:** `honsqapwikfghoubwhcf`

## Purpose

Reconcile article revision change attribution with scholarly verification evidence. A revision's `changed_by` field is change-history attribution; it is not equivalent to an article's `verified_by` or qualified scholarly review. Likewise, the existence of a `verified_by` or `verified_at` JSON key does not establish a value.

## Schema-first preflight

Inspected `information_schema.columns` for `ie_articles`, `ie_article_revisions`, `ie_article_sources`, `ie_sources`, `ie_source_imports`, `ie_quran_verses`, `ie_quran_surahs` and `ie_hadiths`. Confirmed:
- `ie_article_revisions.changed_by` and `change_note` are nullable text; `snapshot` is non-null JSONB; `revision_number` is non-null integer; `created_at` is non-null timestamptz.
- `ie_articles.verification_status` is non-null text; `verified_by` and `verified_at` are nullable.
- `ie_sources.url`, article/source link columns and source-import hash/manifest columns match the committed SQL.
- `ie_hadiths.book_number` and `chapter_number` are nullable integers, not text.
- Qur'an English translation is nested at `translations->'en'->>'text'`; Hadith English translation is the string `translations->>'en'`.
No DDL or schema changes.

## Findings

### Current article verification
- Articles: **43**.
- Current status: **2 published**, **41 review**.
- All 43 have `verification_status='unverified'`.
- Current non-NULL `verified_by`: **0**.
- Current non-NULL `verified_at`: **0**.
Published status is not scholarly verification.

### Revision change attribution
- Revision snapshots: **35** across **28** articles.
- `changed_by` populated: **31/35**.
- Distinct non-empty `changed_by` values: **10**.
- `change_note` populated: **35/35**.
- Missing `changed_by`: **4**.
- Missing `change_note`: **0**.
These are revision-change metadata only. They do not establish that any contributor was a qualified scholarly reviewer.

### Verification evidence in snapshots
- All **35/35** snapshots have a non-empty `verification_status`, and all 35 values are `unverified`.
- Fourteen snapshots contain `verified_by` and `verified_at` keys, but **0** contain non-empty values for either field.
- No revision snapshot has `verification_status='verified'`.
- Verification notes: key present in 32 snapshots, non-empty in 27.
Key presence is not evidence of a completed verification.

### Revision history integrity
- 35 revisions across 28 articles.
- Duplicate article/revision-number groups: **0**.
- Non-contiguous per-article revision sequences: **0**.
- Timestamp-order inversions: **0**.
- Orphan revisions: **0**.
The existing revision history is structurally consistent and was not rewritten.

### Snapshot field coverage
| Field | Key present | Non-empty |
|---|---:|---:|
| title | 35 | 35 |
| content | 35 | 35 |
| reference_texts | 35 | 35 |
| verification_status | 35 | 35 |
| summary | 30 | 30 |
| tags | 20 | 20 |
| arabic_text | 16 | 4 |
| source_ids | 5 | 5 |
| verification_notes | 32 | 27 |
| verified_by | 14 | 0 |
| verified_at | 14 | 0 |

Snapshot fields are non-uniform by history. No rewrite or backfill.

### Source/import and content baseline
- Source catalog: **56**.
- NULL/blank source URLs: **2** preserved placeholders.
- Non-HTTPS source URLs: **0**.
- Article-source links: **70**.
- Duplicate article/source pairs: **0**.
- Dangling article links: **0**.
- Dangling source links: **0**.
- Import manifests: **18**.
- Missing/blank `content_hash`: **18**.
- Non-empty manifest `source_hash`: **0**.
No historical hashes or import lineage were fabricated.

### Qur'an and Hadith cross-check
- Qur'an: **6,236** verses, Arabic gaps **0**, English gaps **0**, transliteration gaps **6,236**, Surahs **114**. The correct nested English JSON path was used.
- Hadith datasets were grouped by exact `source_refs->>'dataset'` values: `fawazahmed0/hadith-api` (1,858 Malik records) and `AhmedBaset/hadith-json` (1,896 Riyad records), not by substring guesses.
- The schema confirmed `book_number` is integer; the final audit uses `book_number IS NULL`.
- Both Hadith collections' redistribution rights remain unresolved; no imports or text changes.

### RLS
- Public `ie_*` tables: **20**.
- RLS enabled: **20**.
- RLS disabled: **0**.
The historical Qur'an-import RLS issue was not changed.

## SQL execution and correction record

The first committed SQL version attempted `btrim(book_number)`. It failed with PostgreSQL SQLSTATE 42883 because schema inspection confirmed `book_number` is INTEGER. This was a read-only query error; no data was changed. The column was rechecked in `information_schema.columns`, and the audit was corrected to `book_number IS NULL`.

The corrected SQL was fetched back from GitHub and matched byte-for-byte. All **9** corrected SELECT statements were then executed individually against Supabase and returned successfully. No database writes, DDL, grants, policies, function changes or auth settings changed.

## Vercel production at run time

Direct project/deployment inspection:
- Project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`.
- Deployment: `dpl_NgNjHvJG3AvFJXQkwaAGoTkYrUfN`.
- State: **READY**, target **production**.
- Exact Git SHA: `48594e17d2ff58a6a82e569fc76bd0f0dc7dbba9`.
- Alias error: none.
- Official aliases all resolve to this deployment: main application, team alias, main-branch alias.
- Runtime error aggregation (24h): no clusters.
- Sampled production error/fatal logs (30m): no entries.
These are scoped monitoring observations, not proof of zero defects.

## Change boundary

Database writes=0; content changes=0; revision snapshot changes=0; source/import/hash changes=0; DDL=0; RLS/grant/policy changes=0; credentials/billing changes=0; SSO bypasses=0; manual deployment/alias operations=0. Authenticated reader/CMS tests remain SSO-blocked. No bypass attempted.

## Next priorities

1. Preserve `changed_by` as historical change attribution; do not reinterpret it as scholarly reviewer identity.
2. Keep all 43 articles unverified until qualified editorial review.
3. Recover original source artifacts before adding hashes or import lineage.
4. Continue rights review for Qur'an transliteration and Hadith editions.
5. Continue Prophet, Seerah and Companion editorial verification.
6. Complete authenticated reader/CMS regression only through approved SSO access.
