# Phase 17 — source catalogue and Islamic-knowledge source quality audit

**Run:** 2026-11-29 11:41 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Main at run start:** `6dc2e0f258a9bda82cd9e9a6f6b0462b0e3a05c4`

## Scope and schema

The live Supabase project reported `ACTIVE_HEALTHY`. A fresh verbose `list_tables` inspection confirmed the exact columns, primary keys, foreign keys and RLS flags for:

- `ie_articles`: 43 rows; JSONB `content`; status and verification fields; nullable `reviewer_name`.
- `ie_categories`: 12 rows.
- `ie_sources`: 56 rows; nullable `url`, `citation`, `notes`, and `reliability_note`.
- `ie_article_sources`: 70 rows; composite primary key `(article_id, source_id)`.
- `ie_article_revisions`: 35 rows; JSONB `snapshot`.

All five tables have RLS enabled. No schema, policy, grant or RLS changes were made.

## Source catalogue quality — final corrected direct SQL results

The seven SELECT statements in the committed SQL file were fetched back from GitHub and executed individually against Supabase. An initial execution attempt exposed two audit-script issues: a semicolon in a SQL comment broke client-side statement splitting, and the first aggregate counted joined link rows as source records. Both were corrected in the committed SQL; the corrected file was fetched back and all seven statements then completed successfully.

### Source records by type

| Type | Source records | Records with URL | Distinct URLs | Linked source records | Article-link rows |
|---|---:|---:|---:|---:|---:|
| Book | 2 | 0 | 0 | 0 | 0 |
| Hadith | 16 | 16 | 16 | 15 | 22 |
| Qur'an | 8 | 8 | 8 | 6 | 17 |
| Scholar | 6 | 6 | 6 | 6 | 6 |
| Website | 24 | 24 | 24 | 24 | 25 |
| **Total** | **56** | **54** | **54** | **51** | **70** |

The aggregate uses `COUNT(DISTINCT s.id)` for source-record counts to avoid join multiplication. All 54 non-null URLs are unique after lowercasing and trimming. The duplicate-normalized-URL query returned zero rows.

### URL hygiene

- Total source records: 56.
- Explicit NULL-URL placeholders: 2.
- HTTPS URLs: 54.
- Plain HTTP URLs: 0.
- Other or missing URL schemes among non-null URLs: 0.
- URLs with leading/trailing whitespace: 0.
- URLs containing whitespace: 0.
- URLs with fragments: 8.
- URLs with query strings: 0.

The eight fragments point to section anchors in TDV İslâm Ansiklopedisi articles; they are intentional locators, not malformed URL whitespace.

### Five source records not yet linked to articles

1. **Introductory Hadith Sciences References** — explicit placeholder; no identified work, edition, author or locator.
2. **Recognized Tafsir and Seerah references** — explicit placeholder; no identified work, author, volume/page or chapter.
3. **Jaguar16 Open Hadith Data — metadata candidate** — candidate only; not imported.
4. **Qur'an 24:11** — contextual reference pointer; notes explicitly state the passage does not name Aisha and requires editorial review.
5. **Tanzil — English Transliteration** — rights-review candidate; not imported.

The two book placeholders have citation, notes and reliability text that clearly mark them as unverified placeholders. They were preserved unchanged.

### Article and link integrity

- Articles: 43.
- Article-source link rows: 70.
- Articles with at least one source: 43/43.
- Links without an article: 0.
- Links without a source: 0.
- Duplicate article/source pairs: 0.
- Source records missing citation: 0.
- Source records missing notes: 0.
- Source records missing reliability note: 0.

These checks establish catalogue/link structure, not scholarly correctness of the cited works or the claims in the articles.

## Companion and Islamic-knowledge coverage

All 25 Companion articles have at least one source link, with 41 article-source link rows. None has a named reviewer and none is marked verified.

The Companion source distribution is:

| Host and source type | Distinct source records | Link rows | Companion articles reached |
|---|---:|---:|---:|
| islamansiklopedisi.org.tr — website | 14 | 15 | 15 |
| sunnah.com — hadith | 14 | 16 | 14 |
| quran.com — Qur'an | 5 | 7 | 7 |
| islamansiklopedisi.org.tr — scholar | 3 | 3 | 3 |

Host/article counts overlap because one article may cite several hosts. These are source-link observations, not a quality ranking or proof that the references support every statement.

Across the wider CMS category set, all 43 articles have source links. Verification remains 0 and named reviewers remain 0. Category-level article/source counts were captured by the seventh SQL statement.

## Jaguar16 Open Hadith Data — rights and edition re-check

Fetched the upstream README, `DATA_LICENSE.md`, latest release metadata and main commit directly from GitHub.

- Repository: https://github.com/Jaguar16/open-hadith-data
- Main commit at review: `1d6365b2d7e97b56627bfdca2c41052877d8a5dd`
- Latest release: `v1.1.0`, published 2026-02-11.
- Release JSON archive: 20,878,187 bytes; published SHA-256 `13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2`.
- Release CSV archive: 19,893,632 bytes; published SHA-256 `f8b4a5bf97118447f7176a2bd2815867cf455894e3e8129c20801033a343cc2b`.
- Release SQLite database: 174,276,608 bytes; published SHA-256 `5ef0c003319476898a1e090c7885984c28d6b4b715168c26a32d049ddab73caf`.

The upstream licence file dedicates the structured dataset (schema, field separation, indexing and organization) to CC0 1.0. It separately says English translations are sourced from Sunnah.com and may be subject to translator/publisher copyright; it directs users to Sunnah.com terms for redistribution rights. The dataset's disclaimer also says completeness and correctness are not guaranteed.

The README reports 1,846 Muwatta Malik records and 1,896 Riyad as-Salihin records. MIFASK has 1,858 Malik records (12-record difference) and 1,896 Riyad records (count match). A count match is not field-level validation. Release assets were not downloaded or imported in this run. No English text or grading was copied. Structured-metadata reuse remains a candidate pending exact record matching and confirmation that the intended individual metadata fields are covered by the CC0 grant.

## Change boundary

This run created and corrected a read-only SQL audit, then executed all seven corrected SELECT statements directly against Supabase. It added no database writes, imports, article edits, source links, revisions, hashes, DDL, grants, policies or RLS changes. No credentials, billing settings, deployment settings or aliases were changed. The historical Qur'an-import RLS restriction remains untouched.

Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

## Next priorities

1. Resolve the two explicit book placeholders by identifying exact works, editions and locators; do not invent source URLs.
2. Review the Qur'an 24:11 contextual pointer with a qualified editor before treating it as support for any Companion biography.
3. Keep Tanzil transliteration out of imports until edition-specific redistribution permission is established.
4. Continue Hadith structured-metadata field-level comparison only if release assets become accessible and each metadata field's rights basis is confirmed.
5. Assign qualified reviewers to Companion, Seerah, Qur'an, Hadith and Islamic-knowledge articles; retain unverified status until review is documented.
6. Continue revision-history recovery for 15 articles without snapshots and reconcile the 10 content/reference/summary plus two metadata-only latest-snapshot differences without overwriting either version.
