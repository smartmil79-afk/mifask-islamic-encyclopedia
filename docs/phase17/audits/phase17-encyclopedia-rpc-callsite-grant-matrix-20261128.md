# Phase 17 — Encyclopedia RPC call-site and grant reconciliation

**Audit date:** 2026-11-28 18:40 Africa/Lagos  
**Repository revision scanned:** `005792dceeb7fb5c141ed88da89d0be0ab76adc4` (`main`)  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Database status:** `ACTIVE_HEALTHY`

## Scope and method

- Re-read GitHub `main` and `docs/PHASE17_STATUS.md` before this audit.
- Enumerated the repository Git tree at the exact main SHA. Scanned all 55 application/component/library TypeScript or TSX source files for direct `.rpc(` call sites; the two remaining TypeScript files in the tree were build/config declarations (`next-env.d.ts`, `next.config.ts`).
- Inspected Supabase table columns before querying `ie_analytics_daily`, including its exact columns: `day date`, `event_type text`, `article_slug text`, `event_count bigint`.
- Reconciled repository call sites against the live PostgreSQL function identity arguments, `prosecdef`, volatility, `proconfig`, `PUBLIC` ACL, and `has_function_privilege` results for `anon`, `authenticated`, and `service_role`.
- Fetched this committed SQL file back from GitHub and executed that exact content against Supabase. It performs SELECTs only.

## Direct application RPC call-site map

| RPC function | Repository call site(s) | Live function type | Live role access |
|---|---|---|---|
| `ie_bootstrap_first_admin()` | `app/admin/page.tsx:44` | SECURITY DEFINER, volatile | anon=false; authenticated=true; PUBLIC=false |
| `ie_record_analytics(event_kind, article_slug)` | `components/ArticleActions.tsx:7`; `app/search/page.tsx:59`; `components/SearchBox.tsx:8` | SECURITY DEFINER, volatile | anon=true; authenticated=true; PUBLIC=false |
| `ie_search_published_articles(search_query, result_limit)` | `app/assistant/page.tsx:16`; `app/explore/page.tsx:19`; `app/search/page.tsx:42` | SECURITY INVOKER, STABLE | anon=true; authenticated=true; PUBLIC=true |
| `ie_search_quran(p_query, p_limit)` | `app/quran/page.tsx:43` | SECURITY INVOKER, STABLE | anon=true; authenticated=true; PUBLIC=true |

This is the direct `.rpc(` call-site inventory in the scanned repository revision. It does not prove that other functions are unused: other applications, external clients, Edge Functions, SQL triggers, and event triggers may invoke them.

## Live SECURITY DEFINER inventory

The exact committed SQL returned:

| Measure | Direct Supabase result |
|---|---:|
| Public-schema SECURITY DEFINER functions | 33 |
| Executable by `anon` | 30 |
| Executable by `authenticated` | 31 |
| Executable by the PostgreSQL `PUBLIC` role | 29 |
| Executable by `service_role` | 33 |
| With explicit function-level `search_path` | 33 |

**Important distinction:** `PUBLIC` is a PostgreSQL grant role; `anon` is a separate Supabase database role. The two direct application SECURITY DEFINER functions are not equivalent:

- `ie_bootstrap_first_admin()` is not executable by `anon` or `PUBLIC`; it is executable by authenticated users. Its live body checks `auth.uid()`, an exact initial-admin email allowlist, an advisory transaction lock, and that `ie_admins` is empty before inserting the first administrator.
- `ie_record_analytics(text,text)` is executable by `anon` and `authenticated` through explicit role grants, but not by the PostgreSQL `PUBLIC` role. Its live body accepts only `article_view` and `search`; an article-view event must reference a currently published article, while search events normalize the slug to an empty string. It upserts aggregate daily counters in `ie_analytics_daily`.

The two search RPCs used by the encyclopedia are **SECURITY INVOKER**, not SECURITY DEFINER. Their live definitions are STABLE SQL functions, constrain results to published articles or canonical Qur'an verses, and clamp result limits to 1–100.

## Analytics rollup observation

The inspected `ie_analytics_daily` table returned zero aggregate rows at the audit time. This means there was no stored daily analytics rollup to inspect and no observed counter inflation in this snapshot. It does not prove that no requests were made or that the endpoint has never been abused.

The analytics function has no in-function rate limiter. Because the browser invokes it without awaiting the result, the empty table should be investigated with normal request/log evidence before concluding whether this reflects low traffic, failed client requests, or another operational condition. No write test was performed.

## Safe conclusions and next actions

1. Do not revoke grants based solely on this repository scan. The 31 other SECURITY DEFINER functions may be used by the wider MIFASK application, triggers, Edge Functions, or other clients.
2. Preserve the current authenticated-only, allowlisted first-admin bootstrap behavior; do not broaden it.
3. For `ie_record_analytics`, consider a separate, privacy-conscious rate/abuse-control design and observable failure handling. Do not add IP/user identifiers or retain new personal data without a reviewed privacy design.
4. Map the wider MIFASK client/Edge Function/trigger call graph before preparing any grant changes.
5. Keep both search RPCs invoker-based unless a separately reviewed requirement justifies otherwise.
6. Retain existing RLS and function grants until the application has role-specific regression coverage.

## Change boundary

- No Supabase rows, schemas, functions, grants, policies, RLS settings, or migration history were changed.
- No credentials or billing settings were accessed or changed.
- No RPC was invoked with test data; all database checks were read-only.
- The historical Qur'an-import RLS issue remains unchanged.
- Authenticated reader/CMS tests remain SSO-blocked; no bypass was attempted.

**SQL evidence:** [phase17-encyclopedia-rpc-callsite-grant-matrix-20261128.sql](./phase17-encyclopedia-rpc-callsite-grant-matrix-20261128.sql)
