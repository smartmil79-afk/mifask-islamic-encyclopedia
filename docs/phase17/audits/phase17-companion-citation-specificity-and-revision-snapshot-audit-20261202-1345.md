# Phase 17 — Companion citation specificity and revision-snapshot audit

**Run:** 2026-12-02 13:45 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Executive result

The 25 Companion-category articles are structurally complete as drafts, but one article has only generic collection landing-page sources. The audit identified exact candidate locators for its two references without changing the article or source catalog. All 25 Companion articles remain `review` / `unverified`.

## Schema-first inspection

Inspected public schemas with verbose table metadata before SQL. Relevant shapes:

- `ie_articles`: UUID primary key; `content jsonb`; `reference_texts text[]`; `status`, `verification_status`, `verification_notes`.
- `ie_categories`: UUID primary key and `slug`.
- `ie_sources`: UUID primary key; `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`.
- `ie_article_sources`: composite primary key `(article_id, source_id)`; `citation_detail`.
- `ie_article_revisions`: UUID primary key; `article_id`, `revision_number`, `snapshot jsonb`.

## Companion article coverage

- Articles: **25**.
- Published: **0**; review: **25**.
- Verified: **0**; unverified: **25**.
- Missing summaries: **0**.
- Invalid/empty JSON content arrays: **0**.
- Missing reference-text arrays: **0**.
- Source links: **41**, across **36** distinct source records.
- Link types: Qur'an **7**, Hadith **16**, secondary-source types (website/scholar/book) **18**.
- Blank citation details: **0**.
- Orphan source links: **0**.
- Links to source records without URLs: **0**.
- Duplicate article/source pairs: **0**.
- Citation details explicitly containing a pending-review caveat: **36/41**.
- Source reliability notes with a review/verification caveat: **20**.

## Specificity gap: Abu Bakr introduction

Article slug: `companions-abu-bakr-introduction`.

It is the only Companion article whose **two current source links are both generic collection landing pages**:

1. Existing Sahih al-Bukhari source record points to `https://sunnah.com/bukhari`, with no edition-specific locator.
2. Existing Qur'an source record points to `https://quran.com`, while the article's reference text names Qur'an 9:40.

Both links have explicit pending-verification caveats. The article remains `review` / `unverified`; no content or source links were modified.

### Exact candidate locators independently checked

- **Qur'an 9:40:** `https://quran.com/9/40`. An exact Qur'an 9:40 source record already exists in `ie_sources` (ID `5395f1a3-6690-42f1-9322-598d24a1755d`) and is currently linked to two other Companion reference-index articles: Abu Bakr and Umar. Its note explicitly cautions that the verse itself does not name Abu Bakr or Umar and requires contextual review. It is not currently linked to the Abu Bakr introduction article.
- **Sahih al-Bukhari 4663:** `https://sunnah.com/bukhari:4663`. The page identifies the report as Sahih al-Bukhari 4663, Book 65, Hadith 185, narrated by Abu Bakr, and describes the cave incident. This exact URL/title/citation was not found in the current `ie_sources` catalog.
- **Tafsir research lead:** `https://tafseerquran.com/en/tafsir/9/40` presents Tafsir al-Tabari on At-Tawbah 9:40 and identifies Abu Bakr in its commentary. This is a candidate research pointer only; its translation/edition provenance and reuse terms still require review before cataloguing.

Web evidence:
- Sunnah.com exact Hadith locator: https://sunnah.com/bukhari:4663
- Quran.com exact verse: https://quran.com/9/40
- Tafsir al-Tabari research lead: https://tafseerquran.com/en/tafsir/9/40

These are source-location checks, not scholarly approval of the whole article. No Hadith text, Qur'an translation, tafsir text, or article prose was copied into Supabase.

## Article revision snapshots

- Companion revision rows: **22**.
- Revisions containing `source_ids`: **2**.
- Revisions containing `source_links`: **0**.
- Both source-ID snapshots exactly match current source-ID arrays: **2/2**.
- Source-ID snapshot differences: **0**.

Trigger inspection found only `ie_articles_verification_guard` on `ie_articles`; no automatic revision-snapshot trigger exists on `ie_article_sources` or `ie_article_revisions`. Therefore, future source-link edits must be accompanied by an explicit, atomic revision-snapshot write under the authorized editorial workflow.

## RLS and authorized write boundary

- Public `ie_*` tables: **20**.
- RLS enabled: **20/20**.
- RLS disabled: **0**.
- Source and revision write policies are restricted to authenticated active IE admins/editors/reviewers.
- Authenticated browser/editor testing remains SSO-blocked. No bypass or credential use was attempted.

The historical Qur'an-import RLS restriction remains untouched.

## Production verification

At the time of this audit:

- Main branch SHA: `09a26bd0b8e3b563e9e49d33e5b6f61c845dd67c`.
- Production deployment: `dpl_9szRCaieJFKnXeU3gtRtsqP4t1nT`.
- State: **READY**; target: **production**; exact Git SHA match; `aliasError=null`.
- Deployment alias inventory independently lists the main application, team alias, and main-branch alias.
- GitHub Vercel commit status: **success**.
- Correct-project 24-hour runtime error aggregation: no clusters.
- Sampled 30-minute production error/fatal logs: no entries.
- Supabase project status: `ACTIVE_HEALTHY`.

These runtime observations are bounded windows, not a guarantee of zero defects.

## Change boundary

This was a read-only audit. Database writes=0; imports=0; DDL/grants/policy/RLS changes=0. No content, citation, source, or revision rows were changed. No scholarly verification, licensing clearance, or historical source snapshot was fabricated. No deployment promotion, alias reassignment, quota workaround, or billing change occurred.

## Next actions

1. Under the approved authenticated editorial workflow, consider linking the existing exact Qur'an 9:40 source record to the Abu Bakr introduction while preserving the generic source record and adding an explicit revision snapshot.
2. Consider adding a separate source-catalogue record for Sahih al-Bukhari 4663 only after recording its edition/translation attribution and appropriate rights note; retain review status.
3. Decide whether the Tabari link is suitable after edition/translation provenance and reuse terms are checked.
4. Keep the article unverified until qualified review covers the full content and all citations.
5. Continue Companion source-specificity and revision-snapshot audits without merging overlapping drafts.
