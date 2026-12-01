# Phase 17 — SECURITY DEFINER execution, authorization guards and search-path audit

**Executed:** 2026-12-01 02:37 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Branch:** `main`  
**Pre-audit main:** `74237da168465c0fc82bfa0094ab4fe48af6a107`  
**Audit SQL commit:** `b02a98aec1ca07f7369cf8dfa436e53c8a9ff300`  
**Audit SQL blob:** `2864724a8c235f3cb5f4142d7ab9dfb8e7c93cec`

## Executive findings

- 33 public-schema `SECURITY DEFINER` functions were inventoried and their definitions reviewed.
- Supabase's security advisor reports 30 functions executable by `anon` and 31 executable by `authenticated`.
- Two functions, `fund_wallet` and `log_admin`, are not executable by either `anon` or `authenticated`; their ACLs are limited to database owner/service role.
- All 33 functions have a function-level `search_path`: 30 use `public`, two use the empty path, and one uses `pg_catalog`.
- The `public` schema grants USAGE but not CREATE to `anon` or `authenticated`.
- Both `anon` and `authenticated` have database TEMP privilege.
- No database functions, grants, policies, RLS settings, tables or data were changed.

The advisor warnings are real privilege-surface findings, but the advisor does not determine whether function bodies enforce authorization. Static inspection found explicit identity, role, ownership or participant checks in the reviewed privileged operations. This is not a runtime penetration test and does not establish that every RPC path is safe.

## Function-level review

### Administrative and financial operations

The reviewed administrative operations include:

- `admin_adjust_wallet`, `admin_delete_user`, `admin_get_user`, `admin_list_users`
- `admin_message_user`, `admin_rename_user`, `admin_set_suspended`, `list_admins`, `set_admin`
- `respond_complaint`, `review_manual_payment`, `settle_withdrawal`

Their bodies call `is_admin()` or `is_super_admin()` before privileged actions. Read-only admin lookup functions return no rows when the caller is not an administrator. The helper functions derive identity from `auth.uid()`; unauthenticated callers resolve to false, and the implementation also applies its configured MFA assurance-level condition.

`review_manual_payment` and `settle_withdrawal` require super-administrator status and lock pending records before changing their state. `admin_adjust_wallet` and `set_admin` also require super-administrator status.

`fund_wallet` and `log_admin` are not executable by the API roles checked.

### Authenticated self-service operations

Static function-body inspection found caller-identity or ownership/participant checks in:

- `buy_promo`, `claim_daily_tokens`, `pay_for_ad`, `request_withdrawal`, `submit_manual_payment`
- `start_conversation`, `send_message`, `mark_read`, `unread_count`
- `close_order`, `submit_complaint`, `update_my_profile)

Examples include explicit non-null `auth.uid()` checks, ad ownership, wallet balance checks, conversation membership, buyer/seller checks, a 20-message-per-minute limit, a five-complaints-per-day limit, and pending-payment limits. These observations are static code findings; no unauthenticated RPC exploit test was attempted.

### Public/trigger-oriented functions requiring separate operational controls

- `ie_record_analytics` accepts only the allowlisted event types `article_view` and `search`; article views require a published article. The search counter is public and no per-client rate limit appears in the function body.
- `increment_views` is publicly executable and increments a public ad view counter for an existing ad other than the caller's own. No per-client rate limit appears in the function body. This is a potential analytics-integrity/abuse concern, not evidence of a privilege escalation.
- `handle_new_user` returns PostgreSQL type `trigger`.
- `rls_auto_enable` returns PostgreSQL type `event_trigger`.
- `ie_bootstrap_first_admin` is executable by authenticated users but checks a fixed allowlisted account identity and refuses to proceed when an administrator row already exists. The live `ie_admins` table contains one row, so the initial-bootstrap precondition is currently false.

Trigger/event-trigger functions were inspected as definitions; their RPC exposure was not runtime-tested.

## Search-path hardening finding

Function configuration counts:

| Function configuration | Count |
|---|---:|
| `search_path=public` | 30 |
| `search_path=""` | 2 |
| `search_path=pg_catalog` | 1 |
| Missing function-level search path | 0 |

Live privilege checks:

| Privilege | anon | authenticated |
|---|---:|---:|
| CREATE in `public` | No | No |
| USAGE on `public` | Yes | Yes |
| Database TEMP | Yes | Yes |

The PostgreSQL documentation explains that a session's temporary schema is searched first for relation and data-type names when it exists and is not explicitly placed in the search path. It also warns that unqualified names in a search path require careful trust boundaries. See:

- https://www.postgresql.org/docs/current/runtime-config-client.html#GUC-SEARCH-PATH
- https://www.postgresql.org/docs/current/ddl-schemas.html#DDL-SCHEMAS-PATH

Because 30 functions use `search_path=public` and many reference relations without schema qualification, the combination of API-role TEMP privilege and implicit temporary-schema precedence is a hardening concern to investigate. Public-schema CREATE is denied, which reduces ordinary schema-object injection risk, but it does not itself resolve the temporary-schema precedence question.

No temporary objects were created and no exploit was attempted. The exact reachability of this condition through the application's pooled REST/RPC execution path remains unverified.

Recommended controlled remediation design for a separate reviewed change: schema-qualify referenced relations/functions and use an empty function search path, or explicitly place `pg_temp` last after trusted schemas where compatible. This needs regression testing of every affected RPC and trigger. Do not mass-alter the functions without that review.

## RLS and repository governance

The live catalog audit returned 20 public `ie_*` tables; all 20 have RLS enabled. `ie_reminder_delivery_logs` has RLS enabled with zero policies, leaving it inaccessible through policy-governed client access unless separately authorized by a trusted server path.

GitHub branch metadata reports `main` protection disabled. This was recorded only; branch settings were not changed.

## Production status

At audit time, the current production deployment was:

- Deployment: `dpl_9FTatUf1GPfAm9nnRWpjVwqRFCAz`
- State: READY
- Target: production
- Git SHA: `74237da168465c0fc82bfa0094ab4fe48af6a107`
- Alias error: none
- All three official aliases were listed on that deployment.

The audit SQL commit `b02a98aec1ca07f7369cf8dfa436e53c8a9ff300` triggered Git-integrated deployment `dpl_5QhDJyGovkbnjKdicWAZPDrrN4xz`, which was BUILDING at the latest exact-SHA check. It has not been declared READY and has not been assigned production aliases.

Vercel monitoring returned no runtime error clusters in the selected 24-hour window and no production error/fatal log entries in the sampled 30-minute window. These are scoped observations, not proof of zero defects.

## Reproducibility and change boundary

The four-statement SQL file was fetched back from GitHub and all four statements executed individually against Supabase:

- Function ACL/search-path inventory.
- Definitions for all public SECURITY DEFINER functions.
- Database TEMP and schema privileges.
- RLS and policy counts for all public `ie_*` tables.

All four statements succeeded. Supabase writes=0; DDL=0; grants/policies/RLS changes=0; function changes=0; credential use=0; billing changes=0; deployment promotions/alias changes=0.

Authenticated reader/CMS testing remains SSO-blocked and was not bypassed. The historical Qur'an-import RLS restriction remains untouched.

## Next actions

1. Conduct a controlled security review of temporary-schema precedence for the 30 `search_path=public` SECURITY DEFINER functions.
2. Prepare a tested, schema-qualified/empty-search-path remediation plan before changing any function.
3. Review whether public analytics counters need abuse/rate limiting.
4. Decide whether API roles should retain EXECUTE on administrative RPCs after application call-site verification; do not revoke blindly.
5. Preserve the current RLS configuration and historical Qur'an-import restriction.
