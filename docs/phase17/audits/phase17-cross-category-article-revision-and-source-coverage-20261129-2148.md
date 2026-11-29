# Phase 17 — Cross-category article revision and source coverage audit

**Run:** 2026-11-29 21:48 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`Mifask`, `ACTIVE_HEALTHY`)  
**Scope:** `ie_articles`, `ie_categories`, `ie_article_revisions`, `ie_article_sources`, `ie_sources`

## Method

The exact public-table columns were inspected through `information_schema.columns` before the data queries. The inspected schema confirms:

- `ie_articles.content` is non-null JSONB; all current rows use JSON arrays.
- `ie_articles.reference_texts` is a non-null array.
- `ie_article_revisions.snapshot` is non-null JSONB.
- Revision identity uses `article_id` and `revision_number`.
- Article-source links use `article_id`, `source_id`, and optional `citation_detail`.
- Source records expose `source_type`, `title`, `citation`, `url`, and `reliability_note`.

The committed SQL file contains ten read-only statements: one schema inspection and nine data/integrity checks. The exact file was fetched back from GitHub and all ten statements were executed individually against the live Supabase project.

## Article inventory

| Measure | Result |
|---|---:|
| Articles | 43 |
| Published | 2 |
| In review | 41 |
| Verified | 0 |
| Unverified | 43 |
| Content stored as JSON arrays | 43 |
| Empty content arrays | 0 |
| Articles with empty reference-text arrays | 0 |
| Articles without a named reviewer | 43 |
| Articles without a verifier | 43 |

The two published records remain unverified. Publication status is not treated as scholarly verification.

This live count of 43 supersedes older Phase 17 notes that reported 35 CMS articles.

## Category inventory

| Category | Articles | Review | Published | Verified | No revision snapshot | Revision rows |
|---|---:|---:|---:|---:|---:|---:|
| Aqeedah | 1 | 0 | 1 | 0 | 0 | 1 |
| Companions | 25 | 25 | 0 | 0 | 9 | 22 |
| Dictionary | 5 | 5 | 0 | 0 | 0 | 6 |
| Duas | 0 | 0 | 0 | 0 | 0 | 0 |
| Fiqh | 2 | 2 | 0 | 0 | 2 | 0 |
| Hadith | 1 | 0 | 1 | 0 | 0 | 1 |
| History | 1 | 1 | 0 | 0 | 0 | 1 |
| Muslim Life | 1 | 1 | 0 | 0 | 0 | 1 |
| Prophets | 3 | 3 | 0 | 0 | 3 | 0 |
| Qur'an | 1 | 1 | 0 | 0 | 0 | 1 |
| Scholars | 1 | 1 | 0 | 0 | 0 | 1 |
| Seerah | 2 | 2 | 0 | 0 | 1 | 1 |
| **Total** | **43** | **41** | **2** | **0** | **15** | **35** |

## Revision-history integrity

| Measure | Result |
|---|---:|
| Articles with at least one revision | 28 |
| Articles without a revision | 15 |
| Total revision rows | 35 |
| Revision snapshots stored as JSON objects | 35 |
| Snapshots containing `title` | 35 |
| Snapshots containing `content` | 35 |
| Snapshots containing `slug` | 29 |
| Duplicate revision numbers per article | 0 |
| Revision-number sequence gaps | 0 |

Six existing revision snapshots omit the `slug` key. The affected records are:

- `companion-abu-hurayrah-reference-index`
- `companion-aisha-reference-index`
- `companion-ali-reference-index`
- `companion-hafsa-reference-index`
- `companion-umar-reference-index`
- `seerah-hijrah-overview`

All six snapshots are JSON objects and contain both `title` and `content`. These are historical snapshots; no attempt was made to rewrite or backfill them.

The 15 articles with no revision snapshot are:

**Companions (9):**
- `companion-abu-bakr-reference-index`
- `companion-ammar-reference-index`
- `companion-khadijah-reference-index`
- `companion-muadh-reference-index`
- `companion-musab-reference-index`
- `companion-talha-reference-index`
- `companion-zayd-reference-index`
- `companion-zubayr-reference-index`
- `companions-abu-bakr-introduction`

**Fiqh (2):**
- `ramadan-introduction`
- `salah-introduction`

**Prophets (3):**
- `prophet-adam-introduction`
- `prophet-ibrahim-introduction`
- `prophet-nuh-introduction`

**Seerah (1):**
- `seerah-makkah-period-overview`

No historical revision snapshots were fabricated. Recovery requires original evidence or a future genuine editorial change recorded through the application's normal revision workflow.

## Duplicate checks

| Check | Result |
|---|---:|
| Articles | 43 |
| Duplicate slug excess | 0 |
| Duplicate normalized-title excess | 0 |

This is a normalized title/slug check, not a semantic duplicate-content determination.

## Source-link coverage

| Measure | Result |
|---|---:|
| Articles with at least one source link | 43/43 |
| Articles without source links | 0 |
| Total article-source link rows | 67 |
| Missing link-level citation details | 0 |
| Missing or non-HTTPS source URLs | 0 |

Category link rows: Aqeedah 2; Companions 41; Dictionary 5; Fiqh 3; Hadith 3; History 1; Muslim Life 4; Prophets 3; Qur'an 1; Scholars 3; Seerah 4.

Duas currently has no CMS article records, so its zero article/source count is not a missing-link finding.

The URL/citation checks establish structural presence and HTTPS scheme only. They do not prove that each source supports every claim in its linked article.

## RLS and security boundary

The direct catalog query returned 20 public `ie_*` tables, all with RLS enabled:

- RLS enabled: 20
- RLS disabled: 0

No policy, grant, DDL, DML, schema, or RLS change was made. The historical Qur'an-import RLS restriction remains untouched.

The current Supabase health advisor returned no health lints. Security and performance advisor findings remain separate open work; this audit did not attempt remediation.

## Production evidence at audit time

Vercel deployment `dpl_2ZsfkuUb2wqpLJA6bY4jKvYRQQCL` was independently looked up as `READY`, target `production`, exact Git SHA `5a741572ef193a8b8ba1af4eea96a65cc002daa8`. Its deployment record listed all three official aliases:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

The deployment's direct alias list confirmed all three. The sampled production error/fatal runtime-log window of 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary and next actions

This audit added documentation and read-only SQL only. No CMS content, source records, article-source links, revisions, import IDs, scripture, Hadith, schema, RLS, grants, permissions, credentials, billing settings, deployment settings, or aliases were modified.

Next actions:

1. Recover missing revision snapshots only from original artifacts or genuine future editorial changes.
2. Decide whether the six older snapshots' missing `slug` key is an accepted historical schema variant; do not rewrite history merely to normalize shape.
3. Prioritize qualified editorial review for the 15 articles with no revision snapshot, especially the three Prophet introductions and the two Fiqh introductions.
4. Preserve all 43 articles as unverified until a qualified review is actually recorded.
5. Continue claim-level source review even though all 43 articles have at least one structurally complete source link.
6. Keep authenticated reader/CMS regression blocked until approved SSO access is available; do not bypass it.
