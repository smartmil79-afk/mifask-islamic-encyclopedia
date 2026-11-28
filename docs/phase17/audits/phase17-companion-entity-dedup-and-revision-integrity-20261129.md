# Phase 17 — Companion entity deduplication and revision integrity

**Audit date:** 2026-11-29 (Africa/Lagos)  
**Repository commit before evidence files:** `3f7e31de97248d34d54386506c7bdacfc60a4012`  
**Supabase project:** `honsqapwikfghoubwhcf`

## Scope and method

This is a read-only audit of the `companions` article category. The public schema was inspected before writing the SQL. Confirmed columns include:

- `ie_articles`: `id`, `slug`, `title`, `content` (jsonb), `status`, `verification_status`, `reviewer_name`, `category_id`.
- `ie_article_sources`: `article_id`, `source_id`, `citation_detail`.
- `ie_sources`: `title`, `source_type`, `url`, `citation`.
- `ie_article_revisions`: `article_id`, `revision_number`, `snapshot` (jsonb), `changed_by`, `change_note`, `created_at`.

The revision snapshot is a JSON object whose historical article body is stored at `snapshot->'content'`. The audit compares that stored body to the current `ie_articles.content`; it does not assume that a mismatch is corruption or reconstruct a missing historical version.

## Direct Supabase results

### Companion category coverage

| Metric | Result |
|---|---:|
| Companion articles | 25 |
| Published | 0 |
| Scholarly verified | 0 |
| Named reviewers | 0 |
| Articles without source links | 0 |
| Article-source link rows | 41 |

All 25 records remain in review/unverified status. The absence of named reviewers is a workflow gap, not a reason to invent reviewer identities.

### Revision evidence

| Metric | Result |
|---|---:|
| Total revision rows | 22 |
| Articles with at least one revision | 16 |
| Articles with no revision row | 9 |
| Latest snapshot content matches current content | 9 |
| Latest snapshot content differs from current content | 7 |
| Latest snapshot title differs from current title | 0 |

A latest-snapshot mismatch means the current article body is not equal to the most recent stored snapshot body. It may represent an edit after the last captured snapshot. It is not proof of tampering. The nine articles without any revision row have no historical snapshot in this table. The missing historical state must not be fabricated.

### Shared source overlaps

Five cross-article source overlaps were observed:

- Abu Bakr / Umar — Qur'an 9:40.
- Aisha / Khadijah — Riyad as-Salihin 1561.
- Bilal / Sa'd ibn Abi Waqqas — Qur'an 6:52.
- Bilal / Sa'd ibn Abi Waqqas — Riyad as-Salihin 1477.
- The two Salman entries — TDV İslâm Ansiklopedisi, “Selmân-ı Fârisî”.

Shared sources between different people can be legitimate contextual references; they are not duplicate-article proof.

### Salman al-Farisi / al-Farsi consolidation candidate

Two records appear to concern the same Companion and share the same TDV biographical source URL:

1. `companion-salman-al-farisi-reference-index`
   - Six content paragraphs.
   - One source link (TDV entry).
   - One revision row.
   - Latest snapshot content matches current content.
2. `companion-salman-reference-index`
   - Four content paragraphs.
   - Two source links (TDV entry and a Riyad as-Salihin 148 pointer).
   - One revision row.
   - Latest snapshot contains two paragraphs and differs from the current four-paragraph body.

The current content arrays are not equal. The first is a more developed source-attributed draft; the second is a shorter research index with an additional Hadith pointer. This is a **probable same-entity editorial consolidation candidate**, not an automatic duplicate deletion. The Riyad pointer also remains subject to the separately documented full-collection redistribution-rights review.

## Decisions

- No article was merged, deleted, renamed, republished or marked verified.
- No source link or revision row was changed.
- No historical revision was fabricated.
- Both Salman records remain review/unverified pending editorial decision.
- Preserve the richer TDV-attributed draft and independently assess whether the shorter record contains unique, rights-cleared reference value before any consolidation.
- Review the seven latest-snapshot content mismatches and nine no-revision records through the approved CMS workflow; capture only a truthful present-day snapshot if an authorized editor performs a real save, never backdate or describe it as a recovered historical snapshot.

## Reproducibility

The companion audit SQL is in `phase17-companion-entity-dedup-and-revision-integrity-20261129.sql`. It is a single SELECT returning JSON evidence for category coverage, latest-snapshot integrity, shared-source pairs and the Salman candidate pair.

No database writes, DDL, grant changes, RLS/policy changes, content imports, credential use, billing changes or deployment-alias operations were performed.
