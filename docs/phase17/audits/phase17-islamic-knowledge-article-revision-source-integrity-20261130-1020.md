# Phase 17 — Islamic knowledge article, source-catalogue and revision-integrity audit
Date: 2026-11-30 10:20 Africa/Lagos

## Scope and method
- Repository: `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`.
- Supabase project: `honsqapwikfghoubwhcf`.
- Schema inspected first using verbose public-table metadata. Confirmed exact columns and types for `ie_categories`, `ie_articles`, `ie_article_sources`, `ie_sources`, and `ie_article_revisions`. All five tables have RLS enabled.
- The committed SQL file contains ten SELECT-only statements. It was fetched back from GitHub (blob `4ef0f352c03ae43f5ab52ed3af01088cebcce5b6`) and each of its ten statements was executed directly against Supabase. All ten returned successfully.
- No database writes, imports, DDL, grants, policy changes or RLS changes occurred.

## Current article inventory
There are 43 articles across 12 categories. All 43 are unverified and have no named reviewer.

| Category slug | Articles | Published | In review |
|---|---:|---:|---:|
| quran | 1 | 0 | 1 |
| hadith | 1 | 1 | 0 |
| prophets | 3 | 0 | 3 |
| seerah | 2 | 0 | 2 |
| aqeedah | 1 | 1 | 0 |
| fiqh | 2 | 0 | 2 |
| history | 1 | 0 | 1 |
| companions | 25 | 0 | 25 |
| scholars | 1 | 0 | 1 |
| duas | 0 | 0 | 0 |
| muslim-life | 1 | 0 | 1 |
| dictionary | 5 | 0 | 5 |
| **Total** | **43** | **2** | **41** |

Both published records remain `verification_status='unverified'`; no article is marked verified. All 43 have NULL/blank `reviewer_name`. The database status distribution is exactly 2 published/unverified and 41 review/unverified.

## Article-source relationship integrity
- Article-source links: 70.
- Articles with at least one source: 43/43.
- Distinct linked source records: 51.
- Missing citation details: 0.
- Dangling source links: 0.
- Missing or blank source URLs on linked rows: 0.
- Non-HTTPS linked source URLs: 0.
- Duplicate non-null source URLs in the catalogue: 0.

The source catalogue has 56 rows; five are not linked to an article. Two are explicit NULL-URL placeholders: “Introductory Hadith Sciences References” and “Recognized Tafsir and Seerah references”. They carry notes that exact work/edition/author/locator must be supplied before verification and must not be treated as verified sources. Three other unlinked rows are preserved as candidates/pointers: Jaguar16 Open Hadith Data (structured metadata candidate only; translation rights separate), Qur'an 24:11 (contextual Aisha reference pointer), and Tanzil English Transliteration (licensing review pending). No catalogue entries were deleted or attached.

## Revision snapshot integrity
- Revision rows: 35.
- Articles with at least one revision: 28/43.
- Articles with no revision rows: 15.
- Non-object snapshots: 0.
- Snapshots missing title: 0.
- Snapshots missing content: 0.
- Snapshots missing slug: 6.
- Empty snapshot titles or null snapshot content: 0.
- Duplicate revision numbers or gaps in per-article revision sequences: 0.

Across the 28 latest snapshots:
- Title drift: 0.
- Content drift: 9.
- Slug drift: 6 (all six latest snapshots omit the slug key).
- Status drift: 2.

The nine latest-snapshot content differences are for:
- `companion-abu-hurayrah-reference-index`
- `companion-aisha-reference-index`
- `companion-ali-reference-index`
- `companion-hafsa-reference-index`
- `companion-sad-ibn-abi-waqqas-reference-index`
- `companion-salman-reference-index`
- `companion-umar-reference-index`
- `islamic-ethics-truthfulness`
- `seerah-hijrah-overview`

The six slug-missing snapshots are for Abu Hurayrah, Aisha, Ali, Hafsa, Umar and the Hijrah overview. Two latest snapshots still say `review` while the current article rows are `published`: `five-pillars-overview` and `hadith-what-is-hadith`. Both remain unverified. These differences are recorded as historical snapshot drift; snapshots were not rewritten and no new revision was fabricated.

## Supabase security
Verbose schema inspection confirms RLS enabled on all five audited tables. The project-wide encyclopedia scope remains 20/20 `ie_*` tables RLS-enabled from the current Phase 17 baseline. No RLS, grants, functions or policies were changed.

## Vercel production at the start of this audit
Direct deployment lookup for `dpl_7ZRU9UpR24Kvd9cFJFnxNoTMgM2e` confirms:
- State: READY.
- Target: production.
- Exact Git SHA: `1e60190f60e74d1b589dedafaf57f46182ac3b9a`.
- GitHub combined Vercel status for that SHA: success.
- Deployment-specific alias inventory lists all three official aliases: main application, team alias and main-branch alias.
- Runtime error aggregation (24h): no clusters.
- Production error/fatal runtime logs (sampled 30m): no entries.

These are scoped observations, not proof of zero defects. Authenticated browser/reader tests remain SSO-blocked; no bypass was attempted.

## Change boundary and next work
- Supabase writes: 0.
- Article/source/revision rows changed: 0.
- Historical snapshots rewritten: 0.
- Imports/backfills: 0.
- DDL/RLS/grants/policies changed: 0.
- Credentials, billing, deployment aliases or manual promotions changed: 0.
- Historical Qur'an-import RLS restriction remains untouched.

Next:
1. Keep all 43 articles unverified until qualified review; assign named reviewers only through the approved editorial workflow.
2. Review the nine content differences and six missing-slug snapshots against original change evidence; do not mutate historical snapshots.
3. Decide whether the two published article statuses require a new, explicit revision record after authorized review; do not infer a reviewer or retroactively rewrite snapshots.
4. Identify whether the three unlinked source candidates should be attached to a specific article only after claim-level review.
5. Preserve the two NULL-URL placeholder source records until exact bibliographic works and locators are supplied.
6. Continue Qur'an, Hadith, Prophet, Seerah and Companion source/licensing work. No authenticated reader test until approved SSO is available.
