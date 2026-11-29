# Phase 17 — CMS revision snapshot and source-catalog integrity audit

**Run:** 2026-11-29 10:53 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Branch at audit start:** `main`  
**Pre-audit main SHA:** `8fcb356ce139f610592c046a0c743dd03810723d`

## Scope and method

The audit was deliberately read-only. Before querying, the exact public schemas for `ie_articles`, `ie_categories`, `ie_article_revisions`, `ie_article_sources`, and `ie_sources` were inspected through the verbose Supabase table inventory and `information_schema.columns`.

Relevant verified shapes:

- `ie_articles.content` is JSONB; editorial state is stored in `status` and `verification_status`; reviewer identity is `reviewer_name`.
- `ie_article_revisions.snapshot` is JSONB, keyed by `article_id` and `revision_number`.
- `ie_article_sources` has the composite primary key `(article_id, source_id)`.
- `ie_sources.url` is nullable; the two null-URL records are explicit placeholders, not missing rows to be silently filled.

The exact eight-statement SQL audit was fetched back from GitHub at blob `f8d5d1ee480c7b0e09065ebcb6d8ba42563b0d1f` and each statement was executed individually against Supabase. No write statement was used.

## Revision coverage

| Measure | Direct result |
|---|---:|
| CMS articles | 43 |
| Revision rows | 35 |
| Articles with at least one revision | 28 |
| Articles without any revision | 15 |
| Latest snapshots available for comparison | 28 |
| Duplicate revision numbers | 0 |
| Non-contiguous per-article revision numbering | 0 |

The revision-number audit found no duplicate numbers and no gaps in numbering for the 28 articles that have revisions. This does not establish that missing historical revisions can be reconstructed.

### Fifteen articles with no revision record

All are still marked `review` / `unverified`, and none has a named reviewer:

| Category | Slug |
|---|---|
| Fiqh | `ramadan-introduction` |
| Fiqh | `salah-introduction` |
| Seerah | `seerah-makkah-period-overview` |
| The Companions | `companion-abu-bakr-reference-index` |
| The Companions | `companion-ammar-reference-index` |
| The Companions | `companion-khadijah-reference-index` |
| The Companions | `companion-muadh-reference-index` |
| The Companions | `companion-musab-reference-index` |
| The Companions | `companion-talha-reference-index` |
| The Companions | `companion-zayd-reference-index` |
| The Companions | `companion-zubayr-reference-index` |
| The Companions | `companions-abu-bakr-introduction` |
| The Prophets | `prophet-adam-introduction` |
| The Prophets | `prophet-ibrahim-introduction` |
| The Prophets | `prophet-nuh-introduction` |

No revision snapshots were inserted for these articles: there is no verified historical snapshot to reproduce.

## Latest snapshot comparison — corrected field-aware interpretation

The latest revision per article was selected by `revision_number DESC, created_at DESC`. The comparison checks only keys actually present in each snapshot, compares JSONB values with the corresponding current article field, and excludes `id`, `created_at`, and `updated_at` as identity/volatile timestamps. The separate `source_ids` snapshot field is audited independently against current `ie_article_sources` links.

Results across the 28 latest snapshots:

| Finding | Articles |
|---|---:|
| Any compared snapshot field differs | 12 |
| At least one of `content`, `reference_texts`, or `summary` differs | 10 |
| Metadata-only differences | 2 |
| `content` JSON differs | 9 |
| `reference_texts` differs | 10 |
| `summary` differs | 2 |

These field counts overlap; they must not be added together. The earlier shorthand “nine snapshot divergences” counted only the `content` JSON field. The broader corrected result is ten articles with content/reference/summary differences, plus two metadata-only cases.

### Ten articles with content/reference/summary differences

| Slug | Category | Differing fields |
|---|---|---|
| `hadith-what-is-hadith` | Hadith & Sunnah | `reference_texts`, plus author/publication/reading/status/verification metadata |
| `islamic-ethics-truthfulness` | Muslim Life | `content`, `reference_texts` |
| `seerah-hijrah-overview` | Seerah | `content`, `reference_texts`, `verification_notes` |
| `companion-abu-hurayrah-reference-index` | The Companions | `content`, `reference_texts`, `verification_notes` |
| `companion-aisha-reference-index` | The Companions | `content`, `reference_texts`, `verification_notes` |
| `companion-ali-reference-index` | The Companions | `content`, `reference_texts`, `verification_notes` |
| `companion-hafsa-reference-index` | The Companions | `content`, `reference_texts`, `verification_notes` |
| `companion-sad-ibn-abi-waqqas-reference-index` | The Companions | `content`, `reference_texts`, `summary`, `verification_notes` |
| `companion-salman-reference-index` | The Companions | `content`, `reference_texts`, `summary`, `updated_at`, `verification_notes` |
| `companion-umar-reference-index` | The Companions | `content`, `reference_texts`, `verification_notes` |

### Two metadata-only cases

- `five-pillars-overview`: author, published timestamp, reading estimate and status differ; content, references and summary match on the compared snapshot keys.
- `quran-introduction`: author and reading estimate differ; content, references and summary match on the compared snapshot keys.

A difference does not prove which version is correct or whether the change was authorized. Both the current article and saved revision were left intact for editorial reconciliation.

## Historical source-link snapshots

Only five revision snapshots contain a `source_ids` array. All five arrays match the current source-link sets exactly (5/5). The other 30 revision rows have no `source_ids` key, so historical source-link parity cannot be evaluated for them. No missing historical source IDs were inferred.

## Source catalog quality

| Measure | Result |
|---|---:|
| Source catalog records | 56 |
| Null-URL records | 2 |
| Non-HTTP(S) URLs | 0 |
| Plain HTTP URLs | 0 |
| Distinct non-null URLs | 54 |
| Article-source link rows | 70 |
| Articles with at least one source link | 43/43 |

All 54 non-null URLs are HTTPS and distinct under case-insensitive URL comparison.

The two null-URL records are intentionally explicit placeholders:

1. **Introductory Hadith Sciences References** — citation says the specific work and edition must be added during article review; reliability note explicitly says no specific work, edition, author or locator has been identified.
2. **Recognized Tafsir and Seerah references** — citation says the specific work, author, volume/page or chapter must be added during article review; reliability note explicitly says the record is a placeholder and must not be treated as verified.

These placeholders were preserved. No URL or citation was invented.

## Editorial state

| Measure | Result |
|---|---:|
| Total articles | 43 |
| Named reviewers missing | 43 |
| Verification status `verified` | 0 |
| Published but not verified | 2 |

Publication status is not scholarly verification. No article was promoted, assigned a reviewer, or marked verified.

## Supabase security and change boundary

- All 20 public encyclopedia tables remain RLS-enabled (20/20), confirmed by the verbose table inventory.
- No database writes, revisions, source links, articles, source records, grants, policies, DDL or RLS settings were changed.
- The historical Qur'an-import RLS restriction remains untouched.
- Authenticated reader/CMS regression remains SSO-blocked; no bypass was attempted.

## Vercel production at 10:53 Africa/Lagos

Direct deployment lookup confirms:

- Deployment: `dpl_J7jN8WQKXMtXcF1HthLHWVXotKE6`
- State: `READY`
- Target: `production`
- Exact Git SHA: `8fcb356ce139f610592c046a0c743dd03810723d`

The deployment's alias list independently contains all three official aliases:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Runtime error aggregation for the last 24 hours returned no clusters. Production error/fatal runtime logs for the latest 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Next actions

1. Recover genuine original history or obtain authorized editorial reconstructions for the 15 articles without revision records; do not fabricate historical snapshots.
2. Have an authorized editor reconcile the ten content/reference/summary differences and two metadata-only differences, preserving both versions.
3. Determine whether historical source-link snapshots can be recovered for the 30 revisions without `source_ids`.
4. Replace the two placeholder source records only after exact works, editions and locators are identified and checked.
5. Assign qualified reviewers and keep all drafts unverified until review is documented.
6. Continue Qur'an, Hadith, Prophet, Seerah and Companion provenance/licensing work without incompatible imports.
7. Complete authenticated reader/CMS regression only when approved SSO access is available.
