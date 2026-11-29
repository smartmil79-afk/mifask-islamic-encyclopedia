# Phase 17 — Prophet and Seerah reference integrity

**Run time:** 2026-11-29 20:16 Africa/Lagos  
**Pre-run main:** `c572efda1ab8c367041117547b50a6a41bd128eb`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** read-only reference, editorial-state, chronology and RLS audit

## Schema-first inspection

The live schema was inspected before the audit. Relevant columns:

- `ie_prophets.quran_references`: JSONB; `story`: text; `lessons`: JSONB; `metadata`: JSONB; `source_import_id`: nullable UUID.
- `ie_seerah_events.source_refs`: JSONB; `description`, `event_date`, `hijri_date`: text; `metadata`: JSONB; `source_import_id`: nullable UUID.
- `ie_quran_verses` exposes canonical `surah_number` and `ayah_number` coordinates for direct joins.

The public encyclopedia inventory contains 20 base tables; all 20 have RLS enabled. No DDL, policy, grant or RLS changes were made.

## Prophet reference findings

Direct Supabase results:

| Check | Result |
|---|---:|
| Prophet rows | 25 |
| Raw reference entries | 171 |
| Unique Prophet/verse coordinates | 89 |
| Duplicate coordinate groups within Prophet records | 70 |
| Excess entries in those groups | 82 |
| Malformed or unresolved canonical coordinates | 0 |
| MIFASK local-reader path mismatches | 0 |
| Non-HTTPS external URLs | 0 |

Duplicate entries are retained in the database. The current Prophet index groups repeated coordinates for presentation while preserving raw source records and metadata. This audit does not authorize deletion or scholarly deduplication.

Editorial state:

| Field | Result |
|---|---:|
| Stories present | 25/25 |
| Non-empty lessons arrays | 25/25 |
| Source-import links | 25/25 |
| Pending editorial review | 25/25 |
| Narrative status = brief draft | 21 |
| Narrative status = not provided | 4 |
| Verification status = not scholarly verified | 25/25 |

All 25 Prophet entries remain pending editorial review and not scholarly verified. No narrative or lesson was changed.

## Seerah reference findings

Direct Supabase results:

| Check | Result |
|---|---:|
| Seerah entries | 9 |
| Total source-reference objects | 14 |
| Qur'an references with coordinates | 11 |
| Tafsir references without verse coordinates | 3 |
| Partial Qur'an coordinates | 0 |
| Out-of-range coordinates | 0 |
| Unresolved canonical Qur'an coordinates | 0 |
| Local-reader path mismatches | 0 |
| Non-HTTPS URLs | 0 |
| Quran.com URLs | 14 |

The 11 Qur'an reference objects all resolve to canonical stored verses. The other three objects are explicitly typed `tafsir`; they have titled external links but no verse-coordinate fields. They are not counted as missing Qur'an coordinates.

All 14 URLs use HTTPS and the `quran.com` host. This is a host/scheme and coordinate integrity check; it is not an independent scholarly assessment of the external page contents.

Seerah editorial and chronology state:

| Field | Result |
|---|---:|
| Description fields present | 9/9 |
| Event dates populated | 0/9 |
| Hijri dates populated | 0/9 |
| Source-import links | 3/9 |
| Source-reference arrays | 9/9 |
| Editorial status = needs editorial review | 9/9 |
| Description status = Quran-based draft | 9/9 |
| Chronology status = not provided | 9/9 |
| Verification status = not scholarly verified | 9/9 |

The three source-import-linked entries are the existing imported reference-index records. The other six remain local reference-only records. No historical import IDs were inferred. No dates, chronology or narrative claims were added.

## Reader and navigation regression inspection

Fetched the current main-branch source:

- `app/prophets/page.tsx`, blob `e348040a587d3b6a5e94643ebc430e090ba237d7`.
- `app/seerah/page.tsx`, blob `41ad6679a66e86339488869bd37e0bd103cd4f4d`.
- `scripts/route-smoke.mjs`, blob `490ec2eb2a0edd44c40c1da5535892545f587180`.

Source inspection confirms:

- Prophet page groups same-Prophet Surah/Ayah coordinates, exposes local Qur'an reader and external reference links, and explicitly labels the index review-pending and not scholarly verified.
- Seerah page renders `tafsir` links separately from Qur'an links, uses stored local-reader paths when present, and otherwise builds the coordinate path. Its notice states that chronology and narratives are intentionally omitted pending editorial review.

The latest production Git deployment's build events confirm the route/navigation smoke passed: 73 internal literal links, 28 unique targets, 26 route templates, zero dynamic hrefs skipped, required header/footer links present, and category slugs checked. Next.js compilation succeeded, static generation completed 79/79, and the build completed in 34 seconds. A non-blocking warning states that an edge-runtime page is not statically generated; npm also reports an unknown `cache-dir` configuration warning.

Authenticated reader/CMS behavior was not tested because SSO remains blocked. No bypass was attempted.

## SQL audit and execution evidence

The six-statement read-only audit is:

`docs/phase17/audits/phase17-prophet-seerah-reference-integrity-20261129-2016.sql`

It was fetched back from GitHub (blob `89b8609a8a82590c6b000bc817c60c82b96b1b15`) and its six SELECT statements were executed individually against Supabase. All six completed successfully with the results summarized above.

Exploratory query corrections made before the final audit:
- PostgreSQL does not accept the attempted `IS NULL XOR IS NULL` expression; the final query uses boolean inequality.
- `jsonb_object_keys` is set-returning and cannot be passed directly inside an aggregate; the final status checks use a lateral subquery.
The corrected committed statements all passed.

A Supabase unified-log schema inspection could not be completed in this run: the initial query assumed a `log_level` field that is not exposed, wildcard projection was restricted, and the subsequent schema-description request returned a backend error. No database writes occurred, so no write-triggered log verification was required. Do not interpret this as a zero-error Supabase log result.

## Supabase advisors

Fresh security advisor findings at 19:16 UTC:
- 30 anonymous-executable SECURITY DEFINER function warnings.
- 31 authenticated-executable SECURITY DEFINER function warnings.
- One RLS-enabled/no-policy finding on `ie_reminder_delivery_logs`, retained as default-deny.

Fresh performance advisor findings:
- 26 unindexed foreign keys.
- 18 RLS initialization-plan warnings.
- 9 unused-index notices.
- 18 multiple-permissive-policy warnings.

No security or performance remediation was applied in this content audit.

## Vercel production verification

Project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`  
Team: `team_3XjjDHHVl6aENUEflRIXXWzd`

Direct deployment lookup confirms:

- Deployment: `dpl_GLFCVv7DQpk9vsXbtLzv3Ca9cJtB`
- State: `READY`
- Target: `production`
- Exact Git SHA: `c572efda1ab8c367041117547b50a6a41bd128eb`

Independent alias lookups for the main application, team alias and main-branch alias all resolve to this same READY deployment.

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for the sampled 30-minute window ending approximately 19:16 UTC returned no entries. These are scoped observations, not proof of zero defects.

No manual deployment, promotion, alias reassignment, quota workaround or billing change occurred.

## Change boundary

This run added a read-only SQL audit, an evidence report and a Phase 17 status entry. Supabase work was SELECT-only. No Qur'an text, Prophet/Seerah content, source references, import IDs, chronology, revision snapshots, schema, grants, RLS, policies, credentials, billing or deployment aliases were changed. The historical Qur'an-import RLS restriction remains untouched.

## Next priorities

1. Obtain qualified editorial review for all 25 Prophet drafts and all 9 Seerah reference entries.
2. Recover source evidence for the six local Seerah reference-only records without inferring historical import IDs.
3. Add dates or chronology only after an identified, edition-specific source and editorial approval are available.
4. Continue Qur'an transliteration and Hadith rights/metadata work.
5. Recover missing historical import artifacts and CMS revision evidence.
6. Complete authenticated reader/CMS regression only after approved SSO access is available.
