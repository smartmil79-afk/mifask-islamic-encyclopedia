# Phase 17 — Hadith source provenance and reader-link audit

**Run:** 29 November 2026, 23:51 Africa/Lagos  
**Supabase project:** honsqapwikfghoubwhcf  
**Repository:** smartmil79-afk/mifask-islamic-encyclopedia  
**Pre-run main:** 8bed287ef57c0e5edf778d1ae9dba74ab93125e3

## Scope and schema-first review

Verbose public-schema inspection confirmed the exact columns and RLS state before querying:

- `ie_hadiths`: collection_key, hadith_number, book_number, chapter_number, chapter_title, arabic, translations (JSONB), narrator, grading (JSONB), source_refs (JSONB), metadata (JSONB), source_import_id.
- `ie_source_imports`: source_name, source_site, source_path, dataset_key, import_version, status, records_total, records_imported, records_skipped, content_hash, source_manifest (JSONB), timestamps.
- `ie_hadith_books`: collection_key, book_number, name, name_arabic, metadata, source_import_id.

All 20 public encyclopedia tables remain RLS-enabled. No DDL, policy or grant changes were made.

## Direct Supabase findings

### Collection completeness

| Field | Muwatta Malik (1,858) | Riyad as-Salihin (1,896) |
|---|---:|---:|
| Arabic text gaps | 29 | 0 |
| English text gaps | 40 | 0 |
| Narrator gaps | 1,858 | 11 |
| Book number gaps | 1,858 | 1,896 |
| Chapter number gaps | 1,858 | 0 |
| Chapter title gaps | 1,858 | 0 |
| Empty grading JSON objects | 1,858 | 1,896 |
| Empty source_refs objects | 0 | 0 |

The English field shape was directly verified: translations->'en' is a JSON string for all 3,754 records. The outer translations field is JSONB object-shaped. This confirms that the correct check is translations->>'en' and not an assumption that the nested English value is an object.

### Per-record source references

Both collections have object-shaped source_refs, with number, dataset, edition and source_url present on every row. All source numbers match hadith_number; all source URLs are HTTPS; each collection has one distinct source URL. No source_refs record is empty or malformed.

- Malik: 1,858/1,858 rows also have phase17_source_provenance.
- Riyad: 0/1,896 rows have phase17_source_provenance. Its edition field nevertheless embeds the pinned source commit 70b83d6d21995bb32f8d7271cd75501be5a922a.
- Every Malik row uses one pinned source revision, df57907be35291c91ad6a6691180e22ca9920784.
- The Malik provenance index marks 1,856 records as matched to the pinned section index and two as upstream unsectioned empty-text placeholders.

### Muwatta Malik placeholder evidence

The only two placeholder records are 958 and 1090. Both have zero Arabic characters and zero English characters in Supabase. Their provenance includes pinned Arabic and English per-record URLs and blob SHAs, and explicitly records that both texts were empty in the pinned upstream source. The reader already labels these as placeholders and does not fabricate replacement text.

### Metadata and grading

All 3,754 records have non-empty metadata objects, but none has dedicated edition, version, publisher, source_url, license or copyright keys in metadata. Edition and source URLs are separately preserved in source_refs. All 3,754 grading objects are empty. No grading or narrator data was inferred.

## Upstream rights and attribution review

### Fawaz Ahmed Hadith API — Muwatta Malik

The exact pinned repository revision is df57907be35291c91ad6a6691180e22ca9920784.

- The pinned LICENSE file exists and declares Unlicense (blob fdddb29aa445bf3d6a5d843d6dd77e10a9f99657).
- The pinned editions.json file (blob 99895d90a23d9b96e8cce0de1fc1b7510abc3165) lists both ara-malik and eng-malik with author "Unknown", blank source and blank comments.
- The per-row provenance already records that repository-level Unlicense is retained as provenance only and does not independently establish rights to the underlying Arabic text or English translation.
- The repository References.md contains a Malik-related bibliographic line but does not explicitly identify the author/rights holder of the eng-malik translation.
- The source import manifest does not contain a dedicated rights-review object, content hash or source hash. The row-level provenance does contain source revision, file URLs, blob SHAs and the rights-scope caution.

**Decision:** Do not treat the repository Unlicense as clearance for the underlying text or translation. Do not add a named translator. Keep grading and narrator fields unfilled unless separately sourced.

### AhmedBaset hadith-json — Riyad as-Salihin

The pinned revision is 70b83d6d21995bb32f8d7271cd75501be5a922a.

- The pinned README describes the 50,884-record dataset as scraped from Sunnah.com.
- The source import manifest retains phase17_source_rights_review.status = unresolved and states that the repository snapshot must not be treated as granting redistribution rights.
- The edition string and imported_from metadata preserve the pinned source file and revision.
- No per-row phase17_source_provenance object exists in the current Riyad rows; the manifest-level rights review remains the controlling evidence.

**Decision:** No new Riyad text, narrator, grading or book metadata imports until rights and source mapping are independently established.

## Reader implementation review and safe remediation

The current Hadith API route uses local Supabase copies for Malik and Riyad. For Malik, it previously returned a mutable branch URL (tree/1/editions) as the reader's source_url, despite each row already carrying an immutable pinned raw English edition URL. The collection page also linked to the mutable branch.

The code change in this run:

1. Uses the stored pinned English edition URL from source_refs.phase17_source_provenance.edition_files.english.url for Malik records, with the prior branch link only as a fallback if that provenance is absent.
2. Pins the Malik source-information link to commit df57907be35291c91ad6a6691180e22ca9920784.
3. Labels the displayed link "Pinned source file" to avoid implying that the full edition file is an individual Hadith URL.
4. Adds a source-policy note that the upstream catalogue names the Arabic and English edition author as "Unknown" and that no named translator attribution or underlying rights clearance is asserted.

Riyad continues to use its existing pinned source file. No Hadith content or database metadata was changed.

## SQL execution

The ten read-only statements in the companion SQL file were executed individually against Supabase after schema inspection. All ten returned successfully. The statements cover manifest keys, collection gaps, JSON shape, source_refs fields, boundary records, rights metadata, per-row metadata keys, pinned provenance and exact placeholder records.

No database writes occurred; therefore no write-triggered logs were expected. Security and performance advisors were inspected; existing warnings remain unchanged.

## Change boundary

- No Hadith text, narrator, grading, book number, chapter number, chapter title or metadata was modified.
- No import, source-import relationship, hash, revision snapshot, schema, DDL, RLS policy, grant or permission was changed.
- No credentials, billing settings, deployment settings or aliases were changed.
- Authenticated reader/CMS regression remains SSO-blocked; no bypass was attempted.
- The historical Qur'an-import RLS issue remains untouched.

## Next priorities

1. Obtain rights-holder/translator clarification for the English Muwatta Malik edition.
2. Resolve the Riyad rights review and preserve its pinned-source provenance.
3. Investigate a separately sourced narrator and grading dataset only after licensing and edition mapping.
4. Reconcile Malik book/chapter metadata against a verified edition-specific index; do not equate source sections with book numbering.
5. Recover historical import artifacts before adding historical hashes.
6. Complete authenticated reader/CMS regression only when approved SSO access is available.


## Post-commit build validation and smoke-contract correction

The first Git-integrated deployment for code commit 6a10e70be4a6ad6de9b731f28a4f4a8861ca6d1a reached Vercel state ERROR at the prebuild route/navigation smoke step. Build event evidence shows the only reported blocker was the existing Hadith smoke marker expecting the literal label "Source record" after the UI was intentionally made more precise with "Pinned source file". The command stopped before Next.js compilation, so this is a static test-contract mismatch, not evidence of a runtime failure.

The smoke test is updated to require the new "Pinned source file" label and additionally assert the immutable Malik source revision, the upstream "Unknown" edition-author disclosure, and the use of the per-row pinned English edition URL. This preserves the source-link integrity guard while matching the corrected UI wording. The remediation is committed separately; its Vercel build and aliases must be verified independently. The failed deployment is not promoted and is not treated as production.
