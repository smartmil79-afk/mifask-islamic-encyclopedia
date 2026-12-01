# Phase 17 — SECURITY DEFINER ACL, trigger classification, content and source baseline

**Run:** 2026-12-01 04:47 Africa/Lagos  
**Supabase project:** honsqapwikfghoubwhcf (Mifask, ACTIVE_HEALTHY)  
**Repository:** smartmil79-afk/mifask-islamic-encyclopedia, branch main  
**Pre-run main:** 4551867cb7db4d68076d474b79920a0c22fb23be

## Executive findings

This run extends the prior SECURITY DEFINER review with a direct ACL breakdown, trigger/event-trigger classification, a corrected function-to-public-relation candidate map, a fresh Phase 17 content baseline, and a reader/source-code inspection. All database statements were read-only.

### SECURITY DEFINER inventory and ACLs

| Measure | Count |
|---|---:|
| Public SECURITY DEFINER functions | 33 |
| Executable by anon | 30 |
| Executable by authenticated | 31 |
| ACLs containing PUBLIC:EXECUTE | 29 |
| Configured search_path=public | 30 |
| search_path=public plus PUBLIC:EXECUTE | 28 |
| Trigger-return functions | 1 |
| Event-trigger-return functions | 1 |

Important ACL nuance: many functions have both PUBLIC:EXECUTE and explicit anon / authenticated EXECUTE entries. Revoking only the PUBLIC grant would therefore not remove the explicit role grants. Any future ACL change must inspect the complete ACL and application callsites for each exact signature.

- handle_new_user() is attached to trigger on_auth_user_created; its return type is trigger.
- rls_auto_enable() returns event_trigger.
- fund_wallet(uuid,bigint,text) and log_admin(text,uuid,text) are limited to postgres and service_role in the inspected ACL.
- ie_bootstrap_first_admin() is executable by authenticated, not anon.
- ie_record_analytics(text,text) has explicit anon / authenticated grants but no PUBLIC ACL entry.
- The two trigger-oriented functions are not ordinary client RPC operations merely because their ACL includes PUBLIC.

After excluding the trigger-return function and the two API-role-restricted functions from the 30-function search_path=public group, 27 ordinary function signatures remain with PUBLIC EXECUTE. This is a call-surface inventory, not proof that every function is reachable in every client context. Supabase's security advisor independently flags 30 anon-executable and 31 authenticated-executable SECURITY DEFINER functions.

### Function-to-relation candidate map

The corrected read-only scanner found public relation-name candidates in all 30 SECURITY DEFINER functions configured with search_path=public. Examples:

- Wallet/payment: wallets, wallet_tx, withdrawals, bank_accounts, orders, manual_payments.
- Administration/profile: profiles, ads, admin_log.
- Messaging/complaints: conversations, messages, complaints.
- Analytics/view counters: ad_stats, ads.

The scanner uses regular-expression matches for FROM/JOIN/UPDATE/INTO tokens and resolves matched tokens against public relations. It is a source-text heuristic, not a SQL parser: aliases, comments, literals and dynamic SQL can affect matches. It is not evidence of exploitability.

The previous draft of this scanner returned no rows because it used the wrong capture group and an over-escaped word-boundary expression. This run corrected the capture to the relation-name group and used a portable POSIX whitespace pattern. The corrected query returned the 30-function mapping.

### Specific reader/analytics RPC checks

- app/quran/page.tsx (blob 764313db9b03ccdabcd61f73bdcd153083415160) calls ie_search_quran. The live function is SECURITY INVOKER, not SECURITY DEFINER, and its configured path is public, pg_temp with pg_temp explicitly last. Its body schema-qualifies the Qur'an relations and normalization helper.
- ie_record_analytics is SECURITY DEFINER with an empty search path; its body schema-qualifies public.ie_articles and public.ie_analytics_daily, accepts only article_view / search, and requires an existing published article for article-view events. The function body does not implement per-client rate limiting.
- increment_views(uuid) is SECURITY DEFINER, uses search_path=public, is executable by anon/authenticated, and references ads / ad_stats without schema qualification. Its current body skips the ad owner when auth.uid() matches the seller, but an anonymous caller has NULL auth.uid() and can still increment a non-null seller's view counter. No per-client rate limit appears in the function body. This is a potential analytics-integrity / view-inflation risk, not evidence of access to protected ad data. It should be reviewed separately from the encyclopedia content functions.
- The current encyclopedia repository tree contains 57 TypeScript/JavaScript source files. GitHub code search for a broad supabase.rpc query returned zero results with incomplete_results=true, so that search was not treated as proof of no callsites. A full function-by-function callsite inventory remains open.

### Fresh live content baseline

| Dataset | Live rows / coverage |
|---|---:|
| Qur'an Surahs | 114 |
| Qur'an verses | 6,236 |
| Qur'an Arabic gaps | 0 |
| Nested English translation gaps | 0 |
| Qur'an transliteration gaps | 6,236 |
| Hadith collections | 2 |
| Hadith books | 0 |
| Hadith records | 3,754 |
| Prophets | 25 |
| Seerah events | 9 |
| Duas | 40 |
| Adhkar | 34 |
| Names of Allah | 99 |
| Articles | 43 |
| Article revisions | 35 |
| Source import manifests | 18 |

For Qur'an English coverage the query correctly uses translations->'en'->>'text'; the English object also retains edition metadata. For Hadith, translations->>'en' is the correct string path.

All 18 import rows have NULL content_hash and NULL/empty source_manifest.source_hash. Original import artifacts are not available in the current evidence set, so no historical hash was fabricated.

### Hadith collection status

| Collection | Rows | Arabic gaps | English gaps | Narrator gaps | Book-number gaps | Source-number mismatches | Invalid source URLs |
|---|---:|---:|---:|---:|---:|---:|---:|
| Muwatta Malik | 1,858 | 29 | 40 | 1,858 | 1,858 | 0 | 0 |
| Riyad as-Salihin | 1,896 | 0 | 0 | 11 | 1,896 | 0 | 0 |

Both collections still have unresolved underlying text/translation redistribution rights. No book-number mapping or replacement text was imported.

### Article and source quality

| Measure | Result |
|---|---:|
| Articles | 43 |
| Published, unverified | 2 |
| Review, unverified | 41 |
| Scholarly verified | 0 |
| Article-source links | 70 |
| Source catalog rows | 56 |
| Non-NULL source URL rows | 54 |
| Distinct non-NULL source URLs in catalog | 54 |
| NULL-URL placeholders | 2 |
| Unlinked non-NULL source records | 3 |
| Unlinked NULL-URL placeholders | 2 |
| Dangling article-source links | 0 |
| Citation-detail gaps | 0 |
| Linked non-HTTPS URLs | 0 |
| Duplicate article/source pairs | 0 |
| Duplicate source URLs | 0 |
| Article revisions | 35 |

Category distribution: Aqeedah 1; Fiqh 2; Hadith & Sunnah 1; Islamic Dictionary 5; Islamic History 1; Muslim Life 1; Scholars 1; Seerah 2; The Companions 25; The Prophets 3; The Qur’an 1.

All articles remain unverified. The two published/unverified records are legacy published content, not scholarly approval.

### RLS and advisors

- Public ie_* tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- Supabase health advisor: zero health lints.
- Security advisor: 30 anon-executable / 31 authenticated-executable SECURITY DEFINER findings; one informational RLS-enabled/no-policy finding on ie_reminder_delivery_logs; leaked-password protection remains disabled.
- Performance advisor: 26 unindexed foreign keys; 18 RLS initialization-plan warnings; 9 unused-index notices; 18 multiple-permissive-policy findings.

No RLS, policies, grants, functions, indexes, authentication settings or database rows were changed. The historical Qur'an-import RLS restriction remains untouched.

### Reader/navigation source inspection

- app/api/hadith/route.ts (blob 268f235674d72a1724171bb56073563e162b80d6) queries the local ie_hadiths table.
- app/hadith/library/[collection]/page.tsx (blob 7c40e4543c20c3cdc672434b6848a1e97b72592e) validates pinned Riyad chapter provenance, distinguishes source section IDs from local book numbering, and visibly preserves unsectioned Malik placeholders rather than inventing text.
- app/prophets/page.tsx (blob e348040a587d3b6a5e94643ebc430e090ba237d7) groups repeated reference coordinates and deduplicates external URLs for display.
- app/seerah/page.tsx (blob 41ad6679a66e86339488869bd37e0bd103cd4f4d) routes Qur'an coordinates to the local reader and Tafsir references externally.
- lib/published-content.ts (blob 97b414158552d861fd5b1424d0d5f3512a755a63) loads only articles with status='published'; current live data contains two legacy published/unverified records.
- scripts/route-smoke.mjs (blob 256f6d23163b2a46795285d65ce4560878da9d44) contains source guards for route/navigation, Qur'an reader, Hadith provenance, import safety, article snapshots, Adhkar review-only holding state, Dua references, Prophet reference grouping and transliteration manifest/runtime checks. This run inspected the script; it did not execute an authenticated browser session.

Authenticated reader/CMS testing remains SSO-blocked. No bypass was attempted.

### Vercel production at run start

- Deployment: dpl_Cw8kkTpYzvnQfHPE3myWaSzenswa.
- State: READY; target: production; exact Git SHA: 4551867cb7db4d68076d474b79920a0c22fb23be; aliasError=null.
- Deployment alias inventory lists all three official aliases: main application, team alias and main-branch alias.
- Runtime error aggregation (24h): no clusters.
- Production error/fatal runtime logs (sampled 30m): no entries.
- Supabase health advisor: zero lints.

These are scoped observations, not proof of zero defects.

## Change boundary

- Supabase SQL: SELECT-only; no database writes.
- DDL/migrations/functions/grants/policies/RLS: unchanged.
- Content/import/hash/revision rows: unchanged.
- Credentials, billing, SSO, deployment aliases and production traffic: unchanged.
- No manual Vercel deployment or quota workaround.

## Next priorities

1. Complete the callsite inventory for the 27 ordinary search_path=public function signatures before any ACL change.
2. Design a controlled staging-only temporary-schema regression for the unqualified relation candidates; do not attempt it in production.
3. Review increment_views for anonymous view inflation and rate-limiting requirements, preserving intended public reader behaviour.
4. Reconcile full ACLs, including explicit anon/authenticated grants, before proposing any least-privilege migration; do not revoke PUBLIC alone or blindly.
5. Continue Tanzil transliteration and Hadith redistribution-rights work.
6. Recover original import artifacts before adding hashes or historical lineage.
7. Keep Prophet, Seerah, Companion and article content unverified until qualified editorial review.
8. Complete authenticated reader/CMS regression only through approved SSO access.
