# Phase 17 — Qur'an translation footnote and republication audit

**Run:** 2026-11-29 19:06 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub repository:** `smartmil79-afk/mifask-islamic-encyclopedia`

## Scope and schema-first checks

Verbose Supabase table inspection confirmed:

- `public.ie_quran_verses.translations` is JSONB.
- The English translation is an object at `translations->'en'`.
- Its text is `translations->'en'->>'text'`.
- Footnotes are a JSON string at `translations->'en'->>'footnotes'`, not an array.
- Edition, version, publisher and source URL are stored in the same English object.
- `public.ie_quran_verses.source_import_id` references `public.ie_source_imports.id`.
- `public.ie_source_imports.source_manifest` is JSONB.

All 20 public encyclopedia `ie_*` tables remain RLS-enabled. No DDL, policy, grant or RLS changes were made.

## Direct Supabase findings

### Corpus translation and footnote shape

| Check | Result |
|---|---:|
| Canonical verse rows | 6,236 |
| English translation objects | 6,236 |
| Non-empty English text | 6,236 |
| Edition metadata present | 6,236 |
| Version metadata present | 6,236 |
| Publisher metadata present | 6,236 |
| Source URL metadata present | 6,236 |
| Footnotes key present | 6,236 |
| Footnotes stored as strings | 6,236 |
| Non-empty footnote strings | 1,613 |
| Empty footnote strings | 4,623 |
| Distinct editions | 1 |
| Distinct versions | 1 |
| Distinct publishers | 1 |
| Distinct source URLs | 1 |

The sole stored translation metadata tuple is:

- Edition: `english_saheeh`
- Version: `1.1.2`
- Publisher: `English Translation - Noor International Center`
- Source URL: `https://quranenc.com`

The 1,613 non-empty footnote strings contain 143,715 characters in total.

### Numeric footnote marker reconciliation

The corrected SQL used an explicit PostgreSQL escape-string regular expression for bracketed numeric markers.

| Check | Result |
|---|---:|
| Verses with numeric footnote markers in English text | 1,613 |
| Verses with non-empty footnote text | 1,613 |
| Marker without non-empty footnote text | 0 |
| Footnote text without a numeric marker | 0 |
| Total footnote characters | 143,715 |

This is a structural marker-to-footnote presence check. It does not certify the scholarly correctness of individual translation notes.

### Surah-level integrity

The exception-only query returned zero rows. All 114 Surahs have:

- Actual verse counts equal to declared `ayah_count`.
- One consistent edition per Surah.
- One consistent version per Surah.
- One consistent publisher per Surah.
- One consistent source URL per Surah.

### QuranEnc import batches

The 12 completed `quran-english-saheeh` manifests reconcile to 6,236 verse rows:

- Each manifest's `records_total` equals `records_imported`.
- Each manifest's imported count equals the actual linked verse-row count.
- Each manifest reports zero skipped records.
- Each manifest's linked rows have one edition, version, publisher and source URL.
- The twelve batch ranges cover Surahs 1–114 in non-overlapping ten-Surah groups, with the final range covering Surahs 111–114.

The earlier failed zero-row attempt remains recorded separately and was not counted as a completed batch.

### Source-manifest terms

There are 13 QuranEnc manifests in total: 12 completed batches and one failed zero-row attempt.

All 13 have a `terms` summary, publisher, version and translation-key field. None has a formal `license` identifier or `license_url` key. The manifest key inventory is exactly:

- `batch`
- `publisher`
- `terms`
- `translation_key`
- `version`

The `terms` value is a compact operational summary, not an SPDX identifier. The official QuranEnc edition page independently publishes conditional republication terms for translations. Those conditions require unchanged content, clear publisher/source attribution, version attribution, retained transcript information, notifying QuranEnc of notes, updates to the latest issued version, and no inappropriate advertising beside the translation.

Official source: https://quranenc.com/en/browse/english_saheeh/

The stored database version is 1.1.2. This audit did not independently establish whether a newer version has since been issued; that check remains open before any update. No content was changed.

## Reader source inspection

Fetched `app/quran/page.tsx` from main (blob `3ae61a5e87bd6e021ab63f635bd51d5427447d9d`).

The local reader:

- Reads the nested English object and its `footnotes` string.
- Displays footnotes in a collapsed `details` section for both verse reading and search results.
- Attributes the local copy to QuranEnc / Noor International Center and version 1.1.2.
- Links to the official source edition and terms.
- States that the local Arabic text, translation and supplied footnotes are retained unchanged.

No reader code change was needed for the verified text-shaped footnote field. Authenticated browser regression remains SSO-blocked and was not bypassed.

## Vercel and production

The authoritative production project is `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE` (team `team_3XjjDHHVl6aENUEflRIXXWzd`).

Direct lookup confirmed:

- Current production deployment: `dpl_9TfUdpPRzATSmryezLPyUwi9heH7`
- State: `READY`
- Target: `production`
- Exact Git SHA: `45a93dd34a718622f0d14c6574f7814844af5ca7`
- All three official aliases are attached to this deployment.

A name-only lookup for `mifask-islamic-encyclopedia` returned a different project ID (`prj_x9SPh0e3Zmvymf3rc4MnTLPO6G3o`) with no latest deployment and no domains. It was not modified or treated as production.

Runtime error aggregation for the last 24 hours returned no clusters. Production error/fatal runtime logs for the last 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Security and change boundary

Fresh Supabase security advisor findings include 30 anonymous-executable SECURITY DEFINER warnings, 31 authenticated-executable SECURITY DEFINER warnings and one RLS-enabled/no-policy finding on the reminder delivery log table. Performance findings include 26 unindexed foreign keys, 18 RLS initialization-plan warnings, 9 unused indexes and 18 multiple-permissive-policy warnings. No remediation was attempted because this content audit required no security or schema changes.

All six committed SQL statements are read-only and were fetched back from GitHub before execution. All six executed successfully against Supabase. No database writes occurred; no write-triggered database log inspection was necessary.

No scripture, translation, footnote, import record, hash, revision snapshot, schema, grant, policy, credential, billing setting, deployment setting or alias was modified. The historical Qur'an-import RLS restriction remains untouched.

## Next actions

1. Verify the latest QuranEnc `english_saheeh` version from its current official translation catalogue before considering an update.
2. Preserve all 1,613 footnote strings and numeric markers during any future version reconciliation.
3. Keep the exact source/publisher/version attribution visible and preserve the unchanged-content conditions.
4. Continue rights and provenance work for Qur'an transliteration, Hadith, Adhkar and Names of Allah.
5. Complete authenticated reader/CMS regression only when approved SSO access is available.
