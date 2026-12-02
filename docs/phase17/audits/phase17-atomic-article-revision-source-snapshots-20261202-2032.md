# Phase 17 — Atomic article and source revision snapshots

**Execution:** 2 December 2026, 20:32 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** [smartmil79-afk/mifask-islamic-encyclopedia](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia)

## Finding

The CMS previously captured a source-aware revision in one PostgREST request, then updated the article in a separate request. If the later optimistic-concurrency update failed, the revision row remained even though the article did not change. Revision numbers were also allocated with a client-side `MAX(revision_number)+1` read, leaving a concurrent-editor collision window.

Live preflight showed 35 existing revisions, zero duplicate `(article_id, revision_number)` keys, five snapshots with `source_ids`, zero snapshots with `source_links`, 28 articles with revisions, 70 article/source links and 56 source records. The revision table had no unique index on article/revision number. The only non-internal trigger across `ie_articles`, `ie_article_sources` and `ie_article_revisions` was the existing article verification guard.

## Applied migration

Migration: `20261202193628_phase17_atomic_article_revision_source_snapshots`

File: [20261202193628_phase17_atomic_article_revision_source_snapshots.sql](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/20261202193628_phase17_atomic_article_revision_source_snapshots.sql)

Changes:

1. Added a unique index on `ie_article_revisions(article_id, revision_number)` after a duplicate-key preflight.
2. Added `public.ie_update_article_with_revision(uuid,timestamptz,jsonb,text)`.
3. The RPC is explicitly **SECURITY INVOKER**, uses an empty search path, and is executable by `authenticated` only (not `anon` or PUBLIC).
4. It requires an authenticated user with an active `admin`, `editor` or `reviewer` row in `ie_admins`.
5. It locks the target article row, checks the caller's expected `updated_at`, validates the payload key allowlist, and enforces reviewer/publisher role transitions.
6. It builds the pre-change article snapshot and complete linked-source snapshot from live `ie_article_sources` + `ie_sources` rows. Each source snapshot includes source ID/type/title/citation/URL/notes/reliability note/source creation timestamp and link citation detail.
7. It inserts the next revision and updates the article within the same Postgres transaction. Any error rolls both operations back.
8. It derives `changed_by` from the authenticated JWT email (falling back to the authenticated UID), preserves the original article author, and lets the server set `updated_at` and `published_at`.

The function does not bypass RLS, use SECURITY DEFINER, or grant service-role access. Existing article verification trigger and policies remain in force.

## Application integration

Updated `app/admin/page.tsx`:

- Article edits now call the atomic RPC instead of separate client-side revision INSERT and article UPDATE requests.
- Workflow status changes use the same RPC.
- Removed the client-side source snapshot helper and client-side revision-number allocation.
- The history view already renders `snapshot.source_links`; no history UI schema change was required.

New articles still begin without a prior-state revision, which is expected. The next edit or workflow transition records revision 1 with the complete pre-change source snapshot.

## Legacy history and limits

The 35 existing revisions were preserved exactly. Their five existing `source_ids` snapshots remain intact. The 30 revisions without source IDs and all 35 revisions without `source_links` were not backfilled because historical source relationships cannot be reconstructed reliably from current links.

Authenticated CMS execution and browser regression remain SSO-blocked. No synthetic JWT, impersonation or SSO bypass was used. Therefore the RPC was verified through catalog metadata, grants, schema, RLS policy and static application-call inspection, not by an authenticated end-to-end invocation. Vercel/Git CI must complete before release confidence is increased.

## Security and content boundaries

- All 20 public Encyclopedia tables retain RLS.
- No RLS policies, table grants, function EXECUTE grants on existing functions, Auth settings or billing settings were changed.
- The historical Qur'an-import RLS restriction remains untouched.
- No article, source link, revision, Qur'an, Hadith, Prophet or Seerah data was modified by the migration.
- No content was imported and no historical hash or scholarly verification was fabricated.

## Verification SQL

See [phase17-atomic-article-revision-source-snapshots-20261202-2032.sql](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/docs/phase17/audits/phase17-atomic-article-revision-source-snapshots-20261202-2032.sql). It contains 12 read-only statements for function mode/grants, unique index, duplicate revision keys, legacy snapshot coverage, trigger inventory, RLS, row counts, source integrity and migration history.
