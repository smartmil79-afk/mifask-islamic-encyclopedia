# Phase 17 — Seerah source-import lineage and Qur'an reader-reference integrity

**Run:** 2026-12-02 16:11 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Branch:** `main`

## Scope and schema-first inspection

The live public schema was inspected with verbose Supabase table metadata before querying data. Relevant verified columns and types:

- `ie_seerah_events.source_refs`: JSONB; `source_import_id`: UUID FK to `ie_source_imports.id`.
- `ie_source_imports.source_manifest`: JSONB; `records_total`, `records_imported`, `records_skipped`; nullable `content_hash`.
- `ie_quran_verses`: composite primary key (`surah_number`, `ayah_number`).
- `ie_prophets.quran_references`: JSONB array; `source_import_id`: UUID FK.
- All inspected IE tables have RLS enabled.

The audit SQL contains eight read-only SELECT statements. They were executed individually against live Supabase. No DDL, DML, grants, policy or RLS changes.

## Seerah source-import lineage — exact finding

Live database contains **9** Seerah events. All nine have `source_refs` as JSON arrays and non-empty references.

Exactly **3** events have `source_import_id` pointing to the completed import:

- Import ID: `2f6d9f4e-06ae-43f5-949e-2a11ea5eb332`
- Dataset key: `seerah-quran-reference-index-v1`
- Version: `1.0`
- Status: `completed`
- `records_total=3`, `records_imported=3`, `records_skipped=0`
- `content_hash=NULL`

The three linked events are Al-Ahzab/Al-Khandaq, Badr and Uhud. Their five Qur'an references (2 + 1 + 2) match the import manifest's `reference_count=5`. The manifest is a reference-only index: it does not supply narrative or chronology, and explicitly remains unverified.

The other **6** events have NULL `source_import_id`:

- Conquest
- Hijrah
- Al-Hudaybiyyah
- Hunayn
- Al-Isra’
- Tabuk expedition

The only Seerah import row represents three event records, not nine. Its manifest's five references are the five Qur'an references attached to those three imported events. Therefore it would be false to attach the same import ID to the six later/unlinked events. No matching second Seerah import record or original source artifact was found. No retrospective import ID, content hash or provenance was invented.

## Qur'an and navigation integrity

The nine Seerah events contain:

- **11** Qur'an reference objects.
- **3** Tafsir reference objects.
- All 14 external reference URLs use HTTPS.
- All 11 Qur'an coordinates are numeric and within the canonical Surah range.
- **11/11** resolve to `ie_quran_verses` by exact (Surah, ayah) primary key.
- **11/11** Quran.com URLs match `https://quran.com/{surah}/{ayah}`.
- **11/11** local reader paths match `/quran?surah={surah}&ayah={ayah}`.

This validates locator integrity and local navigation only. It does **not** independently prove that each Qur'an verse establishes the associated Seerah event. Tafsir page availability/HTTPS also does not establish edition provenance, translation rights or scholarly approval.

## Editorial status preserved

All **9/9** Seerah events remain:

- `needs_editorial_review`
- `not_scholarly_verified`
- narrative status `not_provided`
- chronology status `not_provided`

No dates, Hijri dates, event narratives or chronology were inferred or added.

## Prophet cross-check

The live Prophet dataset contains **25** records:

- Missing stories: 0.
- Non-array Qur'an reference values: 0.
- Empty Qur'an reference arrays: 0.
- Missing source-import links: 0.
- **171/171** Prophet reference objects resolve to a canonical local Qur'an verse.

This is a structural/coordinate check, not scholarly verification of every Prophet/verse association. All 25 records remain pending editorial review and unverified.

## RLS and security observations

The direct SQL inventory confirms **20/20** public `ie_*` tables have RLS enabled and **0** are RLS-disabled. The historical Qur'an-import RLS restriction remains unchanged.

The fresh Supabase Security Advisor observation at 2026-12-02 15:13:41 UTC reports project-wide:

- 30 anonymous-executable SECURITY DEFINER function findings.
- 31 authenticated-executable SECURITY DEFINER function findings.
- One informational RLS-enabled/no-policy finding on `ie_reminder_delivery_logs`.

The advisor includes functions outside the encyclopedia. No grants, functions or policies were modified in this run. These findings need a separate function-by-function authorization review; do not blindly revoke shared function access.

The Performance Advisor also reports existing project-wide RLS initialization-plan, multiple-permissive-policy, unindexed-FK and unused-index findings. No index or policy changes were made.

## Production verification

Latest GitHub main before this audit: `18f943f15ec3364da0405b52a462ed4e4a9dde34`.

Vercel deployment:

- ID: `dpl_9Sjqm5bzCP2i9VJZs5YGy8NqRzes`
- Exact Git SHA: `18f943f15ec3364da0405b52a462ed4e4a9dde34`
- State: `READY`
- Target: `production`
- `aliasError=null`
- Direct deployment record and deployment alias inventory both confirm all three official aliases: main application, team alias and main-branch alias.

Correct-project runtime monitoring:

- 24-hour runtime error aggregation: no clusters.
- Deployment-scoped 30-minute production error/fatal logs: no entries.

Supabase PostgreSQL unified-log query for 2026-12-02 14:40–15:12 UTC returned no rows. This is a bounded query window, not a guarantee of zero errors outside that window.

## Change boundary

- Database writes: **0**.
- Content imports: **0**.
- DDL/grants/policy/RLS changes: **0**.
- Seerah source-import IDs changed: **0**.
- Scripture, Hadith, narrative, chronology and scholarly status changed: **0**.
- No credentials, SSO bypass, manual deployment/promotion, alias reassignment, quota workaround or billing changes.

## Next priorities

1. Recover original source artifacts for the six Seerah events without import links. Only assign import IDs when an exact source dataset and record lineage are proven.
2. Preserve the existing three-event import and its five-reference manifest unchanged.
3. Obtain qualified review of the 11 Qur'an/event associations and the three Tafsir locators; retain all nine entries as unverified.
4. Continue Qur'an transliteration licensing and Hadith rights/metadata work.
5. Keep authenticated reader/CMS regression behind approved SSO.
6. Review SECURITY DEFINER grants individually, prioritizing exposed admin/financial functions, without weakening RLS or making untested broad permission changes.


### Fresh Security and Performance Advisor detail

Advisor observation time: `2026-12-02T15:13:41Z`.

Security findings are project-wide and must not be confused with RLS-disabled encyclopedia tables:

- 30 anonymous-executable SECURITY DEFINER function findings.
- 31 authenticated-executable SECURITY DEFINER function findings.
- The advisor specifically includes `public.ie_record_analytics(event_kind text, article_slug text)` for both anon and authenticated execution.
- It includes `public.ie_bootstrap_first_admin()` for authenticated execution; inspect its bootstrap guard and intended call path before any permission change.
- One INFO finding: `public.ie_reminder_delivery_logs` has RLS enabled but no policies. RLS remains enabled; no policy was added.
- One WARN finding: leaked-password protection is disabled. No Auth setting or billing/plan change was made.

Performance Advisor counts at the same observation time:

- 26 unindexed foreign-key findings, including IE import-link FKs on Adhkar, Duas, Hadith books/collections/records, Names of Allah, Prophets, Qur'an Surahs/verses and Seerah events.
- 18 RLS initialization-plan findings.
- 18 multiple-permissive-policy findings, including public-read plus admin-manage SELECT policies on IE articles, sources, categories, Qur'an and Hadith.
- 9 unused-index notices, including IE article, Qur'an, Hadith and Dua indexes.

These are advisor findings, not proof that each policy/index is incorrect. No function, grant, Auth setting, RLS policy or index was changed. Any remediation must inspect the exact function definition, call sites, ownership and grants, then be tested without weakening tenant/public-read protections.


### Post-commit production alias recheck

After the SQL audit commit, direct hostname lookups for each of the three official aliases all resolved to deployment `dpl_2xoKLMbYQbcaT9jxDD93wsULAt5b`, exact Git SHA `f701fbdedb8c83bc785fdc7fc55b9e598d612fe6`, state `READY`, target `production`, `aliasError=null`. The deployment record lists all three official aliases. This is the verified production alias owner at the final hostname-resolution check.

The later documentation-only status commit `24f533fc51e6b9082628e156a96a36688dc3cfb3` has a separate Git-integrated deployment `dpl_EE9ngkDBare3xmkVDAWzHpcAeZiH` in `QUEUED` state. It is not claimed READY and has no alias claim. Do not infer production ownership from a queued deployment.
