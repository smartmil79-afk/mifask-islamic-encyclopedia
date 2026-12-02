# Phase 17 evidence — article revision source-ID snapshots and import-registry coverage

**Run:** 2026-12-02 06:34 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `96aa579809a9f9bc872604191184bed817aaa9ab`  
**Pre-run status blob:** `85ed514924cbb068440b6c9d164d0b44e70da1cf`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Executive result

A fresh schema-first audit found that the earlier blanket statement that no historical article revision contains source relationships was too broad. All 35 revision snapshots lack a `source_links` key, but **five snapshots contain a `source_ids` array**. Each of those five arrays contains one valid source UUID, has no duplicates, resolves to `ie_sources`, and exactly matches the article's current `ie_article_sources` IDs. The other 30 snapshots have no `source_ids` key. This does not establish historical source relationships for those 30 revisions.

A separate registry reconciliation confirms that there are no import records for Adhkar or Names of Allah in the current 18-row `ie_source_imports` registry. Their 34 and 99 content rows respectively cannot be assigned historical import IDs from this registry without inventing lineage.

## 1. Article revision snapshot findings

- Total revisions: **35**.
- Snapshots containing `content`: **35**.
- Snapshots containing `reference_texts`: **35**.
- Snapshots containing `status`: **35**.
- Snapshots containing `verification_status`: **35**.
- Snapshots containing `source_links`: **0**.
- Snapshots containing `source_ids`: **5**.
- `source_ids` values are arrays: **5/5**.
- Single-source arrays: **5/5**.
- Exact match to current linked source IDs: **5/5**.
- Duplicate source IDs within those arrays: **0**.
- Unresolvable source UUIDs: **0**.
- Revisions without a `source_ids` key: **30**.

The five snapshots are for:
- `companion-abu-dharr-al-ghifari-reference-index`
- `companion-asma-bint-abi-bakr-reference-index`
- `early-muslim-presence-in-ethiopia-reference-index`
- `emanet-reference-index`
- `ihsan-reference-index`

**Interpretation:** these five records preserve a source-ID list, but the other 30 revisions do not. Matching today's article links is an integrity cross-check, not proof that current links are historically identical to the links at revision creation. Do not backfill the 30 older snapshots.

## 2. Import registry and missing historical lineage

Live registry:
- Total import rows: **18**.
- Completed: **17**, with **10,052/10,052** declared primary records imported and zero skipped.
- Failed: **1**, with **0/0** records imported.
- Missing content hashes: **18/18**.
- Missing populated manifest source hashes: **18/18**.

Registered dataset keys are:
- `malik`
- `quran-english-saheeh`
- `quran-prophets-reference-index-v1`
- `quranic-duas-english-saheeh-v1`
- `riyad`
- `seerah-quran-reference-index-v1`

No registry rows match Adhkar or Names of Allah dataset-key patterns. Consequently:
- Adhkar: **34/34** records have no `source_import_id`.
- Names of Allah: **99/99** records have no `source_import_id`.
- Seerah: **6/9** records have no `source_import_id`.
- Prophets: **25/25** have source-import links.
- Duas: **40/40** have source-import links.

No retrospective import rows, hashes or foreign-key assignments were created.

## 3. Qur'an

- Verses: **6,236**.
- Arabic gaps: **0**.
- Nested English translation text gaps (`translations->'en'->>'text'`): **0**.
- Translation edition/version/publisher/source URL gaps: **0**.
- Database transliteration gaps: **6,236**.
- Missing source-import links: **0**.

The English translation is JSONB metadata with a nested `text` field. Do not replace this check with `translations->>'en'`.

## 4. Hadith

`translations->'en'` remains a JSON string for both collections.

| Collection | Records | Arabic gaps | English gaps | Narrator gaps | Book-number gaps | Chapter-number gaps | Chapter-title gaps |
|---|---:|---:|---:|---:|---:|---:|---:|
| Malik | 1,858 | 29 | 40 | 1,858 | 1,858 | 1,858 | 1,858 |
| Riyad | 1,896 | 0 | 0 | 11 | 1,896 | 0 | 0 |

Both collections have complete source-import links. Exact redistribution rights remain unresolved; no text or metadata was imported or changed.

## 5. Article and source-link integrity

- Articles: **43**.
- Published/unverified: **2**.
- Review/unverified: **41**.
- Article-source links: **70**.
- Distinct article/source pairs: **70**.
- Orphan source links: **0**.
- Orphan article links: **0**.

No article status, source or revision was changed.

## 6. Security

The live public schema contains **20** `ie_*` tables, all with RLS enabled. RLS-disabled count: **0**. No grants, policies, DDL, Auth settings or RLS configuration were changed. The historical Qur'an-import RLS issue remains untouched.

## 7. Production verification

- Latest main before this run: `96aa579809a9f9bc872604191184bed817aaa9ab`.
- GitHub Vercel status for that SHA: **success**.
- Deployment: `dpl_z91e6sR49DdNoHohmj4z724QUHbe`.
- State: **READY**, target `production`, exact Git SHA match, `aliasError=null`.
- Direct deployment alias list contains all three official hostnames: main application, team alias, main-branch alias.
- Vercel 24-hour runtime error aggregation: no clusters.
- Sampled 30-minute production error/fatal runtime logs: no entries.

These are bounded observations, not proof of zero defects.

## 8. Change boundary

This audit was read-only against Supabase. Database writes=0; imports=0; DDL=0; grants/policies/RLS changes=0; content and revision changes=0. No credentials, billing changes, SSO bypass, manual deployment, promotion, alias reassignment or quota workaround was used.

## Next actions

1. Preserve the five valid `source_ids` snapshots and add tests ensuring future revisions retain source IDs and citation details atomically.
2. Keep the other 30 historical snapshots unchanged until genuine historical source-link artifacts are recovered.
3. Recover original Adhkar and Names-of-Allah import artifacts before creating any provenance records.
4. Continue Qur'an transliteration licensing and Hadith redistribution-rights review.
5. Keep authenticated reader/CMS regression SSO-gated.
