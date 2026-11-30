# Phase 17 — Article revision snapshot and publication-gate recheck

**Observed:** 2026-11-30 10:37 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository branch before this audit:** `main` at `5b6a0108c2515c3b0087551b8ee1e7bb94aea943`

## Scope and method

The five relevant table definitions were inspected with verbose Supabase table metadata and a direct `information_schema.columns` query before data access. Confirmed fields include:

- `ie_articles.content`: non-null JSONB array; editorial fields include `status`, `reviewer_name`, `verification_status`, `verified_by`, and `verified_at`.
- `ie_article_revisions.snapshot`: non-null JSONB; revisions are keyed by `article_id` and `revision_number`.
- `ie_article_sources`: composite key `(article_id, source_id)` with optional `citation_detail`.
- `ie_sources`: source title/type, citation, URL and notes.
- `ie_categories`: UUID category ID and unique slug.

The committed SQL file contains six SELECT statements. The file was fetched back from GitHub and compared exactly before execution. All six statements were executed individually against Supabase. No database writes occurred.

## Fresh findings

### Current editorial gate

- Articles: **43** across 12 categories.
- Status: **41 review/unverified**, **2 published/unverified**, **0 verified**.
- Missing named reviewer: **43/43**.
- Missing `verified_by` and `verified_at`: **43/43**.
- Both published rows have `published_at`, but neither has a reviewer or verification evidence.

Published status is not equivalent to scholarly verification.

### Source relationships

- Article-source links: **70**.
- Distinct linked source records: **51**.
- Missing/blank source URLs: **0**.
- Non-HTTPS source URLs: **0**.
- Missing source-level citation text: **0**.
- Missing link-level locator detail: **0**.
- Unlinked source catalogue rows: **5**.

The five unlinked records are retained. Two are generic book-reference placeholders with NULL URLs; the other three are Jaguar16 Open Hadith Data (metadata candidate only), Qur'an 24:11 (contextual pointer), and Tanzil English Transliteration (licensing review pending). No candidate was attached to an article.

### Revision history and snapshot drift

- Articles: **43**.
- Historical revisions: **35**, covering 28 articles.
- Articles without revision rows: **15**.
- Duplicate revision numbers: **0**.
- Non-contiguous revision sequences: **0**.
- Latest snapshots with content differences: **9**.
- Latest snapshots whose JSON lacks the `slug` key: **6**.
- Latest snapshot status differences: **2**.

The nine content differences are Abu Hurayrah, Aisha, Ali, Hafsa, Sa'd ibn Abi Waqqas, Salman, Umar, Truthfulness in Islam, and the Hijrah overview. The six snapshots missing a slug key are Abu Hurayrah, Aisha, Ali, Hafsa, Umar and the Hijrah overview.

Two published rows have latest snapshots whose status remains `review`: `five-pillars-overview` and `hadith-what-is-hadith`. The current records remain published but unverified.

Timestamp comparison does not establish the exact sequence of every field mutation. Eight drift rows have identical article `updated_at` and revision `created_at` timestamps. The Hadith overview's article timestamp is approximately 34.46 hours after its latest snapshot; the Five Pillars article timestamp is approximately 1.41 seconds before its latest snapshot. These observations do not justify rewriting historical snapshots or inventing missing revisions.

## Production and health context at run start

- Supabase project status: `ACTIVE_HEALTHY`.
- Supabase health advisor: zero lints.
- Security advisor: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings; one RLS-enabled/no-policy finding on `ie_reminder_delivery_logs`.
- Performance advisor: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy findings.
- All 20 public encyclopedia tables remain RLS-enabled.
- Vercel deployment `dpl_3xmZdHijGkKeznFmRBw3ehc6ZsRJ` is READY, target production, exact Git SHA `5b6a0108c2515c3b0087551b8ee1e7bb94aea943`. The project alias inventory independently maps all three official aliases to this deployment.
- Runtime error aggregation for 24 hours returned no clusters. Production error/fatal logs for the sampled 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary

Supabase writes: **0**. Article/source/revision rows changed: **0**. Historical snapshots rewritten: **0**. Imports/backfills: **0**. DDL/RLS/grants/policies changed: **0**. Credentials, billing, deployment aliases and manual promotions changed: **0**. The historical Qur'an-import RLS restriction remains untouched. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Next steps

1. Preserve the nine mismatched current/snapshot pairs and compare them only against original editor/change evidence.
2. Recover the six omitted snapshot slug values from source history; do not rewrite old snapshots.
3. Reconcile the two published-but-review-state snapshots through the authorized editorial revision workflow.
4. Keep all 43 articles unverified until qualified reviewers are actually recorded.
5. Retain the five unlinked source candidates pending claim-level review and exact bibliographic/rights checks.
