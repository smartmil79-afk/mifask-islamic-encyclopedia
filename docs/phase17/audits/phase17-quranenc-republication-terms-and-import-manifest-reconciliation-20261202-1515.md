# Phase 17 — QuranEnc republication-terms provenance reconciliation

**Run:** 2 December 2026, 15:15 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**GitHub repository:** `smartmil79-afk/mifask-islamic-encyclopedia`

## Outcome

Located the official QuranEnc republication conditions for the English Translation — Noor International Center and recorded the terms URL, scope, seven conditions, and review limitations in the source manifests of all 12 completed QuranEnc English Saheeh batches. The exact previous manifest for every batch was copied into `phase17_prior_manifest_snapshot` before the additive merge.

This is a provenance/terms-evidence correction. It is **not** a claim that all imported text was independently byte-verified or that the separate Arabic Quran text has been licensed by the English-translation terms page.

## Official source evidence

- QuranEnc home / terms page: https://quranenc.com/en/home
- English Saheeh translation page: https://quranenc.com/en/browse/english_saheeh/
- The official listing identifies the English translation as issued by Noor International Center, version **1.1.2**, dated **24 June 2025**.
- QuranEnc states that translations may be downloaded and republished subject to these conditions:
  1. Do not modify, add to, or delete the content.
  2. Clearly refer to the publisher and QuranEnc.com.
  3. State the version when republishing.
  4. Retain the transcript/translation information inside the document.
  5. Notify QuranEnc of notes or recommendations on the translation.
  6. Update according to the latest version issued by QuranEnc.
  7. Do not include inappropriate advertisements when displaying the translation.

The conditions are recorded as conditional republication terms, not described as a blanket open-source licence.

## Schema-first inspection

Verbose Supabase schema inspection confirmed:

- `public.ie_source_imports.id`: UUID primary key.
- `public.ie_source_imports.source_manifest`: non-null JSONB.
- `public.ie_source_imports.updated_at`: timestamp with time zone.
- `public.ie_quran_verses.translations`: JSONB; English translation is the nested object `translations->'en'`, and the text is `translations->'en'->>'text'`.
- `public.ie_quran_verses.transliteration`: nullable text.
- `public.ie_quran_surahs.source_import_id` and `public.ie_quran_verses.source_import_id`: nullable UUID references to source imports.

No DDL or policy changes were made.

## Targeted batch reconciliation

Preflight identified exactly 12 completed English Saheeh batches:

| Measure | Result |
|---|---:|
| Completed batches | 12 |
| Imported records represented | 6,236 |
| Skipped records | 0 |
| Content hashes unavailable | 12 |
| Existing terms URLs before update | 0 |
| Existing prior-manifest snapshots before update | 0 |

The failed initial batch is a separate zero-row attempt and was not modified.

### Additive metadata update

For each of the 12 completed batches, added:

- `license_terms_url`: official QuranEnc terms page.
- `license_status`: conditional republication terms documented; not a blanket open licence.
- `license_scope`: Noor International Center English Saheeh v1.1.2 only.
- `license_terms_checked_on`: 2026-12-02.
- `license_evidence`: publisher, translation key, version, listing date, source page.
- `license_conditions`: the seven conditions stated by QuranEnc.
- `rights_review_status`: content identity not independently byte-verified because original import files are unavailable.
- `arabic_text_rights_status`: not independently established by the English-translation terms page.
- `phase17_prior_manifest_snapshot`: exact previous JSONB manifest.

No verse text, translation, footnotes, Arabic text, transliteration, source-import ID, or content hash was changed. No new import was performed.

## Direct post-write Supabase verification

| Check | Result |
|---|---:|
| Updated completed batches | 12 |
| Represented imported records | 6,236 |
| Exact prior-manifest matches | 12/12 |
| Official terms URLs recorded | 12/12 |
| Seven conditions recorded | 12/12 |
| Edition/version/publisher preserved | 12/12 |
| Content hashes still NULL | 12/12 |

### Live Qur'an coverage

| Measure | Result |
|---|---:|
| Verses | 6,236 |
| Arabic text gaps | 0 |
| Nested English text gaps | 0 |
| Edition gaps | 0 |
| Version gaps | 0 |
| Publisher gaps | 0 |
| Source URL gaps | 0 |
| Transliteration gaps | 6,236 |
| Surahs | 114 |
| Declared ayah total | 6,236 |
| Actual ayah total | 6,236 |

The nested English JSON path was used. The earlier incorrect flat path `translations->>'en'` was not used.

All 20 public `ie_*` tables have RLS enabled; disabled tables = 0. The historical Qur'an-import RLS issue was not changed.

## Post-write logs

The bounded Supabase unified-log query for 14:10–14:20 UTC returned one pgbouncer/system row and no PostgreSQL error rows in the returned result. This is a sampled result, not a comprehensive guarantee that no errors occurred.

## Vercel production at run time

- Project: `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`
- Deployment: `dpl_79Be52GPn5EjDBAWKXDYNj7BBeWU`
- Commit: `861d09c8096552219c3c4a2573dc8e3fda0896ea`
- State: READY
- Target: production
- Alias error: none
- GitHub Vercel status: success
- Independent deployment alias inventory: main application, team alias, main-branch alias
- 24-hour runtime error aggregation: no clusters
- Sampled 30-minute production error/fatal logs: no entries

These runtime observations are bounded to the queried windows.

## Change and safety boundary

- Database writes: 12 source-manifest metadata rows only.
- Imported religious-content records: 0.
- DDL/grants/policies/RLS changes: 0.
- Existing content hashes: left NULL; no hashes fabricated.
- Historical manifests: preserved exactly in 12 snapshots.
- Arabic text rights: not inferred from English translation terms.
- Authenticated reader tests: still SSO-blocked; no bypass.
- No credentials, billing changes, manual deployment, alias reassignment, or quota workaround.

## Next priorities

1. Recover the original QuranEnc import artifacts so content identity can be checked against the no-modification condition.
2. Confirm the current version listing before any future update; retain v1.1.2 until a fully reviewed migration path exists.
3. Independently establish the Arabic Quran text source and rights.
4. Continue transliteration-specific licensing review; all 6,236 database transliteration fields remain empty.
5. Continue Hadith rights/metadata, Seerah and Companion provenance, and article source-revision work.
