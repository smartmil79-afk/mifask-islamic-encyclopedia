# Phase 17 — Companion source quality and revision integrity

**Run time:** 2026-11-29 21:19 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository branch at start:** `main`, commit `a662b0c887b97627d6f46b1a2fe4682a44212355`

## Scope and schema-first checks

The public schema was inspected with verbose table metadata before SQL was prepared. Relevant exact structures:

- `ie_articles`: `id`, `slug`, `title`, `summary`, `content` (JSONB), `category_id`, `status`, `reviewer_name`, `reference_texts` (array), `verification_status`.
- `ie_sources`: `id`, `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`.
- `ie_article_sources`: composite key `(article_id, source_id)`, optional `citation_detail`.
- `ie_article_revisions`: `article_id`, `revision_number`, `snapshot` (JSONB), `change_note`.
- All 20 public `ie_*` tables were reported with RLS enabled. No DDL, policy, grant or RLS change was made.

## Direct Supabase findings

### Companion article inventory

- Companion-category articles: **25**.
- All 25 are in `review` status and `unverified`.
- Named reviewers: **0**.
- Scholarly-verified articles: **0**.
- Articles with at least one revision: **16**.
- Articles without a revision: **9**.
- Total Companion revision rows: **22**.

### Source-link quality

The 25 Companion articles have **41 article-source links** across **36 distinct source records**:

| Source type | Link rows | Distinct sources | HTTPS URLs | Citation present | Reliability note present | Link citation detail present |
|---|---:|---:|---:|---:|---:|---:|
| Hadith | 16 | 14 | 16 | 16 | 16 | 16 |
| Qur'an | 7 | 5 | 7 | 7 | 7 | 7 |
| Scholar | 3 | 3 | 3 | 3 | 3 | 3 |
| Website | 15 | 14 | 15 | 15 | 15 | 15 |
| **Total** | **41** | **36** | **41** | **41** | **41** | **41** |

Two links use generic landing-page URLs and generic citation locators rather than an exact item locator:

1. Sahih al-Bukhari collection landing page `https://sunnah.com/bukhari` on `companions-abu-bakr-introduction`; the stored citation says “Collection; book/chapter and hadith number where available”.
2. Qur'an landing page `https://quran.com` on the same introduction; the stored citation says “Surah and ayah references as cited in articles”. The article's reference text mentions Qur'an 9:40, but the source record itself does not point to that exact verse URL.

These are documentation-quality gaps, not proof that the underlying references are invalid.

### Source URLs shared by multiple Companion articles

Five exact URLs are linked to two article slugs each:

| URL | Article slugs |
|---|---|
| `https://islamansiklopedisi.org.tr/selman-i-farisi` | `companion-salman-al-farisi-reference-index`; `companion-salman-reference-index` |
| `https://quran.com/6/52` | `companion-bilal-reference-index`; `companion-sad-ibn-abi-waqqas-reference-index` |
| `https://quran.com/9/40` | `companion-abu-bakr-reference-index`; `companion-umar-reference-index` |
| `https://sunnah.com/riyadussalihin:1477` | `companion-bilal-reference-index`; `companion-sad-ibn-abi-waqqas-reference-index` |
| `https://sunnah.com/riyadussalihin:1561` | `companion-aisha-reference-index`; `companion-khadijah-reference-index` |

Shared links may be contextual, but they need claim-level editorial review. A Qur'anic verse that provides context does not necessarily name or independently identify the Companion. The existing Abu Bakr entry explicitly notes that Qur'an 9:40 does not name him. No shared link was removed or reassigned.

### Potential duplicate/overlapping article records

Two pairs warrant human review, not automatic merging:

- **Salman:** `companion-salman-al-farisi-reference-index` has six content blocks (2,416 JSON characters), one reference text, one source link and one revision. `companion-salman-reference-index` has four content blocks (788 JSON characters), three reference texts, two source links and one revision. Both link to the same TDV İslâm Ansiklopedisi entry. Their contents differ; this is a potential duplicate/alias pair, not an exact duplicate.
- **Abu Bakr:** `companion-abu-bakr-reference-index` and `companions-abu-bakr-introduction` each have three content blocks and two source links, but differ in title, content and source specificity. Neither has a revision snapshot. They should be compared by an editor before any consolidation.

No article, source link, revision or slug was changed.

## Execution and diagnostics

The six statements in the companion SQL audit were fetched back from GitHub main and executed individually against Supabase. **All six final statements succeeded.**

Two exploratory SELECTs failed before the final audit:

- Category query omitted `sort_order` from `GROUP BY` (SQLSTATE `42803`, 2026-11-29 20:20:42.537 UTC). Corrected query groups by category ID, slug, name and sort order.
- A JSON-shape probe called `jsonb_object_keys` on array-valued article content (SQLSTATE `22023`, 2026-11-29 20:21:33.825 UTC). Follow-up inspection used `jsonb_typeof` and `jsonb_array_length` after confirming the content shape.

The Supabase unified log query returned those two PostgreSQL error records in the 20:00–20:30 UTC window. The six final audit statements then succeeded. No database writes occurred.

## Security and production

- Encyclopedia RLS: **20/20** public `ie_*` tables enabled.
- Supabase health advisor: no lints returned.
- Security advisor findings remain: 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER warnings, plus one RLS-enabled/no-policy reminder delivery table (left default-deny).
- Performance advisor findings remain: 26 unindexed foreign keys, 18 RLS initialization-plan warnings, 9 unused indexes and 18 multiple-permissive-policy warnings.
- Vercel project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`; team `team_3XjjDHHVl6aENUEflRIXXWzd`.
- Current READY production deployment: `dpl_3WoDvMCy1BphYB8BYWVb6ninZ4HR`, exact Git SHA `a662b0c887b97627d6f46b1a2fe4682a44212355`.
- All three official aliases independently resolve to that deployment: main application, team alias and main-branch alias.
- Build events report “Build Completed in /vercel/output [31s]” and “Deployment completed”.
- Runtime error aggregation (24h): no clusters. Production error/fatal logs (30m, 19:51:58–20:21:58 UTC): no entries. These are scoped observations, not proof of zero defects.
- Main alias contains an existing shareable-link protection-bypass metadata entry expiring 2026-11-30 14:22:22 UTC. It was not used, extended or changed.

## Change boundary and next work

This run added a read-only audit and evidence report. No article content, source records, article-source links, revisions, import IDs, scripture, Hadith, schema, grants, RLS policies, credentials, billing or deployment aliases were modified. The historical Qur'an-import RLS restriction remains untouched. Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

Next priorities:

1. Have an editor compare the two Salman records and decide whether one is an alias, a separate treatment or a candidate for consolidation. Preserve both revision histories if any merge is approved.
2. Review the two Abu Bakr records and add exact source locators only after confirming the underlying cited report/verse.
3. Verify the five shared source relationships against the specific claims they are intended to support.
4. Recover missing revision snapshots only from original evidence; do not manufacture history.
5. Continue qualified review for all 25 Companion articles. Keep all unverified.
