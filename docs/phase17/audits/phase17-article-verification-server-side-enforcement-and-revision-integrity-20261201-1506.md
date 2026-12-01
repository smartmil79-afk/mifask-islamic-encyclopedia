# Phase 17 — Article verification server-side enforcement and revision integrity audit

**Run:** 2026-12-01 15:06 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `bc2144a34626284aec793c051eb5357d0d374c7a`  
**Supabase project:** `honsqapwikfghoubwhcf`

## Executive finding

The article editorial workflow has useful client-side safeguards, and the database has RLS enabled. However, the database does not independently enforce the reviewer-only verification rules implemented by the browser CMS.

This is a **high-priority integrity gap**, not an observed exploit. No direct API write or authorization bypass was attempted.

## Evidence

### 1. Schema and RLS

Schema-first inspection confirmed the actual columns of `ie_articles`, `ie_article_revisions` and `ie_admins`. All three tables have RLS enabled. Across the public encyclopedia schema, 20/20 `ie_*` tables have RLS enabled and zero are disabled.

The live policies show:

- `ie_articles`: authenticated active `admin`, `editor` and `reviewer` accounts have an `ALL` policy.
- `ie_article_revisions`: the same active roles can INSERT and SELECT revisions.
- `ie_admins`: authenticated users can SELECT only their own access record.
- Public article SELECT is restricted to rows whose status is `published`.

The article policy is role-aware for table access, but it does not impose column-level restrictions on verification fields.

### 2. Database trigger

The live `ie_articles_verification_guard` is a BEFORE INSERT OR UPDATE trigger. Its function is SECURITY INVOKER, owned by postgres, with `search_path=public, pg_temp`.

It currently:

- Requires at least one usable reference, a non-empty `reviewer_name` and verification notes for `sources_checked`, `reviewed` and `verified`.
- Requires at least two distinct usable references for `verified`.
- Applies a publication check to inserts and status/verification transitions.
- Clears `verified_by` and `verified_at` when the status is not `verified`.
- For `verified`, fills `verified_by` from caller-supplied `reviewer_name` when `verified_by` is empty.

The function definition does **not** query `ie_admins`, call `auth.uid()` or `auth.jwt()`, or bind the verification actor to the authenticated reviewer. Its non-empty reviewer-name check is not proof that the caller holds the reviewer role.

The existing browser CMS imports `verificationAuthorization` and applies it in a `'use client'` page before issuing direct Supabase table operations. This is a useful UI guard, but it is not a database authorization boundary.

Consequently, the combination of the broad active-admin/editor/reviewer table policy and the trigger's caller-supplied reviewer-name check appears to allow an authenticated active admin/editor to bypass the browser-only reviewer restriction by calling the table API directly. This conclusion is based on policy and function inspection; no such call was made.

### 3. Published-content change protection

The browser CMS checks whether scholarly fields changed and prevents a published article from remaining published/unverified after a content change.

The database trigger does not compare the old and new scholarly fields (`title`, `summary`, `content`, `arabic_text`, `reference_texts`, etc.). Its publication condition is triggered by INSERT, status change, verification-status change, or a new `verified` status. An UPDATE to an already-published, unverified article that leaves both workflow status fields unchanged does not enter that publication check.

Therefore the browser's published-content protection is also not independently enforced at the database boundary.

### 4. Revision snapshots

The browser CMS captures linked source records and inserts an `ie_article_revisions` snapshot before updating an existing article. The live trigger inventory contains the verification guard on `ie_articles`, but no trigger on `ie_article_revisions` and no database-side coupling that makes every article content update require a corresponding snapshot in the same transaction.

A direct table update could therefore bypass the UI's snapshot sequence. No update was attempted.

### 5. Current live content and reviewer inventory

- Published / unverified articles: 2.
- Review / unverified articles: 41.
- Verified articles: 0.
- Current `verified_by`, `verified_at` and `reviewer_name` populated: 0 across the current 43 articles.
- Active CMS accounts: one `admin`; no active `reviewer` account was returned.

The two historically published/unverified articles were not changed. All drafts remain unverified.

## Recommended remediation design — not applied

1. Keep RLS enabled. Do not broaden any policy.
2. Enforce reviewer authority in the database trigger or a narrowly scoped authenticated RPC using the caller's `auth.uid()` and an active `ie_admins.role='reviewer'` record. Do not trust `reviewer_name` or caller-supplied `verified_by` as identity proof.
3. Bind `verified_by` to the authenticated JWT email for a verified transition. Preserve display name separately.
4. Compare old/new scholarly fields in the database. A content-changing update to a published or reviewed/verified article must move it to review/draft or be re-reviewed by an active reviewer with fresh notes.
5. Move article update plus source-aware revision snapshot into one transaction (for example, a carefully scoped RPC), so a successful content update cannot omit its snapshot.
6. Add tests for admin/editor direct API attempts, reviewer success, inactive/revoked reviewer, missing JWT identity, content-change invalidation, published-content protection and snapshot atomicity. Run them in an isolated test environment before production migration.
7. Provision reviewer accounts only through the authorized account-administration process. No reviewer account was created in this run.

## Change boundary

- Database writes: 0.
- DDL, trigger, function, grant, policy or RLS changes: 0.
- Article content, statuses and revision snapshots changed: 0.
- Credentials, billing, deployment aliases and SSO access changed: 0.
- No exploit attempt, direct API bypass, SSO bypass or production write was performed.

## Next actions

Prioritize a reviewed server-side enforcement migration and transaction design in a test environment. Keep the two existing published/unverified articles untouched until qualified review. Authenticated CMS/browser regression remains SSO-blocked; this audit is based on live schema/policy/function inspection and source review, not authenticated end-to-end testing.
