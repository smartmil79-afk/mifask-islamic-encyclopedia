# Phase 17 — Article source-link revision snapshot audit

**Run:** 2026-11-30 13:41 Africa/Lagos  
**Repository pre-run main:** `bad62bb24ddaf43bb3ef355f04141ca3fc965894`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `mifask-islamic-encyclopedia-liha`

## Findings

- Schema inspection confirmed `ie_article_revisions.snapshot` is non-null JSONB; `ie_article_sources` links `article_id` and `source_id`; `ie_sources` stores `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`, and `created_at`.
- Verified foreign keys: `ie_article_sources.article_id → ie_articles.id`, `ie_article_sources.source_id → ie_sources.id`, and `ie_article_revisions.article_id → ie_articles.id`.
- RLS is enabled on all four relevant tables. Existing authenticated admin/editor/reviewer policies permit source-link and source reads and revision inserts; public source reads remain limited to published article relationships. No policy changes.
- Direct baseline: 43 articles, 70 article-source links, 43 articles with sources, 51 distinct linked sources, and 56 source-catalogue records.
- Historical revision baseline: 35 revisions; 35/35 lack a `source_links` snapshot key; zero have a non-array `source_links` value. Existing history is preserved and not backfilled.
- A source-record sample for `abu-hanifa-reference-index` confirms source metadata can be captured without inventing fields: source ID, type, title, citation, URL, notes, reliability note, source creation timestamp, and relationship citation detail.
- Editorial inventory remains 43 articles. No article was published or marked verified.

## Implemented application improvement

- Added `captureArticleSourceSnapshot(articleId)` using the schema-confirmed FK `ie_article_sources_source_id_fkey` in one joined read.
- New revision snapshots now include `source_links_snapshot_version: 1` and the exact linked source records plus each relationship's `citation_detail`.
- Both the normal article-edit save path and workflow shortcut path capture source links before inserting the pre-change revision snapshot.
- If the linked source relationship or source record cannot be read, the CMS aborts the article/workflow update rather than saving an incomplete revision.
- Article edits now fetch the current row, compare it with the editor's loaded `updated_at`, and use an `updated_at` compare-and-swap condition for the update.
- Revision history now displays source titles and citation details captured at that revision. Legacy snapshots without the key are explicitly labelled as predating source-link snapshots.
- Added static route-smoke assertions for the FK-backed source query, snapshot-before-update order, concurrency guard, source snapshot version, and legacy-history notice.

## SQL verification

The eight statements in the companion SQL file were executed individually as read-only queries. The exact SQL was committed with the implementation and evidence report. No database writes occurred.

## Production at run start

- Deployment `dpl_2caUqg62gkSYyuMRyXu4BXEsnVr1` was directly verified `READY`, target `production`, exact Git SHA `bad62bb24ddaf43bb3ef355f04141ca3fc965894`.
- Deployment-specific alias inventory listed all three official aliases: main, team, and main-branch.
- Runtime error aggregation over 24 hours returned no clusters.
- Production error/fatal logs in the sampled 30-minute window returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary and limitations

- Supabase writes: 0. Database schema, source rows, article rows, revision rows, policies, grants, and RLS were not changed.
- Existing 35 revision snapshots were not rewritten or backfilled.
- Authenticated browser testing remains SSO-blocked; no bypass was attempted.
- The source-link snapshot feature is covered by static smoke assertions and will be exercised by the next Git-integrated Vercel build. Runtime CMS behavior still requires an approved authenticated test session.
- Historical Qur'an-import RLS restriction remains untouched.

## Next priorities

1. Verify the Git-integrated build and deployment for the source-aware CMS change.
2. Exercise article edit and workflow history in an approved authenticated CMS session.
3. Keep legacy revision snapshots immutable; do not fabricate past source-link states.
4. Continue Qur'an transliteration licensing, Hadith edition/rights, and Prophet/Seerah/Companion editorial verification.


## Build follow-up — 2026-11-30 13:42 Africa/Lagos

The first Git-integrated build for commit `bfc7c9756f7361b5aad9b5e4c7424c10b10522b0` failed during `prebuild`. Vercel build event `dpl_3PvxdRr3JrEPcTAQDk3LH29BMGQH` reports a route-smoke JavaScript syntax error: a misplaced parenthesis in the helper-boundary `indexOf` call caused the second argument to be parsed as a duplicate `const` declarator (`sourceSnapshotStart`). The route-smoke script did not execute; no Next.js compile occurred.

The follow-up changes only the route-smoke boundary call to pass `sourceSnapshotStart` as the second argument to `indexOf`. The corrected file is committed separately and will be verified by its own Git-integrated deployment. The failed deployment was not promoted; production aliases remain on the previously verified READY deployment.


## Successful Git-integrated deployment — 2026-11-30 13:43 Africa/Lagos

Corrected commit `d0a7520490621da9dd9c025d10b7be107f086397` deployed as `dpl_8q8bgiLz9Ab4pnz1mKXxr1VNFh14`, directly verified READY, target production, no alias error. The deployment-specific alias inventory lists all three official aliases; independent main-alias lookup resolves to this deployment.

Build evidence: route smoke passed (73 internal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped); Next.js compiled in 5.0 seconds; type validation completed; 79/79 static pages generated; build completed in 37 seconds; Vercel reported deployment completed. Runtime error aggregation (24h) had no clusters and sampled production error/fatal logs (30m) had no entries. These are scoped observations. Authenticated CMS behavior remains SSO-blocked and has not been manually tested.
