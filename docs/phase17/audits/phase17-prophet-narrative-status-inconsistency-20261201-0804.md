# Phase 17 follow-up — Prophet narrative-status consistency

**Run:** 2026-12-01 08:04 Africa/Lagos  
**Pre-follow-up main:** `682c8c9e65a48eda13f5c2b53c82c35a6c74e373`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Type:** read-only metadata consistency check

## Finding

Four Prophet rows have `metadata.narrative_status = not_provided`, but each also has a non-empty short verse-based `story` draft and a non-empty `lessons` array:

| Prophet | Story field | Lesson entries | Narrative status |
|---|---|---:|---|
| Ibrahim | Non-empty | 3 | `not_provided` |
| Musa | Non-empty | 3 | `not_provided` |
| Nuh | Non-empty | 3 | `not_provided` |
| Yusuf | Non-empty | 3 | `not_provided` |

The text is brief draft material, not a complete Seerah or scholarly narrative. All four remain `pending_editorial_review` and `not_scholarly_verified`.

## Why no automatic correction was made

- The live schema has no CHECK constraint on `metadata.narrative_status`.
- The only encyclopedia revision table found is `ie_article_revisions`; there is no Prophet-specific revision table.
- No source-backed Prophet revision snapshot was available to preserve the before/after metadata state.
- The exact intended semantics of `not_provided` versus `brief_draft` are not established by a database constraint or indexed repository code search.

Changing these four metadata values without a Prophet revision mechanism could erase an intentional editorial distinction or leave no adequate rollback evidence. Therefore this run makes no database change. Keep the records pending review and not scholarly verified.

## Verification

The committed SQL contains three read-only statements: the four affected rows, available revision-table names, and Prophet table constraints. All three are executed individually against live Supabase after fetching the committed SQL back from GitHub.

## Required next step

Before any metadata correction, define and review a Prophet editorial revision mechanism that preserves the exact prior JSONB metadata, source references, story, lessons, editor attribution and timestamp. Then obtain editorial confirmation of the status semantics. Do not infer scholarly verification from the presence of draft text.
