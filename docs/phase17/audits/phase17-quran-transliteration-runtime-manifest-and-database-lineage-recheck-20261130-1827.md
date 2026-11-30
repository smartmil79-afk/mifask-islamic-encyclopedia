# Phase 17 evidence — Qur'an transliteration manifest and database lineage recheck

**Run:** 2026-11-30 18:27 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`  
**Pre-run production/main commit:** `9cc2f3f571ab420a00ec82ae500227cb8d33d775`  
**Pre-run status blob:** `d23be0e0ceccfd9e712d101a0ebe06e2113e0caf`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Vercel project:** `prj_L7pZ4eDx1kM6plWkl7W8or3V3BAE`

## Scope and schema-first review

Inspected verbose Supabase table definitions and then queried `information_schema.columns` for `ie_quran_surahs`, `ie_quran_verses` and `ie_source_imports`.

Relevant confirmed types:
- `ie_quran_verses.transliteration`: nullable TEXT.
- `ie_quran_verses.translations`: non-null JSONB.
- `ie_quran_verses.audio_urls`: non-null JSONB.
- `ie_quran_verses.source_import_id`: nullable UUID FK to `ie_source_imports(id)`.
- `ie_quran_surahs.ayah_count`: nullable SMALLINT.
- `ie_source_imports.source_manifest`: non-null JSONB.
- `ie_source_imports.content_hash`: nullable TEXT.

No DDL, policy, grant or schema changes.

## GitHub source manifest recheck

Fetched `lib/data/quran-transliteration-manifest.json` from the repository default branch. Blob SHA: `de0bbfe4d0c707d230cd357436ad1a1d5076dcd6`.

Static manifest validation:
- Edition: `ara-quran-la`.
- Entries: 114.
- Unique Surah numbers: 114.
- Surah sequence: 1–114, no gaps.
- Declared Ayah total: 6,236.
- Every entry has a valid 40-character lowercase hexadecimal Git blob SHA.
- Pinned UmmahLibrary attribution commit: `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`.
- Licence clarification remains unresolved: pinned UmmahLibrary attribution identifies the verbatim Tanzil-derived edition as CC-BY-3.0, but its notice year range differs from Tanzil's current general text-licence page. No database import was approved.

Independently fetched three upstream files from `fawazahmed0/quran-api`, ref `1`, and compared GitHub's returned blob SHA and JSON structure with the committed manifest:

| Surah | Manifest Ayahs | Fetched Ayahs | Manifest blob == GitHub blob |
|---:|---:|---:|---|
| 1 | 7 | 7 | Yes |
| 2 | 286 | 286 | Yes |
| 114 | 6 | 6 | Yes |

For each sample, chapter number, first/last verse coordinates and non-empty transliteration text were present. This is a three-file spot-check in this run, not a new 114-file re-download. The prior full-run reconciliation remains separately documented.

## Direct Supabase results

Five committed read-only SELECT statements were executed individually after the SQL file was fetched back from GitHub and checked for the expected statements.

1. **Verse coverage:** 6,236 rows; stored database transliteration=0; Arabic gaps=0; nested English text rows=6,236; distinct linked import batches=12; missing source_import_id=0.
2. **Surah inventory:** 114 rows; first=1; last=114; declared Ayah total=6,236; Arabic-name gaps=0; invalid Ayah counts=0.
3. **Quran-related import manifests:** 13 rows matched the query, comprising 12 QuranEnc batch manifests plus the Prophet, Seerah and Qur'anic supplication reference/import manifests. QuranEnc batch totals are 6,236 imported, zero skipped across 12 completed batches; one separate failed initial batch has zero total/imported/skipped and zero linked verses. All 13 returned manifests have NULL content_hash; no hashes were fabricated.
4. **Transliteration import lineage:** zero `ie_source_imports` rows match `%translit%` or `ara-quran-la`. The current transliteration remains runtime-fetched from the pinned source manifest, not imported into Supabase.
5. **Project RLS:** 20 public `ie_*` ordinary/partitioned tables; 20 RLS-enabled; zero RLS-disabled.

The English text audit correctly uses `translations->'en'->>'text'`, not `translations->>'en'`.

## Vercel production

Direct project/deployment lookup:
- Latest deployment: `dpl_ERfvY4dXY8Jejoy5xYHXR1tkmCKz`.
- State: READY.
- Target: production.
- Exact Git SHA: `9cc2f3f571ab420a00ec82ae500227cb8d33d775`.
- Alias error: null.
- Independent deployment alias inventory contains all three official aliases: main application, team alias and main-branch alias.

Runtime error aggregation for 24 hours returned no clusters. Sampled production error/fatal logs for the latest 30 minutes returned no entries. These are scoped observations, not proof of zero defects.

## Change boundary

- Supabase writes: 0.
- Data imports/backfills: 0.
- DDL/RLS/grant/policy changes: 0.
- Transliteration text stored in Supabase: 0.
- Historical hashes or revision snapshots fabricated: 0.
- Credentials, billing changes, manual deployment promotions, alias reassignment or quota workarounds: none.
- Authenticated reader testing remains SSO-blocked; no bypass attempted.
- Historical Qur'an-import RLS issue remains untouched.

## Next steps

1. Keep runtime transliteration separate from database import until direct Tanzil transliteration-specific licensing clarification is obtained.
2. Re-run all 114 pinned source-file checks if the source manifest or CDN provider changes.
3. Preserve the 12 QuranEnc batch manifests and missing historical content hashes; recover original artifacts before any hash backfill.
4. Continue Hadith licensing/metadata and Prophet, Seerah and Companion editorial verification.
5. Complete real reader verification only through approved SSO access.
