# Phase 17 — Whole-library coverage and revision snapshot integrity

**Audit date:** 29 November 2026  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Audit type:** Read-only, schema-first verification  
**Editorial status:** All existing drafts remain unverified unless independently approved through the editorial workflow.

## Executive findings

The fresh direct Supabase audit found **43 articles, 35 revision rows covering 28 articles, 15 articles without any revision row, and 9 articles whose current content differs from their latest saved revision snapshot**. All nine latest-snapshot title values match current article titles. A content mismatch is evidence of snapshot divergence only; it does not prove tampering, identify who changed the content, or establish when the change occurred.

All 43 articles have at least one source link, but all 43 lack a named reviewer. Two are published and 41 are in review; none is marked scholarly verified.

## Schema inspected before the audit

The verbose public-schema inventory confirmed:

- `ie_articles.content` is `jsonb`; editorial status fields are `status` and `verification_status`; reviewer assignment is `reviewer_name`.
- `ie_article_revisions.snapshot` is `jsonb`, with the historical article body at `snapshot->'content'`.
- `ie_article_revisions` uses `article_id`, `revision_number`, `snapshot`, `changed_by`, `change_note`, and `created_at`.
- Category membership is through `ie_articles.category_id -> ie_categories.id`.
- Article-source relationships are `ie_article_sources.article_id/source_id/citation_detail`.
- Qur'an English translation text is `translations->'en'->>'text'` (nested object).
- Hadith English translation text is `translations->>'en'` (string).

All 20 public `ie_*` tables were observed with RLS enabled. The wider public schema inventory showed 35 public base tables with RLS enabled.

## Article and category coverage

| Category | Articles | With revisions | Without revisions |
|---|---:|---:|---:|
| Aqeedah | 1 | 1 | 0 |
| Companions | 25 | 16 | 9 |
| Dictionary | 5 | 5 | 0 |
| Fiqh | 2 | 0 | 2 |
| Hadith | 1 | 1 | 0 |
| History | 1 | 1 | 0 |
| Muslim Life | 1 | 1 | 0 |
| Prophets | 3 | 0 | 3 |
| Qur'an | 1 | 1 | 0 |
| Scholars | 1 | 1 | 0 |
| Seerah | 2 | 1 | 1 |
| **Total** | **43** | **28** | **15** |

The category table also contains a Duas & Adhkar category with zero CMS articles; separate dua/adhkar library rows are not counted as CMS articles.

### Articles without a revision row

All remain review/unverified:

- Companions: `companion-abu-bakr-reference-index`, `companion-ammar-reference-index`, `companion-khadijah-reference-index`, `companion-muadh-reference-index`, `companion-musab-reference-index`, `companion-talha-reference-index`, `companion-zayd-reference-index`, `companion-zubayr-reference-index`, `companions-abu-bakr-introduction`.
- Fiqh: `ramadan-introduction`, `salah-introduction`.
- Prophets: `prophet-adam-introduction`, `prophet-ibrahim-introduction`, `prophet-nuh-introduction`.
- Seerah: `seerah-makkah-period-overview`.

These are missing historical snapshots in the revision table. No snapshots were synthesized.

### Current content differs from latest revision snapshot

The latest snapshot title matches for all nine; the content JSON differs:

| Category | Article slug |
|---|---|
| Companions | `companion-abu-hurayrah-reference-index` |
| Companions | `companion-aisha-reference-index` |
| Companions | `companion-ali-reference-index` |
| Companions | `companion-hafsa-reference-index` |
| Companions | `companion-sad-ibn-abi-waqqas-reference-index` |
| Companions | `companion-salman-reference-index` |
| Companions | `companion-umar-reference-index` |
| Muslim Life | `islamic-ethics-truthfulness` |
| Seerah | `seerah-hijrah-overview` |

All nine have latest revision number 1, created between 23 and 24 November 2026 UTC. Preserve current content and snapshots until an authorized editor reviews the differences. Do not overwrite current content with an older snapshot and do not fabricate a missing revision.

## Current corpus coverage

Direct counts and completeness checks:

| Dataset | Records | Findings |
|---|---:|---|
| Qur'an verses | 6,236 | Arabic gaps 0; English gaps 0; edition metadata gaps 0; transliteration gaps 6,236 |
| Hadith — Malik | 1,858 | Arabic gaps 29; English gaps 40; book number missing 1,858; grading empty 1,858 |
| Hadith — Riyad | 1,896 | Arabic/English gaps 0; book number missing 1,896; grading empty 1,896 |
| Prophets | 25 | Story gaps 0; empty lesson arrays 0; missing source-import links 0 |
| Seerah | 9 | Description gaps 0; missing source-import links 6 |
| Source-import manifests | 18 | Completed 17; content hashes missing 18 |

The Hadith rights and edition blockers previously documented remain unresolved. No Hadith data was imported or edited. No Qur'an transliteration was invented or imported.

## Direct verification and change boundary

The audit SQL in this folder was executed directly against Supabase after the schema inventory. The query is read-only and contains no DDL, INSERT, UPDATE, DELETE, grant, policy, or RLS statements.

No article, revision, source, source-import, Qur'an, Hadith, Prophet, or Seerah row was modified. No missing revision was reconstructed. The historical Qur'an-import RLS issue remains untouched. Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Production evidence at the start of this run

Vercel project `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`, team `team_3XjjDHHVl6aENUEflRIXXWzd`.

- Deployment `dpl_BZTK2mQg15sDGFq2DFkUicdnLH9C` was directly fetched as `READY`, target `production`, on exact Git SHA `fbf4f865e9422841a386ece30965bbf82ba7c16f`.
- Each of the three official aliases was individually resolved to that same deployment: main, team, and main-branch aliases.
- Runtime error aggregation for the previous 24 hours returned no error clusters.
- Production error/fatal runtime logs for the latest 30 minutes returned no entries.
- The main alias record still contains a shareable-link bypass entry whose expiry timestamp is in the past; it was not used, extended, or changed.

The next Git commit uses the normal connected-repository integration. No READY or alias claim is made for the new commit until it is independently checked.

## Next priorities

1. Review the 15 articles with no revision row through the authenticated editorial workflow; create snapshots only when a genuine editor saves a real revision.
2. Review the nine content/snapshot divergences, retaining both current content and the historical snapshot until an authorized decision.
3. Obtain genuine reviewer assignments for the 43 articles; keep all unverified until qualified review.
4. Continue Seerah provenance recovery for six unlinked events.
5. Continue Qur'an transliteration/audio rights research and Hadith redistribution/edition review.
6. Continue migration and security review without weakening RLS or replaying the unsafe Phase 2 seed.
7. Complete authenticated reader/CMS regression only when approved SSO access is available.
