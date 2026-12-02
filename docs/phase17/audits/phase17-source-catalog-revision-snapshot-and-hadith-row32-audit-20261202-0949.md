# Phase 17 evidence report — source catalogue, article revision snapshots and Malik 32 discrepancy

**Run:** 2 December 2026, 09:49 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, default branch `main`  
**Pre-run main evidence:** latest READY documentation deployment commit `a32a850dfdd5c74e013fae4ab5a33969777836f8`; pre-run status blob `2cb95590de295901c86ff95db9674643665b6ac5`.  
**Supabase:** `honsqapwikfghoubwhcf`, `ACTIVE_HEALTHY`.

## Schema-first inspection

Verbose live table metadata confirmed the exact columns/types for `ie_sources`, `ie_article_sources`, `ie_article_revisions`, `ie_articles`, `ie_quran_verses`, `ie_hadiths`, `ie_source_imports` and `ie_adhkar`. Important JSON shapes remain: Qur'an English text is `translations->'en'->>'text'`; Hadith English text is `translations->>'en'`. `ie_articles.reference_texts` is `text[]`; article `content` and revision `snapshot` are JSONB. All 20 public `ie_*` tables have RLS enabled.

## Source catalogue and article citations

- Source records: 56.
- Populated URLs: 54; all 54 are HTTPS and non-whitespace.
- NULL URLs: 2, both explicit generic book placeholders with notes and reliability warnings.
- Missing notes: 0; missing reliability notes: 0.
- Duplicate normalized non-null URLs: 0.
- Article-source links: 70; duplicate pairs: 0; orphan links: 0; articles without sources: 0.
- Articles: 43; 2 published/unverified; 41 review/unverified; 0 verified.
- Missing summaries, empty reference-text arrays, invalid content shapes: 0.
- Companion category: 25 articles. Duas & Adhkar CMS article category: 0 (separate Dua/Adhkar datasets remain present).

The two intentional placeholders are “Introductory Hadith Sciences References” and “Recognized Tafsir and Seerah references”. No URLs or bibliographic identities were invented.

## Article revision snapshots

- Revisions: 35 across 28 articles.
- All 35 contain content and verification status.
- Five have `source_ids` arrays; zero have `source_links` arrays.
- Direct per-revision comparison: all five `source_ids` arrays exactly match the current source-link IDs for their respective articles.
- Thirty revisions lack `source_ids`; no historical links were reconstructed.
- Duplicate article/revision-number groups: 0.

Current-link equality is not proof that all historical source relationships remained unchanged. No article, source or revision row was modified.

## Current content coverage

- Qur'an: 6,236 verses; Arabic gaps 0; English gaps 0; DB transliteration gaps 6,236. Surahs 114; declared ayah sum 6,236; per-Surah count mismatches 0.
- Qur'anic Duas: 40; transliteration gaps 40.
- Names of Allah: 99; transliteration gaps 0; explanation gaps 99.
- Prophets: 25. Seerah events: 9.
- Malik: 1,858; Arabic gaps 29; English gaps 40; narrator gaps 1,858; current book/chapter/title gaps 1,857 each.
- Riyad: 1,896; Arabic/English gaps 0; narrator gaps 11; book-number gaps 1,896; chapter-number/title gaps 0.
- Import registry: 18 records, 17 completed and one failed zero-row attempt; content hashes missing 18/18 and manifest source hashes missing 18/18.
- Adhkar: 34; classification 34/34; pinned source commit 34/34; previous metadata snapshots 34/34; exact previous-metadata equality 34/34.

## Malik Hadith 32 — unattributed update and source mismatch

Pinned upstream: `fawazahmed0/hadith-api`, revision `df57907be35291c91ad6a6691180e22ca9920784`; English edition blob `373cfbaab4448fdb1883f5a15ebc4aa441affd84`; `info.json` blob `df21b31d9f4ae74887f54913f5d4f23c6b34a6ae`.

Pinned upstream row 32 has English text length 832, reference `book=2, hadith=1`, and its section 2 is titled **Purity** (Hadith 32–145). It does not provide separate `chapter_number` or `chapter_title` fields.

A later live read observed database row 32 with:
- `book_number=2`;
- `chapter_number=1`;
- `chapter_title='How to do Wudu'`;
- English text length 835, with three spacing normalizations compared with the pinned source;
- `updated_at=2026-12-02 08:50:44.75404+00` UTC.

The pinned source supports reference/section number 2, but its section title is “Purity”, not “How to do Wudu”; the chapter-number/title fields have no corresponding fields in the pinned edition row. The English text is no longer byte-identical to the pinned source, and no Hadith revision snapshot records this normalization.

Supabase PostgreSQL logs include an `UPDATE public.ie_hadiths` attempt at `2026-12-02T08:50:41.601Z` that failed with SQLSTATE `42883` because the statement used an unsupported `|>` operator. A later live row timestamp is visible, but the sampled PostgreSQL logs contain no successful UPDATE statement identifying the actor or provenance of the later state. The failed statement itself did not execute; the later state is an observed, unattributed discrepancy and is not attributed to this audit.

No corrective write was made. Keep the chapter fields unverified and do not propagate them to other Malik records. Preserve the current row pending qualified, source-backed review.

## Logs and production

- Supabase project state: `ACTIVE_HEALTHY`.
- Sampled Supabase log window: grouped source query returned 39 edge rows and 2 PostgreSQL rows; a later targeted severity query showed 2 LOG/00000 rows and 1 ERROR/42883 row. These queries used slightly different retrieval snapshots; the SQLSTATE 42883 error is explicitly documented above. Edge status aggregation returned 40 HTTP 200 rows.
- Vercel project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`.
- 24-hour runtime error aggregation: no clusters.
- Latest READY production deployment 30-minute error/fatal sample: no entries.
- Code deployment `dpl_sxXFftj9PdUNnijKSVyAhqEeWCsq`: READY, production, exact code commit `8f577f32156324cab4c7736bb1a6e3eadcf0822a`.
- Latest status deployment `dpl_FdFGgxZ3xgkwbLtNFdd6N6jfTvzF`: READY, production, exact commit `a32a850dfdd5c74e013fae4ab5a33969777836f8`, `aliasError=null`. Direct alias listing contains all three official aliases. GitHub Vercel combined status for the latest main commit is success.

## Change boundary

This run made no database writes, imports, DDL, grants, policy changes, RLS changes, article/source/revision/Hadith edits, manual deployment, promotion, alias reassignment, credential use, billing change, SSO bypass or quota workaround. The historical Qur'an-import RLS restriction remains untouched.
