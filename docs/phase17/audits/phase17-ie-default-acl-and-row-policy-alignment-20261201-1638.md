# Phase 17 evidence report — public-schema default ACL and IE RLS alignment

**Audit time:** 2026-12-01 16:38 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf` (Mifask; ACTIVE_HEALTHY)  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Pre-audit main SHA:** `ac95a34517cf311cc44101defcd8abd807b9c342`

## Scope and method

This is a read-only audit. The exact schema was inspected before ACL and policy analysis. The committed nine-statement SQL file was fetched back from GitHub and executed statement-by-statement against live Supabase. No authenticated API write test was attempted, and no data, grants, policies, RLS settings, functions or migrations were changed.

The source migrations were also fetched from main:
- [Content foundation](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/202611200001_mifask_islamic_encyclopedia_content_foundation.sql)
- [CMS admin access](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/202611200002_encyclopedia_cms_admin_access.sql)
- [Editorial verification/search](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/202611200005_editorial_verification_and_search.sql)
- [One-time first-admin bootstrap](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/20261120_secure_first_admin_bootstrap.sql)
- [Current verification guard migration](https://github.com/smartmil79-afk/mifask-islamic-encyclopedia/blob/main/supabase/migrations/20261122180821_enforce_article_verification_guard.sql)

## Findings

### 1. Public-schema default ACLs are broad

Live `pg_default_acl` records for both object owners `postgres` and `supabase_admin` show:

- Tables: `anon`, `authenticated` and `service_role` receive `arwdDxtm` by default.
- Sequences: the same roles receive `rwU` by default.
- Functions: the same roles receive EXECUTE by default.

For tables, `arwdDxtm` includes SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER and MAINTAIN. These defaults apply to the **public schema generally**, not only the Encyclopedia's `ie_*` tables.

This explains why live table ACLs are broader than the explicit grants in the Encyclopedia migrations. The foundation migration grants SELECT to public readers and revokes all on the revision table; the CMS access migration grants authenticated access to selected CMS tables. Those explicit statements do not neutralize the broad schema-level default ACL on every other table.

### 2. All 20 IE tables have RLS enabled, but default ACLs are wider than the policies

Direct catalog audit:

- IE tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- FORCE RLS: 0.
- Distinct table owners: 1.

Across the IE tables, effective table ACLs show:

- `anon`: 18 tables have INSERT, UPDATE and DELETE grants; the same 18 also carry TRUNCATE, REFERENCES, TRIGGER and MAINTAIN.
- `authenticated`: all 20 have INSERT; 19 have UPDATE and DELETE; 19 also carry TRUNCATE, REFERENCES, TRIGGER and MAINTAIN.

These are ACL facts, not proof that the PostgREST API can successfully perform every operation. RLS remains enabled and policy checks still apply to ordinary row operations.

### 3. RLS policy coverage currently blocks most public writes

The operation-by-operation policy matrix shows:

- `anon`: no UPDATE or DELETE policy on any IE table.
- `anon`: only one INSERT policy, on `ie_reminder_subscribers`.
- The reminder signup INSERT policy requires `consent=true`, `status='pending'`, non-null `consent_at`, and an E.164-shaped phone number. Table constraints also enforce phone format, uniqueness and allowed reminder-day values.
- `authenticated`: 11 IE tables have at least one write policy; nine have no matching write policy despite broad table ACLs.
- `ie_admins` has only an authenticated own-row SELECT policy. It has no anon or authenticated write policy.
- `ie_article_revisions` has authenticated SELECT and INSERT policies, but no UPDATE or DELETE policy.
- `ie_articles` has an authenticated ALL policy for any active admin, editor or reviewer. This permits all three roles at the RLS layer; the trigger does not independently separate reviewer-only verification fields.

RLS is therefore the current barrier for the unused grants. No write attempt was made.

### 4. Default privileges also explain function-execution exposure

The public-schema default ACL grants EXECUTE to `anon`, `authenticated` and `service_role` for functions created by the two listed owners. Individual functions must still be reviewed.

Relevant IE functions inspected:

- `ie_bootstrap_first_admin()`: SECURITY DEFINER, empty search_path, checks `auth.uid()`, allowlisted email and an empty admin table under an advisory lock. Its migration explicitly revokes from PUBLIC and anon, then grants authenticated EXECUTE. Live `anon_execute=false`, `authenticated_execute=true`.
- `ie_record_analytics(text,text)`: SECURITY DEFINER with empty search_path; validates event kind and only records a published article view or aggregate search count. It is intentionally callable publicly for analytics.
- `ie_articles_verification_guard()`: SECURITY INVOKER trigger; it checks reference count and required review fields but does not query the active reviewer role or bind reviewer identity to the JWT.
- `ie_search_published_articles(text,integer)`: SECURITY INVOKER; returns only published articles.

The project-wide advisor still reports 30 anon-executable and 31 authenticated-executable SECURITY DEFINER functions. Most are outside the Encyclopedia namespace and were not changed or treated as IE functions.

### 5. Editorial state remains unchanged

Direct live query:

- Active editorial accounts: 1.
- Active reviewers: 0.
- Articles: 43.
- Published/unverified: 2.
- Review/unverified: 41.
- Verified: 0.
- Revisions: 35.
- Revisions containing a source-links snapshot array: 0.

The prior finding remains: verification fields can be submitted by an active editor through a direct authenticated update because the RLS policy permits ALL for all active editorial roles and the trigger does not check the reviewer role. The UI's reviewer-only control is not a database authorization boundary.

The 35 legacy revision snapshots were not reconstructed or modified. The CMS's separate revision INSERT and article UPDATE requests remain non-atomic.

## Remediation direction (not applied)

1. Do not alter public-schema default privileges globally without reviewing every unrelated Mifask application table. The defaults are schema-wide.
2. Prepare a scoped least-privilege migration for existing `ie_*` tables: revoke unnecessary anon writes and non-row privileges, retain public SELECT where required, and retain only the consent-gated public INSERT on `ie_reminder_subscribers`.
3. Review authenticated table privileges against each intended RLS operation; remove write grants where no client write policy exists, after confirming application paths.
4. Add explicit REVOKE statements to every future IE table/function migration so the broad public-schema defaults do not silently recur.
5. Enforce reviewer identity and reviewer-only verification at the database boundary; invalidate verification when scholarly content changes.
6. Make article updates and source-aware revision snapshots atomic.
7. Test all changes in an isolated Supabase project with admin/editor/reviewer/anon cases before any production migration.

Do not use FORCE RLS as a substitute for correct grants and policies. Do not weaken or alter the historical Qur'an-import RLS restriction.

## Verification and change boundary

- Nine SELECT statements in the committed SQL audit were fetched back and executed individually; all nine returned successfully.
- Supabase writes: 0.
- DDL/migrations: 0.
- Grants, RLS and policies changed: 0.
- Functions and triggers changed: 0.
- Article/revision/admin rows changed: 0.
- No API exploit attempt, credential use, billing change or SSO bypass.
- Vercel production at audit time: deployment `dpl_GBABiBuDv6WEL3BAmy19YCW4euvZ`, READY, exact main SHA `ac95a34517cf311cc44101defcd8abd807b9c342`. All three official aliases independently resolve to it.
- Runtime error aggregation (24h): no clusters. Sampled production error/fatal logs (30m): no entries. These are scoped observations only.
- GitHub `main` is unprotected and required status-check enforcement is off; no repository settings were changed.

## Next priorities

1. Review a scoped IE-only least-privilege migration, without altering schema-wide defaults or unrelated application tables.
2. Prepare reviewer authorization and atomic revision protection in an isolated environment.
3. Keep all 43 articles unverified until qualified review.
4. Continue Qur'an transliteration licensing, Hadith rights/metadata, and Prophet/Seerah/Companion source review.
5. Complete authenticated CMS/reader regression only through approved SSO access.
