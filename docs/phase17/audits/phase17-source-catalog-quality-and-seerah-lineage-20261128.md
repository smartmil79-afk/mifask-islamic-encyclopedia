# Phase 17 — Source catalog quality and Seerah import-lineage audit

**Date:** 2026-11-28, 22:35 Africa/Lagos  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** Read-only source-catalog quality, article-source links, and Seerah import-lineage reconciliation.

## Method

The verbose Supabase schema inventory was inspected before authoring the audit. Confirmed columns:

- `ie_sources`: `id`, `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`, `created_at`.
- `ie_article_sources`: `article_id`, `source_id`, `citation_detail`.
- `ie_source_imports`: `id`, `source_name`, `source_site`, `source_path`, `dataset_key`, `import_version`, `status`, `records_total`, `records_imported`, `records_skipped`, `content_hash`, `notes`, `source_manifest`, timestamps.
- `ie_seerah_events`: `id`, `title`, `source_refs`, `metadata`, `source_import_id`, `updated_at`.

The committed SQL file was fetched back from GitHub and executed directly against Supabase. A focused aggregate query was then executed separately to retain the source-quality summary result. No database rows, schema, grants, policies, or RLS settings were changed.

## Source catalog quality — direct Supabase results

| Measure | Result |
|---|---:|
| Source catalog rows | 56 |
| Non-null URL values with an HTTP(S) scheme prefix (prefix-only check) | 54 |
| Explicit NULL-URL placeholders | 2 |
| Blank URL strings | 0 |
| Non-HTTP(S) non-empty URLs | 0 |
| Blank citation fields | 0 |
| Blank reliability-note fields | 0 |
| Duplicate normalized URL groups | 0 |
| Article-source links | 70 |
| Links without citation detail | 0 |
| Sources linked to articles | 51 |
| Unlinked source records | 5 |

Source-type distribution:

| Type | Rows |
|---|---:|
| Website | 24 |
| Hadith | 16 |
| Qur'an | 8 |
| Scholar | 6 |
| Book | 2 |

The two NULL-URL rows are intentionally documented placeholders, not malformed links. The catalog contains no duplicate normalized URL strings. The URL check validates the HTTP(S) prefix only; it does not test remote reachability or fully parse every URI. All 70 article-source relationships have non-empty citation detail.

## Five unlinked source records — classification

1. **Introductory Hadith Sciences References** — explicit placeholder; no specific work, author, edition, or locator identified. Keep unlinked and do not cite until completed.
2. **Recognized Tafsir and Seerah references** — explicit placeholder; no specific work, author, edition, or locator identified. Keep unlinked and do not cite until completed.
3. **Jaguar16 Open Hadith Data — metadata candidate** — candidate for structured metadata only. Its source note limits the CC0 claim to structured metadata, warns that completeness/correctness are not guaranteed, and says collection/number alignment is still required. No field-level reconciliation or import was performed. No English translations should be imported on this evidence.
4. **Qur'an 24:11** — reference pointer only; its reliability note explicitly requires editorial/source review. No article association was inferred.
5. **Tanzil — English Transliteration (license review pending)** — source page candidate only. The source record itself states that transliteration rights are not cleared for MIFASK distribution. No transliteration data was imported.

The five unlinked rows are therefore not automatically defects. They are intentionally staged research/placeholder records with explicit notes. Do not delete or attach them merely to increase linkage counts.

## Seerah import-lineage reconciliation

The schema-first audit found nine Seerah event rows. The only matching source-import manifest has:

- Dataset key: `seerah-quran-reference-index-v1`.
- Status: `completed`.
- `records_total=3`.
- `records_imported=3`.
- `records_skipped=0`.
- Declared `reference_count=5`.
- `content_hash=NULL`.

Exactly three event rows currently reference that manifest:

- `quran-event-ahzab` — Al-Ahzab / Al-Khandaq.
- `quran-event-badr` — Badr.
- `quran-event-uhud` — Uhud.

Six event rows have no `source_import_id`:

- `quran-event-conquest`
- `quran-event-hijrah`
- `quran-event-hudaybiyyah`
- `quran-event-hunayn`
- `quran-event-isra`
- `quran-event-tabuk`

Each of those six retains one structured source-reference object, and their metadata remains `needs_editorial_review` / `not_scholarly_verified`.

The manifest proves only a three-row import operation. Its declared reference count of five is not evidence that all nine events were imported. No historical import IDs were inferred from similar titles or reference URLs. These six relationships remain provenance gaps until original source artifacts or an approved, explicitly post-hoc provenance workflow establish them.

## Decision and safeguards

- Preserve all 56 source records and 70 article-source links.
- Keep the two NULL-URL placeholders explicit and unlinked.
- Keep the three research candidates unlinked until their stated evidence gates are met.
- Do not assign source-import IDs to the six Seerah events from title similarity.
- Do not fabricate content hashes; the source-import ledger's existing NULL hashes remain unchanged.
- No Hadith, Qur'an, Tafsir, transliteration, or Seerah text was imported or modified.
- No database writes, DDL, migrations, grants, policies, or RLS changes were performed.
- The historical Qur'an-import RLS restriction remains unchanged.
- Authenticated reader/CMS testing remains SSO-blocked; no bypass was attempted.

## Artifacts

- SQL audit: [phase17-source-catalog-quality-and-seerah-lineage-20261128.sql](./phase17-source-catalog-quality-and-seerah-lineage-20261128.sql)
- SQL file blob SHA: `3722c36d01062087741976c6eec52178baf46318`
- SQL creation commit: `4263f32b6f07d8de237e46cae1b75c973611c35c`

## Next actions

1. Recover original source artifacts for the six unlinked Seerah rows, or keep the gaps explicit.
2. Complete the two placeholder book citations with exact work/edition/author/locator evidence before linking.
3. Reconcile the Jaguar16 metadata candidate against exact collection/number identifiers before any use.
4. Keep Tanzil transliteration blocked pending edition-specific redistribution terms and approval.
5. Continue Hadith rights/metadata review and Qur'an transliteration/audio licensing work.
