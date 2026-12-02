#!/usr/bin/env node
/**
 * Build-time smoke check for internal literal links, category slugs, and
 * essential navigation entries. Dynamic href expressions are skipped because
 * their values are runtime data; route templates are checked separately.
 */
import fs from 'node:fs';
import path from 'node:path';
import { usableReferenceCount, verificationAuthorization, hasArticleContentChanged } from '../lib/editorial-reference-gate.mjs';

const root = process.cwd();
const appDir = path.join(root, 'app');
const sourceDirs = [appDir, path.join(root, 'components')].filter((d) => fs.existsSync(d));
const pageNames = new Set(['page.tsx', 'page.ts', 'page.jsx', 'page.js']);
const sourceExtensions = new Set(['.tsx', '.ts', '.jsx', '.js']);
const coreRoutes = [
  '/', '/explore', '/search', '/assistant', '/learn', '/dictionary',
  '/knowledge-graph', '/saved', '/quran', '/category/quran', '/hadith',
  '/hadith/library', '/category/hadith', '/category/prophets', '/prophets',
  '/companions', '/category/companions', '/seerah', '/category/seerah',
  '/category/fiqh', '/duas', '/adhkar', '/category/duas', '/category/aqeedah',
  '/category/history', '/category/scholars', '/category/muslim-life',
  '/category/dictionary', '/about', '/sources',
];

const requiredNavigation = [
  {
    file: path.join(root, 'components', 'Header.tsx'),
    links: ['/quran', '/duas', '/adhkar', '/hadith', '/category/prophets', '/companions', '/seerah'],
  },
  {
    file: path.join(root, 'components', 'Footer.tsx'),
    links: ['/explore', '/duas', '/adhkar', '/about', '/sources'],
  },
];

function walk(dir) {
  const files = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...walk(full));
    else files.push(full);
  }
  return files;
}

function routeFromPageFile(file) {
  const rel = path.relative(appDir, path.dirname(file)).split(path.sep);
  const segments = rel.filter((s) => !(s.startsWith('(') && s.endsWith(')')) && !s.startsWith('@'));
  return '/' + segments.join('/');
}

const routeTemplates = walk(appDir)
  .filter((file) => pageNames.has(path.basename(file)))
  .map(routeFromPageFile);

function matchesRoute(template, pathname) {
  const segments = template.split('/').filter(Boolean);
  let pattern = '^';
  for (const segment of segments) {
    if (segment.startsWith('[[...') && segment.endsWith(']]')) {
      pattern += '(?:/[^/]+)*';
    } else if (segment.startsWith('[...') && segment.endsWith(']')) {
      pattern += '(?:/[^/]+)+';
    } else if (segment.startsWith('[') && segment.endsWith(']')) {
      pattern += '/[^/]+';
    } else {
      pattern += '/' + segment.replace(/[.*+?^$()|[\]\\]/g, '\\$&');
    }
  }
  if (!segments.length) pattern = '^/';
  return new RegExp(pattern + '/?$').test(pathname);
}

const hrefPattern = /\bhref\s*=\s*(?:"([^"]+)"|'([^']+)'|\{\s*(['"])(.*?)\3\s*\})/g;
const problems = [];
const checked = new Set();
let scanned = 0;
let skippedDynamic = 0;

for (const dir of sourceDirs) {
  for (const file of walk(dir)) {
    if (!sourceExtensions.has(path.extname(file))) continue;
    const source = fs.readFileSync(file, 'utf8');
    hrefPattern.lastIndex = 0;
    let match;
    while ((match = hrefPattern.exec(source)) !== null) {
      const value = match[1] ?? match[2] ?? match[4];
      if (!value || value.includes('$' + '{')) { skippedDynamic++; continue; }
      if (!value.startsWith('/') || value.startsWith('//')) continue;
      if (/^\/(?:api|_next)(?:\/|$)/.test(value)) continue;
      const pathname = new URL(value, 'https://mifask.invalid').pathname.replace(/\/$/, '') || '/';
      if (/\.[a-z0-9]{2,5}$/i.test(pathname)) continue;
      scanned++;
      const key = pathname;
      if (checked.has(key)) continue;
      checked.add(key);
      if (!routeTemplates.some((template) => matchesRoute(template, pathname))) {
        problems.push({ file: path.relative(root, file), href: value, pathname });
      }
    }
  }
}

// Check every category slug declared in lib/content.ts against the route
// template so newly added categories cannot silently point at missing pages.
const categoriesFile = path.join(root, 'lib', 'content.ts');
if (fs.existsSync(categoriesFile)) {
  const content = fs.readFileSync(categoriesFile, 'utf8');
  const categoryBlock = content.match(/export const categories\s*:\s*Category\[\]\s*=\s*\[([\s\S]*?)\n\];/);
  if (!categoryBlock) {
    problems.push({ file: 'lib/content.ts', href: 'categories declaration', pathname: 'unparsed category list' });
  } else {
    const categoryIds = [...categoryBlock[1].matchAll(/\bid\s*:\s*['"]([^'"]+)['"]/g)].map((m) => m[1]);
    for (const slug of categoryIds) {
      const route = '/category/' + slug;
      if (!routeTemplates.some((template) => matchesRoute(template, route))) {
        problems.push({ file: 'category-inventory', href: route, pathname: route });
      }
    }
  }
}

const staticArticleSource = fs.readFileSync(categoriesFile, 'utf8');
if (!staticArticleSource.includes("verificationStatus: article.verificationStatus ?? 'unverified'")) {
  problems.push({ file: 'lib/content.ts', href: 'getArticle() fallback', pathname: 'static article detail must default to unverified' });
}
const articleDetailFile = path.join(appDir, 'article', '[slug]', 'page.tsx');
if (!fs.existsSync(articleDetailFile) || !fs.readFileSync(articleDetailFile, 'utf8').includes('article.verificationStatus&&<div')) {
  problems.push({ file: 'article-detail-verification-smoke', href: 'verification status badge', pathname: 'article detail must render explicit verification status' });
}

for (const route of coreRoutes) {
  if (!routeTemplates.some((template) => matchesRoute(template, route))) {
    problems.push({ file: 'core-route-inventory', href: route, pathname: route });
  }
}

for (const requirement of requiredNavigation) {
  if (!fs.existsSync(requirement.file)) {
    problems.push({ file: path.relative(root, requirement.file), href: 'required navigation file', pathname: 'missing file' });
    continue;
  }
  const source = fs.readFileSync(requirement.file, 'utf8');
  for (const link of requirement.links) {
    const found = source.includes('href="' + link + '"') || source.includes("href='" + link + "'");
    if (!found) problems.push({ file: path.relative(root, requirement.file), href: link, pathname: 'required navigation link missing' });
  }
}

// Guard the Seerah reference index against accidental publication of unreviewed
// event narratives/chronology and against losing canonical local Qur'an navigation.
const seerahReferenceFile = path.join(appDir, 'seerah', 'page.tsx');
if (!fs.existsSync(seerahReferenceFile)) {
  problems.push({ file: 'seerah-reference-smoke', href: 'Seerah reference index', pathname: 'missing page component' });
} else {
  const seerahSource = fs.readFileSync(seerahReferenceFile, 'utf8');
  const requiredSeerahMarkers = [
    ['reference-only page heading', 'Seerah — Qur’anic Event References'],
    ['editorial review notice', 'Reference-only index — editorial review pending'],
    ['no narrative or chronology disclosure', 'No event narratives or dates are supplied.'],
    ['not scholarly verification disclosure', 'This index is not scholarly verification.'],
    ['separate tafsir reference handling', "ref.kind === 'tafsir'"],
    ['local Qur’an reader action', 'Read in MIFASK'],
    ['stored local-reader route preference', 'ref.local_reader ||'],
    ['canonical coordinate route fallback', '`/quran?surah=${ref.surah}&ayah=${ref.ayah}`'],
    ['safe external-link attributes', 'rel="noopener noreferrer"'],
  ];
  for (const [feature, marker] of requiredSeerahMarkers) {
    if (!seerahSource.includes(marker)) {
      problems.push({ file: 'seerah-reference-smoke', href: feature, pathname: 'required reference-only/navigation safeguard missing' });
    }
  }
  const forbiddenDraftRenderers = [
    ['event description', 'event.description'],
    ['event date', 'event.event_date'],
    ['Hijri date', 'event.hijri_date'],
  ];
  for (const [feature, marker] of forbiddenDraftRenderers) {
    if (seerahSource.includes(marker)) {
      problems.push({ file: 'seerah-reference-smoke', href: feature, pathname: 'unreviewed Seerah narrative/chronology must not render on the public reference index' });
    }
  }
}

// Guard the Qur'an reader's local-search translation and completeness fallback
// against regressions. This checks implementation markers; runtime integration
// still requires a browser test with Supabase and the external fallback.
const quranReaderFile = path.join(appDir, 'quran', 'page.tsx');
if (!fs.existsSync(quranReaderFile)) {
  problems.push({ file: 'quran-reader-smoke', href: 'reader component', pathname: 'missing file' });
} else {
  const quranReaderSource = fs.readFileSync(quranReaderFile, 'utf8');
  const requiredReaderMarkers = [
    ['local Arabic search', 'ie_search_quran'],
    ['search translation lookup', 'translationByKey'],
    ['English translation display', 'className="ayah-translation"'],
    ['QuranEnc footnotes remain a string field', 'footnotes?:string'],
    ['nested English footnotes are read from translations object', "footnotes:v.translations?.en?.footnotes||''"],
    ['local dataset completeness guard', 'completeLocalData'],
    ['expected Surah ayah count guard', 'expectedAyahCount'],
    ['online fallback', 'api.alquran.cloud/v1/surah/'],
    ['read-in-context action', 'Read in context'],
    ['online search translation lookup', 'lookupOnlineTranslations'],
    ['AlQuranCloud ayah translation endpoint', 'api.alquran.cloud/v1/ayah/'],
    ['translation source attribution', 'className="ayah-translation-source"'],
    ['pinned transliteration manifest', 'quran-transliteration-manifest.json'],
    ['transliteration source blob SHA-1 verification', 'gitBlobSha1(bytes)'],
    ['transliteration Surah coordinate validation', 'row.chapter!==surahNumber'],
    ['transliteration ayah sequence validation', 'row.verse!==index+1'],
    ['explicit transliteration unavailable state', "setTransliterationStatus('unavailable')"],
    ['Alafasy audio endpoint', '/ar.alafasy'],
    ['audio HTTP response validation', 'if(!r.ok)throw new Error()'],
    ['audio stream HTTPS validation', "audioUrl.protocol==='https:'"],
    ['audio player element', 'className="ayah-audio-player"'],
    ['audio reciter attribution', 'Reciter: Mishary Rashid Alafasy. Stream source:'],
    ['audio terms link', 'https://alquran.cloud/terms-and-conditions'],
    ['audio rights-holder notice', 'Recordings remain copyrighted by their respective reciters and rights holders.'],
  ];
  for (const [feature, marker] of requiredReaderMarkers) {
    if (!quranReaderSource.includes(marker)) {
      problems.push({ file: 'quran-reader-smoke', href: feature, pathname: 'required reader feature missing' });
    }
  }

  // Validate the pinned transliteration manifest without treating its licence
  // claim as independent rights-holder confirmation.
  const transliterationManifestFile = path.join(root, 'lib', 'data', 'quran-transliteration-manifest.json');
  if (!fs.existsSync(transliterationManifestFile)) {
    problems.push({ file: 'quran-transliteration-manifest', href: 'manifest', pathname: 'pinned transliteration manifest missing' });
  } else {
    try {
      const manifest = JSON.parse(fs.readFileSync(transliterationManifestFile, 'utf8'));
      const entries = Array.isArray(manifest.surahs) ? manifest.surahs : [];
      const seenSurahs = new Set(entries.map((entry) => entry.surah));
      const validHashes = entries.every((entry) => /^[0-9a-f]{40}$/.test(entry.blobSha || ''));
      const sequentialSurahs = entries.every((entry, index) => entry.surah === index + 1);
      const validAyahCounts = entries.every((entry) => Number.isInteger(entry.ayahCount) && entry.ayahCount > 0);
      const totalAyahs = entries.reduce((sum, entry) => sum + (Number.isInteger(entry.ayahCount) ? entry.ayahCount : 0), 0);
      const validSourceUrls = [manifest.cdnBaseUrl, manifest.fallbackBaseUrl, manifest.sourceUrl, manifest.sourceUrls?.tanzilLicense]
        .every((value) => typeof value === 'string' && value.startsWith('https://'));
      if (manifest.schemaVersion !== 1 || manifest.editionId !== 'ara-quran-la' || entries.length !== 114 ||
          seenSurahs.size !== 114 || !sequentialSurahs || !validAyahCounts || totalAyahs !== 6236 ||
          !validHashes || !validSourceUrls || !/^[0-9a-f]{40}$/.test(manifest.attributionCommit || '') ||
          typeof manifest.licenseEvidenceStatus !== 'string' ||
          !manifest.licenseEvidenceStatus.includes('direct transliteration-specific confirmation has not been obtained') ||
          typeof manifest.requiredNotice !== 'string' ||
          !manifest.requiredNotice.includes('Creative Commons Attribution 3.0')) {
        problems.push({ file: 'quran-transliteration-manifest', href: 'pinned edition and licence evidence', pathname: 'manifest coverage, hashes, source URLs, attribution, or unresolved licence notice failed validation' });
      }
    } catch {
      problems.push({ file: 'quran-transliteration-manifest', href: 'JSON parse', pathname: 'manifest is not valid JSON' });
    }
  }
}

// Guard the Hadith reader's local/imported versus externally served collection contract.
const hadithLibraryFile = path.join(appDir, 'hadith', 'library', 'page.tsx');
const hadithReaderFile = path.join(appDir, 'hadith', 'library', '[collection]', 'page.tsx');
const hadithApiFile = path.join(root, 'app', 'api', 'hadith', 'route.ts');
if (!fs.existsSync(hadithLibraryFile) || !fs.existsSync(hadithReaderFile) || !fs.existsSync(hadithApiFile)) {
  problems.push({ file: 'hadith-reader-smoke', href: 'library, reader, and API route', pathname: 'required file missing' });
} else {
  const hadithLibrarySource = fs.readFileSync(hadithLibraryFile, 'utf8');
  const hadithReaderSource = fs.readFileSync(hadithReaderFile, 'utf8');
  const hadithApiSource = fs.readFileSync(hadithApiFile, 'utf8');
  const availableCollections = (hadithLibrarySource.match(/status:'Available'/g) || []).length;
  const plannedCollections = (hadithLibrarySource.match(/status:'Planned'/g) || []).length;
  if (availableCollections !== 2 || plannedCollections !== 6) {
    problems.push({ file: 'hadith-reader-smoke', href: 'collection availability labels', pathname: 'expected 2 available local collections and 6 planned local imports' });
  }
  const requiredHadithMarkers = [
    [hadithLibrarySource, 'local-copy availability notice', 'Muwatta Malik and Riyad as-Salihin are imported into MIFASK’s database'],
    [hadithLibrarySource, 'planned local-import notice', 'Other collections are still being prepared for local imports.'],
    [hadithApiSource, 'explicit collection allowlist', 'const allowed = new Set(["bukhari","muslim","abudawud","tirmidhi","nasai","ibnmajah","malik","riyad"]);'],
    [hadithApiSource, 'local database branch for Malik and Riyad', 'if (book === "malik" || book === "riyad")'],
    [hadithApiSource, 'local Hadith table query', 'localDb.from("ie_hadiths")'],
    [hadithApiSource, 'edition/source reference fields retained', 'source_refs,metadata'],
    [hadithApiSource, 'local English translation JSON field', 'row.translations?.en'],
    [hadithApiSource, 'local source dataset attribution', 'source_dataset: dataset'],
    [hadithApiSource, 'local source URL attribution', 'source_url: sourceUrl'],
    [hadithApiSource, 'external edition fallback', 'searchEdition(book, q!)'],
    [hadithReaderSource, 'missing Arabic text notice', 'Arabic text unavailable for this record.'],
    [hadithReaderSource, 'missing English translation notice', 'An English translation is not available in the returned source record for this narration.'],
    [hadithReaderSource, 'source dataset display', 'Source dataset: {sourceDataset(selected)}'],
    [hadithReaderSource, 'pinned source file link', 'Pinned source file'],
    [hadithReaderSource, 'immutable Malik source revision', 'df57907be35291c91ad6a6691180e22ca9920784'],
    [hadithReaderSource, 'upstream edition author attribution limitation', 'author as "Unknown"'],
    [hadithApiSource, 'immutable Malik English edition URL from row provenance', 'row.source_refs?.phase17_source_provenance?.edition_files?.english?.url'],
    [hadithReaderSource, 'local and external source policy distinction', 'Other collections use their configured source APIs.'],
  ];
  for (const [source, feature, marker] of requiredHadithMarkers) {
    if (!source.includes(marker)) problems.push({ file: 'hadith-reader-smoke', href: feature, pathname: 'required source/availability contract missing' });
  }
  const malikProvenanceMarkers = [
    [hadithReaderSource, 'number-only placeholder recognition', 'data.hadith_number!=null'],
    [hadithReaderSource, 'pinned Malik provenance extraction', 'r.source_refs?.phase17_source_provenance'],
    [hadithReaderSource, 'source section distinct from book/chapter numbering', 'Upstream source section (not book/chapter numbering):'],
    [hadithReaderSource, 'pinned section index link', 'Pinned section index'],
    [hadithReaderSource, 'unsectioned empty-text placeholder disclosure', 'This number is recorded by the pinned upstream source as an unsectioned placeholder with no Arabic or English text.'],
    [hadithReaderSource, 'Arabic placeholder source link', 'Arabic source record'],
    [hadithReaderSource, 'English placeholder source link', 'English source record'],
    [hadithReaderSource, 'underlying rights scope disclosure', 'Repository-level licence metadata does not independently clear underlying text/translation rights.'],
  ];
  for (const [source, feature, marker] of malikProvenanceMarkers) {
    if (!source.includes(marker)) problems.push({ file: 'hadith-reader-smoke', href: feature, pathname: 'pinned Malik provenance or placeholder disclosure missing' });
  }
  const localBranchIndex = hadithApiSource.indexOf('if (book === "malik" || book === "riyad")');
  const externalEndpointIndex = hadithApiSource.indexOf('const endpoint = number');
  if (localBranchIndex < 0 || externalEndpointIndex < 0 || localBranchIndex > externalEndpointIndex) {
    problems.push({ file: 'hadith-reader-smoke', href: 'local database branch before external API branch', pathname: 'collection routing order changed' });
  }
}

// Guard privileged import routes against provenance loss and unreviewed bulk Hadith redistribution.
const quranImportFile = path.join(root, 'app', 'api', 'admin', 'quran-import', 'route.ts');
const hadithImportFile = path.join(root, 'app', 'api', 'admin', 'hadith-import', 'route.ts');
if (!fs.existsSync(quranImportFile) || !fs.existsSync(hadithImportFile)) {
  problems.push({ file: 'import-safety-smoke', href: 'admin import routes', pathname: 'missing route' });
} else {
  const quranImportSource = fs.readFileSync(quranImportFile, 'utf8');
  const hadithImportSource = fs.readFileSync(hadithImportFile, 'utf8');
  const quranImportMarkers = [
    ['Qur\'an import explicit admin-role check', 'admin.role!=="admin"'],
    ['provider-supplied QuranEnc version requirement', 'if (!edition || typeof edition.version !== "string" || !edition.version.trim())'],
    ['QuranEnc source URL in import manifest', 'source_url:sourceUrl'],
    ['QuranEnc licence-terms URL in import manifest', 'license_terms_url:licenseTermsUrl'],
    ['unavailable QuranEnc source hash explicitly recorded', 'source_hash:null'],
    ['AlQuranCloud secondary source provenance', 'secondary_sources:[{'],
    ['per-Surah QuranEnc source URL on verses', 'source_url:`${QENC}/translation/sura/english_saheeh/${n}`'],
  ];
  for (const [feature, marker] of quranImportMarkers) {
    if (!quranImportSource.includes(marker)) problems.push({ file: 'quran-import-safety-smoke', href: feature, pathname: 'required provenance guard missing' });
  }
  const quranSurahPreflightIndex = quranImportSource.indexOf('db.from("ie_quran_surahs").select("surah_number")');
  const quranVersePreflightIndex = quranImportSource.indexOf('db.from("ie_quran_verses").select("surah_number,ayah_number")');
  const quranConflictResponseIndex = quranImportSource.indexOf('code:"QURAN_IMPORT_OVERLAP_BLOCKED"');
  const quranImportRecordInsertIndex = quranImportSource.indexOf('db.from("ie_source_imports").insert({');
  const quranSurahUpsertIndex = quranImportSource.indexOf('db.from("ie_quran_surahs").upsert(metaRows');
  const quranVerseUpsertIndex = quranImportSource.indexOf('db.from("ie_quran_verses").upsert(batch');
  if (
    quranSurahPreflightIndex < 0 ||
    quranVersePreflightIndex < 0 ||
    quranConflictResponseIndex < 0 ||
    quranImportRecordInsertIndex < 0 ||
    quranSurahUpsertIndex < 0 ||
    quranVerseUpsertIndex < 0 ||
    quranSurahPreflightIndex > quranImportRecordInsertIndex ||
    quranVersePreflightIndex > quranImportRecordInsertIndex ||
    quranConflictResponseIndex > quranImportRecordInsertIndex ||
    quranImportRecordInsertIndex > quranSurahUpsertIndex ||
    quranImportRecordInsertIndex > quranVerseUpsertIndex
  ) {
    problems.push({ file: 'quran-import-overlap-smoke', href: 'existing-range preflight before import creation/upserts', pathname: 'Qur\'an re-import must be blocked before any import record or content write' });
  }
  if (!quranImportSource.includes('This preflight blocks ordinary sequential re-imports; it is not an atomic')) {
    problems.push({ file: 'quran-import-overlap-smoke', href: 'concurrency limitation disclosure', pathname: 'preflight must not be misrepresented as an atomic concurrency lock' });
  }

  const hadithImportMarkers = [
    ['Hadith import explicit admin-role check', 'adminRow.role!=="admin"'],
    ['Hadith redistribution rights gate', 'MIFASK_HADITH_IMPORT_RIGHTS_CONFIRMED'],
    ['pinned Malik source revision', '@df57907be35291c91ad6a6691180e22ca9920784/editions'],
    ['pinned Riyad source revision', '/hadith-json/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_book/other_books/riyad_assalihin.json'],
    ['unresolved underlying text rights recorded', 'rights_review_status:"unresolved"'],
    ['unavailable Hadith source hash explicitly recorded', 'source_hash:null'],
  ];
  for (const [feature, marker] of hadithImportMarkers) {
    if (!hadithImportSource.includes(marker)) problems.push({ file: 'hadith-import-safety-smoke', href: feature, pathname: 'required rights/provenance guard missing' });
  }
  const quranAdminCheckIndex = quranImportSource.indexOf('if(adminError||!admin?.active||admin.role!=="admin")');
  const quranUpstreamFetchIndex = quranImportSource.indexOf('const [surahList,translationList]=await Promise.all([');
  if (quranAdminCheckIndex < 0 || quranUpstreamFetchIndex < 0 || quranAdminCheckIndex > quranUpstreamFetchIndex) {
    problems.push({ file: 'quran-import-safety-smoke', href: 'admin role check before upstream fetch', pathname: 'unsafe import authorization order' });
  }
  const hadithAdminCheckIndex = hadithImportSource.indexOf('if(adminErr||!adminRow?.active||adminRow.role!=="admin")');
  const rightsGateIndex = hadithImportSource.indexOf('if (process.env.MIFASK_HADITH_IMPORT_RIGHTS_CONFIRMED !== "true")');
  const upstreamFetchIndex = hadithImportSource.indexOf('const [malikArabic,malikEnglish,riyadData]=await Promise.all([');
  if (hadithAdminCheckIndex < 0 || rightsGateIndex < 0 || upstreamFetchIndex < 0 || hadithAdminCheckIndex > rightsGateIndex || rightsGateIndex > upstreamFetchIndex) {
    problems.push({ file: 'hadith-import-safety-smoke', href: 'admin and rights gates before upstream fetch', pathname: 'unsafe import authorization order' });
  }
}

// Guard the editorial integrity audit against regressions in linked-source
// coverage. Textual reference strings are not substitutes for source records.
const adminPageFile = path.join(root, 'app', 'admin', 'page.tsx');
const editorialIntegrityFile = path.join(root, 'components', 'EditorialIntegrity.tsx');
const datasetAuditFile = path.join(root, 'components', 'EncyclopediaDatasetAudit.tsx');
if (!fs.existsSync(adminPageFile) || !fs.existsSync(editorialIntegrityFile) || !fs.existsSync(datasetAuditFile)) {
  problems.push({ file: 'editorial-source-smoke', href: 'integrity audit components', pathname: 'missing file' });
} else {
  const adminSource = fs.readFileSync(adminPageFile, 'utf8');
  const editorialSource = fs.readFileSync(editorialIntegrityFile, 'utf8');
  const datasetAuditSource = fs.readFileSync(datasetAuditFile, 'utf8');
  const requiredEditorialMarkers = [
    [adminSource, 'linked-source query', "from('ie_article_sources')"],
    [adminSource, 'linked-source count attached to articles', 'source_count'],
    [editorialSource, 'linked-source coverage summary', 'Linked source records:'],
    [editorialSource, 'text-only citation warning', 'textual references alone are not source records'],
    [editorialSource, 'verified articles source-link check', 'Verified article has fewer than two linked source records'],
    [datasetAuditSource, 'missing article source-link audit', 'Articles missing linked source records'],
    [datasetAuditSource, 'companion source-link audit', 'Companion reference articles missing linked source records'],
    [adminSource, 'CMS role allowlist', "['admin','editor','reviewer'].includes(data?.role||'')"],
    [adminSource, 'article write capability aligned with reviewer RLS', "const canEdit = role === 'admin' || role === 'editor' || role === 'reviewer';"],
    [adminSource, 'admin-only import capability', "const canImport = role === 'admin';"],
    [adminSource, 'admin-only analytics capability', "const canViewAnalytics = role === 'admin';"],
    [adminSource, 'article save role guard', "Your CMS role does not permit article changes."],
    [adminSource, 'workflow change role guard', "Your CMS role does not permit workflow changes."],
    [adminSource, 'role-gated import controls', '{canImport&&<>'],
    [adminSource, 'role-gated analytics tab', 'canViewAnalytics&&<button'],
    [adminSource, 'analytics content access guard', "tab==='analytics'?canViewAnalytics?"],
    [adminSource, 'clear cached analytics on role downgrade', "if(!canViewAnalytics){setAnalyticsRows([]);if(tab==='analytics')setTab('overview');}"],
  ];
  for (const [source, feature, marker] of requiredEditorialMarkers) {
    if (!source.includes(marker)) problems.push({ file: 'editorial-source-smoke', href: feature, pathname: 'required editorial audit feature missing' });
  }

  // Article edits and workflow changes must use one authenticated transaction
  // that captures the pre-change article and every linked source before updating.
  const quickStatusStart = adminSource.indexOf('async function quickStatus(');
  const quickStatusEnd = adminSource.indexOf('\n  const shown=', quickStatusStart);
  const quickStatusSource = quickStatusStart >= 0 && quickStatusEnd > quickStatusStart
    ? adminSource.slice(quickStatusStart, quickStatusEnd)
    : '';
  if (!quickStatusSource.includes("supabase.rpc('ie_update_article_with_revision'") ||
      !quickStatusSource.includes('p_expected_updated_at:old.updated_at') ||
      !quickStatusSource.includes("p_change_note:'Workflow status change: '+old.status+' → '+status") ||
      quickStatusSource.includes(".from('ie_article_revisions').insert(") ||
      quickStatusSource.includes(".from('ie_articles').update(")) {
    problems.push({ file: 'editorial-source-smoke', href: 'workflow atomic source-aware revision', pathname: 'workflow changes must use the authenticated atomic revision RPC with an expected updated_at value' });
  }

  const saveStart = adminSource.indexOf('async function save(');
  const saveEnd = adminSource.indexOf('\n  async function loadAnalytics', saveStart);
  const saveSource = saveStart >= 0 && saveEnd > saveStart ? adminSource.slice(saveStart, saveEnd) : '';
  if (!saveSource.includes("supabase.rpc('ie_update_article_with_revision'") ||
      !saveSource.includes('p_article_payload:payload') ||
      !saveSource.includes('p_expected_updated_at:old.updated_at') ||
      saveSource.includes(".from('ie_article_revisions').insert(") ||
      saveSource.includes(".from('ie_articles').update(")) {
    problems.push({ file: 'editorial-source-smoke', href: 'article edit atomic source-aware revision', pathname: 'article edits must use the authenticated atomic revision RPC rather than separate revision and update requests' });
  }

  if (adminSource.includes('captureArticleSourceSnapshot') ||
      !adminSource.includes('r.snapshot?.source_links') ||
      !adminSource.includes('Legacy revision: linked-source relationships were not captured.')) {
    problems.push({ file: 'editorial-source-smoke', href: 'revision source history display', pathname: 'client-side source capture must be removed while source-aware and legacy history display remain' });
  }

  const atomicRevisionMigrationFile = path.join(root, 'supabase', 'migrations', '20261202193628_phase17_atomic_article_revision_source_snapshots.sql');
  const serviceRoleRevokeMigrationFile = path.join(root, 'supabase', 'migrations', '20261202194011_phase17_revoke_service_role_article_revision_rpc.sql');
  if (!fs.existsSync(atomicRevisionMigrationFile) || !fs.existsSync(serviceRoleRevokeMigrationFile)) {
    problems.push({ file: 'editorial-source-smoke', href: 'atomic revision migrations', pathname: 'atomic RPC or service-role revoke migration missing' });
  } else {
    const atomicRevisionMigration = fs.readFileSync(atomicRevisionMigrationFile, 'utf8');
    const serviceRoleRevokeMigration = fs.readFileSync(serviceRoleRevokeMigrationFile, 'utf8');
    const requiredAtomicMarkers = [
      'CREATE UNIQUE INDEX ie_article_revisions_article_revision_number_uidx',
      'CREATE FUNCTION public.ie_update_article_with_revision',
      'SECURITY INVOKER',
      "SET search_path = ''",
      'FOR UPDATE',
      'source_links_snapshot_version',
      'v_source_link_count',
      'jsonb_array_length(v_source_links) <> v_source_link_count',
      'INSERT INTO public.ie_article_revisions',
      'UPDATE public.ie_articles',
      'GRANT EXECUTE ON FUNCTION public.ie_update_article_with_revision',
      'TO authenticated',
    ];
    for (const marker of requiredAtomicMarkers) {
      if (!atomicRevisionMigration.includes(marker)) {
        problems.push({ file: 'editorial-source-smoke', href: 'atomic revision transaction', pathname: 'migration missing required lock, source snapshot, transaction or invoker security marker: ' + marker });
      }
    }
    if (!serviceRoleRevokeMigration.includes('REVOKE ALL ON FUNCTION public.ie_update_article_with_revision') ||
        !serviceRoleRevokeMigration.includes('FROM service_role')) {
      problems.push({ file: 'editorial-source-smoke', href: 'atomic revision service-role boundary', pathname: 'service_role EXECUTE revoke migration missing' });
    }
  }

  if (!adminSource.includes('r.snapshot?.source_links') || !adminSource.includes('Legacy revision: linked-source relationships were not captured.')) {
    problems.push({ file: 'editorial-source-smoke', href: 'revision source history display', pathname: 'source snapshot details and legacy history notice missing' });
  }
}

// Legacy published/unverified rows remain visible only with an explicit
// not-verified badge and the article-level editorial limitation notice.
const articlePageFile = path.join(appDir, 'article', '[slug]', 'page.tsx');
const publishedContentFile = path.join(root, 'lib', 'published-content.ts');
if (!fs.existsSync(articlePageFile) || !fs.existsSync(publishedContentFile)) {
  problems.push({ file: 'published-article-review-smoke', href: 'article page and published-content loader', pathname: 'required file missing' });
} else {
  const articlePageSource = fs.readFileSync(articlePageFile, 'utf8');
  const publishedContentSource = fs.readFileSync(publishedContentFile, 'utf8');
  const requiredPublishedReviewMarkers = [
    [publishedContentSource, 'published-only database query', ".eq('status','published')"],
    [publishedContentSource, 'verification status propagated to reader', "verificationStatus:row.verification_status||'unverified'"],
    [articlePageSource, 'unverified badge text', 'Sources not yet verified'],
    [articlePageSource, 'editorial limitations notice', 'not a fatwa or a claim of scholarly consensus'],
  ];
  for (const [source, feature, marker] of requiredPublishedReviewMarkers) {
    if (!source.includes(marker)) {
      problems.push({ file: 'published-article-review-smoke', href: feature, pathname: 'legacy published review disclosure missing' });
    }
  }
}

// Keep the Adhkar route in a review-only holding state until source rights,
// classification mapping, and editorial review are approved. This is a
// static publication-boundary guard, not an authenticated browser test.
const adhkarPageFile = path.join(appDir, 'adhkar', 'page.tsx');
if (!fs.existsSync(adhkarPageFile)) {
  problems.push({ file: 'adhkar-review-smoke', href: 'holding page', pathname: 'missing file' });
} else {
  const adhkarPageSource = fs.readFileSync(adhkarPageFile, 'utf8');
  const requiredAdhkarDisclosures = [
    ['source-rights limitation', 'repository-level licence does not by itself establish redistribution rights'],
    ['morning/evening classification reconciliation', 'upstream distinction between entries intended for the morning, the evening, or both has now been reconciled and preserved'],
    ['content withholding notice', 'Adhkar entries are not displayed on this page yet.'],
    ['scholarly review disclosure', 'independently scholarly verified'],
    ['separate Qur’anic Supplications link', 'href="/duas"'],
    ['Qur’an reader link', 'href="/quran"'],
    ['sources and methodology link', 'href="/sources"'],
  ];
  for (const [feature, marker] of requiredAdhkarDisclosures) {
    if (!adhkarPageSource.includes(marker)) {
      problems.push({ file: 'adhkar-review-smoke', href: feature, pathname: 'required review disclosure or navigation link missing' });
    }
  }
  const forbiddenAdhkarExposureMarkers = [
    ['direct Adhkar table reference', 'ie_adhkar'],
    ['Adhkar API request', '/api/adhkar'],
    ['client-side data fetch', 'fetch('],
    ['Supabase client initialization', 'createClient('],
  ];
  for (const [feature, marker] of forbiddenAdhkarExposureMarkers) {
    if (adhkarPageSource.includes(marker)) {
      problems.push({ file: 'adhkar-review-smoke', href: feature, pathname: 'review-only route must not query or render stored Adhkar records before approval' });
    }
  }
}

// Guard Qur'anic supplication reference metadata against JSON-shape regressions.
// Live Supabase audit confirms metadata.quran_reference is an object with numeric
// Surah/Ayah coordinates; the page must retain the local reader deep link.
const duasPageFile = path.join(appDir, 'duas', 'page.tsx');
if (!fs.existsSync(duasPageFile)) {
  problems.push({ file: 'dua-reference-smoke', href: 'Qur’anic supplication page', pathname: 'missing page' });
} else {
  const duasPageSource = fs.readFileSync(duasPageFile, 'utf8');
  const requiredDuaMarkers = [
    ['object-shaped Surah coordinate typing', 'quran_reference as { surah?: number; ayah?: number }'],
    ['object-shaped Surah sort lookup', 'const ar = a.metadata?.quran_reference as { surah?: number; ayah?: number } | undefined;'],
    ['object-shaped Ayah sort lookup', 'const br = b.metadata?.quran_reference as { surah?: number; ayah?: number } | undefined;'],
    ['object-shaped reader reference lookup', 'const ref = dua.metadata?.quran_reference as { surah?: number; ayah?: number } | undefined;'],
    ['local Qur’an reader deep link', '`/quran?surah=${ref.surah}&ayah=${ref.ayah}`'],
    ['string translation compatibility', "if (typeof value === 'string') return value;"],
    ['object translation text extraction', "return value?.text || '';"],
    ['unavailable reference fallback', 'Qur’an reference unavailable'],
    ['QuranEnc edition attribution', 'QuranEnc — English Saheeh, Noor International Center, version 1.1.2.'],
  ];
  for (const [feature, marker] of requiredDuaMarkers) {
    if (!duasPageSource.includes(marker)) {
      problems.push({ file: 'dua-reference-smoke', href: feature, pathname: 'required Dua reference/translation contract missing' });
    }
  }
}

// Guard Prophet reference presentation against repeated raw JSONB entries
// producing duplicate verse links. The database records remain untouched.
const prophetsIndexFile = path.join(appDir, 'prophets', 'page.tsx');
if (!fs.existsSync(prophetsIndexFile)) {
  problems.push({ file: 'prophet-reference-smoke', href: 'Prophet reference index', pathname: 'missing page' });
} else {
  const prophetsIndexSource = fs.readFileSync(prophetsIndexFile, 'utf8');
  const requiredProphetReferenceMarkers = [
    ['coordinate grouping helper', 'function groupReferences(refs: ProphetReference[] | null)'],
    ['per-Prophet Surah/Ayah grouping key', '`${ref.surah}:${ref.ayah}`'],
    ['unique external reference URLs', 'externalUrls: Array.from(new Set('],
    ['one canonical local reader link per coordinate', '`/quran?surah=${ref.surah}&ayah=${ref.ayah}`'],
    ['source-entry count disclosure', 'Source-index entries for this verse:'],
    ['source-record variant disclosure', 'Distinct source-record variants retained:'],
    ['raw source preservation disclosure', 'Raw source records remain unchanged; editorial review is pending.'],
    ['grouped reference rendering', 'references.map((ref) => ('],
  ];
  for (const [feature, marker] of requiredProphetReferenceMarkers) {
    if (!prophetsIndexSource.includes(marker)) {
      problems.push({ file: 'prophet-reference-smoke', href: feature, pathname: 'required reference grouping/preservation marker missing' });
    }
  }
  if (prophetsIndexSource.includes('(prophet.quran_references || []).map(')) {
    problems.push({ file: 'prophet-reference-smoke', href: 'raw Prophet reference list mapping', pathname: 'raw duplicate references must be grouped for presentation' });
  }
}


 // Guard the Riyad reader's per-record chapter provenance link. The database
 // stores source_refs as an object; only exact pinned chapter paths at the
 // reviewed commit may be exposed as links. This does not imply redistribution rights.
const hadithProvenanceReaderFile = path.join(appDir, 'hadith', 'library', '[collection]', 'page.tsx');
if (!fs.existsSync(hadithProvenanceReaderFile)) {
  problems.push({ file: 'hadith-source-provenance-smoke', href: 'Hadith collection reader', pathname: 'missing page' });
} else {
  const hadithProvenanceReaderSource = fs.readFileSync(hadithProvenanceReaderFile, 'utf8');
  const requiredHadithSourceMarkers = [
    ['object-shaped Riyad source provenance', 'phase17_chapter_source'],
    ['pinned upstream commit', '70b83d6d21995bb32f8d7271cd75501be5a922a'],
    ['restricted chapter JSON filename validation', 'allowedFile=/^(?:introduction|[1-9]|1[0-9])[.]json$/'],
    ['exact pinned raw-source URL validation', 'raw.githubusercontent.com/AhmedBaset/hadith-json/'],
    ['database number range validation', 'recordNumber<p.db_hadith_number_first||recordNumber>p.db_hadith_number_last'],
    ['upstream chapter provenance disclosure', 'Upstream chapter file (source provenance; not a local book-number claim):'],
    ['pinned chapter file link label', 'Pinned chapter JSON'],
    ['Riyad redistribution rights warning', 'redistribution rights remain unresolved'],
  ];
  for (const [feature, marker] of requiredHadithSourceMarkers) {
    if (!hadithProvenanceReaderSource.includes(marker)) {
      problems.push({ file: 'hadith-source-provenance-smoke', href: feature, pathname: 'pinned source provenance validation or reader disclosure missing' });
    }
  }
}

// Verify the per-Surah transliteration manifest and its immutable source pins.
const quranTransliterationManifestFile = path.join(root, 'lib', 'data', 'quran-transliteration-manifest.json');
if (!fs.existsSync(quranTransliterationManifestFile)) {
  problems.push({ file: 'quran-transliteration-smoke', href: 'source manifest', pathname: 'missing pinned transliteration manifest' });
} else {
  try {
    const manifest = JSON.parse(fs.readFileSync(quranTransliterationManifestFile, 'utf8'));
    const entries = Array.isArray(manifest.surahs) ? manifest.surahs : [];
    const totalAyahs = entries.reduce((sum, entry) => sum + (Number(entry.ayahCount) || 0), 0);
    if (manifest.editionId !== 'ara-quran-la') problems.push({ file: 'quran-transliteration-smoke', href: 'edition id', pathname: 'unexpected transliteration edition' });
    if (entries.length !== 114 || new Set(entries.map((entry) => entry.surah)).size !== 114) problems.push({ file: 'quran-transliteration-smoke', href: '114 Surah manifest', pathname: 'manifest must contain 114 unique Surahs' });
    if (totalAyahs !== 6236) problems.push({ file: 'quran-transliteration-smoke', href: '6,236 verse inventory', pathname: 'manifest ayah total mismatch' });
    if (entries.some((entry, index) => entry.surah !== index + 1 || !Number.isInteger(entry.ayahCount) || entry.ayahCount < 1 || !/^[0-9a-f]{40}$/.test(entry.blobSha || ''))) problems.push({ file: 'quran-transliteration-smoke', href: 'per-Surah blob pins', pathname: 'invalid Surah order, ayah count or Git blob SHA' });
    if (manifest.attributionCommit !== '2e0250d136553d0363fc00b6ef247c3cfa7e2f1a' || manifest.licenseClaim !== 'CC-BY-3.0') problems.push({ file: 'quran-transliteration-smoke', href: 'pinned attribution evidence', pathname: 'source attribution pin or license claim changed' });
  } catch {
    problems.push({ file: 'quran-transliteration-smoke', href: 'manifest JSON', pathname: 'invalid JSON' });
  }
}
const quranTransliterationReaderFile = path.join(appDir, 'quran', 'page.tsx');
if (fs.existsSync(quranTransliterationReaderFile)) {
  const quranTransliterationReaderSource = fs.readFileSync(quranTransliterationReaderFile, 'utf8');
  const requiredTransliterationMarkers = [
    ['Git blob SHA verification', "crypto.subtle.digest('SHA-1'"],
    ['per-Surah source validation', 'fetchVerifiedTransliteration'],
    ['CDN source path', 'cdnBaseUrl'],
    ['fallback source path', 'fallbackBaseUrl'],
    ['transliteration status disclosure', "transliterationStatus==='unavailable'"],
    ['Tanzil attribution', 'Tanzil Project'],
    ['CC BY attribution caveat', 'Direct Tanzil clarification has not been independently obtained'],
    ['source notice mismatch disclosure', '2007–2021 notice'],
    ['no local data import disclosure', 'it is not stored in MIFASK'],
  ];
  for (const [feature, marker] of requiredTransliterationMarkers) if (!quranTransliterationReaderSource.includes(marker)) problems.push({ file: 'quran-transliteration-smoke', href: feature, pathname: 'required runtime validation or attribution marker missing' });
} else {
  problems.push({ file: 'quran-transliteration-smoke', href: 'Qur’an reader', pathname: 'missing reader component' });
}

const editorialReferenceGateCases = [
  { label: 'Qur’an chapter and ayah locator', refs: ['Qur’an 9:40'], expected: 1 },
  { label: 'numbered Hadith collection locator', refs: ['Riyad as-Salihin 1468'], expected: 1 },
  { label: 'bibliographic volume and page locator', refs: ["Ibn Sa’d, al-Tabaqat, II, 336, 346"], expected: 1 },
  { label: 'specific encyclopedia article URL', refs: ['Mustafa Fayda, “Aishe,” TDV, https://islamansiklopedisi.org.tr/aise'], expected: 1 },
  { label: 'generic collection title', refs: ['Sahih al-Bukhari — reports on Uthman'], expected: 0 },
  { label: 'generic collection landing URL', refs: ['Sahih al-Bukhari https://sunnah.com/bukhari'], expected: 0 },
  { label: 'generic Qur’an landing URL', refs: ['The Qur’an https://quran.com'], expected: 0 },
  { label: 'no-direct-verse placeholder', refs: ['Qur’an: no direct verse naming Ammar identified; avoid inferred verse link.'], expected: 0 },
  { label: 'pending source-audit placeholder', refs: ['Hadith links: exact report-level selection pending source audit.'], expected: 0 },
  { label: 'review-tagged locator', refs: ['Riyad as-Salihin 1468 — source pointer; review'], expected: 0 },
  { label: 'duplicate exact citation', refs: ['Qur’an 9:40', 'Qur’an 9:40'], expected: 1 },
];
for (const testCase of editorialReferenceGateCases) {
  const actual = usableReferenceCount(testCase.refs);
  if (actual !== testCase.expected) problems.push({ file: 'editorial-reference-gate-smoke', href: testCase.label, pathname: 'expected ' + testCase.expected + ' usable references, received ' + actual });
}

const verificationAuthorizationCases = [
  { label: 'admin cannot newly verify', role: 'admin', status: 'verified', currentStatus: 'unverified', email: 'admin@example.com', contentChanged: true, expected: false },
  { label: 'editor cannot mark reviewed', role: 'editor', status: 'reviewed', currentStatus: 'unverified', email: 'editor@example.com', contentChanged: true, expected: false },
  { label: 'reviewer can mark sources checked', role: 'reviewer', status: 'sources_checked', currentStatus: 'unverified', email: 'reviewer@example.com', contentChanged: true, expected: true },
  { label: 'reviewer can mark reviewed', role: 'reviewer', status: 'reviewed', currentStatus: 'unverified', email: 'reviewer@example.com', contentChanged: true, expected: true },
  { label: 'reviewer verification binds authenticated email', role: 'reviewer', status: 'verified', currentStatus: 'unverified', email: 'reviewer@example.com', contentChanged: true, expected: true, verifiedBy: 'reviewer@example.com' },
  { label: 'reviewer cannot verify without authenticated email', role: 'reviewer', status: 'verified', currentStatus: 'unverified', email: '', contentChanged: true, expected: false },
  { label: 'non-reviewer preserves unchanged verified state', role: 'admin', status: 'verified', currentStatus: 'verified', email: 'admin@example.com', contentChanged: false, expected: true, preserveExisting: true },
  { label: 'non-reviewer cannot preserve verified state after content change', role: 'admin', status: 'verified', currentStatus: 'verified', email: 'admin@example.com', contentChanged: true, expected: false },
  { label: 'editor can explicitly reset to unverified', role: 'editor', status: 'unverified', currentStatus: 'verified', email: 'editor@example.com', contentChanged: true, expected: true },
];
for (const testCase of verificationAuthorizationCases) {
  const actual = verificationAuthorization({
    role: testCase.role,
    requestedStatus: testCase.status,
    currentStatus: testCase.currentStatus,
    authenticatedEmail: testCase.email,
    contentChanged: testCase.contentChanged,
  });
  if (actual.allowed !== testCase.expected) problems.push({ file: 'verification-authorization-smoke', href: testCase.label, pathname: 'authorization result mismatch' });
  if (testCase.verifiedBy && actual.verifiedBy !== testCase.verifiedBy) problems.push({ file: 'verification-authorization-smoke', href: testCase.label, pathname: 'verified_by is not bound to authenticated reviewer email' });
  if (testCase.preserveExisting && !actual.preserveExisting) problems.push({ file: 'verification-authorization-smoke', href: testCase.label, pathname: 'existing verification metadata should be preserved' });
}

const unchangedArticle = {
  title: 'Example', slug: 'example', summary: null, category_id: null,
  content: ['Original text'], arabic_text: null,
  reference_texts: ['Qur’an 1:1'], featured: false,
};
if (hasArticleContentChanged(unchangedArticle, { ...unchangedArticle, featured: true })) problems.push({ file: 'verification-content-change-smoke', href: 'metadata-only change', pathname: 'should not invalidate scholarly verification' });
if (!hasArticleContentChanged(unchangedArticle, { ...unchangedArticle, content: ['Changed text'] })) problems.push({ file: 'verification-content-change-smoke', href: 'article body change', pathname: 'must invalidate prior verification' });
if (!hasArticleContentChanged(unchangedArticle, { ...unchangedArticle, reference_texts: ['Qur’an 1:2'] })) problems.push({ file: 'verification-content-change-smoke', href: 'reference change', pathname: 'must invalidate prior verification' });

const reviewerWorkflowAdminFile = path.join(appDir, 'admin', 'page.tsx');
if (!fs.existsSync(reviewerWorkflowAdminFile)) {
  problems.push({ file: 'verification-workflow-smoke', href: 'CMS admin page', pathname: 'missing admin page' });
} else {
  const reviewerWorkflowAdminSource = fs.readFileSync(reviewerWorkflowAdminFile, 'utf8');
  const requiredVerificationMarkers = [
    ['authenticated reviewer authorization', 'verificationAuthorization({role,requestedStatus:form.verification_status'],
    ['content-change detection', 'hasArticleContentChanged(old,payload)'],
    ['verified actor from authenticated email', 'payload.verified_by=verificationAuth.verifiedBy'],
    ['reviewer-only status options', 'disabled={!canVerify}'],
    ['read-only reviewer identity', 'readOnly disabled'],
    ['bootstrap identity query includes display name', "select('user_id,active,role,display_name')"],
    ['published content re-review guard', 'Content changes to a published article must move it to review or draft'],
    ['fresh verification notes after content changes', 'A reviewer must record new verification notes'],
    ['authenticated verification required for publication', '!old.verified_by?.trim()||!old.verified_at'],
  ];
  for (const [feature, marker] of requiredVerificationMarkers) if (!reviewerWorkflowAdminSource.includes(marker)) problems.push({ file: 'verification-workflow-smoke', href: feature, pathname: 'required CMS verification safeguard missing' });
}

if (problems.length) {
  console.error('Route/navigation smoke check FAILED:');
  for (const item of problems.slice(0, 30)) console.error('- ' + item.file + ': ' + item.href + ' -> ' + item.pathname);
  if (problems.length > 30) console.error('… and ' + (problems.length - 30) + ' more');
  process.exit(1);
}
console.log('Route/navigation smoke check passed: ' + scanned + ' internal literal links, ' + checked.size + ' unique targets, ' + routeTemplates.length + ' route templates, ' + skippedDynamic + ' dynamic hrefs skipped, required header/footer links present, category slugs checked.');
