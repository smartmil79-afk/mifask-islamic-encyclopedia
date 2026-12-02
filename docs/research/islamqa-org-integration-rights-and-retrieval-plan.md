# IslamQA.org integration — rights-aware retrieval plan

**Status:** Discovery integration only. No IslamQA.org answer text has been copied, indexed, embedded, or imported into Supabase.

## What the source site provides

IslamQA.org describes itself as a repository of Islamic answers collected from official websites of scholars and Islamic educational institutions. Its About page reports more than 93,950 Q&A and says it does not issue answers itself; it archives answers from multiple sources. Its catalogue groups answers across Hanafi, Shafi'i, Maliki, and Hanbali scholarship and lists contributing institutions and scholars.

Primary source pages:
- https://islamqa.org/
- https://islamqa.org/about/
- https://islamqa.org/sites/
- https://islamqa.org/contact-us/

## Important editorial and rights constraints

- The source archive is not a single mufti or one unified legal methodology. Each answer must retain its named scholar/institution, original source, and madhhab where available.
- The site's public pages state that answers are collected from official scholar/institution websites and that IslamQA.org is not affiliated with the indexed sites. A copy hosted on IslamQA.org may itself originate from a separate rights holder.
- The pages inspected did not establish an open content licence, API, or blanket permission for bulk extraction, republication, embedding, vector indexing, or commercial/AI reuse.
- Therefore, do not scrape or bulk-import full answer bodies, images, or attachments. Obtain written permission from IslamQA.org and, where required, the originating scholars/institutions before copying, storing, embedding, summarising at scale, or redistributing answer text.
- Until permission is confirmed, use only a user-initiated link to IslamQA.org's own search and ordinary source attribution. Do not represent external search results as MIFASK-owned or MIFASK-reviewed content.

## Proposed Ask SI architecture after permission

1. **Source registry:** store source site, original scholar/institution, madhhab, canonical answer URL, title, topic tags, language, publication/update dates, rights basis, ingestion date, and review status.
2. **Permission gate:** every source/collection must have an explicit rights record defining permitted storage, excerpts, embeddings, model context use, display, caching, and attribution.
3. **Controlled ingestion:** use an official API/export/feed or a permission-approved method, with rate limits, deduplication, canonical URLs, update checks, and takedown handling.
4. **Search and retrieval:** index only permitted content. Retrieve a small number of relevant passages and preserve the answer's original scope and conditions.
5. **Answer presentation:** label scholar, institution, madhhab, original date, and source link. Clearly distinguish a source's ruling from MIFASK explanation. Never merge conflicting rulings into a false consensus.
6. **Safety and uncertainty:** if the question is personal, complex, or high-impact, explain that Ask SI is a research aid and direct the user to a qualified scholar. Do not issue a new fatwa or infer a ruling unsupported by retrieved sources.
7. **Editorial review:** maintain separate statuses for imported, rights-cleared, source-checked, scholar-reviewed, and published. Search relevance must never imply religious verification.

## Work included in this change

Ask SI now offers a user-initiated IslamQA.org topic-search link alongside MIFASK's own retrieved results. It opens IslamQA.org in a new tab and explains that answers come from different scholars/institutions and that users should check the madhhab and original source.

## Not done

- No IslamQA.org answer bodies were fetched or copied into MIFASK.
- No external fatwa records or embeddings were written to Supabase.
- No production database or deployed site was changed by this repository commit alone.
- The link is a discovery bridge, not a live API integration or a claim of permission.

## Permission request

Use the site's contact channel to request written permission and technical guidance for a limited pilot. Ask specifically whether MIFASK may:
- index question titles and canonical URLs;
- store full answer text and metadata;
- create embeddings and use answer passages as AI retrieval context;
- show excerpts or summaries in Ask SI;
- cache content and refresh it;
- include answers from each originating scholar/institution, and under what attribution and takedown conditions.

Do not start full-content ingestion until the applicable rights holders confirm the permitted uses in writing.
