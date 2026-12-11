# Uploaded MIFASK site — feature audit

Source: user-provided `mifask-site (4).zip`, inspected 11 December 2026. The archive contains a static site under `site/`, with `index.html`, `quran.html`, eight Hadith HTML readers, PWA manifest, service worker and two app icons. The HTML files embed large inline scripts and compressed data; the upload is not a modular Next.js codebase.

## Feature inventory from the uploaded home page

- Prayer times, prayer alerts, Qibla direction and all-prayer-times view.
- Qur’an: 114-surah reader, Arabic, transliteration, English/Hausa translations, audio, verse of the day, bookmarks and reading planner.
- Hadith readers: Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jamiʿ al-Tirmidhi, Sunan al-Nasa’i, Sunan Ibn Majah, Muwatta Malik and Forty Hadith.
- Azkar, duas and Qur’anic protection verses.
- Arabic learning lessons and vocabulary practice.
- Fiqh summaries and four Sunni madhhabs.
- Ask Islamic Assistant.
- Zakat, inheritance, Diya and Fidyah calculators.
- New Muslim introduction, Hijri date conversion, Allah’s names, Tajweed, prophets and Seerah.
- Quizzes, children’s learning, progress, a Q&A library and Surah guide.
- Local preferences and offline/PWA support.

## Integration status

The existing Next.js application already has dedicated routes for Qur’an, Hadith, duas, adhkar, Arabic learning, Fiqh categories, Ask SI, prophets, Seerah, reminders, saved content, search, cross-references and the knowledge graph. A new `/toolkit` page exposes these existing modules in one workspace and identifies additional tools as in development rather than pretending they are already implemented.

## Validation requirements before porting source content

1. Extract and inspect embedded datasets separately from UI code.
2. Preserve translation edition, collection, book/chapter, numbering and source provenance.
3. Confirm data completeness and licensing before importing.
4. Do not infer Hadith grading or universal numbering from a reader label.
5. Review fiqh, inheritance, zakat, diya and fidyah calculations with qualified domain reviewers.
6. Rebuild features as modular Next.js components; do not copy the 28 MB static archive wholesale into production assets.
