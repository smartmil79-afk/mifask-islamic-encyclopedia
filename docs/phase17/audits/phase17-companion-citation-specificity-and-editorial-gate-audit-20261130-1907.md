# Phase 17 — Companion citation specificity and editorial-gate audit

**Run:** 2026-11-30 19:07 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Database:** Supabase project `honsqapwikfghoubwhcf`  
**Scope:** Read-only companion article/source/revision audit and publication-gate hardening.

## Findings

- Companion category: **25 articles**.
- All 25 are in `review` status and `unverified`; none is published or marked verified.
- All 25 lack a named reviewer.
- Companion source relationships: **41 links across 36 distinct source records**.
- Source types: Hadith 16 links / 14 sources; Qur'an 7 / 5; scholar 3 / 3; website 15 / 14.
- All 41 linked sources have HTTPS URLs and non-empty citation fields. All 41 article-source relationships have non-empty citation details.
- Two linked sources are explicitly identified by their own reliability notes as generic landing pages: the Sahih al-Bukhari collection root and the Qur'an website root. They are not sufficient as precise article-level evidence.
- Historical article revisions: **35**. None currently contains `source_links_snapshot_version` or a `source_links` array. This is consistent with the new source-aware revision format being introduced after these historical records; exact past relationships are not reconstructed.
- Current CMS code's prior `usableReferenceCount` counted most non-empty reference lines after filtering only a few placeholder phrases. Direct companion reference-text review found lines such as “no direct verse…”, “exact report-level selection pending source audit”, and collection-level labels without a report locator. Those should not count toward a future verified/publication gate.

## Safe remediation implemented in application code

A shared helper now counts only distinct, locator-bearing reference strings and excludes explicit pending/review/placeholder language. Accepted locator shapes are:
- Qur'an chapter:ayah coordinates.
- Numbered Hadith collection references.
- Bibliographic volume/page locators.
- Specific article URLs, excluding generic collection/site landing pages.

This is a conservative syntax/locator gate only. It does **not** verify the accuracy of a citation, authenticity of a report, scholarly interpretation, edition rights or the truth of an article. Qualified human review, verification notes and the existing verified-status requirement remain mandatory.

The helper is exercised by build-time smoke cases for valid Qur'an/Hadith/bibliographic/article locators, duplicate strings, generic collection roots, no-direct-verse placeholders, pending source audits and review-tagged citations.

## Database and security boundary

- Seven committed SELECT statements were executed directly against Supabase after inspecting the exact schemas and relationships.
- Project-wide encyclopedia table inventory: **20/20 RLS enabled**, zero disabled.
- Database writes: **0**.
- Historical revisions rewritten: **0**.
- Source links, articles, statuses, reviewers, source records, policies, grants and schemas changed: **0**.
- No source attribution or scholarly verification was inferred.

## Production and access boundary

At the start of this run, Vercel deployment `dpl_31zkBdHvXvJQNCUdBdJdK9SEKSz8` was directly verified READY for production on Git SHA `60e5680bf56754cb0aabd52c0cd9ef10c092043e`; its deployment alias inventory contained all three official application aliases. Runtime error aggregation (24h) and sampled production error/fatal logs (30m) returned no entries. These are scoped observations.

Authenticated CMS testing remains SSO-blocked. No SSO bypass was attempted. The code change is eligible for the normal Git-integrated deployment only; no manual deployment, alias reassignment or quota workaround is used.

## Evidence files

- SQL: `docs/phase17/audits/phase17-companion-citation-specificity-and-editorial-gate-audit-20261130-1907.sql`
- Report: `docs/phase17/audits/phase17-companion-citation-specificity-and-editorial-gate-audit-20261130-1907.md`
