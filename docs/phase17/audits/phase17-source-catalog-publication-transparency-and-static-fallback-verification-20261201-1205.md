# Phase 17 — source-catalog integrity and public article verification audit

**Run:** 2026-12-01 12:05 Africa/Lagos  
**Repository pre-run main:** `adf95c5b1bdb677e5af13e2fe05272ea4a3f4d17`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** source catalog, article-source joins, rights-note coverage, article publication status, static article fallback verification display.

## Executive findings

- `ie_sources`: 56 records across five source types: book 2, hadith 16, quran 8, scholar 6, website 24.
- 54 records have HTTPS URLs; two book placeholders intentionally have NULL URLs. Non-HTTPS URLs=0; duplicate normalized URL groups=0.
- Five source records are not linked to articles: two generic placeholders, one Jaguar16 structured-metadata candidate, one Qur'an 24:11 contextual pointer, and one Tanzil transliteration licensing pointer.
- All 70 article-source links have valid article/source joins, non-empty citation details, HTTPS URLs and no dangling references.
- All 43 articles have at least one source link. Two are `published` but `unverified`; 41 are `review` and `unverified`. No article has a populated reviewer or verification timestamp.
- Five source links belong to the two published-but-unverified articles. The Five Pillars article uses collection landing pages whose reliability notes explicitly say exact edition/content/locator review is outstanding. The What Is Hadith article uses three secondary reference works; their notes explicitly state they are not primary Hadith texts, isnad assessments or grading authorities.
- Source notes contain rights/licensing language in 10 records and reliability notes in five. Thirteen notes and two reliability notes explicitly describe unresolved/unclear/pending status. These are free-text search counts, not a structured licence register or legal clearance.
- 18 import manifests remain; 17 have status completed. All 18 have NULL/empty `content_hash` and `source_manifest.source_hash`.

## Source catalog breakdown

| Type | Records | HTTPS | Missing URL | Missing citation | Missing notes | Missing reliability note |
|---|---:|---:|---:|---:|---:|---:|
| Book | 2 | 0 | 2 | 0 | 0 | 0 |
| Hadith | 16 | 16 | 0 | 0 | 0 | 0 |
| Qur'an | 8 | 8 | 0 | 0 | 0 | 0 |
| Scholar | 6 | 6 | 0 | 0 | 0 | 0 |
| Website | 24 | 24 | 0 | 0 | 0 | 0 |
| **Total** | **56** | **54** | **2** | **0** | **0** | **0** |

The two URL-less book entries are explicitly documented placeholders with no identified work, author, edition or locator. They were preserved and not linked.

## Five unlinked source records

1. **Introductory Hadith Sciences References** — generic placeholder; no exact work, author, edition or locator. Not a usable citation.
2. **Recognized Tafsir and Seerah references** — generic placeholder; no exact work, author, edition or locator. Not a usable citation.
3. **Jaguar16 Open Hadith Data** — metadata-only candidate. Its record notes distinguish CC0 structured metadata from English translation content whose rights remain unresolved; the release assets were not field-level reconciled. No import.
4. **Qur'an 24:11** — contextual reference pointer for the Ifk passage; notes explicitly say Aisha is associated contextually and is not named in the verses. No article link was inferred.
5. **Tanzil English transliteration** — licensing review pointer; no redistribution import or permission inferred.

Unlinked does not automatically mean orphaned or erroneous: three records are deliberate review/reference candidates. No source links were created.

## Article publication and verification

| Status | Verification | Articles | Without sources | Min/max source links |
|---|---|---:|---:|---:|
| published | unverified | 2 | 0 | 2–3 |
| review | unverified | 41 | 0 | 1–4 |

Published article details:

- **The Five Pillars of Islam** (`five-pillars-overview`): two source links, Sahih al-Bukhari and Sahih Muslim landing pages. The source notes say these are landing pages only and require exact work, edition and citation locator review.
- **What Is Hadith?** (`hadith-what-is-hadith`): three secondary sources (Encyclopaedia Britannica, Encyclopedia.com and TDV İslâm Ansiklopedisi). The reliability notes explicitly state that these are background/secondary references, not primary Hadith text, isnad assessment or grading authorities.

Both records have NULL `verified_by` and `verified_at`. Their article pages already show the unverified status and a note that source links do not imply verification. No database status was changed and neither article was promoted or marked verified.

## Static fallback audit and safe code remediation

Main-branch source inspection found 52 static article objects in `lib/content.ts`; three are featured. None of the 52 defines a per-article `verificationStatus` or `sourceLinks` property.

- `components/ArticleCard.tsx` already renders “Not verified” when a static article has no explicit verification status.
- `app/article/[slug]/page.tsx` renders the detail-page verification badge only when `article.verificationStatus` is present.
- Static fallback `getArticle()` previously returned the raw article object, so those 52 static detail pages did not display the explicit unverified badge even though their cards did.

**Code change:** `getArticle()` now returns a copy with `verificationStatus: article.verificationStatus ?? 'unverified'` when no status is explicitly stored. Existing explicit values are preserved. The route-smoke script now asserts both the default and the article-detail badge rendering. This changes presentation only; it does not assert scholarly review, alter content, publish a database draft, or add citations.

## Supabase security and change boundary

- Schema inspected before queries; `ie_sources`, `ie_article_sources`, `ie_articles`, `ie_article_revisions` and `ie_source_imports` columns/types/FKs were confirmed.
- Project-wide public `ie_*` table audit: 20 tables, RLS enabled 20, disabled 0.
- SQL statements: 11 SELECT-only statements, executed individually after the committed file was fetched back.
- Database writes=0; imports=0; DDL=0; RLS/policy/grant/function changes=0.
- Historical Qur'an-import RLS restriction unchanged.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass.

## Vercel production at run start

Deployment `dpl_F2Ask5LCTK6k67HFaAmirn8ej9pn` was directly returned by the exact pre-run main SHA `adf95c5b1bdb677e5af13e2fe05272ea4a3f4d17` and independently listed as the latest production deployment. State=READY, target=production. Its alias inventory contains the main application, team and main-branch aliases. Project-level runtime error aggregation (24h) returned no clusters; sampled production error/fatal logs (30m) returned no entries. These are scoped observations, not proof of zero defects. The new code/audit commit uses normal Git integration; its deployment must be checked by exact SHA and is not assumed READY.

## Next priorities

1. Keep both published articles explicitly unverified until exact citations and qualified review are complete; do not fabricate reviewer identity or verification.
2. Resolve whether the Five Pillars source links need exact edition/locator records before any verification.
3. Preserve the three secondary-source limitations on the Hadith overview.
4. Identify exact works for the two generic book placeholders only from genuine editorial evidence.
5. Obtain rights/field-level validation before any Jaguar16 import or Tanzil transliteration use.
6. Recover original source artifacts before creating historical import hashes.
7. Continue qualified Prophet, Seerah and Companion review and SECURITY DEFINER hardening.
