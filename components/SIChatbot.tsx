'use client';

import { useState } from 'react';
import Link from 'next/link';
import { getSupabaseClient } from '@/lib/supabase';
import { detectKnowledgeTopic, detectQuestionIntent } from '@/lib/ask-si/knowledge';

type Source = { label: string; note: string; href: string; status?: string };
type Answer = {
  title: string;
  definition?: string;
  intro?: string;
  steps?: { title: string; detail: string; status: string }[];
  notes?: string[];
  sources: Source[];
  scope?: string;
  extra?: string;
};
type Hit = { source: string; title: string; text: string; href?: string };

const normalize = (value: string) => value.toLowerCase().normalize('NFD')
  .replace(/[\u0300-\u036f]/g, '').replace(/[’']/g, '')
  .replace(/[^\p{L}\p{N}\s]/gu, ' ').replace(/\s+/g, ' ').trim();

function sourceUrl(kind: string, collection?: string, number?: string, surah?: number, ayah?: number) {
  if (kind === 'quran') return `/quran?surah=${surah}&ayah=${ayah}`;
  if (kind === 'hadith') return `/hadith/library/${collection}?number=${encodeURIComponent(number || '')}`;
  return '/search';
}

function AnswerView({ answer }: { answer: Answer }) {
  return <div className="si-answer si-answer-rich">
    <h3>{answer.title}</h3>
    {answer.definition && <section><h4>What it means</h4><p>{answer.definition}</p></section>}
    {answer.intro && <section><p>{answer.intro}</p></section>}
    {answer.steps && <section><h4>How to do it</h4><ol className="si-answer-steps">{answer.steps.map((step, i) =>
      <li key={i}><strong>{step.title}</strong><span className="si-step-kind">{step.status}</span><p>{step.detail}</p></li>
    )}</ol></section>}
    {answer.notes && <section><h4>Important points</h4><ul>{answer.notes.map((note, i) => <li key={i}>{note}</li>)}</ul></section>}
    {answer.extra && <section><h4>What MIFASK found</h4><p>{answer.extra}</p></section>}
    {answer.sources.length > 0 && <section><h4>References in the MIFASK library</h4><ul className="si-answer-sources">{answer.sources.map((source, i) =>
      <li key={i}><Link href={source.href}>{source.label}</Link><span>{source.note}</span>{source.status && <small>{source.status}</small>}</li>
    )}</ul></section>}
    {answer.scope && <p className="si-answer-scope">{answer.scope}</p>}
  </div>;
}

export default function SIChatbot() {
  const [open, setOpen] = useState(false);
  const [q, setQ] = useState('');
  const [loading, setLoading] = useState(false);
  const [answer, setAnswer] = useState<Answer | null>(null);
  const [message, setMessage] = useState('');

  async function ask(e: React.FormEvent) {
    e.preventDefault();
    const question = q.trim();
    if (!question) return;
    setLoading(true); setAnswer(null); setMessage('');
    try {
      const db = getSupabaseClient();
      const topic = detectKnowledgeTopic(question);
      const intent = detectQuestionIntent(question);

      if (topic && db) {
        const quranRefs = topic.references.filter(r => r.kind === 'quran');
        const hadithRefs = topic.references.filter(r => r.kind === 'hadith');
        const [quranRows, hadithRows] = await Promise.all([
          Promise.all(quranRefs.map(r => db.from('ie_quran_verses').select('surah_number,ayah_number,translations').eq('surah_number', r.surah!).eq('ayah_number', r.ayah!).maybeSingle())),
          Promise.all(hadithRefs.map(r => db.from('ie_hadiths').select('collection_key,hadith_number,translations,source_refs,grading').eq('collection_key', r.collection!).eq('hadith_number', r.number!).maybeSingle()))
        ]);
        const availableQuran = new Set(quranRows.filter(r => r.data).map(r => `${r.data!.surah_number}:${r.data!.ayah_number}`));
        const availableHadith = new Set(hadithRows.filter(r => r.data).map(r => `${r.data!.collection_key}:${r.data!.hadith_number}`));
        const sources: Source[] = topic.references.map(ref => {
          const key = ref.kind === 'quran' ? `${ref.surah}:${ref.ayah}` : `${ref.collection}:${ref.number}`;
          const exists = ref.kind === 'quran' ? availableQuran.has(key) : availableHadith.has(key);
          return {
            label: ref.label,
            note: ref.note,
            href: sourceUrl(ref.kind, ref.collection, ref.number, ref.surah, ref.ayah),
            status: exists ? 'Reference record found in MIFASK database' : 'Reference listed in the knowledge guide; record not found in current database'
          };
        });
        setAnswer({
          title: topic.title,
          definition: intent === 'procedure' ? undefined : topic.definition,
          intro: intent === 'procedure' ? topic.whenRelevant : undefined,
          steps: intent === 'procedure' || intent === 'general' ? topic.steps : undefined,
          notes: topic.importantNotes,
          sources,
          scope: topic.scopeNote
        });
        return;
      }

      if (!db) {
        setMessage('The MIFASK knowledge database is not connected. Please try again later.');
        return;
      }

      const words = normalize(question).split(' ').filter(w => w.length > 2).slice(0, 4);
      const hits: Hit[] = [];
      const searches = words.map(word => Promise.all([
        db.from('ie_articles').select('title,summary,slug,reference_texts').eq('status', 'published').or(`title.ilike.%${word}%,summary.ilike.%${word}%`).limit(3),
        db.from('ie_quran_verses').select('surah_number,ayah_number,translations').filter('translations::text', 'ilike', `%${word}%`).limit(2),
        db.from('ie_hadiths').select('collection_key,hadith_number,translations').filter('translations::text', 'ilike', `%${word}%`).limit(2)
      ]));
      const responses = await Promise.all(searches);
      for (const [articles, verses, hadiths] of responses) {
        for (const row of articles.data || []) hits.push({ source: 'MIFASK encyclopedia', title: row.title, text: row.summary || 'Open the article for its full explanation.', href: `/article/${row.slug}` });
        for (const row of verses.data || []) hits.push({ source: 'Qur’an', title: `Surah ${row.surah_number}, Ayah ${row.ayah_number}`, text: 'Relevant Qur’anic passage found in MIFASK.', href: sourceUrl('quran', undefined, undefined, row.surah_number, row.ayah_number) });
        for (const row of hadiths.data || []) hits.push({ source: 'Hadith', title: `${row.collection_key} · Hadith ${row.hadith_number}`, text: 'Relevant Hadith record found in MIFASK.', href: sourceUrl('hadith', row.collection_key, row.hadith_number) });
      }
      const unique = hits.filter((hit, i) => hits.findIndex(x => x.title === hit.title && x.text === hit.text) === i).slice(0, 8);
      if (!unique.length) {
        setMessage('I could not find enough reviewed MIFASK material to answer that confidently yet. Try another wording or a more specific topic.');
      } else {
        setAnswer({
          title: 'Relevant MIFASK knowledge',
          intro: 'I found these related records. I will only give a direct explanation when the knowledge guide or reviewed encyclopedia content supports it; search matches alone are not a complete answer.',
          sources: unique.map(hit => ({ label: `${hit.title} · ${hit.source}`, note: hit.text, href: hit.href || '/search' })),
          scope: 'For a practical ruling or a matter with recognised scholarly differences, consult a qualified teacher or ask SI to search a specific madhhab once that reviewed guidance is available.'
        });
      }
    } catch (error) {
      setMessage('I could not retrieve the MIFASK sources just now. Please try again shortly.');
    } finally {
      setLoading(false);
    }
  }

  return <div className="si-chat">
    <button className="si-launch" onClick={() => setOpen(o => !o)} aria-expanded={open}>
      <span className="si-orb">SI</span><span>Ask SI</span><span className="si-launch-arrow">{open ? '−' : '+'}</span>
    </button>
    {open && <section className="si-panel" aria-label="Ask SI assistant">
      <header><div><strong>SI · Islamic Knowledge Assistant</strong><small>Explains topics and shows Qur’an and Hadith references</small></div><button onClick={() => setOpen(false)} aria-label="Close assistant">×</button></header>
      <div className="si-content">
        <p className="si-intro">Ask a question in everyday language. SI identifies what you want to know, explains where its reviewed knowledge supports an answer, and links to source records.</p>
        {loading && <p className="si-loading">Searching MIFASK knowledge…</p>}
        {message && <p className="si-message">{message}</p>}
        {answer && <AnswerView answer={answer}/>}
      </div>
      <form onSubmit={ask}><input value={q} onChange={e => setQ(e.target.value)} placeholder="e.g. What is wudu? How do I perform it?" aria-label="Question for SI"/><button disabled={loading || !q.trim()}>{loading ? 'Searching…' : 'Ask'}</button></form>
      <footer>SI is a learning and source-discovery assistant, not a mufti. It distinguishes core guidance from recommended practice and notes recognised scholarly differences.</footer>
    </section>}
  </div>;
}
