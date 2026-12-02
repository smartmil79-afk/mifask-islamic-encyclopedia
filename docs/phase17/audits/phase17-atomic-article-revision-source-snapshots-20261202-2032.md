# Phase 17 — Atomic article and source revision snapshots

**Execution:** 2 December 2026, 20:32–20:42 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** [smartmil79-afk/mifask-islamic-encyclopedia](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia)

## Finding

The CMS previously captured a source-aware revision in one PostgREST request, then updated the article in a separate request. If the later optimistic-concurrency update failed after revision INSERT, the revision row remained even though the article did not change. Revision numbers were also allocated with a client-side `MAX(revision_number)+1` read, leaving a concurrent-editor collision window.

Live preflight showed 35 existing revisions, zero duplicate `(article_id, revision_number)` keys, five snapshots with `source_ids`, zero snapshots with `source_links`, 28 articles with revisions, 70 article/source links and 56 source records. The revision table had no unique index on article/revision number. The only non-internal trigger across `ie_articles`, `ie_article_sources` and `ie_article_revisions` was the existing article verification guard.

## Applied migrations

### 1. Atomic revision function

Migration: `20261202193628_phase17_atomic_article_revision_source_snapshots`

File: [Atomic revision migration](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/20261202193628_phase17_atomic_article_revision_source_snapshots.sql)

- Added unique index `ie_article_revisions_article_revision_number_uidx` after duplicate-key preflight.
- Added `public.ie_update_article_with_revision(uuid,timestamptz,jsonb,text)`.
- The RPC is **SECURITY INVOKER**, has an empty search path and relies on existing RLS.
- It requires an authenticated active `admin`, `editor` or `reviewer` row.
- It locks the target article row, checks expected `updated_at`, validates the payload key allowlist, and enforces reviewer-only review-state changes and admin/reviewer publication.
- It builds the pre-change article snapshot and complete linked-source snapshot from live `ie_article_sources` + `ie_sources` rows. Each source snapshot includes source ID/type/title/citation/URL/notes/reliability note/source creation timestamp and link citation detail.
- It inserts the revision and updates the article in one database transaction. Any failure rolls both operations back.
- It derives `changed_by` from the authenticated JWT email (falling back to UID), preserves original article author, and server-controls timestamps.

### 2. Explicit service-role revoke

The first post-migration ACL audit found an explicit `service_role` EXECUTE entry from the project's default function ACLs. The RPC is a browser CMS operation and has no service-role caller, so a narrow follow-up migration removed that entry.

Migration: `20261202194011_phase17_revoke_service_role_article_revision_rpc`

File: [Service-role revoke migration](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/20261202194011_phase17_revoke_service_role_article_revision_rpc.sql)

Direct `has_function_privilege` verification after the revoke: anon=false, authenticated=true, service_role=false.

## Application and build-smoke integration

Updated `app/admin/page.tsx`:

- Article edits and workflow status changes now call the atomic RPC.
- Removed the client-side source snapshot helper, separate revision INSERT, separate article UPDATE and client-side revision-number allocation.
- Existing history UI continues to render `snapshot.source_links` and explicitly labels legacy revisions.

The first Git-integrated Vercel build for commit `0969c65524b22f58db9cc70ac738c2502e8b0c6e` failed in `scripts/route-smoke.mjs`, because the static smoke checks still required the old client-side helper and two separate writes; TypeScript compilation was not reached. The smoke checks were updated to assert the atomic RPC call sites, invoker/locking/source-snapshot migration markers, unique revision index and explicit service-role revoke. The follow-up commit `d0e377dfdf14536047015d5a49bf315165a97210` passed the route smoke check (73 internal literal links, 28 unique targets, 26 route templates), Next.js compilation, lint/type checking and static generation (79/79 pages). Its Git-integrated production deployment `dpl_3QMUFEJp6nq1MDUKt8HzMDEJsrQH` is independently verified READY.

## Legacy history and limits

The 35 existing revisions were preserved. Five existing `source_ids` snapshots remain intact. Zero historical revisions have a `source_links` snapshot. No backfill was attempted because historical source relationships cannot be reconstructed reliably from current links.

Authenticated CMS execution and browser regression remain SSO-blocked. No synthetic JWT, impersonation or SSO bypass was used. The RPC was verified through live catalog metadata, effective grants, schema, RLS policy and static application-call inspection, not by an authenticated end-to-end invocation.

## Direct Supabase verification

- Migration versions recorded: `20261202193628` and `20261202194011`.
- RPC: `prosecdef=false`, `search_path=""`.
- Effective EXECUTE: anon=false, authenticated=true, service_role=false.
- Unique index present; duplicate article/revision keys=0.
- Revisions=35; source_ids snapshots=5; source_links snapshots=0 (legacy).
- Articles=43; article-source links=70; sources=56.
- Orphan article links=0; orphan source links=0; duplicate article/source pairs=0.
- IE RLS: 20/20 enabled; 0 disabled.
- Existing article verification trigger remains unchanged.

See [read-only verification SQL](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/docs/phase17/audits/phase17-atomic-article-revision-source-snapshots-20261202-2032.sql).

## Production and content boundaries

Before this change, production deployment `dpl_B1UJzms8QU4LPkByuRmz5RJLmi9F` was READY on commit `82e8832f4dc02c716213440e82517e4eec8d3e43`, with all three official aliases verified. Its 24-hour error aggregation had no clusters and deployment-scoped 30-minute error/fatal logs had no entries (bounded observations).

The first code commit deployment `dpl_48Rx4fWXopxKnGHxyPbrRnaL2PFS` reached ERROR because the stale route-smoke assertions failed and received no production alias ownership. The corrected follow-up deployment `dpl_3QMUFEJp6nq1MDUKt8HzMDEJsrQH` is READY on exact SHA `d0e377dfdf14536047015d5a49bf315165a97210`; all three official aliases independently resolve to it, and the main hostname lookup independently confirms the same deployment.

No article/source/revision rows or religious content were changed by the migrations. All 20 RLS flags/policies, existing function grants, Auth and billing settings remain unchanged. The historical Qur'an-import RLS restriction remains untouched.


## Follow-up production verification — 2026-12-02 20:43 Africa/Lagos

- GitHub main at verification: `d0e377dfdf14536047015d5a49bf315165a97210`; Vercel GitHub check: success.
- Exact deployment: `dpl_3QMUFEJp6nq1MDUKt8HzMDEJsrQH`, state READY, target production, exact commit SHA match, aliasError=null.
- Build evidence: route smoke passed (73 internal literal links, 28 unique targets, 26 route templates); Next.js compilation passed; lint/type checking completed; static pages generated 79/79. One existing edge-runtime/static-generation warning remains.
- Independent alias lookups for the main application hostname, team alias and main-branch alias all returned deployment ID `dpl_3QMUFEJp6nq1MDUKt8HzMDEJsrQH`. The main hostname independently resolves to this deployment.
- Correct-project 24-hour runtime error aggregation returned no clusters. Deployment-scoped 30-minute production error/fatal log query returned no entries. Bounded observations only.
- The previous failed deployment `dpl_48Rx4fWXopxKnGHxyPbrRnaL2PFS` remains ERROR and is not an alias owner; no manual alias reassignment was performed.
- Authenticated CMS/RPC end-to-end testing remains SSO-blocked. The deployment build does not prove authenticated RPC behavior.

