# Phase 17 — Public IE content-table privilege minimization

**Execution:** 2 December 2026, 17:31 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub pre-run main:** `e5652df8989639b762f8cd3db4fd6f7c3b94eafb`  
**Applied migration:** `20261202163309` / `phase17_minimize_public_ie_content_table_grants`

## Scope and rationale

Schema, ACLs, RLS flags, and policies were inspected before the change. Four IE tables had direct `arwdDxtm` privileges granted to both `anon` and `authenticated`, while the existing RLS policies allowed substantially narrower operations.

The migration minimizes table-level grants without changing any RLS policy:

| Table | Anonymous after | Authenticated after | Reason |
|---|---|---|---|
| `ie_article_sources` | SELECT only | Existing grants retained | Public policy only permits reading links attached to published articles; authenticated admin/editor/reviewer policy retains source-link management |
| `ie_sources` | SELECT only | Existing grants retained | Public policy only permits reading sources attached to published articles; authenticated admin/editor/reviewer policy retains source management |
| `ie_source_imports` | No table privileges | Existing grants retained | Existing RLS policy is administrator-only and applies to authenticated users |
| `ie_hadith_books` | SELECT only | SELECT only | Existing policy permits public reads; there is no INSERT/UPDATE/DELETE policy |

`service_role` and postgres privileges were not changed. No authenticated editor workflow grants were removed from `ie_sources`, `ie_article_sources`, or `ie_source_imports`.

## Migration result

Supabase `apply_migration` returned success. The migration history lists:

- Version: `20261202163309`
- Name: `phase17_minimize_public_ie_content_table_grants`

## Direct post-migration verification

Ten read-only SQL audit statements were executed individually against live Supabase; all ten returned successfully.

| Verification | Result |
|---|---:|
| Public IE tables with RLS | 20/20 |
| RLS-disabled IE tables | 0 |
| Anonymous article-source privileges | SELECT only |
| Anonymous source-catalogue privileges | SELECT only |
| Anonymous source-import privileges | None |
| Anonymous Hadith-book privileges | SELECT only |
| Authenticated Hadith-book privileges | SELECT only |
| Authenticated source/editor grants | Preserved |
| service_role SELECT/INSERT/UPDATE/DELETE | Preserved on all four tables |
| Existing policies changed | 0 |

Post-write data integrity remained unchanged:

- Sources: 56.
- Article-source links: 70; orphan links: 0; duplicate pairs: 0.
- Source imports: 18.
- Hadith books: 0.
- Articles: 43.
- Article revisions: 35; five snapshots contain `source_ids`; none contains `source_links`; duplicate article/revision keys: 0.

## Content coverage snapshot

- Qur'an: 6,236 verses; Arabic gaps 0; nested English text gaps 0; edition/version/publisher/source URL gaps 0; transliteration gaps 6,236.
- Malik: 1,858; Arabic gaps 29; English gaps 40; narrator gaps 1,858; book/chapter/title gaps 1,857 each.
- Riyad: 1,896; Arabic/English gaps 0; narrator gaps 11; book-number gaps 1,896; chapter-number/title gaps 0.
- Prophets: 25; Seerah: 9; Names of Allah: 99; Duas: 40; Adhkar: 34.
- Source-import rows without content hashes: 18. Original source artifacts remain unavailable; no hashes were fabricated.

## Logs and limitations

The post-write PostgreSQL unified-log query for 16:33:10–16:35:10 UTC returned no rows. This is a bounded sample, not a general zero-error guarantee.

An earlier exploratory query at 16:32:05 UTC failed because it incorrectly treated `source_ids` as a column on `ie_article_revisions`. The inspected schema shows the actual column is `snapshot`; the corrected audit uses `snapshot ? 'source_ids'`. No write occurred from that failed query.

The Security Advisor at 16:33:35 UTC still reported 30 anonymous and 31 authenticated SECURITY DEFINER findings, one INFO finding for `ie_reminder_delivery_logs` (RLS enabled, no policies), and one leaked-password-protection warning. This table-grant migration does not resolve those function/Auth findings. The historical Qur'an-import RLS issue remains untouched.

Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted. No scripture, Hadith, source relationships, article revisions, Auth settings, function definitions, billing settings, or deployment aliases were changed.

## Next priorities

1. Continue per-function SECURITY DEFINER review; prioritize exposed account, wallet, payment, and administrative RPCs, but do not revoke grants without reviewing their full guards and callers.
2. Keep the public content-table grants aligned with the existing RLS policies.
3. Continue Hadith edition/rights and metadata reconciliation.
4. Continue Qur'an transliteration licensing and original-source recovery.
5. Preserve historical article revisions; design source-link snapshots before future editorial writes.
6. Continue Prophet, Seerah, and Companion provenance work.
