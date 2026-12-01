# Phase 17 — Companion Salman draft overlap and revision-count correction

**Run:** 2026-12-01 23:18 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Pre-run main:** `8c43b0e0f5b215d6a456230ed0fa1f65d53f7605`  
**Pre-run PHASE17_STATUS.md blob:** `fc9df1d6694aaf99323679666d2cf8c7829512e5`

## Scope and method

Inspected the live `ie_articles`, `ie_article_sources`, `ie_sources`, `ie_article_revisions` and `ie_categories` schemas through `information_schema.columns` before querying. The nine-statement audit is read-only and is committed at `docs/phase17/audits/phase17-companion-salman-draft-overlap-and-revision-count-correction-20261201-2318.sql` (blob `d7e8ce29addc95801e954ac215d04272dda7ace6`). The committed SQL was fetched back byte-for-byte and all nine SELECT statements were executed individually against live Supabase.

## Findings

### Two overlapping Salman-named drafts

Both records are in `The Companions`, have `status=review` and `verification_status=unverified`, and retain separate slugs:

| Slug | Content blocks | Reference-text entries | Source links | Actual revisions |
|---|---:|---:|---:|---:|
| `companion-salman-al-farisi-reference-index` | 6 | 1 | 1 | 1 |
| `companion-salman-reference-index` | 4 | 3 | 2 | 1 |

Both link the same existing TDV source record, not two duplicate source-catalog records:

- Source ID: `a3f964f7-5b24-459c-ad4e-7dc88d0afe18`
- Bibliographic title: “Selmân-ı Fârisî — TDV İslâm Ansiklopedisi”
- Citation: İbrahim Hatiboğlu, TDV İslâm Ansiklopedisi, vol. 36 (2009), pp. 441–443
- URL: https://islamansiklopedisi.org.tr/selman-i-farisi

The second draft additionally links a distinct report-level pointer:

- Source ID: `861f9ebd-0d4d-42b5-9b18-d752ae68694b`
- Riyad as-Salihin 148
- https://sunnah.com/riyadussalihin:148
- Source record explicitly says editorial review and trusted-edition checking remain pending.

The drafts use the spelling variants “al-Farisi” and “al-Farsi”. Their content is not identical: one is a six-block, more detailed attributed biography; the other is a four-block summary with an additional Hadith pointer. Shared subject and shared TDV source establish substantial overlap, but do not by themselves authorize an automatic merge or deletion. Both records remain intact and unverified.

### Corrected revision counts

A prior exploratory per-article aggregate joined source links and revisions simultaneously, which can multiply rows when an article has more than one source. This run corrected the counting method by using independent scalar subqueries for source and revision counts.

Corrected Companion totals:

- Articles: 25
- Actual revision rows: 22
- Articles without any revision: 9
- Revisions containing a `source_links` snapshot key: 0
- Duplicate per-article revision-number groups: 0
- Duplicate article/source pairs: 0

Each Salman draft has exactly one revision. The earlier apparent count of two revisions for the second Salman draft was join fan-out from its two source links, not two stored revision rows.

### Companion editorial/content integrity

- All 25 Companion articles remain in review and unverified.
- Missing summaries: 0.
- Invalid or empty content-array shapes: 0.
- Articles without reference-text entries: 0.
- No article/source relationship duplicates.
- No duplicate revision-number groups.

The 25 records are CMS articles, not a verified count of 25 unique individuals. README already warns that two Salman-named drafts overlap and remain separate pending editorial reconciliation.

## Production evidence

At run start, Vercel deployment `dpl_56RTrqMUcuK1MGCMk8vX129GdrSt` was directly fetched and confirmed:

- State: `READY`
- Target: `production`
- Exact Git SHA: `8c43b0e0f5b215d6a456230ed0fa1f65d53f7605`
- Alias error: none
- Deployment alias array contains the main application, team alias and main-branch alias.

The actual project ID from the deployment is `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`. Correct-project runtime error aggregation for 24 hours returned no clusters; production error/fatal runtime logs for the sampled 30 minutes returned no entries. GitHub's Vercel commit status for the current production SHA was `success`. These are scoped observations, not a guarantee of zero defects.

## Safety boundary

- Supabase writes: 0
- Imports: 0
- DDL, grants, policies or RLS changes: 0
- Article, source or revision changes: 0
- No automatic draft merge or deletion
- No scholarly verification, dates, source history or licensing permissions fabricated
- Historical Qur'an-import RLS restriction remains unchanged
- Authenticated reader/CMS testing remains SSO-blocked; no bypass attempted
- No manual Vercel deployment, promotion, alias reassignment, quota workaround or billing change

## Next actions

1. Keep both Salman drafts separate until a qualified editor decides whether to consolidate them.
2. If consolidated, preserve the distinct Riyad 148 pointer and all report-level caveats; do not assume that the Hadith source validates the biographical narrative.
3. Implement future atomic revision snapshots that include linked source records.
4. Preserve the 22 historical revisions; do not backfill source links into old snapshots without contemporaneous evidence.
5. Continue reviewer authorization hardening and the wider Companion scholarly review.

