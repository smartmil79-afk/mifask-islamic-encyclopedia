# Phase 17 — Muwatta Malik reader provenance and placeholder visibility

Date: 2026-11-29 06:13 Africa/Lagos

## Verified database contract

Schema-first inspection confirmed:

- `ie_hadiths.source_refs` is JSONB and is selected by `app/api/hadith/route.ts`.
- `ie_hadiths.arabic` is nullable text.
- `ie_hadiths.translations` is JSONB; Malik English is read from `translations->>'en'`.
- The pinned provenance object is at `source_refs.phase17_source_provenance`.
- Its section mapping is a nested `section` object; status is in `section_status`.

Direct Supabase postflight at 2026-11-29 05:13 UTC:

| Check | Result |
|---|---:|
| Malik records | 1,858 |
| Provenance JSON objects | 1,858 |
| Pinned revision matches | 1,858 |
| Mapped source-section objects | 1,856 |
| Explicit unsectioned placeholders | 2 |
| Section numbers present | 1,856 |
| Arabic text gaps | 29 |
| English text gaps | 40 |
| Original import links preserved | 1,858 |

The two placeholder records are 958 and 1090. Their pinned upstream metadata identifies section 0 and empty Arabic/English source records. No replacement text is supplied by this change.

The original upstream revision is `df57907be35291c91ad6a6691180e22ca9920784`. The 61 numbered source sections cover 1,856 Hadith numbers. The two remaining numbers are explicitly unsectioned placeholders.

## Reader improvement

The local Hadith API already selects and returns `source_refs`. The reader now:

- Recognizes number-only records, so empty-text placeholders can be selected by direct number.
- Displays a mapped upstream section only under the explicit label **Upstream source section**.
- States that this is not MIFASK book/chapter numbering.
- Links to the pinned source section index.
- Displays an explicit empty-text placeholder notice for 958 and 1090, with separate Arabic and English pinned source-record links.
- Discloses that a repository-level licence does not independently clear underlying text/translation rights.

No source-section title is copied into `chapter_title`, `book_number` or `chapter_number`. No Hadith text, grading, narrator, book catalogue, source-import ID or hash is changed.

## Static regression coverage

The route smoke script now checks number-only placeholder recognition, pinned provenance extraction, the explicit source-section label, pinned source link, both placeholder source links, and the underlying-rights disclosure.

This is a static source-contract test, not an authenticated browser test. Authenticated reader/CMS regression remains SSO-blocked.

## Licensing and editorial boundary

The pinned repository revision and section metadata are recorded as provenance. Repository-level Unlicense metadata does not establish rights to every underlying text/translation. Arabic/English gaps and empty grading remain unchanged. The two placeholder records remain empty; no fabricated replacement was added.

## Production baseline before this run's Git commit

Deployment `dpl_C5rsewEXMN5YXgoeSVd3MbSsHgT9` was directly verified READY on commit `382450d67f5af2d9dd46891035f2ad8822d352d7`, target production, with all three official aliases on that deployment. Runtime error aggregation over 24 hours returned no clusters; production error/fatal logs over 30 minutes returned no entries.

## Change boundary

Only the Hadith reader page, static route-smoke guard, this read-only SQL audit, this evidence report, and the Phase 17 status document are changed. Supabase operations in this run are SELECT-only. No database content or metadata is written. No schema, DDL, RLS, policies, grants, credentials, billing, deployment settings or aliases are changed. The historical Qur'an-import RLS restriction remains untouched.


## Post-commit verification

The exact committed SQL blob `0f67233890a6e92a55ccb3be438f023cae9eb516` was fetched back from main and executed against Supabase. Direct aggregate result:

- 1,858 total Malik rows.
- 1,858 provenance objects and pinned-revision matches.
- 1,856 mapped section objects and section numbers.
- Two explicitly unsectioned empty-text placeholders.
- 29 Arabic gaps and 40 English gaps remain unchanged.
- All 1,858 original import links remain present.

The separate placeholder-row query returned 958 and 1090 with empty Arabic/English text and their pinned placeholder evidence. The collection/import-manifest query returned both provenance objects present; the historical content/source hashes remain unavailable.

The updated source and regression guard were tested in an isolated Vercel sandbox cloned at commit `22456c5a1f1326cc5189efe27ba69b829f56f73a`:

- `node scripts/route-smoke.mjs`: passed, 73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped; required header/footer links and category slugs passed.
- `npm run lint` (`tsc --noEmit`): passed.
- `npm run build`: passed with Next.js 15.5.29; optimized compilation succeeded and static generation completed 79/79 pages; exit code 0.
- Existing non-blocking warning: edge-runtime pages are not statically generated.
- The repository has no package lockfile; the disposable sandbox used `npm install --no-package-lock --ignore-scripts --no-audit --no-fund`. No lockfile was added to Git.

These are source/static/build checks. Authenticated browser reader/CMS regression remains SSO-blocked and was not bypassed.
