# Phase 17 — Adhkar source classification and Islamic-library coverage audit

**Run:** 2 December 2026, 09:20 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`

## Executive result

A source-backed, metadata-only correction recovered the missing morning/evening classification for all 34 existing Adhkar records. Each row now stores its upstream `type` and a complete snapshot of its pre-change metadata. No Arabic, transliteration, translation, Hadith/source citation, grading statement, audio URL or source-import link was changed.

The Adhkar library remains hidden from readers. The upstream repository declares MIT, but its README attributes English translation/transliteration to Hisn Muslim and Sunnah; the repository-level licence is recorded as a source claim, not independent clearance of every underlying text or audio asset. Qualified source-rights and scholarly review remain pending.

## 1. Pinned upstream source and exact comparison

- Repository: [Seen-Arabic/Morning-And-Evening-Adhkar-DB](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB)
- Commit: `39d422fb3e3a6608b47a8f4e1040543220bfd215`
- File: [`en.json`](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/en.json)
- Git blob SHA-1: `09605bb640c9f67c5c895926433f945b52edf420`
- Repository licence: [MIT LICENSE at the pinned commit](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/LICENSE)
- Dataset documentation: [README_EN.md at the pinned commit](https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/README_EN.md)

The pinned file contains 34 records. All 34 database rows matched the source order, Arabic text, transliteration, English translation, repetition count, source citation, Hadith text, count description and virtue/context. The optional audio field was compared with NULL and empty string normalized as equivalent. No mismatched records were found.

The upstream README defines `type` as:
- `0`: both morning and evening;
- `1`: morning only;
- `2`: evening only.

## 2. Classification safely preserved in Supabase

Migration recorded by Supabase:

- Version: `20261202082638`
- Name: `reconcile_adhkar_source_type_classification`
- Repository path reconciled to: `supabase/migrations/20261202082638_reconcile_adhkar_source_type_classification.sql`

The migration added `metadata.phase17_source_classification` to 34 existing rows. Every classification object records the source repository, exact commit, file path, Git blob SHA-1, source order, type and label, matched fields, rights/review caveats, reconciliation time, and the full pre-change metadata snapshot.

Post-migration live Supabase verification:

| Type | Meaning | Records | Exact prior-metadata snapshots | Pinned commit matches |
|---:|---|---:|---:|---:|
| 0 | Both morning and evening | 16 | 16 | 16 |
| 1 | Morning only | 10 | 10 | 10 |
| 2 | Evening only | 8 | 8 | 8 |
| **Total** | | **34** | **34** | **34** |

For every row, removing the new classification object from the updated metadata yields a JSONB value exactly equal to the stored `previous_metadata_snapshot`.

The 34 historical `source_import_id` values remain NULL. No retrospective import records, hashes or historical source IDs were invented. The existing `source_refs` field is a JSON array containing one text citation per row; those citation strings are not source URLs.

The migration was data-only. No DDL, RLS, policy, grant or function changes.

## 3. Adhkar publication remains blocked for the right reasons

Live coverage:
- 34/34 Arabic text present.
- 34/34 transliteration present.
- 34/34 English translations present.
- 33 external audio references retained as metadata.
- 33 Hadith-text fields populated.
- 19 virtue/context fields populated.
- 34/34 remain `pending scholarly review` and `source-imported-not-scholarly-verified`.

The upstream README describes its English translation/transliteration sources as Hisn Muslim and Sunnah. The repository declares MIT, but the rights scope for underlying text/translation and external audio is not independently resolved here. Hadith citations and grading statements have not been independently verified. No entries are displayed.

The Adhkar page notice was corrected: the morning/evening classification is now reconciled, while rights and scholarly review remain pending.

## 4. Other Islamic-library coverage gaps confirmed

### Names of Allah

- 99 records.
- Arabic names, transliteration and English meanings are present.
- `explanation` is empty for 99/99.
- `source_import_id` is NULL for 99/99.
- All 99 remain pending scholarly review and not scholarly verified.
- Existing metadata attributes the source to the UmmahLibrary dataset and `my-prayers/muslim-data` (Apache-2.0). No explanatory prose was added.

### Qur'anic Duas

- 40 records.
- Arabic and English translation text present: 40/40.
- Source references present: 40/40.
- Transliteration missing: 40/40.
- Historical source-import links present: 40/40.
- No transliteration was fabricated or imported from an uncleared source.

### Qur'an

- 6,236 verses and 114 Surahs.
- Arabic gaps: 0.
- English text gaps: 0, checked with `translations->'en'->>'text'`.
- Edition/version/publisher/source URL gaps: 0.
- Database transliteration gaps: 6,236.
- Source-import link gaps: 0.
- English translation JSON shape remains an object.

### Hadith

| Collection | Records | Arabic gaps | English gaps | Narrator gaps | Book-number gaps | Chapter-number gaps |
|---|---:|---:|---:|---:|---:|---:|
| Malik | 1,858 | 29 | 40 | 1,858 | 1,858 | 1,858 |
| Riyad | 1,896 | 0 | 0 | 11 | 1,896 | 0 |

Both collections retain their source-import links. English translation JSON values remain strings. Redistribution rights remain unresolved; no Hadith text or metadata was changed.

### Prophets and Seerah

- Prophets: 25 records, story/lesson/reference fields present, 25/25 linked to existing source imports; all remain unverified.
- Seerah: 9 descriptions and reference arrays present; 6/9 historical source-import links remain missing; all remain in editorial review.

### Source imports and revisions

- Source import registry: 18 records, 17 completed and one failed zero-row attempt.
- Completed primary records: 10,052 imported; skipped=0.
- Content hashes missing: 18/18.
- Historical article revisions: 35; five contain valid `source_ids` arrays; none contains a `source_links` key.
- No hashes or historical revision data were fabricated.

## 5. SQL, logs and security

The paired 12-statement SQL audit was executed statement-by-statement against live Supabase after the migration; all 12 statements returned successfully.

The schema-first review confirmed the relevant column types and the `ie_adhkar` RLS policy. The table remains RLS-enabled with its existing public SELECT policy; no UPDATE/INSERT policy was added or widened.

Post-migration PostgreSQL log query, starting at `2026-12-02T08:26:38Z`, returned no entries. Earlier exploratory read-only JSON-shape probes produced query errors while discovering that `source_refs` is an array of strings; the final corrected audit statements passed. No migration error was observed in the post-write log window.

All 20 public `ie_*` tables remain RLS-enabled; disabled=0. The historical Qur'an-import RLS restriction remains untouched.

## 6. Change boundary

- Adhkar metadata classification: 34 additive updates with complete previous-metadata snapshots.
- Adhkar Arabic/transliteration/translation/source citation/Hadith text/grading/audio: unchanged.
- `source_import_id`: unchanged and still NULL on all 34 Adhkar rows.
- Names of Allah, Duas, Qur'an, Hadith, Prophets, Seerah, article revisions: read-only.
- DDL, grants, RLS/policies, credentials, billing, SSO bypasses: none.
- No manual Vercel deployment, promotion, alias reassignment or quota workaround.

Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## 7. Next priorities

1. Keep Adhkar hidden until rights scope and Hadith/source claims receive qualified review.
2. Use the recovered type mapping for a later reviewed morning/evening display implementation; preserve the 34 metadata snapshots.
3. Recover original historical import artifacts before assigning any Adhkar source-import IDs or hashes.
4. Find a reviewed, rights-cleared source for the 40 missing Dua transliterations.
5. Recover a qualified source for Names of Allah explanations; do not invent explanatory prose.
6. Continue Malik/Riyad rights and metadata work, Seerah/Prophet provenance and Companion review.
7. Keep authenticated reader testing SSO-gated.


## Post-commit build and production verification

- Initial deployment for the page update failed because the existing static Adhkar smoke guard expected the old, now-obsolete missing-classification sentence. The database classification migration itself remained applied and verified; the failure was confined to the static page-copy contract.
- Follow-up commit `8f577f32156324cab4c7736bb1a6e3eadcf0822a` updated the smoke marker to require the new classification-reconciliation disclosure while retaining the rights, withholding, scholarly-review and no-data-fetch guards.
- Deployment `dpl_sxXFftj9PdUNnijKSVyAhqEeWCsq` is READY on the exact follow-up SHA, production target, no alias error. Route/navigation smoke passed; Next.js compilation succeeded; static pages generated `79/79`; deployment completed.
- All three official aliases were independently listed on this READY deployment. Project 24-hour runtime-error aggregation and deployment-scoped 30-minute error/fatal logs returned no entries (bounded observations).

