# Phase 17 — Source catalog and citation reuse audit

**Run time:** 2026-11-29 23:25 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-audit main:** `3f5ef290b5d13a2f41fefb7b80651d624f8c9b2f`

## Scope and schema-first inspection

Before querying content, inspected `information_schema.columns` for `ie_sources`, `ie_article_sources`, `ie_articles`, `ie_article_revisions`, and `ie_categories`. Confirmed the source catalog fields are `id`, `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`, and `created_at`; article-source links use `article_id`, `source_id`, and `citation_detail`. Foreign keys from article-source links to articles and sources, and from revisions to articles, are present.

## Direct Supabase results

### Source catalog

| Measure | Result |
|---|---:|
| Source catalog rows | 56 |
| Missing/blank URLs | 2 |
| Non-HTTPS nonblank URLs | 0 |
| Missing/blank citations | 0 |
| Missing/blank notes | 0 |
| Missing/blank reliability notes | 0 |
| Unlinked source records | 5 |
| Duplicate normalized nonblank URL groups | 0 |

The two URL-less rows are explicit generic book placeholders, not records silently discarded by the audit.

### Source type distribution

| Type | Catalog rows | Linked rows | Unlinked rows |
|---|---:|---:|---:|
| Book | 2 | 0 | 2 |
| Hadith | 16 | 15 | 1 |
| Qur'an | 8 | 6 | 2 |
| Scholar | 6 | 6 | 0 |
| Website | 24 | 24 | 0 |
| **Total** | **56** | **51** | **5** |

### Five unlinked records retained for review

1. **Introductory Hadith Sciences References** — generic placeholder, no exact work/edition/author/locator and no URL. It explicitly says not to treat it as verified.
2. **Recognized Tafsir and Seerah references** — generic placeholder, no exact work/author/volume/page/chapter and no URL. It explicitly says not to treat it as verified.
3. **Jaguar16 Open Hadith Data — metadata candidate** — source note distinguishes CC0 structured metadata from Sunnah.com-derived English translations whose rights are not cleared. The source note records a 12-record difference between its Muwatta Malik count (1,846) and MIFASK's 1,858; Riyad counts match at 1,896. Binary release assets were not accessible for field-level reconciliation, so no import was made.
4. **Qur'an 24:11** — reference pointer to the Ifk passage; the note correctly states the passage is contextually associated with Aisha but does not name her in the verses. It is not linked to an article at this time.
5. **Tanzil — English Transliteration (license review pending)** — candidate source page only. The catalog note records that edition-specific redistribution permission for MIFASK has not been established. No transliteration was imported.

No source row was deleted, linked, rewritten, or reclassified.

### Article-source relationships

| Measure | Result |
|---|---:|
| Articles | 43 |
| Articles without source links | 0 |
| Article-source relationships | 70 |
| Distinct linked source records | 51 |
| Missing citation details | 0 |
| Duplicate article/source pairs | 0 |
| Dangling article references | 0 |
| Dangling source references | 0 |
| Source records reused by multiple articles | 8 |

### Shared sources requiring claim-level review

Eight catalog source records are shared by more than one article. Three are generic collection/home-page locators:

- `https://quran.com` — shared by 10 articles.
- `https://sunnah.com/bukhari` — shared by 5 articles.
- `https://sunnah.com/muslim` — shared by 2 articles.

Five other shared records are more specific: Qur'an 6:52, Qur'an 9:40, Riyad as-Salihin 1477, Riyad as-Salihin 1561, and the TDV Selman al-Farisi entry. Their reuse is not automatically an error, but each relationship still needs claim-level editorial review.

The audit does not conclude that a source supports every claim in every linked article. Structural URL/citation completeness is not scholarly verification.

## Query-method correction

An exploratory aggregate initially counted rows after joining `ie_sources` to the one-to-many article-source relation, which multiplied source rows. The resulting 75 was not a valid catalog count. The final audit uses independent scalar counts and `EXISTS/NOT EXISTS` checks; the corrected catalog count is 56, with 51 linked source records and five unlinked records. The committed SQL contains only the corrected method.

## SQL execution and RLS

The committed SQL file contains nine read-only SELECT statements. It was fetched back from GitHub (blob `ca3489ba4d6c58f63feed2cda02e475a1b63fc01`) and all nine statements were executed individually against Supabase. All nine returned successfully.

Fresh PostgreSQL catalog query: 20 public `ie_*` tables, RLS enabled on 20/20, disabled on zero. The four tables in this audit (`ie_sources`, `ie_article_sources`, `ie_articles`, `ie_article_revisions`) were individually confirmed RLS-enabled. No database writes, DDL, policy, grant, or RLS changes occurred. The historical Qur'an-import RLS restriction remains untouched.

Supabase health advisor returned no health lints. Security advisor continues to report the default-deny no-policy reminder delivery table, 30 anonymous-executable SECURITY DEFINER warnings, and disabled leaked-password protection. These were documented, not changed.

## Vercel production verification

Project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`  
Team: `team_3XjjDHHVl6aENUEflRIXXWzd`  
Deployment: `dpl_5Gtu4uRe7rxiJdWdZSsZHq4WM589`  
State: `READY`; target: `production`; exact Git SHA: `3f5ef290b5d13a2f41fefb7b80651d624f8c9b2f`.

Direct deployment lookup includes all three official aliases. Independent alias lookups for the main application, team alias, and main-branch alias each resolve to the same deployment. Runtime error aggregation for the last 24 hours returned no clusters; production error/fatal runtime logs for the sampled last 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

The main alias has a pre-existing shareable-link protection-bypass metadata entry with expiry `2026-11-30T14:22:22Z`. It was not used, extended, or changed.

## Change boundary and next steps

This run added only a read-only SQL audit, its evidence report, and a Phase 17 status entry. No scripture, Hadith, article, source catalog row, citation relationship, revision snapshot, import ID, hash, schema, grants, RLS, policy, credentials, billing, deployment settings, or aliases were changed. Authenticated reader/CMS regression remains SSO-blocked; no bypass was attempted.

Next:
1. Keep the two generic book placeholders unlinked until exact editions and locators are supplied.
2. Obtain the missing Jaguar16 release data through an approved route and validate metadata only; do not import English translations without separate rights clearance.
3. Keep the Tanzil transliteration candidate blocked pending edition-specific redistribution permission.
4. Have editors replace generic collection landing pages with exact book/chapter/Hadith or verse locators where the underlying claim warrants them.
5. Review all eight shared-source relationships claim by claim.
6. Preserve all five unlinked source records as audit evidence until an authorized editorial decision is made.
