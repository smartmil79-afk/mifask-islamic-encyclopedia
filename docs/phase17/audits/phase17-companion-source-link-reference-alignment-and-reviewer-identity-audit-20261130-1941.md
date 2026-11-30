# Phase 17 — Companion source/reference alignment and reviewer identity audit

**Execution:** 2026-11-30 19:41 Africa/Lagos  
**Repository pre-run main:** `6cfa66be115b699f7968b519f36d2316e44da639`  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Production at run start:** `dpl_Bza9LRFjK9BTaSW4rYpceBQ9vd3x`, READY, exact Git SHA `6cfa66be115b699f7968b519f36d2316e44da639`.

## Findings

### Companion reference/source alignment

- 25 Companion articles; all remain `review` / `unverified`; none is published or verified.
- The 25 articles contain 70 `reference_texts` entries and 41 structured `ie_article_sources` rows across 36 distinct source records.
- 19 articles have different counts of textual reference entries and structured source links; aggregate positive count difference=29.
- This is a reconciliation signal, **not proof of 29 missing source links**. A structured source may support multiple bibliography entries, and the text arrays include pending notes and secondary bibliography pointers. No automatic links were created.
- Across the 41 structured links: missing source citation=0; missing citation detail=0; missing URL=0; non-HTTPS=0; two sources are explicitly flagged as generic landing pages; 36 links contain pending/review wording.
- The two generic landing pages are the existing Sunnah.com Bukhari collection root and Quran.com root attached to the Abu Bakr introductory article. Both remain unchanged and are not precise article-level evidence.

### Reviewer identity and publication workflow

Schema-first inspection confirmed `ie_admins` has `user_id`, `display_name`, `role`, `active`, and `created_at`. The live role inventory contains one active admin and zero reviewer accounts.

The article table contains 43 articles: 0 verified, 43 unverified, 0 with `verified_by`, 0 with `verified_at`, and two legacy published/unverified articles.

The CMS previously accepted a free-form reviewer-name field and copied that value into `verified_by`. Admin/editor/reviewer roles shared the same save path for new review states. Content changes to an already verified article could also reuse old reviewer notes.

### Application remediation

- Only an active account assigned the `reviewer` role may newly set `sources_checked`, `reviewed`, or `verified`.
- `verified_by` is bound to the authenticated Supabase session email, not a free-form name. Display identity comes from `ie_admins.display_name`, falling back to session email.
- Non-reviewers may preserve an existing review state only for metadata-only edits where scholarly content is unchanged.
- A reviewer changing content on an already verified article must enter new verification notes.
- Content changes to a published article must move it to review/draft unless a reviewer verifies the revised content in the same save.
- Publishing is limited to admin/reviewer roles and requires verified status, two specific references, authenticated reviewer identity, verification notes, `verified_by`, and `verified_at`.
- UI options are disabled for non-reviewers; server-side authorization remains authoritative.
- There is currently no reviewer account. New review/verification is deliberately blocked until a qualified reviewer is provisioned through the authorized process. No reviewer was created and no article was changed.

## Direct Supabase evidence

The committed SQL contains 10 read-only SELECT statements covering category counts, Companion per-article source/reference counts, aggregate count differences, source quality, flagged landing pages, revision snapshot coverage, admin role inventory, article verification state, exact `ie_admins` schema, and project-wide RLS.

Observed baseline:
- Companion articles=25; structured source links=41; distinct sources=36.
- Companion textual reference entries=70; articles with count differences=19; aggregate positive count difference=29.
- Companion source quality: citation gaps=0; citation-detail gaps=0; URL gaps=0; non-HTTPS=0; generic landing pages=2; pending/review links=36.
- Article revisions=35; source-aware historical snapshots=0.
- Active admin accounts=1; reviewer accounts=0.
- Articles=43; verified=0; unverified=43; verified_by=0; verified_at=0; legacy published/unverified=2.
- Encyclopedia tables=20; RLS enabled=20; RLS disabled=0.

The SQL file was fetched back from GitHub and each statement was executed individually against Supabase. No writes were performed.

## Safeguards and limitations

- Supabase writes=0; no article/source/revision/import row changed.
- No DDL, RLS, policy, grant, auth, function, index, credential, billing, or alias change.
- No scripture, Hadith, citation, scholarly claim, import ID, hash, or verification status was fabricated.
- Historical Qur'an-import RLS restriction remains untouched.
- Authenticated CMS testing remains SSO-blocked; no bypass was attempted. Build-time tests do not substitute for authenticated testing.
- GitHub main branch protection was observed disabled; it was not changed.
- At run start, `dpl_Bza9LRFjK9BTaSW4rYpceBQ9vd3x` was READY and all three official aliases independently resolved to it. The 24-hour runtime error aggregation had no clusters and the sampled 30-minute production error/fatal log query had no entries. These are scoped observations.

## Next priorities

1. Provision a qualified reviewer account through the authorized process before attempting scholarly verification.
2. Test reviewer-role and content-change invalidation paths through approved SSO.
3. Reconcile textual references and structured links only where original citation evidence establishes a mapping; do not infer missing links from counts.
4. Replace the two generic landing-page references only after precise report/verse/edition locators are verified.
5. Continue Qur'an transliteration licensing, Hadith rights/metadata, Prophet, Seerah, and Companion editorial work.


## Reviewer-role RLS and grants detail

Two additional read-only statements were added to the committed SQL audit and re-executed:

- `pg_policies` returns exactly one policy on `public.ie_admins`: SELECT for authenticated users with `user_id = auth.uid()`. No INSERT, UPDATE, or DELETE policy is defined.
- `information_schema.role_table_grants` shows table-level grants for anon/authenticated/service_role, including DML privileges for authenticated. Those grants do not bypass RLS; with RLS enabled and no matching authenticated write policy, a client cannot insert/update/delete its reviewer role row. The service_role is privileged and bypasses RLS by design; it was not used.
- No policy, grant, role, or table change was made.

## Build and production deployment verification

Three early Git-integrated attempts failed, each diagnosed from Vercel build logs and not promoted:
1. `dpl_HYeNxqxKSsZgoT4bYy4no36CsCth`: duplicate `adminPageFile` declaration in route-smoke.
2. `dpl_EcvgxdYoGLM3NWqi9wAjsH9sFEb5`: bootstrap refresh query omitted `display_name`, causing a TypeScript row-shape mismatch.
3. `dpl_GouqGBWjo2Ls4SFWYtZzFRfF26Q8`: mutable payload fields inferred as literal null; fixed with an explicit local payload annotation.

The corrected commit `dbc6f0fa88648564c55de06a747d8040c148b2ff` deployed as `dpl_9ZZyHdCYRZfVyjDHNfBMt5Tmq2Bt` and reached **READY** with `aliasError=null`.

Build evidence:
- Route/navigation smoke passed: 73 internal literal links, 28 unique targets, 26 route templates, 0 dynamic hrefs skipped.
- Next.js compilation passed in 4.3 seconds.
- Type validation completed successfully.
- Static generation completed: 79/79 pages.
- Vercel reported `Build Completed in /vercel/output [29s]`.
- Vercel combined commit status: success.
- All three official aliases independently resolve to the exact READY deployment: main, team, and main-branch alias.
- Runtime error aggregation for 24 hours: no clusters. Sampled production error/fatal logs for the new deployment over 30 minutes: no entries. These are scoped observations, not proof of zero defects.

The deployment was created through the existing Git integration. No manual promotion, alias reassignment, quota bypass, or billing change occurred.
