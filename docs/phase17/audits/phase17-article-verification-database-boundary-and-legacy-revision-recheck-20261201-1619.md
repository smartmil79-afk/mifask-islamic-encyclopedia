# Phase 17 — Article verification database-boundary and legacy revision recheck

**Run:** 2026-12-01 16:19 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Branch before audit:** `main` at `4f83c3554f63b4362272893cdcfceb853f144d66`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit SQL:** `phase17-article-verification-database-boundary-and-legacy-revision-recheck-20261201-1619.sql`

## Executive result

The prior CMS verification-enforcement concern is confirmed by a second, schema-first live audit. The browser UI has a reviewer-only gate, but the database's authenticated table privileges, RLS policy and trigger do not independently bind verification changes to an active reviewer identity. This is a structural authorization gap, not an exploit test. No direct authenticated API update was attempted.

The audit also found that none of the 35 existing article revision snapshots contains the current source-link snapshot array. The current CMS code captures linked-source metadata for new revisions, but its revision INSERT and article UPDATE are separate Supabase requests rather than one atomic database transaction.

No production remediation was applied. A database migration or reviewer account change requires an isolated test and authorized review first.

## GitHub repository inspection

- Repository default branch: `main`.
- Pre-run commit: `4f83c3554f63b4362272893cdcfceb853f144d66`.
- Pre-run `docs/PHASE17_STATUS.md` blob: `f76c7281211dc27562f0ed8debd36aa8b3069d5f`.
- GitHub branch API reported `protected=false`; required status-check enforcement is `off`. No branch-protection settings were changed.
- Relevant source files were fetched from main:
  - `supabase/migrations/202611200002_encyclopedia_cms_admin_access.sql`
  - `supabase/migrations/202611200005_editorial_verification_and_search.sql`
  - `supabase/migrations/20261122180821_enforce_article_verification_guard.sql`
  - `supabase/migrations/20261126182351_harden_ie_admin_rls_roles_and_auth_uid_initplan.sql`
  - `app/admin/page.tsx`
  - `lib/editorial-reference-gate.mjs`
- The admin page uses client-side `canVerify = role === 'reviewer'` and `verificationAuthorization(...)`. This is a useful UI guard but is not a database authorization boundary.

## Schema and database evidence

The exact columns were inspected through `information_schema.columns` before the audit queries. Relevant fields:

- `ie_articles`: `status`, `verification_status`, `reviewer_name`, `verified_by`, `verified_at`, `verification_notes`, `reference_texts`.
- `ie_article_revisions`: `article_id`, `revision_number`, `snapshot`, `changed_by`, `change_note`, `created_at`.
- `ie_admins`: `user_id`, `role`, `active`.

Constraints are present:
- `ie_admins_role_check`: role must be admin, editor or reviewer.
- `ie_articles_status_check`: status must be draft, review, verified, published or archived.
- `ie_articles_verification_status_check`: verification status must be unverified, sources_checked, reviewed or verified.
- `ie_article_revisions_article_id_revision_number_key`: unique (article_id, revision_number). The existing revision sequences have no duplicate or non-contiguous numbers.

## Confirmed authorization gap

### RLS and grants

Live `pg_policies` shows:

- `IE admin manage articles`: authenticated `ALL` for any active `ie_admins` row with role admin, editor or reviewer.
- `IE published articles public read`: anon/authenticated SELECT where status is published.
- `IE admins add revisions`: authenticated INSERT for active admin/editor/reviewer.
- `IE admins read revisions`: authenticated SELECT for active admin/editor/reviewer.
- `IE admins may view own access record`: authenticated SELECT limited to `user_id = auth.uid()`.

Effective authenticated table/column privileges were checked directly:
- `ie_articles`: SELECT, INSERT, UPDATE and DELETE are granted.
- Verification fields `verification_status`, `verified_by`, `verified_at`, `reviewer_name` and `verification_notes` all have UPDATE privilege.
- `ie_article_revisions`: SELECT and INSERT are granted; UPDATE and DELETE are not granted to authenticated.

### Trigger

The live `ie_articles_verification_guard` is a BEFORE INSERT OR UPDATE trigger. Its function:

- Is SECURITY INVOKER (not SECURITY DEFINER).
- Is owned by postgres and pins `search_path=public, pg_temp`.
- Requires at least one distinct usable reference for sources_checked/reviewed/verified.
- Requires at least two distinct usable references for verified.
- Requires non-empty reviewer_name and verification_notes.
- Does not query `ie_admins`.
- Does not inspect `auth.uid()` or `auth.jwt()`.
- Does not bind `verified_by` to a JWT identity; it accepts caller-supplied `verified_by` or falls back to caller-supplied `reviewer_name`.
- Does not compare OLD and NEW scholarly-content fields to invalidate an existing verification.
- Its publication gate fires on INSERT, status transition, verification-status transition or when the new verification status is verified. It does not reject a content-only update to an already-published/unverified article if status and verification status remain unchanged.

Because the RLS policy admits active editors as well as reviewers and the table grants UPDATE on verification columns, the database does not independently enforce reviewer-only verification. An active editor could attempt to supply the non-empty reviewer fields and references required by the trigger. This is a confirmed structural gap; no direct API call or exploit was attempted.

Similarly, an active editor can attempt a direct content update that bypasses the client-side published-content change gate. No row was changed or test update attempted.

## Current editorial state

Direct aggregate queries returned:

| State | Count |
|---|---:|
| Total articles | 43 |
| Published + unverified | 2 |
| Review + unverified | 41 |
| Verified | 0 |
| Reviewer name populated | 0 |
| verified_by populated | 0 |
| verified_at populated | 0 |

Active `ie_admins` inventory: one active admin, zero active reviewers. The CMS currently has no active reviewer account; no reviewer was provisioned.

## Legacy revision snapshot recheck

- Revision rows: 35.
- Articles with revisions: 28.
- JSON object snapshots: 35.
- Snapshot `source_links` arrays: 0.
- Revisions without a source-links snapshot array: 35.
- Snapshots with verification_status: 35.
- Snapshots marked verified: 0.
- Non-empty historical verified_by: 0.
- Non-empty historical verified_at: 0.
- Non-empty changed_by: 31.
- Non-empty change_note: 35.
- Duplicate revision numbers: 0.
- Non-contiguous revision sequences: 0.
- Maximum revisions for one article: 3.

The current `app/admin/page.tsx` has `captureArticleSourceSnapshot()` and adds `source_links_snapshot_version: 1` plus a `source_links` array to new snapshots. These fields are absent from all 35 existing revisions. Do not backfill old source snapshots from current links: that would falsely represent today's source relationships as historical state.

The current client saves a revision row and then updates the article in separate Supabase requests. A failed or conflicted article update can therefore leave a revision record without the matching article change. The unique (article_id, revision_number) constraint protects against duplicate sequence numbers but does not make the two operations atomic.

## Supabase RLS and advisor state

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- No policy, grant, trigger, function, schema or data changes were made.
- Existing advisor findings remain: 30 anonymous-executable SECURITY DEFINER warnings, 31 authenticated-executable SECURITY DEFINER warnings, 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy warnings. These are project-wide advisor counts, not all specific to the encyclopedia.
- Health advisor lints: 0 in the most recent available project advisor result.
- Historical Qur'an-import RLS restriction remains untouched.

## Vercel production verification

The prior status report described the latest documentation deployment as BUILDING. A fresh exact-SHA lookup shows that deployment has since reached READY:

- Deployment: `dpl_6gsXxaDAtZnPhNmQcekS5GeBgDkB`.
- Exact Git SHA: `4f83c3554f63b4362272893cdcfceb853f144d66`.
- Target: production.
- State: READY.
- Alias error: null.
- All three aliases independently resolve to this deployment:
  - `mifask-islamic-encyclopedia-liha.vercel.app`
  - `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
  - `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Project runtime error aggregation (24h) returned no clusters. Sampled production error/fatal logs (30m) returned no entries. These are scoped observations, not proof of zero defects.

## SQL execution and change boundary

The committed SQL audit contains 11 SELECT statements. The file was fetched back from GitHub and matched byte-for-byte. All 11 statements were executed individually against live Supabase and returned successfully.

- Supabase writes: 0.
- DDL/migrations: 0.
- RLS/policy/grant changes: 0.
- Trigger/function changes: 0.
- Article content/status/revision changes: 0.
- Reviewer-account changes: 0.
- Credentials used: 0.
- Billing changes: 0.
- Deployment alias changes: 0.
- Authenticated API exploitation or SSO bypass: 0.

## Recommended remediation — not applied

1. Replace client-authoritative verification with a database-enforced reviewer check using the authenticated identity and active `ie_admins` role. Preserve RLS and avoid granting broader privileges.
2. Bind `verified_by` to `auth.uid()` (and a server-resolved display identity), never to free-form caller input.
3. Compare OLD/NEW scholarly content at the database boundary; invalidate verification and prevent published content from changing without re-review.
4. Move revision creation plus article update into one transaction, preferably a narrowly scoped RPC with explicit authorization, source snapshot capture, optimistic concurrency and an immutable revision row.
5. Preserve existing legacy revisions exactly; do not invent source-link snapshots.
6. Add isolated tests for admin/editor/reviewer role changes, revoked accounts, JWT mismatch, content-only updates to published articles, duplicate concurrent revision attempts, failed update rollback and source snapshot fidelity.
7. Do not apply a migration until isolated testing and authorized review are complete. Authenticated tests remain SSO-blocked.

## Next priorities

- Prepare a narrowly scoped, reviewable migration/RPC design without applying it to production.
- Continue source-backed Islamic content and licensing work while CMS enforcement is blocked.
- Preserve all 43 article statuses; do not mark any article verified.
- Keep the 35 legacy snapshots unchanged and ensure new source-aware revisions are preserved.
- Recheck production deployment state after the status commit; do not claim READY until exact-SHA and alias evidence is available.
