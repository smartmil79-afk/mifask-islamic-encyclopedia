# Phase 17 — Companion category publication-gating and source-integrity audit

**Run:** 2026-12-01 09:35 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit type:** Read-only; no content, schema, policy, grant or deployment mutation

## Executive result

The Companion collection is present as **25 review-state articles** in `ie_articles`, not as a separate `ie_companions` table. All 25 remain unverified and unpublished. The category and detail routes explicitly fetch database articles only when `status='published'`; the static fallback library contains no Companion-category entries. The public category therefore remains in its intended empty/in-progress state rather than exposing draft biographies.

The dedicated `/companions` route is a separate Qur'an-reference index and currently contains one explicit named reference, Zayd ibn Harithah at Qur'an 33:37. It is not the 25-record biography collection.

## Schema-first findings

Inspected `information_schema.columns` for `ie_articles`, `ie_categories`, `ie_article_sources`, `ie_sources` and `ie_article_revisions` before running content queries. Confirmed:

- `ie_articles.content` is JSONB; current Companion content is an array.
- `reference_texts` and `tags` are text arrays.
- Category association is `category_id` UUID to `ie_categories.id`.
- Article-source associations use `ie_article_sources(article_id, source_id, citation_detail)`.
- Revision history is in `ie_article_revisions(snapshot JSONB, changed_by, change_note, created_at)`.
- No dedicated `public.ie_companions` table exists (catalog count=0).
- All 20 public `ie_*` tables have RLS enabled; disabled=0.

## Direct Supabase results

### Companion article coverage

| Measure | Result |
|---|---:|
| Companion-category articles | 25 |
| Status `review` | 25 |
| Status `published` | 0 |
| Verification `unverified` | 25 |
| Verification `verified` | 0 |
| Current `verified_by` populated | 0 |
| Current `verified_at` populated | 0 |
| Content arrays | 25 |
| Content blocks | 95 |
| Reference entries | 70 |
| Tag entries | 83 |

All 95 content blocks are non-empty JSON strings; non-string blocks=0 and blank blocks=0. The 70 reference entries contain no blank values and no duplicate reference strings within the same article.

### Source relationships

| Source type | Links | Distinct source records |
|---|---:|---:|
| Hadith | 16 | 14 |
| Qur'an | 7 | 5 |
| Scholar | 3 | 3 |
| Website | 15 | 14 |
| **Total** | **41** | **36** |

- Distinct non-NULL source URLs: 36.
- Missing source URLs: 0.
- Non-HTTPS source URLs: 0.
- Missing citation details: 0.
- Duplicate article/source pairs: 0.

The 41 links reuse 36 source records across articles; this is source reuse, not duplicate relationship rows. URL syntax and citation presence do not establish that a source is reachable, correctly interpreted, or scholarly verified.

### Companion revision snapshots

- Revisions: 22 across 16 of the 25 articles.
- Object snapshots: 22/22.
- Snapshots containing a verification-status key: 22/22.
- Snapshots marked verified: 0.
- Non-empty historical `changed_by`: 20.
- Non-empty change notes: 22.

Change attribution is not scholarly verification. All 25 current articles remain unverified.

## Qur'an-reference interpretation check

The seven Qur'an-type source links were read alongside their article reference notes:

- Qur'an 9:40 is attached to Abu Bakr and Umar articles; the stored notes explicitly state that the verse does not name either person.
- Qur'an 3:61 is attached to Ali; the stored note says the verse does not name Ali and marks the association contextual/contested pending review.
- Qur'an 6:52 is attached to Bilal and Sa'd; the stored notes state that the verse does not name them and mark the links as contextual.
- Qur'an 33:37 is attached to Zayd ibn Thabit; the verse names Zayd, while the article's tafsir/tradition interpretation remains review-pending.
- One additional Abu Bakr introduction link points only to the generic `https://quran.com` root while its citation detail mentions Qur'an 9:40. It is not a verse-specific URL.

These notes are already cautious; no references or source links were changed. The public `/companions` index only presents the explicitly named Qur'anic reference for Zayd and keeps it marked review-pending. The remaining contextual associations must not be described as explicit Qur'anic naming.

## GitHub route and publication-gating inspection

Source files and blobs inspected on `main`:

- `app/companions/page.tsx` — `543e1ae00046c0052a492b1c7723d2a2d3176e1c`
- `app/category/[slug]/page.tsx` — `8d29745197fd86d92de6e209bc333f4054aceb3e`
- `lib/published-content.ts` — `97b414158552d861fd5b1424d0d5f3512a755a63`
- `lib/content.ts` — `d6a668e913ed8a8e6053d8c3eed0a4e9fade900c`
- `components/ArticleCard.tsx` — `948798618a06c77012dcd16009be60e97be6091f`
- `app/article/[slug]/page.tsx` — `abe3c0c6924d166657485a74943c4167a800694f`

The dynamic category page calls `getPublishedArticlesInCategory`; the Supabase query applies `.eq('status','published')`. It then merges only static fallback articles for the same category. `lib/content.ts` has no static article with category `The Companions` or `Companions`. The article detail loader similarly uses `getPublishedArticle`, which filters to published records, and then a static `getArticle` fallback; none of the 25 database-only Companion slugs exists in the static fallback library.

**Conclusion:** the current empty/in-progress Companion category page is the expected result of the publication gate, not evidence that the 25 drafts are missing. It would be unsafe to weaken the filter or expose drafts merely to populate the public page. A future authenticated editorial workflow can list the 25 drafts after approved SSO access is available.

## Supabase advisors and operational state

Latest advisor snapshots returned:

- Security: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings; one RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`; leaked-password protection disabled.
- Performance: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy findings.
- Health: zero lints.

No advisor remediation was applied. The historical Qur'an-import RLS restriction remains untouched.

## SQL audit artifact and execution

Committed SQL:

`docs/phase17/audits/phase17-companion-category-publication-gating-and-source-integrity-20261201-0935.sql`

Final SQL blob: `1cd3124504200e005156e9ad9307718b421048ee`  
Final SQL commit: `0b420b529eb308e795b592763ad0525c7cb824b7`

The committed SQL was fetched back from GitHub and matched the authored content exactly. All 12 SELECT statements were individually executed against live Supabase and passed. The audit is read-only.

## Vercel baseline at run start

Project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`  
Team: `team_3XjjDHHVl6aENUEflRIXXWzd`

At run start, the latest main deployment `dpl_FnRh2gmMWdvr3AYRBS9EQtHdenFx` was directly confirmed READY, target production, exact Git SHA `027a649ee55940ef2c89b296f1d1b7335bb83ece`, with no alias error. Its deployment record and independent alias inventory listed all three official aliases: main application, team alias and main-branch alias.

- Runtime error aggregation (24h): no clusters.
- Production error/fatal logs (sampled 30m): no entries.

These are scoped observations, not guarantees of zero defects. Documentation commits made during this run trigger ordinary Git-integrated deployments; no manual promotion or alias reassignment was used.

## Change boundary

- Supabase writes: 0.
- Content/source/revision changes: 0.
- Imports: 0.
- DDL, RLS, grants, policies or function changes: 0.
- Credentials or billing changes: 0.
- Authenticated reader tests: still SSO-blocked; no bypass.
- Main branch protection: disabled at pre-run inspection; not changed.

## Next priorities

1. Keep all 25 Companion drafts review/unverified until qualified editorial review.
2. Maintain the distinction between explicit Qur'anic naming (Zayd, 33:37) and contextual/tafsir associations (9:40, 3:61, 6:52).
3. Review the generic Qur'an-root source link for Abu Bakr's introduction and replace it only through a provenance-preserving source-link revision.
4. Provide an authenticated editorial queue for the 25 drafts when approved SSO access is available; do not weaken the public publication gate.
5. Continue Prophet, Seerah, Hadith rights/metadata and Qur'an transliteration audits.
6. Continue SECURITY DEFINER and performance remediation planning without unreviewed grants, RLS or schema changes.
