# Phase 17 — Companion article source and revision integrity audit

**Executed:** 2026-12-01 20:38 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (`ACTIVE_HEALTHY`)  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Pre-run main:** `f082bc06b3e0571eaff2e7cc379ca7c3423b3d76`  
**Audit SQL:** `docs/phase17/audits/phase17-companion-article-source-and-revision-integrity-20261201-2038.sql`  
**SQL blob:** `76453d0fe2e2c888b79e393fa9259fd81f68e7f2`

## Executive result

The live `companions` category contains 25 article records. All 25 remain in `review` with `verification_status='unverified'`; no reviewer identity or verification timestamp is populated. This is a draft inventory, not a publication or scholarly-verification count.

The source links are structurally complete: 41 links across 36 distinct source records, with no missing URLs, non-HTTPS URLs, source citations, link-level citation details, source notes or reliability notes. Structural completeness does not establish the truth of a biographical claim, the accuracy of a Hadith edition locator, or permission to reproduce a source.

The article body schema was confirmed as JSONB arrays of strings, not JSONB objects or plain text. All 25 companion article bodies follow that contract: 95 non-empty string blocks in total. The application mapper in `lib/published-content.ts` maps JSON arrays to article body paragraphs. No content-schema change is indicated.

## 1. Schema-first verification

Inspected `information_schema.columns` and the verbose Supabase table inventory before data queries.

Relevant live types:
- `ie_articles.content`: non-null `jsonb`.
- `ie_articles.reference_texts`: non-null `text[]` (`_text`).
- `ie_article_sources.citation_detail`: nullable `text`.
- `ie_sources.url`, `citation`, `notes`, `reliability_note`: nullable `text`.
- `ie_article_revisions.snapshot`: non-null `jsonb`.
- `ie_article_revisions.revision_number`: non-null integer.

An initial exploratory query incorrectly treated JSONB `content` as text and Supabase returned SQLSTATE `22P02`. The schema was checked, and the audit was corrected to JSONB-array operations. A narrow unified-log query for the matching error code/message over 19:20–19:38 UTC returned no matching rows; this is not a comprehensive log-health assertion. No writes occurred.

## 2. Companion article inventory

| Measure | Live result |
|---|---:|
| Companion category articles | 25 |
| Status `review` / verification `unverified` | 25 |
| Reviewer fields populated | 0 |
| Missing summaries | 0 |
| Verified articles | 0 |
| Published articles | 0 |

All 25 remain unpublished. The database records are not being exposed as published content.

## 3. Article-body and reference-array contract

| Check | Result |
|---|---:|
| Articles with JSONB array body | 25/25 |
| Articles with non-array body | 0 |
| Total string blocks | 95 |
| Articles containing non-string blocks | 0 |
| Articles containing empty string blocks | 0 |
| Total `reference_texts` entries | 70 |
| Articles without reference text | 0 |

Code inspection:
- `lib/published-content.ts` blob `97b414158552d861fd5b1424d0d5f3512a755a63` maps `Array.isArray(row.content)` to the article `body` string array.
- `app/article/[slug]/page.tsx` blob `abe3c0c6924d166657485a74943c4167a800694f` renders those body paragraphs and displays linked sources separately.
- The JSONB array shape is expected. Do not flag the 25 arrays as malformed objects.

## 4. Linked source coverage

| Source type | Links | Distinct source records |
|---|---:|---:|
| Hadith | 16 | 14 |
| Qur'an | 7 | 5 |
| Scholar | 3 | 3 |
| Website | 15 | 14 |
| **Total** | **41** | **36** |

All 41 linked rows have:
- HTTPS URL.
- Non-empty source citation.
- Non-empty link-level `citation_detail`.
- Non-empty source `notes`.
- Non-empty `reliability_note`.

Domain/link inventory:
- `sunnah.com`: 16 Hadith links across 14 Companion articles.
- `islamansiklopedisi.org.tr`: 15 website links and 3 scholar-type links.
- `quran.com`: 7 Qur'an links.

These are linked-source counts, not independent scholarly verifications. The 7 Qur'an links include contextual pointers whose source notes explicitly keep the association under review; the link alone does not prove that the verse names the Companion.

## 5. Rights and editorial-note flags

Text-flag counts from the 36 distinct linked source records:

| Source type | Sources | Explicit rights/copyright notes | Paraphrase notes | Review-pending notes |
|---|---:|---:|---:|---:|
| Hadith | 14 | 0 | 0 | 14 |
| Qur'an | 5 | 0 | 0 | 5 |
| Scholar | 3 | 1 | 3 | 3 |
| Website | 14 | 3 | 12 | 12 |

Four linked source records carry explicit copyright/rights/permission language in their notes. They include TDV İslâm Ansiklopedisi entries for Sa'id ibn Zayd, Abu Hurayrah, Asma bint Abi Bakr and Uthman ibn Affan. Their notes describe paraphrase-only or restricted-republication boundaries. This is a text-flag inventory, not a legal opinion or permission grant.

Hadith and Qur'an source records remain review-pending. No source license was upgraded, no text was copied, and no new content was imported.

## 6. Revision snapshots

| Measure | Result |
|---|---:|
| Companion articles | 25 |
| Articles with at least one revision | 16 |
| Articles without a revision | 9 |
| Total Companion revisions | 22 |
| Articles with any revision containing `source_links` | 0 |

The current source links cannot be retroactively inserted into old snapshots as if they existed at the time. Preserve all legacy snapshots; future atomic revision work should capture article content, reference text and source links together.

## 7. Duplicate source URL handling

The global source catalog has one normalized duplicate-URL group:
`https://islamansiklopedisi.org.tr/ebu-hanife`

It consists of three distinct records with section-specific titles:
1. Biography and Legal Thought (section 1)
2. Doctrinal Views and Kalam Reports (section 2)
3. Later Literature Survey (section 3)

These are not Companion source records. The section-specific catalog rows were preserved; no deduplication was performed because the titles distinguish their intended sections and no content-level equivalence was established.

## 8. Reader and publication behavior

Code inspection confirms:
- `app/category/[slug]/page.tsx` fetches live category articles only where `status='published'`, then combines any static fallback entries.
- `lib/content.ts` has no static Companion biography entries.
- All 25 database Companion articles are `review`, so they do not appear in the published category feed. The category page therefore uses its “Content library in progress” state rather than exposing unreviewed drafts.
- `app/companions/page.tsx` blob `543e1ae00046c0052a492b1c7723d2a2d3176e1c` is a separate reference-only page for the explicitly named Qur'anic Companion Zayd ibn Harithah; it carries an editorial-review notice and links Qur'an 33:37 locally and externally.

The separate reference-only page and unpublished draft category are consistent with the current editorial gate. This audit did not change either page.

Relevant source blobs:
- `app/category/[slug]/page.tsx`: `8d29745197fd86d92de6e209bc333f4054aceb3e`
- `lib/published-content.ts`: `97b414158552d861fd5b1424d0d5f3512a755a63`
- `lib/content.ts`: `bb5244f2be2d5aee7761de93ca5ef121498628e9`
- `app/article/[slug]/page.tsx`: `abe3c0c6924d166657485a74943c4167a800694f`
- `app/companions/page.tsx`: `543e1ae00046c0052a492b1c7723d2a2d3176e1c`
- `scripts/route-smoke.mjs`: `118ecc6655139a1187b5e6e86bbaa21564d28928`

## 9. RLS and production

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- No DDL, grants, policies, triggers, article rows, source rows or revision rows were changed.

Production verification at run time:
- Deployment `dpl_DBXJ6VjBixnCUpYTTBJDJSeytPmN`.
- Exact Git SHA: `f082bc06b3e0571eaff2e7cc379ca7c3423b3d76`.
- State: READY; target: production; aliasError: null.
- Direct deployment lookup and deployment alias inventory agree.
- Independent lookups for the main application, team alias and main-branch alias all resolve to this deployment.
- 24-hour runtime error aggregation: no clusters.
- Sampled production error/fatal logs (30 minutes): no entries.

These are scoped observations, not a guarantee of zero defects. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## 10. Execution boundary and next work

All nine committed SQL statements were fetched back from GitHub and executed individually against live Supabase. The fetched file matched the committed blob exactly (`76453d0fe2e2c888b79e393fa9259fd81f68e7f2`).

Changes this run:
- Read-only audit SQL and evidence report added to GitHub.
- No database writes, imports, hashes, revisions, content changes, DDL, RLS changes, grants, policies, credentials, billing changes or alias operations.
- Historical Qur'an-import RLS restriction remains untouched.

Next:
1. Keep all 25 Companion articles in review/unverified state until qualified editorial review.
2. Resolve edition-level Hadith locators and rights before treating those references as verified.
3. Preserve TDV copyright notes and paraphrase-only boundaries.
4. Implement future source-aware article revisions atomically; do not fabricate legacy source snapshots.
5. Continue Qur'an transliteration licensing, Hadith edition/rights, Prophet and Seerah provenance work.
6. Complete authenticated reader/CMS regression only through approved SSO access.
