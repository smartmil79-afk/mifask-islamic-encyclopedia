# Phase 17 — Article publication, source and revision-snapshot integrity audit

**Run:** 2026-12-02 06:08 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, default branch `main`  
**Pre-audit main:** `5d0d85b5541a1adb3ce2597e5dc056a500cbc146`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Production Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Executive result

The live CMS contains **43 articles**, all with non-empty summaries, JSONB-array content and at least one reference-text entry. All 43 have linked source records. There are 70 article-source links, no duplicate article/source pairs, no orphan links and no blank citation details.

Two legacy articles remain `published` while `verification_status='unverified'`. The database verification guard explicitly grandfathered existing published/unverified rows; new publication, status transitions and republishing require `verified`, at least two distinct usable references, a named reviewer and verification notes. The two legacy rows have visible unverified labels in the public UI. They were not edited, unpublished or silently reclassified.

The main revision-history weakness is confirmed: 35 revisions across 28 articles preserve content and verification-status snapshots, but **zero** preserve linked source relationships. Fifteen of 43 articles have no revision row.

## 1. Schema-first inspection

Before querying, inspected the live public schema through Supabase's verbose table listing and then queried `information_schema.columns` for:

- `ie_articles`
- `ie_article_sources`
- `ie_sources`
- `ie_article_revisions`

Relevant exact types:

- `ie_articles.content`: JSONB.
- `ie_articles.reference_texts`: `text[]`.
- `ie_articles.status`, `verification_status`: text.
- `ie_article_sources.article_id`, `source_id`: UUID; `citation_detail`: text.
- `ie_sources.url`, `notes`, `reliability_note`: nullable text.
- `ie_article_revisions.snapshot`: non-null JSONB.

An exploratory content-shape expression initially treated `reference_texts` as JSONB and failed with a type error. Schema inspection confirmed it is `text[]`; the final audit uses `cardinality(reference_texts)`. No data was changed by the failed read-only query.

## 2. Article inventory and editorial state

| Category | Status | Verification | Articles |
|---|---|---|---:|
| Aqeedah | published | unverified | 1 |
| Hadith | published | unverified | 1 |
| Companions | review | unverified | 25 |
| Dictionary | review | unverified | 5 |
| Fiqh | review | unverified | 2 |
| History | review | unverified | 1 |
| Muslim Life | review | unverified | 1 |
| Prophets | review | unverified | 3 |
| Qur'an | review | unverified | 1 |
| Scholars | review | unverified | 1 |
| Seerah | review | unverified | 2 |
| **Total** | **2 published, 41 review** | **43 unverified** | **43** |

Content shape and minimum reference coverage:

- Total articles: 43.
- Missing summaries: 0.
- Content values that are not JSON arrays: 0.
- Articles without reference-text entries: 0.
- Articles without linked source rows: 0.

These are structural checks only, not scholarly verification.

## 3. Article-source integrity

- Article-source links: 70.
- Distinct linked articles: 43.
- Blank citation details: 0.
- Duplicate article/source pairs: 0.
- Orphan article links: 0.
- Orphan source links: 0.

Every article currently has at least one source-link row. This does not establish that every source is authoritative for every claim.

## 4. Source catalog quality

The source catalog contains 56 records:

| Source type | Records | Missing URL | Non-HTTPS URL | Missing notes | Missing reliability note |
|---|---:|---:|---:|---:|---:|
| Book | 2 | 2 | 0 | 0 | 0 |
| Hadith | 16 | 0 | 0 | 0 | 0 |
| Qur'an | 8 | 0 | 0 | 0 | 0 |
| Scholar | 6 | 0 | 0 | 0 | 0 |
| Website | 24 | 0 | 0 | 0 | 0 |
| **Total** | **56** | **2** | **0** | **0** | **0** |

The two missing-URL book records are explicitly marked as generic placeholders and are not linked to any article:

- `Introductory Hadith Sciences References`
- `Recognized Tafsir and Seerah references`

They must not be cited as specific works or treated as verified until exact authors, editions and locators are supplied.

One normalized duplicate-URL group exists: three separately titled Ebû Hanîfe sections share `https://islamansiklopedisi.org.tr/ebu-hanife`. The records have distinct bibliographic purposes; they were preserved and not merged.

## 5. Revision snapshot integrity

- Revisions: 35.
- Articles with at least one revision: 28.
- Articles without revisions: 15.
- Non-object snapshots: 0.
- Snapshots containing `content`: 35/35.
- Snapshots containing `verification_status`: 35/35.
- Snapshots containing `source_links`: 0/35.
- Snapshots containing `sources`: 0/35.

Historical revisions were not backfilled. Future revision writes should atomically snapshot the article fields and the exact linked source IDs plus citation details. This is a future schema/application design task, not an applied change.

## 6. Legacy published/unverified articles and public read paths

The two live legacy records are:

1. `five-pillars-overview` — “The Five Pillars of Islam”; two source links; one revision; no reviewer, verification timestamp or verification notes.
2. `hadith-what-is-hadith` — “What Is Hadith?”; three source links; one revision; no reviewer or verification timestamp. Its verification notes explicitly say the original reference remains a placeholder and the added Britannica, Encyclopedia.com and TDV links are secondary references, not primary Hadith texts or grading authorities.

The database migration `20261122180821_enforce_article_verification_guard.sql` states that legacy published/unverified rows are grandfathered. Its trigger blocks new publication, status transitions into published, verification-status changes that would publish, and republishing unless the article is verified with two distinct usable citations, reviewer identity and verification notes.

Inspected public application paths:

- `lib/published-content.ts`: list, detail and category queries filter `status='published'`; they also select and map `verification_status`.
- `app/explore/page.tsx`: live article query filters published status and maps verification state.
- `public.ie_search_published_articles(text,integer)`: the live SQL function filters published status; it returns verification status and reviewer metadata. It is SECURITY INVOKER (`prosecdef=false`) with `search_path=public`.
- `app/category/[slug]/page.tsx`: renders the category results from the published-content helper.
- `app/article/[slug]/page.tsx`: renders the article verification badge and an editorial note distinguishing citation display from verification.
- `components/ArticleCard.tsx`: displays “Not verified” for unverified articles.
- `app/search/page.tsx`: search result cards display the verification state.

Therefore the two grandfathered records can appear in public article/category/explore/search paths, but are explicitly labelled unverified. This audit did not silently unpublish them or alter their content. A stricter public visibility policy would be a separate product decision; no such policy change was applied in this run.

## 7. Supabase security and direct execution

The 12 SELECT statements in the committed SQL audit were fetched back from GitHub and executed individually against the live project. **12/12 passed.**

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- Database writes: 0.
- Imports: 0.
- DDL, grants, policies and RLS changes: 0.

The historical Qur'an-import RLS restriction remains untouched.

## 8. Production verification

Current production deployment:

- ID: `dpl_6KphyxDt77QM2TLDXWDuNhrGiGZg`
- State: `READY`
- Target: `production`
- Exact Git SHA: `5d0d85b5541a1adb3ce2597e5dc056a500cbc146`
- Alias error: none.

The deployment's direct alias inventory contains all three official hostnames:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

GitHub's Vercel commit status for the exact production SHA is `success`.

Correct-project runtime observations:

- 24-hour production runtime-error aggregation: no clusters.
- Sampled 30-minute production error/fatal logs: no entries.

These are bounded observations, not proof of zero defects. Authenticated reader/CMS testing remains SSO-protected and was not bypassed.

## 9. Change boundary and next work

This was a read-only data and code-path audit. No article content, publication status, source rows, revision rows, permissions or application code were changed.

Next priorities:

1. Decide whether the two explicitly labelled legacy published/unverified articles should remain publicly visible pending review; do not mark them verified without a qualified reviewer.
2. Implement source-aware, atomic revision snapshots for future article edits.
3. Preserve all 35 historical snapshots unchanged.
4. Keep the two null-URL source placeholders unlinked until exact bibliographic records are available.
5. Continue Hadith licensing, Qur'an transliteration licensing, Prophet/Seerah/Companion provenance and qualified editorial review.
6. Complete authenticated reader regression only through approved SSO.

No religious text, source claim, historical revision, licence clearance or scholarly verification was fabricated. No credentials, billing changes, SSO bypass, manual deployment/promotion, alias reassignment or quota workaround was used.
