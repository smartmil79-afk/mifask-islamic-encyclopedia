# Phase 17 — Article source orphan and revision snapshot integrity audit

**Run:** 1 December 2026, 06:06 Africa/Lagos  
**Repository:** `smartmil79-afk/mifask-islamic-encyclopedia`, branch `main`  
**Supabase project:** `honsqapwikfghoubwhcf`  
**Scope:** Read-only reconciliation of article verification state, source catalog linkage, revision snapshots, import hash provenance and encyclopedia RLS.

## Results

### Articles and source relationships

- Articles: 43; published: 2; scholarly verified: 0.
- Current article rows with non-NULL `verified_by`: 0; with non-NULL `verified_at`: 0.
- Article/source links: 70; distinct article/source pairs: 70.
- Dangling source links: 0; citation-detail gaps: 0.
- Source catalog: 56 rows; 2 NULL-URL placeholders; 0 non-HTTPS URLs; 5 unlinked source rows.

The five unlinked source records were inspected individually:
1. Two generic book placeholders (Hadith sciences; Tafsir/Seerah) explicitly state that exact works, editions, authors and locators have not been identified. They must not be cited or treated as verified.
2. Jaguar16 Open Hadith Data is a structured-metadata candidate only. Its notes distinguish CC0 structured data from English translations sourced from Sunnah.com whose redistribution rights are not cleared. Its release assets were not field-level matched in this run; no import or article link was made.
3. Qur'an 24:11 is a reference pointer for the Ifk passage. Its note correctly says Aisha is a contextual association and is not named in those verses. It remains an editorial pointer, not proof of a claim.
4. Tanzil English transliteration is a licensing-review candidate; MIFASK redistribution permission remains unconfirmed. No import or article link was made.

These records remain unlinked. No automatic source-to-article relationship was inferred.

### Revision snapshot integrity

- Revision rows: 35 across 28 articles.
- NULL snapshots: 0; non-object snapshots: 0.
- All 35 snapshots contain `content`, `title`, `reference_texts` and `verification_status` keys.
- All 35 have historical status `unverified`.
- 27 contain non-empty verification notes.
- 0 have a non-NULL `verified_by` value; 0 have a non-NULL `verified_at` value.
- 14 snapshots contain the `verified_by` key and 14 contain `verified_at`, but those values are NULL. Key presence is not reviewer evidence.
- Revision numbers: 35 valid positive numbers; duplicate (article_id, revision_number) pairs: 0.
- Snapshot shape is not fully uniform: summary appears in 30, Arabic text in 16, tags in 20, source_ids in 5. The existing snapshots are retained as historical records; no backfill or rewrite was attempted.

### Import provenance

- Import manifests: 18.
- NULL `content_hash`: 18.
- NULL/JSON-null manifests: 0.
- Two manifests contain a `source_hash` key; all 18 have empty or absent source_hash values.
- No hashes were derived from current database content or fabricated retrospectively.

### Security

- Public `ie_*` tables: 20.
- RLS enabled: 20.
- RLS disabled: 0.
- No DDL, policy, grant, RLS or data changes were made.

## Execution evidence

The schema was inspected first using verbose Supabase table metadata. The exact columns used by the eight committed SELECT statements were confirmed:
- `ie_articles`: `status`, `verification_status`, `verified_by`, `verified_at`.
- `ie_article_sources`: `article_id`, `source_id`, `citation_detail`.
- `ie_sources`: `source_type`, `title`, `citation`, `url`, `notes`, `reliability_note`.
- `ie_article_revisions`: `article_id`, `revision_number`, `snapshot`.
- `ie_source_imports`: `content_hash`, `source_manifest`.

The SQL file was committed, fetched back from GitHub, split into eight statements and executed individually against Supabase. All eight returned successfully. The statements are SELECT-only.

A Supabase unified-log query for 2026-12-01 04:55–05:08 UTC returned three pgbouncer log rows only. The first exploratory query used a non-existent top-level `level` field and returned an UNKNOWN_IDENTIFIER error; the corrected query read `log_attributes['level']`. The three returned pgbouncer rows had no level value. This is not a comprehensive zero-error database-log result.

## Vercel production

- Latest main commit at start: `2b3c053e95ae404c4ee348b7b5775e45a26a4313`.
- Git-integrated deployment: `dpl_BYPMjT7MmdmssEWZddUNzUMS4Xux`.
- Exact deployment SHA matches main; state `READY`; target `production`; `aliasError=null`.
- Deployment alias inventory lists all three official aliases: main application, team alias and main-branch alias.
- Runtime error aggregation (24h): no clusters.
- Production error/fatal runtime logs (sampled 30m): no entries.
- These are scoped observations, not proof of zero defects.

## Change boundary and next steps

Database writes=0; imports=0; DDL=0; policies/grants/RLS changes=0; content and revision snapshots unchanged. No SSO bypass, credentials, billing changes, manual deployment promotion, alias reassignment or quota workaround.

Next:
1. Keep all 43 articles unverified until qualified review.
2. Keep the five unlinked source records unlinked until exact works, rights and article relevance are independently established.
3. Treat historical revision key presence separately from non-NULL reviewer evidence.
4. Recover original source artifacts before adding import hashes.
5. Continue approved SSO-gated reader/CMS regression when access is available.
