# Phase 17 — Companion article source and revision integrity audit

**Run:** 2026-11-30 08:19 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run main:** `6d7b482546d23dfaf26d08e3d09e6c45a918f48c`

## Audit artifacts

- Read-only SQL: `docs/phase17/audits/phase17-companions-source-and-revision-integrity-20261130-0819.sql`
- SQL commit: `9277e6d980ac2380b57c7ea5b46983de6840c629`
- SQL blob fetched back from main: `4f70cce6682fee7c6efcc0e1ec43a92b7449123e`
- The fetched SQL matched the authored file exactly; all eight SELECT statements were then executed individually in Supabase.

## Schema-first inspection

Inspected the live verbose table definitions and then queried `information_schema.columns` for:

- `ie_categories`
- `ie_articles`
- `ie_article_sources`
- `ie_sources`
- `ie_article_revisions`

Confirmed article `content` and revision `snapshot` are JSONB; revision numbers are non-null integers; source relationships use the composite primary key `(article_id, source_id)`; and the category relationship is through `category_id`. No schema or policy change was made.

## Companion category inventory

The category contains **25 articles**:

- 25/25 are `status='review'` and `verification_status='unverified'`.
- 25/25 have no named reviewer.
- 0 are published or scholarly verified.
- All 25 have at least one source relationship.
- Content is stored as JSONB arrays; the observed article block counts range from 2 to 6.

These remain review drafts. No article was published or marked verified.

## Source coverage and quality

- Article-source relationship rows: **41**
- Distinct source records used: **36**
- Relationships whose citation detail explicitly contains “pending”: **36**
- Generic root/collection URLs: **2**
- Missing citation details: **0**
- Missing or non-HTTPS URLs: **0**
- Companion articles without sources: **0**

The two generic URLs are `https://quran.com` and `https://sunnah.com/bukhari`, both attached to the Abu Bakr introduction. Their citation-detail notes identify a more specific intended reference, but the stored URL itself does not resolve directly to that verse/report. They should be replaced with precise, reviewed locators only after editorial verification.

Five source records are shared by two Companion articles each:

1. Qur’an 6:52
2. Qur’an 9:40
3. Riyad as-Salihin 1477
4. Riyad as-Salihin 1561
5. TDV İslâm Ansiklopedisi — Selmân-ı Fârisî

Sharing is not automatically an error; the underlying claim-to-source relationship still requires review.

## Revision-history integrity

- Companion articles: **25**
- Articles with at least one historical revision: **16**
- Articles without a revision snapshot: **9**
- Revision rows: **22**
- Snapshots missing the `slug` key: **5**
- Snapshots missing `title`: **0**
- Snapshots missing `content`: **0**
- Non-object snapshots: **0**
- Duplicate revision-number groups: **0**
- Per-article revision sequence gaps: **0**

The five slug-incomplete snapshots belong to the Abu Hurayrah, Aisha, Ali, Hafsa and Umar articles. Their title and content snapshots are present. The historical JSON was not rewritten.

The nine articles without revision history are not assigned fabricated snapshots. Recovery must use original source artifacts or genuine future edits.

## Potential Salman name-variant collision

Two separate records exist:

- `companion-salman-reference-index` — “Salman al-Farsi”
- `companion-salman-al-farisi-reference-index` — “Salman al-Farisi”

The records share one source but are **not** identical: summaries differ, content arrays differ (4 versus 6 blocks), and JSON content comparison is false. This is a possible same-person naming/alias overlap, not a proven duplicate. No merge, deletion, alias rewrite or content change was performed. A qualified editor should decide whether one is canonical and the other an alias or whether the entries represent distinct editorial scopes.

## Reader and navigation inspection

- `app/companions/page.tsx` is an explicitly labelled Qur’an-based named-reference index. It displays the Zayd ibn Harithah entry and links back to the broader Companion article category; it is not the full biography catalogue.
- `app/category/[slug]/page.tsx` loads database articles only where `status='published'`, then merges static fallback articles from `lib/content.ts`. The static fallback currently contains zero `The Companions` articles.
- Because all 25 database Companion articles remain in review, the category page correctly retains its “Content library in progress” state rather than exposing unreviewed drafts.
- `lib/published-content.ts` confirms the explicit `status='published'` filter.
- Header navigation includes `/companions`; the route smoke test includes `/companions` and `/category/companions` as core routes and the required header link.

Authenticated browser verification remains SSO-blocked. No bypass was attempted.

## Supabase security and health

The direct RLS query returned:

- Encyclopedia tables: **20**
- RLS enabled: **20**
- RLS disabled: **0**

The health advisor returned zero lints. The security advisor still reports 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings, plus the existing RLS-enabled/no-policy informational finding on `ie_reminder_delivery_logs`. No policies, grants, functions, auth settings or RLS configuration were changed. The reminder delivery table remains default-deny. The historical Qur’an-import RLS issue remains untouched.

## Vercel production at run start

Direct deployment lookup for `dpl_H3qu16XrXZ53mJHH8fLTNhd3yzAR` confirms:

- State: `READY`
- Target: `production`
- Exact Git SHA: `6d7b482546d23dfaf26d08e3d09e6c45a918f48c`
- All three official aliases are listed on the deployment.
- Runtime error aggregation (24h): no clusters.
- Production error/fatal runtime logs (sampled 30m): no entries.

These are scoped observations, not proof of zero defects. The existing main alias shareable-link protection-bypass entry was neither used nor modified. No manual deployment, promotion, alias reassignment, quota workaround or billing change was performed.

## Change boundary

- Supabase writes: **0**
- Article/source/revision changes: **0**
- Imports or historical backfills: **0**
- DDL/RLS/grants/policy changes: **0**
- Credentials or billing changes: **0**
- Authenticated SSO bypasses: **0**

## Next priorities

1. Obtain qualified editorial decisions on the two Salman name-variant records before considering aliasing or consolidation.
2. Replace the two generic Abu Bakr introduction URLs only after exact verse/report locators and claim support are reviewed.
3. Assign qualified reviewers to the 25 Companion drafts; keep all records unverified until then.
4. Recover original revision artifacts for the nine articles with no snapshots.
5. Preserve the five historical snapshots missing only the slug key; do not rewrite history.
6. Continue Hadith rights/metadata, Qur’an transliteration licensing, and Prophet/Seerah editorial work.
7. Complete authenticated reader/CMS regression only when approved SSO access is available.
