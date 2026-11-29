# Phase 17 — Qur'an verse continuity, reader completeness and transliteration-rights audit

**Run:** 2026-11-30 00:45 Africa/Lagos  
**Repository:** \`smartmil79-afk/mifask-islamic-encyclopedia\`  
**Pre-run main:** \`8c262768d11d6a6d42cdcff1962606df60bbc58c\`  
**Pre-run PHASE17_STATUS.md blob:** \`b933eb3f8f2034ee90932026ac1ba1bc821ea3ae\`  
**Supabase project:** \`honsqapwikfghoubwhcf\`

## Executive result

Nine read-only SQL statements were executed individually against Supabase after inspecting the exact schema. The Qur'an's verse-coordinate dataset is structurally continuous and matches the reader's local-completeness gate:

- 114 Surah rows, numbered 1–114 exactly once.
- 6,236 verse rows.
- Every Surah has exactly its declared ayah count.
- Every Surah's stored ayah numbers run from 1 through its declared count.
- Missing expected ayah numbers: 0.
- Duplicate (Surah, ayah) coordinate groups: 0.
- Orphan verse rows: 0.
- Arabic text gaps: 0.
- English translation gaps: 0 using the verified nested JSON path.
- Incorrect English JSON shape: 0.
- Missing edition/version/publisher/source URL fields: 0.
- Transliteration gaps: 6,236.

This is a structural and field-completeness audit, not a scholarly certification of the Arabic text or translation.

## 1. Schema inspected before querying

The relevant columns were read from \`information_schema.columns\`.

\`ie_quran_surahs\`:
- \`surah_number smallint NOT NULL\`
- \`name_arabic text NOT NULL\`
- \`name_transliteration text NULL\`
- \`name_english text NULL\`
- \`revelation_type text NULL\`
- \`ayah_count smallint NULL\`
- \`metadata jsonb NOT NULL\`
- \`source_import_id uuid NULL\`
- \`updated_at timestamptz NOT NULL\`

\`ie_quran_verses\`:
- \`surah_number smallint NOT NULL\`
- \`ayah_number smallint NOT NULL\`
- \`arabic text NOT NULL\`
- \`transliteration text NULL\`
- \`translations jsonb NOT NULL\`
- \`audio_urls jsonb NOT NULL\`
- \`metadata jsonb NOT NULL\`
- \`source_import_id uuid NULL\`
- \`updated_at timestamptz NOT NULL\`

**JSON-shape safeguard:** \`translations->'en'\` is an object. The English text check uses \`translations->'en'->>'text'\`; it does not use the incorrect scalar path \`translations->>'en'\`.

## 2. Surah and verse continuity

The direct Supabase checks returned:

| Check | Result |
|---|---:|
| Surah rows | 114 |
| Surah numbers in 1–114 | 114 |
| Distinct Surah numbers | 114 |
| Missing Surah numbers | 0 |
| Out-of-range Surah numbers | 0 |
| Verse rows | 6,236 |
| Sum of declared Surah ayah counts | 6,236 |
| Sum of stored verse rows | 6,236 |
| Surahs with row/range mismatch | 0 |
| Missing expected ayah numbers | 0 |
| Duplicate coordinate groups | 0 |
| Orphan verse rows | 0 |

The per-Surah query returned a row for every Surah; stored count and distinct ayah count equal the declared count, with minimum ayah 1 and maximum ayah equal to the declared count.

## 3. Reader-source regression review

The current \`app/quran/page.tsx\` was fetched from main (blob \`3ae61a5e87bd6e021ab63f635bd51d5427447d9d\`).

The local-reader selection guard requires:
1. Stored verse count equals the Surah's declared ayah count.
2. Every row's ayah number equals its 1-based array position.
3. Arabic text is non-empty.
4. \`translations.en.text\` is a non-empty string.

The Supabase audit confirms these data-level conditions for all 114 Surahs. The source also retains an online fallback if local completeness is not satisfied. Authenticated browser playback/reader testing remains SSO-blocked; this report does not claim an authenticated end-to-end test.

## 4. QuranEnc import-manifest reconciliation

The import ledger contains 13 rows for \`quran-english-saheeh\`:
- 12 completed batches, totaling 6,236 imported verses.
- One failed initial batch for Surahs 1–10 with zero imported rows.
- Each completed batch's actual linked verse count equals its \`records_imported\` and \`records_total\`.
- Each completed batch's actual minimum/maximum Surah and distinct Surah count match its declared batch range.
- All completed batches report zero skipped records.
- The failed zero-row attempt remains preserved separately.

The manifest identifies the source as QuranEnc English Saheeh + Arabic text, version 1.1.2, and states that Surah metadata came from AlQuran Cloud. The source manifests' historical \`content_hash\` values remain NULL; no hashes were fabricated.

A separate \`ie_sources\` record is titled “Tanzil — English Transliteration (license review pending)”. The matching source-import query returned no Tanzil transliteration import manifests. No transliteration data was imported.

## 5. Transliteration and licensing decision

All 6,236 verse-level transliteration fields remain empty. The existing Tanzil source-catalogue record explicitly says the edition-specific transliteration redistribution permission has not been confirmed. It remains blocked.

The official Tanzil Text License page identifies CC BY 3.0 for **Tanzil Quran text** and permits verbatim copying/distribution, while prohibiting changes and requiring source attribution, a link to Tanzil and preservation of the copyright notice:
- https://tanzil.net/docs/Text_License
- https://tanzil.net/pub/download/v1.0/

This reviewed licence page is specifically for Tanzil Quran text. It does not, by itself, establish a separate licence for the English transliteration edition. The official text licence must not be treated as transliteration clearance. No transliteration import or database update was made.

The QuranEnc manifest documents the Arabic text and English Saheeh translation as imported unchanged from QuranEnc, with translation version 1.1.2 and Noor International Center publisher metadata. The translation's republication conditions are not assumed to grant rights to unrelated transliteration material.

## 6. RLS and change boundary

The live RLS query returned all 20 public \`ie_*\` tables with \`relrowsecurity=true\`.

All nine audit statements were SELECT-only. No database writes, DDL, migration, policy/grant changes, content updates, import operations, revision changes, credential use, billing changes or deployment-alias actions occurred. The historical Qur'an-import RLS restriction remains untouched.

## 7. Vercel production evidence

The Git-linked Vercel project was confirmed as \`prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE\` in team \`team_3XjjDHHVl6aENUEflRIXXWzd\`.

The deployment for exact main SHA \`8c262768d11d6a6d42cdcff1962606df60bbc58c\` is:
- Deployment: \`dpl_DsYyjry2VUP3C3ZYY8iZZzowHbEz\`
- State: \`READY\`
- Target: \`production\`
- Source: Git, branch \`main\`
- Direct lookup of the main alias resolves to this deployment.
- Deployment alias listing returns the main, team and main-branch aliases.

Runtime error aggregation for 24 hours returned no clusters. Production error/fatal runtime logs for the sampled 30-minute window returned no entries. These are scoped observations only.

An existing temporary shareable-link protection-bypass entry remains configured on the main alias, expiring at 2026-11-30 14:22:22 UTC. It was not used, extended or modified.

## 8. Next priorities

1. Obtain written, edition-specific permission for the Tanzil English transliteration before any import.
2. Clarify the separate rights basis for the QuranEnc Arabic-text payload, without assuming the English translation terms cover it.
3. Keep all 6,236 transliteration gaps visible until an approved source is available.
4. Continue Hadith rights/edition/grading provenance and Prophet, Seerah and Companion editorial review.
5. Complete authenticated reader/CMS regression only when approved SSO access becomes available.
