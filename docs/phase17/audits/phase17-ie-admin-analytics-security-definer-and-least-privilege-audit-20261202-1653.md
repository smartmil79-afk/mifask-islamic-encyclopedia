# Phase 17 — IE admin and analytics SECURITY DEFINER / least-privilege audit

**Observed:** 2 December 2026, 16:53 Africa/Lagos (15:53 UTC)  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub repository:** `smartmil79-afk/mifask-islamic-encyclopedia`

## Executive result

A schema-first audit found unnecessary direct table privileges on two RLS-protected tables. The app's inspected access paths require only SELECT on those tables; writes are performed through two narrowly scoped, postgres-owned SECURITY DEFINER functions. A new migration removed direct table privileges from `anon` and direct DML privileges from `authenticated`, while preserving authenticated SELECT, service_role access, both RPC execute grants, all RLS policies and all 20 IE-table RLS settings.

This is security hardening. It does **not** resolve the project's broader SECURITY DEFINER advisor findings, and the public analytics RPC retains an abuse/rate-limit consideration.

## 1. Schema and source-code inspection before change

Live schema inspection confirmed:

- `ie_admins`: owner `postgres`; primary key `user_id`; RLS enabled; one active `admin` row.
- `ie_analytics_daily`: owner `postgres`; RLS enabled; columns `day`, `event_type`, `article_slug`, `event_count`.
- Both target tables had no INSERT, UPDATE, DELETE or ALL RLS policies.
- `anon` and `authenticated` do not have BYPASSRLS; `service_role` and table owner `postgres` do.
- The admin registry policy is authenticated SELECT of the caller's own `ie_admins` row.
- The analytics policy is authenticated SELECT only when the caller is an active IE admin.
- Analytics constraints restrict event_type to `article_view` or `search`, require nonnegative counts, and use primary key `(day,event_type,article_slug)`.
- No triggers exist on either target table.

Current app source was inspected:

- `app/admin/page.tsx` reads `ie_admins` with SELECT. If no row is found for the specifically allowlisted setup account, it calls `ie_bootstrap_first_admin`; it does not directly INSERT/UPDATE/DELETE `ie_admins`.
- The same page reads `ie_analytics_daily` with SELECT for the analytics tab.
- `app/search/page.tsx` calls `ie_record_analytics` with `event_kind='search'` on search submission.
- The inspected article route did not contain a direct analytics RPC call. No authenticated browser/CMS test was attempted because SSO remains blocked.

## 2. Function assessment

### `public.ie_bootstrap_first_admin()`

Live catalog:

- SECURITY DEFINER, owner `postgres`.
- `search_path=""`; references are schema-qualified.
- EXECUTE: authenticated and service_role; not anon; no PUBLIC grant.
- Function requires `auth.uid()`, checks a fixed email allowlist, obtains an advisory transaction lock, and refuses to insert if any admin row already exists.
- Current table state: exactly one active admin with role `admin`.

The authenticated EXECUTE grant remains because the first-admin UI flow uses this RPC when the admin registry is empty. With an admin row already present, the function's own guard rejects another bootstrap. Revoking its RPC grant would remove the documented bootstrap path without being necessary to fix direct table grants.

### `public.ie_record_analytics(text,text)`

Live catalog:

- SECURITY DEFINER, owner `postgres`.
- `search_path=""`; table references are schema-qualified.
- EXECUTE: anon, authenticated and service_role; no PUBLIC grant.
- Accepts only `article_view` and `search`.
- For `article_view`, requires a matching published article slug.
- For `search`, normalizes `article_slug` to the empty string.
- Writes only aggregate daily counters; it does not store a user identifier.
- `ie_analytics_daily` had zero rows at this audit.

This public RPC is used by the search UI. Because it has no server-side rate limit or request deduplication, untrusted clients could inflate aggregate search counters. The current design limits the write surface to aggregate counts, but metric integrity is not guaranteed. A future rate-limited server/Edge path or equivalent abuse control should be considered. No test RPC call was made because it would mutate analytics.

## 3. Pre-change privilege finding

Before the migration, effective table privileges were broader than the app paths required:

| Table | Role | Before |
|---|---|---|
| `ie_admins` | anon | SELECT/INSERT/UPDATE/DELETE and other table privileges |
| `ie_admins` | authenticated | SELECT/INSERT/UPDATE/DELETE and other table privileges |
| `ie_analytics_daily` | anon | none |
| `ie_analytics_daily` | authenticated | SELECT/INSERT/UPDATE/DELETE and other table privileges |

The RLS policies had no DML policies, so anon/authenticated direct writes were already blocked by RLS. Nevertheless, broad table ACLs were unnecessary and could become dangerous if a future policy were added inadvertently.

## 4. Migration applied

Repository migration:

`supabase/migrations/20261202155827_phase17_least_privilege_ie_admin_analytics_table_grants.sql`

Supabase migration history:

- Version: `20261202155827`
- Name: `phase17_least_privilege_ie_admin_analytics_table_grants_20261202_1653`
- Apply result: success.

The file was first committed with a provisional timestamped path, then renamed in Git using a tree-preserving rename so its filename matches the actual version recorded by Supabase. The blob/content was preserved.

Changes:

- `ie_admins`: REVOKE ALL from anon and authenticated; GRANT SELECT to authenticated.
- `ie_analytics_daily`: REVOKE ALL from anon and authenticated; GRANT SELECT to authenticated.
- service_role and postgres privileges were not changed.
- Function EXECUTE ACLs were not changed.
- No policies, RLS flags, table definitions, data, Auth settings or billing settings were changed.

## 5. Direct post-migration verification

| Validation | Result |
|---|---|
| Public IE tables with RLS | 20/20 |
| RLS-disabled IE tables | 0 |
| anon privileges on `ie_admins` | none |
| authenticated privileges on `ie_admins` | SELECT only |
| anon privileges on `ie_analytics_daily` | none |
| authenticated privileges on `ie_analytics_daily` | SELECT only |
| service_role table access | retained |
| Bootstrap RPC EXECUTE | authenticated retained; anon denied |
| Analytics RPC EXECUTE | anon/authenticated retained |
| Active IE admin rows | 1 |
| Analytics rows / total events | 0 / 0 |
| Target-table RLS policies changed | 0 |
| Target-table triggers | 0 |

The migration appears in live Supabase migration history. Post-write PostgreSQL log query for 15:53–15:56 UTC returned no rows. This is a bounded log observation, not a general guarantee of zero database errors.

## 6. Security advisor context

The latest project Security Advisor observation at 15:54:10 UTC still reported 30 anonymous-executable and 31 authenticated-executable SECURITY DEFINER findings across the project, plus the leaked-password-protection warning and the informational RLS-enabled/no-policy finding on `ie_reminder_delivery_logs`.

This migration addresses direct table ACL excess on two IE tables only. It does not claim those advisor findings are cleared. In particular:

- `ie_record_analytics` remains callable by anon/authenticated for the public search counter.
- `ie_bootstrap_first_admin` remains callable by authenticated for the one-time allowlisted bootstrap flow.
- The historical Qur'an-import RLS restriction remains untouched.

## 7. Production and deployment

At the start of this run, production deployment `dpl_6wviY6HiayREJsh1u9pjkytRNvVS` was READY on exact Git SHA `82f59545df8628da934b18391bb4d78dbb8a8209`, with all three official aliases listed and no alias error.

The migration commit `968165287c6eead741e5119cbffd5ee3bb7ff934` triggered Git-integrated Vercel deployment `dpl_HDM5bRcqAgGWoYgHrEPao6F18QQa`, observed BUILDING. No manual deployment or alias promotion was performed.

Correct-project 24-hour runtime-error aggregation returned no clusters; deployment-scoped 30-minute production error/fatal logs returned no entries. These are bounded observations.

## 8. Change boundary

- Table ACL changes: least-privilege revocations only.
- Data changes: 0.
- Imports: 0.
- DDL/table structure changes: 0.
- RLS/policy changes: 0.
- Function definitions or EXECUTE ACL changes: 0.
- Auth/billing changes: 0.
- SSO bypass: none.
- Historical Qur'an-import RLS weakening: none.
- Manual deployment, promotion, alias reassignment or quota workaround: none.

## Next actions

1. Add rate limiting or another abuse control around the public aggregate analytics RPC before relying on its counts for decisions.
2. Continue function-by-function SECURITY DEFINER review; avoid broad revocations that could break intended workflows.
3. Keep the one-time first-admin bootstrap guard and its documented UI path intact.
4. Continue Qur'an, Hadith, Prophet, Seerah and Companion source/licensing/editorial work.
5. Keep authenticated reader/CMS regression behind approved SSO.
