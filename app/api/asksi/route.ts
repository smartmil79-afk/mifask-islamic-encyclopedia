import { NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";

export const runtime = "nodejs";
export const revalidate = 300;

const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
const supabaseKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
const db = supabaseUrl && supabaseKey
  ? createClient(supabaseUrl, supabaseKey, { auth: { persistSession: false } })
  : null;

type Hit = { kind: "article" | "quran" | "hadith" | "external"; title: string; text: string; url: string; source: string; reference?: string; grade?: string; attribution?: string; };
const TOPICS: Array<{ match: RegExp; terms: string[] }> = [
  { match: /\b(wudu|wudhu|ablution|wash before prayer)\b/i, terms: ["wudu", "ablution", "wash", "purification", "prayer"] },
  { match: /\b(salah|salat|sallah|prayer|namaz)\b/i, terms: ["salah", "salat", "prayer", "worship", "bow", "prostrate"] },
  { match: /\b(fast|fasting|sawm|saum|ramadan|ramadhan)\b/i, terms: ["fasting", "fast", "sawm", "ramadan", "eat", "drink"] },
  { match: /\b(nullif|break|invalidate).{0,30}\b(fast|fasting)\b|\b(what|which).{0,30}\b(break|invalidate|nullif).{0,20}\b(fast|fasting)\b/i, terms: ["fasting", "eat", "drink", "sexual", "menstruation", "vomit"] },
  { match: /\b(zakat| zakah)\b/i, terms: ["zakat", "charity", "alms"] },
  { match: /\b(hajj|umrah)\b/i, terms: ["hajj", "pilgrimage", "umrah"] },
  { match: /\b(tayammum)\b/i, terms: ["tayammum", "purification", "prayer"] },
];
function expand(q: string) {
  const terms = new Set<string>([q.trim()]);
  for (const topic of TOPICS) if (topic.match.test(q)) topic.terms.forEach(t => terms.add(t));
  const tokens = q.toLowerCase().replace(/[^\p{L}\p{N}\s]/gu, " ").split(/\s+/).filter(t => t.length > 2);
  tokens.slice(0, 4).forEach(t => terms.add(t));
  return [...terms].slice(0, 8);
}
function flatten(value: any): string {
  if (typeof value === "string") {
    const trimmed = value.trim();
    if ((trimmed.startsWith("{") && trimmed.endsWith("}")) || (trimmed.startsWith("[") && trimmed.endsWith("]"))) {
      try {
        const parsed = JSON.parse(trimmed);
        if (parsed && typeof parsed === "object" && !Array.isArray(parsed) && typeof parsed.text === "string") return parsed.text;
        return flatten(parsed);
      } catch { return value; }
    }
    return value;
  }
  if (Array.isArray(value)) return value.map(flatten).filter(Boolean).join(" ");
  if (value && typeof value === "object") {
    if (typeof value.text === "string") return value.text;
    return Object.values(value).map(flatten).filter(Boolean).join(" ");
  }
  return "";
}
function score(text: string, terms: string[]) {
  const hay = text.toLowerCase();
  return terms.reduce((n, term) => n + (hay.includes(term.toLowerCase()) ? (term.includes(" ") ? 4 : 1) : 0), 0);
}

function topicAnswer(question: string): string | undefined {
  if (/\b(wudu|wudhu|ablution)\b/i.test(question)) return "Wudu is the ritual washing performed before salah when purification is required. The Qur’an (5:6) names the main washing actions: wash the face, wash the arms up to the elbows, wipe the head, and wash the feet up to the ankles. The Prophet’s Sunnah explains the fuller practice, including washing the hands, rinsing the mouth and nose, and performing the actions in order. The exact ruling on each detail can differ between schools of law.";
  if (/\b(salah|salat|sallah|namaz|prayer)\b/i.test(question)) return "Salah is the prescribed ritual prayer and one of the central acts of worship in Islam. Muslims perform five obligatory prayers each day. It includes standing, recitation, bowing and prostration, with remembrance and supplication. The Qur’an commands believers to establish prayer (for example, 2:43); details of how to pray are taught in the Prophet’s Sunnah.";
  if (/\b(fast|fasting|sawm|saum|ramadan|ramadhan)\b/i.test(question) && /\b(nullif|break|invalidate|what|which|does)\b/i.test(question)) return "The clearest, generally recognised nullifiers of the fast include deliberately eating or drinking and sexual intercourse during the fasting hours. Menstruation and postnatal bleeding also prevent a woman from continuing the fast; those days are made up later. Other cases—such as deliberate vomiting, medical treatments, and actions done forgetfully or under compulsion—have detailed rulings and differences among jurists. Do not assume every disputed case invalidates the fast; check the evidence and the school of law you follow.";
  return undefined;
}
async function externalHadith(terms: string[]): Promise<Hit[]> {
  const phrases = [...new Set(terms.map(t => t.trim()).filter(t => t.length >= 3 && t.length <= 120))].slice(0, 5);
  for (const phrase of phrases) {
    try {
      const url = "https://hadeethenc.com/api/v1/hadeeths/search/?phrase=" + encodeURIComponent(phrase) + "&language=en";
      const response = await fetch(url, { signal: AbortSignal.timeout(7000), next: { revalidate: 3600 } });
      if (response.status === 204 || response.status === 404 || !response.ok) continue;
      const payload = await response.json();
      const rows = Array.isArray(payload) ? payload : Array.isArray(payload?.data) ? payload.data : [];
      if (!rows.length) continue;
      const details = await Promise.all(rows.slice(0, 4).map(async (row: any) => {
        try {
          const detailResponse = await fetch("https://hadeethenc.com/api/v1/hadeeths/one/?id=" + encodeURIComponent(String(row.id)) + "&language=en", { signal: AbortSignal.timeout(7000), next: { revalidate: 86400 } });
          if (!detailResponse.ok) return row;
          return await detailResponse.json();
        } catch { return row; }
      }));
      const hits = details.map((row: any) => ({
        kind: "external" as const,
        title: String(row.title || "Hadith explanation"),
        text: [row.hadeeth || row.hadith_text || row.text, row.explanation].filter(Boolean).join("\n\n"),
        url: "https://hadeethenc.com/en/browse/hadith/" + encodeURIComponent(String(row.id)),
        source: "HadeethEnc.com",
        reference: row.reference || undefined,
        grade: row.grade || undefined,
        attribution: row.attribution || undefined,
      })).filter((h: Hit) => h.text);
      if (hits.length) return hits;
    } catch { /* try the next phrase */ }
  }
  return [];
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const question = String(body?.question || "").trim().slice(0, 300);
    if (question.length < 3) return NextResponse.json({ error: "Please enter a little more detail." }, { status: 400 });
    const terms = expand(question);
    const hits: Hit[] = [];

    if (db) {
      const queryTerms = [...new Set(terms.flatMap(term => term.toLowerCase().split(/\s+/)).filter(term => term.length >= 3))].slice(0, 8);
      const safePattern = (term: string) => "%" + term.replace(/[\\%_]/g, "") + "%";
      const englishFilter = queryTerms.map(term => `translations->>en.ilike.${safePattern(term)}`).join(",");
      const arabicFilter = queryTerms.map(term => `arabic.ilike.${safePattern(term)}`).join(",");
      const [articleResult, verseEnglish, verseArabic, hadithEnglish, hadithArabic] = await Promise.all([
        db.from("ie_articles").select("title,summary,slug,content,tags,status").in("status", ["published", "verified"]).limit(250),
        db.from("ie_quran_verses").select("surah_number,ayah_number,arabic,translations").or(englishFilter).limit(100),
        db.from("ie_quran_verses").select("surah_number,ayah_number,arabic,translations").or(arabicFilter).limit(50),
        db.from("ie_hadiths").select("collection_key,hadith_number,book_number,chapter_title,arabic,translations,source_refs,grading").or(englishFilter).limit(100),
        db.from("ie_hadiths").select("collection_key,hadith_number,book_number,chapter_title,arabic,translations,source_refs,grading").or(arabicFilter).limit(50),
      ]);
      for (const result of [articleResult, verseEnglish, verseArabic, hadithEnglish, hadithArabic]) {
        if (result.error) console.error("ASKSi source query failed", result.error.message);
      }
      const verseRows = [...(verseEnglish.data || []), ...(verseArabic.data || [])];
      const hadithRows = [...(hadithEnglish.data || []), ...(hadithArabic.data || [])];
      const verseResults = [verseRows];
      const hadithResults = [hadithRows];

      for (const rows of verseResults) for (const verse of rows) {
        const translation = flatten(verse.translations);
        hits.push({ kind: "quran", title: "Qur’an " + verse.surah_number + ":" + verse.ayah_number, text: [verse.arabic, translation].filter(Boolean).join("\\n"), url: "/quran?surah=" + verse.surah_number + "&ayah=" + verse.ayah_number, source: "MIFASK Qur’an collection", reference: verse.surah_number + ":" + verse.ayah_number });
      }
      for (const rows of hadithResults) for (const hadith of rows) {
        const translation = flatten(hadith.translations);
        if (!translation && !hadith.arabic) continue;
        hits.push({ kind: "hadith", title: (hadith.collection_key || "Hadith") + " · " + (hadith.hadith_number || "Reference pending"), text: [hadith.arabic, translation].filter(Boolean).join("\\n"), url: "/hadith/library/" + encodeURIComponent(hadith.collection_key || ""), source: "MIFASK Hadith collection", reference: hadith.book_number ? "Book " + hadith.book_number : undefined, grade: typeof hadith.grading === "string" ? hadith.grading : flatten(hadith.grading) || undefined });
      }
      for (const article of articleResult.data || []) {
        const content = flatten(article.content);
        const text = [article.title, article.summary, content, ...(article.tags || [])].filter(Boolean).join(" ");
        if (score(text, terms) > 0) hits.push({ kind: "article", title: article.title, text: (article.summary || content).slice(0, 900), url: "/article/" + article.slug, source: "MIFASK Islamic Knowledge Library" });
      }
    }

    const deduped = hits.filter((hit, index, all) => all.findIndex(other => other.kind === hit.kind && other.title === hit.title) === index);
    const ranked = deduped.map(hit => ({ hit, score: score(hit.title + " " + hit.text, terms) }))
      .sort((a, b) => b.score - a.score).slice(0, 7).map(x => x.hit);

    if (ranked.length >= 2) {
      return NextResponse.json({ mode: "site", answer: topicAnswer(question), results: ranked, note: "Search results from MIFASK’s published and verified library records. A reference link opens the relevant reader or article." });
    }

    const outside = await externalHadith(terms);
    if (outside.length) {
      return NextResponse.json({ mode: ranked.length ? "mixed" : "external", answer: topicAnswer(question), results: [...ranked, ...outside].slice(0, 7), note: "MIFASK results are shown first. Additional material is from HadeethEnc.com and is clearly identified as an external source." });
    }
    if (ranked.length) return NextResponse.json({ mode: "site", answer: topicAnswer(question), results: ranked, note: "These are the matching records currently available in MIFASK. Search further using another phrase if needed." });
    return NextResponse.json({ mode: "not_found", results: [], note: "I could not find a sufficiently relevant answer in MIFASK or the connected HadeethEnc search. Try another wording or consult a qualified scholar.", externalSearch: [
      { label: "Search IslamHouse", url: "https://islamhouse.com/en/search/?q=" + encodeURIComponent(question) },
      { label: "Search QuranEnc", url: "https://quranenc.com/en/search/?q=" + encodeURIComponent(question) },
      { label: "Search HadeethEnc", url: "https://hadeethenc.com/en/search?query=" + encodeURIComponent(question) },
    ] });
  } catch (error) {
    console.error("ASKSi retrieval error", error);
    return NextResponse.json({ error: "ASKSi could not search its sources right now. Please try again." }, { status: 500 });
  }
}
