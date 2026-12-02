# Phase 17 — SECURITY DEFINER search-path hardening and content regression

**Run:** 2 December 2026, 19:54 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub pre-run main:** `549603801919f12c30f6584f65c31e359b5875c6`  
**Migration:** `20261202185757_phase17_harden_security_definer_temp_search_path_order`

## Executive result

Applied a narrowly scoped function-configuration hardening migration to all **30** public SECURITY DEFINER functions whose prior function-level setting was exactly `search_path=public`. Each now uses `search_path=pg_catalog, public, pg_temp`.

The change keeps `public` available for the application's existing unqualified table/function/type references, explicitly puts `pg_catalog` first, and explicitly places `pg_temp` last so temporary objects do not take PostgreSQL's implicit first position for relation/type lookup.

The live database confirms that neither `anon` nor `authenticated` has CREATE privilege on schema `public`. The 30 affected function definitions and EXECUTE grants were not changed; only function-level search-path configuration changed.

## Schema-first evidence and safety boundary

- Inspected all 20 public `ie_*` tables and their columns, keys and RLS flags before this run's DDL.
- Inspected the 33 public SECURITY DEFINER functions, identity arguments, return kinds, function-level configuration and role EXECUTE privileges.
- The 30 functions selected for this migration had the exact `search_path=public` setting.
- The two existing empty-search-path functions (`ie_bootstrap_first_admin`, `ie_record_analytics`) were excluded.
- The event-trigger function `rls_auto_enable` with `search_path=pg_catalog` was excluded.
- The reviewed 30 functions contained no explicit CREATE TEMP/TEMP TABLE statement or explicit `pg_temp` reference.
- `anon` and `authenticated` both have `CREATE=false` on `public`.
- No function body, EXECUTE grant, table grant, RLS flag, RLS policy, table definition, row, Auth setting or billing setting was changed by this migration.

## Migration applied

The migration uses a guarded catalog loop and aborts unless exactly 30 public SECURITY DEFINER functions still match the reviewed precondition. It resolves each exact function identity from `pg_proc` and alters only its function-level search_path.

Live Supabase migration history confirms:

- Version: `20261202185757`
- Name: `phase17_harden_security_definer_temp_search_path_order`

## Direct post-migration verification

| Check | Result |
|---|---:|
| Public SECURITY DEFINER functions | 33 |
| Functions with `pg_catalog, public, pg_temp` | 30 |
| Functions still using `search_path=public` | 0 |
| Functions with empty search_path | 2 |
| Functions with `search_path=pg_catalog` | 1 |
| Anon EXECUTE grants (effective) | 30 |
| Authenticated EXECUTE grants (effective) | 31 |
| Anon CREATE on public | false |
| Authenticated CREATE on public | false |
| IE tables | 20 |
| IE tables with RLS enabled | 20 |
| IE tables with RLS disabled | 0 |

The effective EXECUTE counts are unchanged by this migration. This is **search-path hardening**, not a claim that the broader SECURITY DEFINER EXECUTE findings have been resolved.

## Content and provenance regression

| Dataset | Current count / gaps |
|---|---:|
| Qur'an verses | 6,236 |
| Qur'an Arabic gaps | 0 |
| Qur'an English nested-text gaps | 0 |
| Qur'an transliteration gaps | 6,236 |
| Malik Hadith | 1,858 |
| Malik Arabic gaps | 29 |
| Malik English gaps | 40 |
| Malik narrator gaps | 1,858 |
| Riyad Hadith | 1,896 |
| Riyad Arabic/English gaps | 0 / 0 |
| Riyad narrator gaps | 11 |
| Prophets | 25 |
| Seerah events | 9 |
| Companion articles | 25 |
| Total articles | 43 |
| Article-source links | 70 |
| Sources | 56 |
| Source imports | 18 |
| Source imports without historical content hash | 18 |
| Article revisions | 35 |

Qur'an English coverage was checked with the actual JSON shape `translations->'en'->>'text'`. Hadith English is a string and was checked with `translations->>'en'`.

Article status: 41 review and 2 published; all 43 remain `unverified`, with zero verified. Category counts include 25 Companion, 3 Prophet and 2 Seerah articles.

Source catalogue checks: 2 URL-less placeholders retained, 0 duplicate populated URLs, 0 missing notes, 0 missing reliability notes, 0 orphan article-source relationships and 0 duplicate article/source pairs.

Revision integrity: 35 snapshots contain article fields; 5 include `source_ids`; 0 contain a full `source_links` snapshot. The only non-internal revision-related trigger found is `ie_articles_verification_guard` on `ie_articles`; no trigger was found on `ie_article_sources` or `ie_article_revisions`. This remains an outstanding revision-lineage design gap; no historical snapshot was fabricated.

## Security Advisor and residual findings

Fresh Security Advisor observation at approximately 18:58 UTC:

- 30 anonymous-executable SECURITY DEFINER findings.
- 31 authenticated-executable SECURITY DEFINER findings.
- 1 informational RLS-enabled/no-policy finding for `ie_reminder_delivery_logs` (service-role-only design).
- 1 leaked-password-protection warning.

The search-path change does not remove EXECUTE grants. Several exposed functions are intentional application RPCs, and some admin functions have internal role guards; grants must be reviewed against exact app callers before any revocation. The authenticated reader/CMS workflow remains SSO-blocked. No bypass was attempted.

## SQL/log handling

All 11 final read-only audit statements were executed individually and passed.

The bounded PostgreSQL error-log query for 18:54–19:03 UTC also recorded six failed exploratory **read-only** queries during schema discovery (SQLSTATEs 42803, 42703, 3D000 and 42P01). They concerned nested aggregates, guessed column names, an incorrectly formed privilege-check argument and a missing query alias. Each was corrected; none was a write. A migration-name-specific bounded log filter returned no rows. Migration history and the direct post-migration catalog verification confirm the migration is applied.

## Production verification at start of run

Main production hostname resolved to deployment `dpl_Hu4pjGenug9JLMNupNWEe2GyrJHe`:

- State: READY.
- Target: production.
- Exact Git SHA: `549603801919f12c30f6584f65c31e359b5875c6`.
- Alias error: null.
- All three official aliases independently listed: main app, team alias and main-branch alias.
- 24-hour runtime error aggregation: no clusters.
- Deployment-scoped 30-minute production error/fatal logs: no entries.

These are bounded observations. The next status-only commit's deployment must be checked by exact SHA; do not infer READY or alias ownership.

## Change boundary

- Function-level search_path changed: 30.
- Function bodies changed: 0.
- EXECUTE grants changed: 0.
- Table grants changed: 0.
- RLS flags/policies changed: 0.
- Data rows changed: 0.
- Imports: 0.
- Table DDL/schema shape changed: 0.
- Auth/billing changes: 0.
- Historical Qur'an-import RLS restriction: untouched.

## Next priorities

1. Continue SECURITY DEFINER review with function-by-function app-caller mapping; separate intentionally public RPCs, authenticated RPCs, trigger/event-trigger functions and internal helpers before any EXECUTE grant change.
2. Preserve the one-time encyclopedia bootstrap and public aggregate analytics behavior unless a tested replacement is ready.
3. Add a source-aware revision mechanism that snapshots old/new source relationship IDs and citation details atomically; preserve all existing revisions.
4. Continue QuranEnc original-file recovery and transliteration rights, Hadith edition/translation rights, and the six missing Seerah import relationships.
5. Keep authenticated reader/CMS tests behind approved SSO; keep the historical Qur'an-import RLS restriction unchanged.
