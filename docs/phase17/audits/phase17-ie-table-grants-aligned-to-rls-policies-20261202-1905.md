# Phase 17 — IE table grants aligned with existing RLS policies

**Execution:** 2 December 2026, 19:05 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Applied migration:** `20261202180815_phase17_align_ie_table_grants_with_rls_policies`  
**Status:** Applied and directly verified

## Summary

A schema-first review found that all 20 public `ie_*` tables had RLS enabled, but many still granted `anon` and `authenticated` direct table privileges broader than their existing RLS policy commands. RLS was already denying operations without a matching policy; the broad ACLs were unnecessary latent privilege, not evidence of a successful anonymous write.

The migration aligns table grants with the existing policy command set and the inspected application call paths. It does not change RLS, policies, table definitions, data, service-role privileges, function definitions, function EXECUTE grants, Auth settings or billing.

## Schema and application call-path inspection

Before changing grants, the live schema, all 28 policies, table ACLs and application call sites were inspected.

- `app/admin/page.tsx`: authenticated CMS reads categories/articles/source links; writes articles, source links and article revisions. Existing authenticated CRUD on articles/categories/source links and SELECT+INSERT on revisions was preserved.
- `app/api/admin/quran-import/route.ts`: authenticated JWT client reads/writes the import registry, Surahs and verses. Authenticated CRUD on `ie_source_imports`, `ie_quran_surahs` and `ie_quran_verses` was preserved.
- `app/api/admin/hadith-import/route.ts`: authenticated JWT client writes the import registry, Hadith collections and Hadith records. Authenticated CRUD on those tables was preserved. The endpoint's existing rights-review fail-closed check remains unchanged.
- `app/api/reminders/subscribe/route.ts`: public Supabase client inserts a pending subscriber. Anonymous and authenticated INSERT were retained; the existing RLS check still requires consent, pending status, a consent timestamp and a valid E.164 number.
- `app/api/reminders/send/route.ts`: the scheduled worker uses the service-role client for subscriber reads/updates and delivery-log reads/inserts. Service-role access was preserved.
- Public content pages read the relevant IE content tables; SELECT grants were retained where an anon SELECT policy exists.

No application call site inspected required anonymous UPDATE/DELETE/TRUNCATE, authenticated TRUNCATE/REFERENCES/TRIGGER, or direct API-role access to delivery logs.

## Migration behavior

The migration first revokes direct table privileges from `anon` and `authenticated` on the 20 IE tables, then restores only the operations represented by the existing policies:

- Public content tables: anon SELECT only, subject to their existing RLS filters.
- Public reminder signup: anon/authenticated INSERT only.
- Admin/editor content tables: authenticated CRUD, still gated by the existing admin/editor/reviewer RLS policies.
- Article revisions: authenticated SELECT and INSERT only.
- Admin and analytics tables: authenticated SELECT only; their existing SECURITY DEFINER write paths are unchanged.
- Reminder delivery logs: no anon/authenticated table privileges; the service-role worker retains access.
- Source-import registry: authenticated CRUD under its existing admin-only RLS policy; anon has no direct privileges.

The migration does not revoke or alter service-role grants.

## Direct post-migration verification

Eight read-only SQL checks are committed in the companion `.sql` audit file and were executed against live Supabase.

| Check | Result |
|---|---:|
| Exact anon/authenticated grant matrix | 20/20 tables matched |
| RLS-enabled IE tables | 20/20 |
| RLS-disabled IE tables | 0 |
| Existing IE RLS policies | 28 |
| service_role retains full table privileges | 20/20 |
| PUBLIC table ACL entries | 0 |
| anon write-privilege rows outside signup | 0 |
| Reminder signup and delivery-log role checks | Passed |

The post-migration matrix includes the non-RLS privileges `TRUNCATE`, `REFERENCES`, `TRIGGER` and PostgreSQL `MAINTAIN`; none remains for anon/authenticated beyond the explicitly restored SELECT/INSERT/CRUD policy operations.

### Content/provenance row counts observed after migration

| Dataset | Rows |
|---|---:|
| Articles | 43 |
| Article-source links | 70 |
| Article revisions | 35 |
| Sources | 56 |
| Source imports | 18 |
| Hadith books | 0 |
| Malik Hadith | 1,858 |
| Riyad Hadith | 1,896 |
| Qur'an verses | 6,236 |
| Prophets | 25 |
| Seerah events | 9 |
| Names of Allah | 99 |
| Duas | 40 |
| Adhkar | 34 |

The migration contains no DML. No religious content, source links, revisions, imports or historical hashes were changed.

## Migration history and Git filename reconciliation

The migration was initially committed with a provisional filename timestamp `20261202180500`. Supabase records the actual applied migration version as `20261202180815` (the database-generated application timestamp). The repository migration path was then corrected to:

`supabase/migrations/20261202180815_phase17_align_ie_table_grants_with_rls_policies.sql`

The correction was made with a single tree-preserving Git commit; the SQL blob is unchanged. This keeps the local migration filename aligned with the remote migration history.

## Logs and audit-query corrections

The bounded PostgreSQL log window contained the applied migration statement at `2026-12-02T18:08:15.584Z` and two failed exploratory read-only audit queries:

- `18:07:40.860Z`: an ACL inventory query had an invalid GROUP BY expression.
- `18:08:37.950Z`: an early service-role aggregation query selected a non-grouped relation OID.

Neither failed query performed a write. Both were corrected; the final privilege matrix, RLS, service-role, PUBLIC ACL and reminder-role checks passed. The migration statement itself had no corresponding SQL error in the returned bounded log sample.

## Security Advisor — remaining findings

A fresh Security Advisor observation at `2026-12-02T18:10:13.504Z` still reported:

- 30 anonymous-executable SECURITY DEFINER functions.
- 31 authenticated-executable SECURITY DEFINER functions.
- One informational RLS-enabled/no-policy finding for `ie_reminder_delivery_logs`.
- One warning that leaked-password protection is disabled.

The delivery-log table intentionally has no anon/authenticated RLS policy and is accessed by the service-role worker; RLS remains enabled. The broader SECURITY DEFINER findings span project functions and require individual function-body/caller review. No function grants were changed in this migration. Leaked-password protection was not changed and no billing/plan setting was touched.

## Production verification

At the run's production check, the main hostname resolved to deployment `dpl_3iigxJheXioAsUUNzh9j9W2qdFDz`, state READY, production target, exact Git SHA `f564ebf5b73907c79aabe7dc7e24465ca2daa948`, with no alias error. The deployment record lists all three official aliases:

- `mifask-islamic-encyclopedia-liha.vercel.app`
- `mifask-islamic-encyclopedia-liha-mifask-team.vercel.app`
- `mifask-islamic-encyclopedia-liha-git-main-mifask-team.vercel.app`

Project-wide 24-hour runtime error aggregation returned no clusters. The deployment-scoped 30-minute production error/fatal log query returned no entries. These are bounded observations.

The new migration, audit and status-document commits are Git-integrated. Their resulting deployments must be checked by exact commit SHA; no READY or alias claim is made for a new documentation deployment until independently verified.

## Change boundary

- Table ACLs only.
- Data rows changed: 0.
- Imports/content changes: 0.
- DDL/table shape changes: 0.
- RLS enablement/policies changed: 0.
- service_role grants changed: 0.
- Function definitions/EXECUTE grants changed: 0.
- Auth/billing settings changed: 0.
- Historical Qur'an-import RLS restriction: unchanged.
- Authenticated browser/CMS tests: remain SSO-blocked; no bypass.

## Next priorities

1. Continue per-function SECURITY DEFINER review, especially account, wallet, payment and admin functions; do not apply broad untested revocations.
2. Keep the reminder signup INSERT path and service-role delivery worker intact.
3. Continue Qur'an transliteration rights/source-artifact recovery, Hadith rights/metadata, Seerah/Prophet/Companion provenance and article revision snapshots.
4. Keep authenticated reader/CMS testing behind approved SSO.
