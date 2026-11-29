# Phase 17 — Qur'an transliteration coverage and edition-rights audit
Date: 2026-11-29 13:35 Africa/Lagos

## Scope and method

The current `main` branch was inspected before the audit. Supabase verbose table inspection confirmed the exact `public.ie_quran_verses` schema: primary key `(surah_number, ayah_number)`; `arabic` and nullable `transliteration` are text; `translations` and `audio_urls` are JSONB; `source_import_id` is UUID. `ie_quran_surahs` exposes `surah_number`, `ayah_count`, and `source_import_id`. The English translation object must be read at `translations->'en'->>'text'`, not `translations->>'en'`.

The committed SQL file was fetched back from GitHub (blob `55b136d46dabf92518e561527dc06caafe42aacb`). All six SELECT statements were then executed individually against Supabase project `honsqapwikfghoubwhcf`. The first orchestration attempt mistakenly split a semicolon inside a SQL comment and produced a read-only syntax error; the runner was corrected to strip comment lines before splitting. All six statements then succeeded. No data was changed.

## Direct Supabase findings

- Qur'an verses: 6,236.
- Arabic text gaps: 0.
- Local transliteration gaps: 6,236 (100%).
- Nested English translation text gaps: 0.
- English edition/version/publisher/source_url gaps: 0 for each field.
- All 6,236 `translations->'en'` values are JSON objects.
- All 6,236 verse coordinates are distinct; no duplicate coordinates.
- Missing verse source-import links: 0; 12 distinct source-import IDs.
- Surahs: 114; declared ayah total: 6,236; missing Surah import links: 0.
- Every Surah has zero local transliteration; 114/114 have no transliteration coverage.
- Audio metadata: all 6,236 `audio_urls` values are JSON objects and empty objects. This describes absent persisted per-verse audio metadata, not absence of on-demand audio playback.

The Quran reader source currently maps a local verse's `transliteration` field and renders it only when the value is non-empty. Its online fallback requests Arabic and English translation editions but does not request a transliteration edition. Source file: `app/quran/page.tsx`, blob `3ae61a5e87bd6e021ab63f635bd51d5427447d9d`.

## Source discovery: AlQuran Cloud English transliteration edition

The live AlQuran Cloud text-edition catalogue includes:

- identifier: `en.transliteration`
- language: `en`
- name: `Transliteration`
- English name: `English Transliteration`
- format: `text`
- type: `transliteration`
- direction: `ltr`

The API catalogue entry does not identify a named author, edition/version, or a separate transliteration licence. The AlQuran Cloud credits page names Tim Buckwalter for “the Buckwalter transliteration”; that is not sufficient evidence that the separate `en.transliteration` edition is the same work or has the same rights. The provider terms state that translations and recitations remain the copyright of their translators and reciters, but do not separately explain the licensing status of this transliteration edition.

Tanzil's download terms grant CC BY 3.0 for the Qur'an text subject to verbatim/no-change and attribution requirements. That text licence is not evidence that it covers AlQuran Cloud's separate English transliteration edition.

**Decision:** treat `en.transliteration` as a research candidate only. Do not import it, persist it, or add it as a reader fallback until the provider confirms the transliteration's author/source, exact version, licence/redistribution permissions, and required attribution. No transliteration or other content was imported.

## Supabase health and security

- Health advisor: zero health lints.
- Security advisor: 30 anon-executable SECURITY DEFINER warnings, 31 authenticated-executable SECURITY DEFINER warnings, and one RLS-enabled/no-policy finding for `ie_reminder_delivery_logs` (retained as default-deny).
- All 20 public encyclopedia tables remain RLS-enabled.
- No schema, DDL, grants, policies, RLS, content, import records, or revision snapshots changed.
- Historical Qur'an-import RLS restriction remains untouched.

## Vercel production at audit time

Deployment `dpl_HSVJ6spVXoPSvfqNQ6e5a3Mj5qeK` is READY, target production, exact Git SHA `64e6d8be0607c83363584ed8af23ea0c74fc0a23`. Deployment metadata lists all three official aliases: main application, team alias, and main-branch alias. Runtime error aggregation over 24 hours returned no clusters; production error/fatal logs over the selected 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary and next steps

This run adds a read-only SQL audit, this evidence report, and a Phase 17 status entry. No database writes, imports, content edits, source links, schema changes, permission changes, RLS changes, credentials, billing changes, or manual deployment/alias actions occurred. Authenticated reader/CMS tests remain SSO-blocked; no bypass attempted.

Next:
1. Obtain written source/author/version/licensing clarification for AlQuran Cloud `en.transliteration`.
2. If rights are confirmed, compare the complete 6,236-coordinate edition against the Qur'an primary key before any use; preserve the exact source/version and attribution.
3. If rights remain unclear, keep transliteration marked unavailable rather than filling it from an unverified source.
4. Continue Hadith edition/rights review, Prophet/Seerah/Companion editorial verification, and CMS revision-history recovery.
5. Complete authenticated reader regression only when approved SSO access is available.
