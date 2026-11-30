# Phase 17 — CMS workflow revision-history and editorial gate audit

**Run:** 30 November 2026, 11:32 Africa/Lagos  
**Scope:** GitHub main, article/revision/source schemas, Supabase live data, reader disclosure, route-smoke coverage, and Vercel production.  
**Change class:** One application-only revision-history safeguard plus a read-only audit. No religious content or database rows changed.

## Findings

### 1. The nine current/snapshot content differences are expected pre-change history, not unexplained corruption

The CMS save handler in app/admin/page.tsx loads the existing article from ie_articles, inserts that old row into ie_article_revisions.snapshot, then updates the article. Its change notes explicitly describe several records as snapshots taken before source-backed draft expansion.

The nine current content values that differ from their latest snapshots therefore represent preserved prior versions:
- Abu Hurayrah
- Aisha
- Ali ibn Abi Talib
- Hafsa
- Sa'd ibn Abi Waqqas
- Salman al-Farsi
- Umar ibn al-Khattab
- Truthfulness in Islam
- Hijrah overview

The latest snapshots for the seven Companion drafts and the two knowledge/Seerah drafts contain fewer content blocks than their current rows. This is consistent with the documented pre-expansion change notes. The differences must not be repaired by overwriting the historical snapshots.

Two separate current workflow-status differences remain:
- Five Pillars of Islam: historical snapshot review, current row published; content, summary, references and tags match.
- What Is Hadith?: historical snapshot review, current row published; content and summary match, but reference_texts differs.

These are legacy publication/history states, not scholarly verification.

### 2. Six historical snapshots omit the slug key

The six snapshots are associated with Abu Hurayrah, Aisha, Ali, Hafsa, Umar and the Hijrah overview. Current ie_articles.slug is non-null. The old snapshots are retained as historical evidence; no slug was inserted into them.

### 3. Fifteen articles have no revision rows

The 15 rows have current article content and remain in review/unverified. No prior revision record exists for them. The absence of a revision is not proof of lost history; a first edit has not necessarily occurred. No synthetic initial snapshots were created.

### 4. Source-link relationships are not included in article revision snapshots

The current CMS loads the article row with select('*') and counts links separately from ie_article_sources. The normal revision snapshot stores the article row, not the linked source relationship rows. Only five legacy snapshots contain a source_ids key. This is a historical provenance limitation: later source-link edits cannot be reconstructed from the article snapshot alone. No source links were changed.

### 5. Workflow shortcut updates previously bypassed revision history — fixed

Before this run, quickStatus() updated ie_articles.status and published_at directly. It did not insert an ie_article_revisions row. This affected shortcut actions such as moving an article to review, unpublishing, or publishing an already-verified draft.

The current change:
- Re-reads the current article row from Supabase.
- Re-checks the verified-publication requirements against that fresh row.
- Reads the next revision number.
- Inserts the exact pre-change article row as a revision snapshot with a workflow-status change note.
- Updates the row only if its updated_at still matches the pre-change row, preventing a stale status action from overwriting a concurrent edit.
- Reports a failed or concurrent update rather than claiming success.

If a later update fails after the snapshot insert, the pre-change snapshot is deliberately retained; it is not deleted. This follows the existing save path's preservation-first behavior.

A new build-time smoke check asserts that the workflow snapshot write appears before the status update and that the compare-and-swap predicate remains present.

### 6. Legacy published/unverified articles remain explicitly labelled

The database migration 20261122180821_enforce_article_verification_guard.sql explicitly grandfathers existing published/unverified rows until their verification state or publication status changes. New publication and status transitions require verified status, two distinct usable citations, a named reviewer and verification notes.

The public article page and cards propagate the verification state and display “Sources not yet verified” for legacy unverified articles, together with an editorial limitations notice. This run did not change either legacy article's status or content.

## Supabase direct evidence

The committed seven-statement SQL file records:
1. Exact article/revision/source-link column schema.
2. Latest snapshot versus current-row field comparison.
3. Articles without revision rows.
4. Historical snapshot JSON key coverage.
5. Current status/verification/reviewer coverage.
6. Qur'an coverage using translations->'en'->>'text'.
7. RLS status across all ie_* tables.

The current article and Qur'an data remain unmodified. All SQL statements are SELECT-only. The historical Qur'an-import RLS restriction remains untouched.

## Application files inspected

- app/admin/page.tsx — normal edit snapshot behavior and workflow shortcut behavior.
- lib/published-content.ts — published-only loader and verification-state propagation.
- app/article/[slug]/page.tsx — public verification badge and editorial disclaimer.
- components/ArticleCard.tsx — card-level verification label.
- components/EditorialIntegrity.tsx — reviewer/source checks and explicit statement that automated checks do not establish scholarly authenticity.
- supabase/migrations/20261122180821_enforce_article_verification_guard.sql — database publication guard.
- scripts/route-smoke.mjs — static navigation, reader, source and publication-safety checks.

Authenticated browser/CMS tests remain SSO-blocked and were not bypassed. The build-time route smoke is static and does not replace authenticated browser testing.

## Vercel production at run start

- Project: mifask-islamic-encyclopedia-liha
- READY deployment: dpl_9Eh7fsvBAcSWn9dxH7KDwXokqF8i
- Exact Git SHA: 01e21cc7232850895e5c83bd908f45d0e237eb71
- Target: production
- Official aliases independently listed on the READY deployment: main, team, and main-branch aliases.
- Runtime error aggregation, 24 hours: no clusters.
- Production error/fatal logs, sampled 30 minutes: no entries.

These are scoped observations, not proof of zero defects. The new Git commit will be checked by exact SHA; no manual deployment, alias reassignment, quota bypass or billing change is permitted.

## Change boundary

- Supabase writes: 0
- Content/source/revision rows changed: 0
- RLS/policy/grant/schema changes: 0
- Imports or backfills: 0
- Application code: additive revision snapshot on workflow shortcut; static smoke coverage added
- Historical snapshots: preserved unchanged
- Credentials/billing/aliases: unchanged

## Next priorities

1. Add source-link relationship snapshots to a future reviewed CMS revision design, without rewriting existing history.
2. Keep all articles unverified until a qualified reviewer is actually recorded.
3. Resolve the two legacy published/unverified articles through the authorized editorial workflow.
4. Recover historical source and import artifacts before adding hashes or retrospective revisions.
5. Continue Qur'an transliteration licensing, Hadith edition/rights reconciliation, and Prophet/Seerah/Companion editorial review.
6. Complete authenticated reader/CMS regression only when approved SSO access is available.

## Build failure and correction

The first Git-integrated build for commit 5521199671a7bf5f35443b333a1cd324263844f2 failed in the Next.js compile step with an unexpected end-of-file syntax error in app/admin/page.tsx. The prebuild route/navigation smoke itself passed (73 internal literal links, 28 unique targets, 26 route templates, and required navigation links present). Inspection isolated the syntax error to backslash-escaped template-literal delimiters introduced in the workflow change-note expression. The corrective revision uses ordinary string concatenation and adds an explicit smoke marker for that exact change-note construction. The failed deployment was not promoted and did not replace the existing READY production deployment. The corrected commit must be checked independently before any readiness claim.


## Corrective deployment verification

The corrected commit acdd9f5d22400baf5e00ece218f63fd8d45a6ad5 reached Vercel READY as deployment dpl_G38S9XoVGFBdZtjAizaFRdFHDxEf, target production, with no alias error. The deployment-specific alias inventory lists all three official aliases: main application, team alias, and main-branch alias.

Build evidence:
- Prebuild route/navigation smoke passed: 73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped, required header/footer links present, category slugs checked.
- Next.js compilation completed successfully.
- Type-checking completed sufficiently to proceed to page-data collection.
- Static page generation completed 79/79.
- Build completed in 32 seconds and deployment outputs were deployed.
- The earlier failed deployment dpl_F2Sbamn6FZdksAoyodxejztc6eUs was not promoted and is superseded by the corrected READY deployment.

Production monitoring after deployment:
- Runtime error aggregation, 24 hours: no clusters.
- Production error/fatal logs, sampled 30 minutes: no entries.
These are scoped observations, not proof of zero defects.

The deployment alias inventory includes existing shareable-link protection-bypass metadata on the main alias. This run did not use, create, renew, or modify any bypass. Authenticated reader/CMS testing remains SSO-blocked and was not attempted through a bypass.
