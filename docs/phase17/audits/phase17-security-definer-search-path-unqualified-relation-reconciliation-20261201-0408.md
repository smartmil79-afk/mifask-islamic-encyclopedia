# Phase 17 — SECURITY DEFINER search-path and unqualified relation reconciliation

**Executed:** 2026-12-01 04:08 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Branch:** `main`  
**Pre-run main:** `afe591b347a03d25527255ba72722b617b5e92cf`  
**SQL commit (initial):** `4bbc0d3dbc17c545bfb6346fd83f738c8b6de030`  
**SQL correction commit:** `defa97c08f24039f2a8cb94ced73c4fb3a99bdf8`  
**Final SQL blob:** `61a51fdbf91fc66b43ff527fb002ab6915b7b8ac`

## Executive findings

- Live Supabase catalog query: 33 public SECURITY DEFINER functions.
- EXECUTE ACLs: 30 executable by `anon`; 31 executable by `authenticated`.
- Function search-path configuration: 30 `search_path=public`, two empty search paths, one `search_path=pg_catalog`.
- `ie_record_analytics` currently has an empty search path, consistent with the applied migration `20261127082600_harden_ie_record_analytics_search_path`.
- `anon` and `authenticated` both have database TEMP and public-schema USAGE, but neither has CREATE on `public`.
- A lexical scan matched public relation names in FROM/JOIN/UPDATE/INTO positions in all 30 functions configured with `search_path=public`. The scan is a screening heuristic, not a SQL parser or proof of exploitability.
- No temporary objects were created and no exploit or authenticated RPC test was attempted.
- All 20 public encyclopedia tables have RLS enabled. `ie_reminder_delivery_logs` remains RLS-enabled with no policies.

## Applied migration reconciliation

The live migration history lists these relevant migrations:

| Version | Migration | Scope and current evidence |
|---|---|---|
| `20261126182351` | `harden_ie_admin_rls_roles_and_auth_uid_initplan` | Tightens existing encyclopedia admin/revision policy role checks and wraps `auth.uid()` in scalar SELECTs. |
| `20261126191824` | `harden_shared_mifask_function_search_paths` | Sets empty search paths on `ads_guard`, `category_counts` and `fuzzy_ads`; these are not the 30 SECURITY DEFINER functions identified below. |
| `20261127082600` | `harden_ie_record_analytics_search_path` | Sets an empty search path on `ie_record_analytics`; the live function config currently reports `search_path=""`. |

The two latter migration files were fetched from GitHub main and their contents inspected. The live migration list confirms all three versions are present. No migration was applied during this audit.

## Function configuration and ACLs

| Measure | Live result |
|---|---:|
| SECURITY DEFINER functions | 33 |
| EXECUTE by anon | 30 |
| EXECUTE by authenticated | 31 |
| `search_path=public` | 30 |
| Empty search path | 2 |
| `search_path=pg_catalog` | 1 |

The two `search_path=public` functions not executable by either API role are `fund_wallet` and `log_admin`. The other 28 have EXECUTE for both API roles. ACLs alone do not prove PostgREST RPC invocability: the inventory includes trigger-oriented functions, and return type/trigger context must be considered separately.

`ie_bootstrap_first_admin` has an empty search path and is authenticated-only. `ie_record_analytics` has an empty search path and is executable by both API roles. `rls_auto_enable` has `search_path=pg_catalog` and is trigger/event-trigger oriented.

## Unqualified relation candidate scan

The final lexical scan found one or more public relation-name candidates for each of the 30 functions using `search_path=public`. Examples include:

- Wallet/financial operations: `admin_adjust_wallet`, `buy_promo`, `claim_daily_tokens`, `close_order`, `pay_for_ad`, `request_withdrawal`, `settle_withdrawal`.
- Administrative/profile operations: `admin_delete_user`, `admin_get_user`, `admin_list_users`, `admin_rename_user`, `admin_set_suspended`, `set_admin`, `update_my_profile`.
- Messaging/complaint operations: `admin_message_user`, `mark_read`, `send_message`, `start_conversation`, `submit_complaint`, `respond_complaint`.
- Helpers/trigger/analytics operations: `handle_new_user`, `increment_views`, `is_admin`, `is_super_admin`, `list_admins`, `unread_count`, `review_manual_payment`, `submit_manual_payment`, plus service-only `fund_wallet` and `log_admin`.

The SQL expression searches function source text for relation-introducing keywords and joins candidate identifiers to actual public relations. It can produce false positives from comments, string literals or dynamic SQL and is not a complete parser. It does not test runtime name resolution. The exact candidate names and signatures are preserved in the committed SQL query output and can be reproduced.

## Temporary-schema privilege and risk boundary

| Privilege | anon | authenticated |
|---|---|---|
| Database TEMP | Yes | Yes |
| CREATE in public | No | No |
| USAGE on public | Yes | Yes |

PostgreSQL documents that the temporary schema is searched first for relation/type names when it exists and is not explicitly placed in the search path. With unqualified relation references, the combination of API-role TEMP privilege and `search_path=public` warrants hardening review. Public-schema CREATE being denied reduces ordinary object-injection risk but does not by itself remove temporary-schema precedence.

References:
- https://www.postgresql.org/docs/current/runtime-config-client.html#GUC-SEARCH-PATH
- https://www.postgresql.org/docs/current/ddl-schemas.html#DDL-SCHEMAS-PATH

This is a potential search-path hardening risk, not a confirmed exploit or compromise. Reachability through pooled PostgREST/RPC execution remains unverified. No temp object was created, no function was invoked for exploit testing, and no user/session data was accessed.

## Safe remediation design — not applied

1. Review each function body and all static/dynamic SQL references.
2. Schema-qualify relation, function, operator and type references where required.
3. Use an empty function search path only after all dependencies are qualified, or explicitly put `pg_temp` last after trusted schemas where a non-empty path is necessary.
4. Preserve function signatures, volatility, defaults, ownership and existing ACLs unless separately reviewed.
5. Regression-test every affected function using approved service/test identities and a controlled staging environment before production changes.
6. Treat trigger/event-trigger functions separately from ordinary RPC endpoints.
7. Do not revoke EXECUTE privileges blindly: confirm application call sites and authorization checks first.

Authenticated reader/CMS tests remain SSO-blocked. No SSO bypass was attempted.

## Current Supabase advisors and RLS

Latest advisor observation during this run:

- Security: 30 anonymous-executable SECURITY DEFINER warnings; 31 authenticated-executable warnings; one RLS-enabled/no-policy informational finding for `ie_reminder_delivery_logs`; leaked-password protection remains disabled.
- Performance: 26 unindexed foreign keys, 18 auth RLS initialization-plan warnings, nine unused-index notices and 18 multiple-permissive-policy findings.
- Health advisor: zero lints.
- Direct RLS query: 20 `ie_*` tables, 20 enabled, zero disabled, one RLS-enabled/no-policy table.

These are findings for review, not blanket instructions to change policies or indexes. No security setting was weakened.

## GitHub, Vercel and production

- Main before this run: `afe591b347a03d25527255ba72722b617b5e92cf`.
- The current production deployment at run start was `dpl_3Ap2AfLPxQfttqJRGJQDA9US8gGX`, directly verified `READY`, target `production`, exact Git SHA `afe591b347a03d25527255ba72722b617b5e92cf`, no alias error.
- Independent lookups of the main application, team alias and main-branch alias all resolve to `dpl_3Ap2AfLPxQfttqJRGJQDA9US8gGX`.
- Runtime error aggregation over 24 hours returned no clusters; sampled production error/fatal logs over 30 minutes returned no entries. These are scoped observations only.

## Reproducibility and change boundary

The five-statement SQL file was committed, fetched back byte-for-byte, and all five statements were executed individually against Supabase. The first draft's lexical pattern was double-escaped and returned no candidates; the expression was corrected in commit `defa97c08f24039f2a8cb94ced73c4fb3a99bdf8`, fetched back, and re-executed successfully. The corrected scan matched 30 functions.

Supabase writes=0; DDL=0; functions changed=0; grants changed=0; RLS/policies changed=0; data/import/hash/revision changes=0; temporary objects created=0; credentials/billing/deployment aliases changed=0. No manual deployment, promotion, quota workaround or alias reassignment was used. The historical Qur'an-import RLS restriction remains untouched.

## Next actions

1. Prepare a function-by-function schema-qualification map for the 30 `search_path=public` functions.
2. Separate ordinary RPC endpoints from trigger/event-trigger functions and confirm application call sites.
3. Design a staging-only regression suite for temp-schema precedence without testing against production data.
4. Preserve all existing ACLs and RLS until a reviewed, tested migration is ready.
5. Continue Qur'an licensing, Hadith rights/metadata and Prophet/Seerah/Companion editorial audits.
