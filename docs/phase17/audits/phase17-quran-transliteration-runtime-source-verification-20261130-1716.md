# Phase 17 — Tanzil transliteration source-file and canonical coverage audit

**Run:** 2026-11-30 17:16 Africa/Lagos  
**Supabase:** `honsqapwikfghoubwhcf`

## Source verification

The whole-edition JSON request previously returned an empty body. This run fetched the 114 individual chapter files from `fawazahmed0/quran-api`, edition `ara-quran-la`, source ref `1`, path `editions/ara-quran-la/{surah}.json`.

Each file was parsed and every row checked for the expected Surah, sequential verse number starting at 1, and non-empty text. All 114 files passed. Total rows=6,236. Every Git blob SHA is recorded in the committed manifest; no transliteration text is bundled.

The pinned UmmahLibrary attribution at commit `2e0250d136553d0363fc00b6ef247c3cfa7e2f1a`, blob `cff4b33253ad320f06e59a079273bb7b907d5dc7`, identifies the edition as verbatim Tanzil transliteration under CC-BY-3.0. The quran-api edition catalogue blob is `4024ab3e68a6071c9d15fddc24289c706b62e2e9`. Direct Tanzil transliteration-specific confirmation was not independently obtained; the manifest and UI preserve this caveat. The repository Unlicense is not treated as a licence for the underlying third-party text.

## Direct Supabase comparison

Schema inspection confirmed:
- `ie_quran_surahs.ayah_count`: smallint;
- `ie_quran_verses.surah_number`, `ayah_number`: smallint;
- `ie_quran_verses.transliteration`: nullable text;
- `ie_quran_verses.translations`: JSONB; English text is `translations->'en'->>'text'`;
- `ie_quran_verses.source_import_id`: nullable UUID FK.

The read-only SQL embeds all 114 source counts and blob SHAs and compares them with live Surah/verse counts. Result: 114 source Surahs; 6,236 source rows; invalid SHAs=0; source/database count mismatches=0; stored verse rows=6,236; database transliteration gaps=6,236; Arabic gaps=0; nested English gaps=0.

This establishes coordinate/count consistency, not scholarly verification of transliteration pronunciation or convention.

## Runtime reader change

The Qur'an reader fetches the selected Surah from jsDelivr with raw GitHub fallback. Before display, it computes the Git blob SHA-1 over the exact response bytes (`blob {byteLength}\0{bytes}`) and compares it to the per-Surah manifest. It also checks chapter number, row count, sequential verse coordinates and non-empty text. If a fetch/hash/shape check fails, no transliteration is displayed.

The source attribution and licensing caveat appear with the text. The text is fetched live and is not stored in MIFASK or Supabase. Saved verses can retain the verified runtime transliteration.

## SQL/security/change boundary

The committed SQL has eight read-only SELECT statements covering schema, canonical counts, nested English shape, 114-file comparison, per-Surah gaps, import manifests, verse import links and RLS. No database writes, DDL, grants, policy changes or security-function changes occurred. All 20 public `ie_*` tables retain RLS. The historical Qur'an-import RLS restriction remains untouched. Authenticated browser testing remains SSO-blocked; no bypass was attempted.

## References

- [quran-api edition catalogue](https://github.com/fawazahmed0/quran-api/blob/1/editions.json)
- [quran-api transliteration files](https://github.com/fawazahmed0/quran-api/tree/1/editions/ara-quran-la)
- [Pinned UmmahLibrary attribution](https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md)
- [Tanzil](https://tanzil.net/)
- [Tanzil text licence](https://tanzil.net/docs/Text_License) — currently displays the 2007–2021 general Quran-text notice

## Next

1. Keep per-Surah blob verification; reject upstream drift.
2. Seek direct Tanzil clarification on transliteration-specific terms.
3. Test the reader only through approved SSO.
4. Do not populate database transliteration or create an import manifest until separate rights review and import approval.
5. Continue Hadith, Prophet, Seerah and Companion editorial verification.


### SQL RLS relation-filter correction

The final RLS query filters `pg_class.relkind` to ordinary/partitioned tables (`r`,`p`) so index and constraint relations whose names also begin with `ie_` are excluded. The corrected direct Supabase query returned exactly 20 public `ie_*` tables, all with RLS enabled. No policy or table setting was changed.
