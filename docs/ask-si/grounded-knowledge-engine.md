# Ask SI — Grounded Islamic Knowledge Engine

## Goal

Ask SI must answer the user's actual question, not merely return quotations. It should provide clear original explanations, practical steps when requested, and traceable Qur'an/Hadith/encyclopedia references from MIFASK's own database.

## Current database baseline (read-only audit, 2 Dec 2026)

The connected MIFASK Supabase project was inspected read-only:
- Qur'an: 114 surahs and 6,236 verses.
- Hadith: 3,754 records across Muwatta Malik (1,858) and Riyad as-Salihin (1,896).
- Duas: 40 records.
- Adhkar: 34 records.
- Published encyclopedia articles: 2.

This means Ask SI can search multiple internal sources, but the current Hadith library is not yet the full six major collections. The assistant must not imply otherwise.

## Answer design

1. **Understand the request:** identify the subject and classify the intent (definition, procedure, evidence, comparison, or general explanation).
2. **Explain first:** provide an original, plain-language answer before listing source references.
3. **Give practical structure:** for how-to questions, provide numbered steps in a useful order.
4. **Separate obligation from recommended practice:** distinguish Qur'anic/core requirements from Sunnah/adab details and avoid implying that every detail has identical legal status in all madhhabs.
5. **Retrieve evidence:** check exact MIFASK Qur'an verse and Hadith records and link directly to the internal reader.
6. **Show source status:** if a reference is absent, incomplete, or lacks grading/provenance, say so. Never invent a hadith number, grading, translation, or scholarly consensus.
7. **Handle differences:** explain recognised differences at a high level and ask which madhhab the user follows only when the answer materially depends on it.
8. **Refuse false certainty:** for personal fatwas, complex family/financial matters, medical questions, or disputed rulings, provide general educational context and recommend a qualified scholar.

## Initial structured topic: Wudu

The first curated topic supports:
- “What is wudu?” — gives an original definition and distinguishes wudu from ghusl.
- “How do I perform wudu?” — gives a practical ordered guide.
- “Evidence for wudu” — surfaces Qur'an 5:6 and 4:43 and relevant MIFASK Hadith references.

The guide distinguishes the principal acts stated in Qur'an 5:6 from additional actions in the reported Sunnah description. It flags differences among schools concerning intention, Bismillah, sequence, continuity, and the extent of the head wiped.

MIFASK's stored Muwatta Malik Hadith 32 English translation is incomplete at the end. The chatbot therefore displays the reference as a database match but explicitly flags the record as incomplete; it must not quote the missing ending or claim that the current text is a complete narration. Hadith 33 and 34 are separately listed for nasal rinsing.

The Bismillah instruction is included as recommended practice with a note that legal status differs. Do not attribute a specific Bismillah narration or grading until an exact, complete, source-checked record is present in MIFASK.

## Next content batches

Prioritise high-frequency worship questions with original, reviewed topic guides:
- Taharah: wudu, ghusl, tayammum, najasah.
- Salah: prerequisites, times, step-by-step prayer, congregation, common mistakes.
- Fasting: intention, what invalidates fasting, exemptions, suhur and iftar.
- Zakah: meaning, eligible wealth, recipients, calculation examples.
- Hajj and Umrah: sequence, pillars, obligations, common practical questions.
- Duas and adhkar: meaning, occasions, pronunciation and exact source references.
- Aqeedah, Seerah, Prophets, Islamic manners and family life.

Each topic should have aliases, common question intents, an original explanation, structured steps/conditions where appropriate, source references, scholarly-scope notes, reviewer and verification status.

## Acceptance tests

- “What is wudu?” returns a definition, not only quotations.
- “How can I perform wudu?” returns ordered steps and identifies which are core versus recommended.
- The answer includes Qur'an 5:6 and links to the local Qur'an reader.
- The answer includes relevant MIFASK Hadith references and does not invent grading.
- The answer flags the incomplete stored English text for Muwatta Malik 32.
- “How do I make tayammum?” must not be answered using the wudu procedure; it needs its own reviewed guide.
- “Does touching a spouse break wudu?” must not return a single universal ruling; it must surface recognised madhhab differences and source context.
- If no reviewed guide or reliable evidence is found, Ask SI says it does not yet have enough verified material.

## Current implementation boundary

The code change introduces the structured topic model and the first Wudu answer path. The generic fallback searches MIFASK's own article, Qur'an, and Hadith records and displays them as related sources; it does not yet generate a full free-form answer for every topic. More reviewed topic guides and an approved generation layer are needed before calling Ask SI a comprehensive Islamic chatbot.

No Supabase schema or production data was modified by this work.
