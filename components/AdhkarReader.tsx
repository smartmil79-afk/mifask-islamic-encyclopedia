'use client';

import { useMemo, useState } from 'react';

type Dhikr = { source_item_id: number; arabic: string; repetition: number; english: string | null };
type Topic = { source_category_id: number; title_ar: string; title_en: string; items: Dhikr[] };

export default function AdhkarReader({ topics }: { topics: Topic[] }) {
  const [query, setQuery] = useState('');
  const [selectedId, setSelectedId] = useState<number | null>(null);
  const [saved, setSaved] = useState<number[]>([]);
  const filtered = useMemo(() => {
    const q = query.trim().toLocaleLowerCase();
    if (!q) return topics;
    return topics.filter(t => [t.title_en, t.title_ar, ...t.items.flatMap(i => [i.arabic, i.english || ''])].some(v => v.toLocaleLowerCase().includes(q)));
  }, [topics, query]);
  const selected = topics.find(t => t.source_category_id === selectedId) || null;

  return <div className="adhkar-reader">
    <section className="adhkar-intro-card">
      <div><span className="adhkar-kicker">MIFASK · HISNUL MUSLIM</span><h1>Hisnul Muslim</h1><p className="adhkar-arabic-title" lang="ar" dir="rtl">حصن المسلم</p><p>Supplications for everyday moments, worship and life. Choose a topic to begin.</p></div>
      <div className="adhkar-stat"><strong>{topics.length}</strong><span>topics · {topics.reduce((n,t)=>n+t.items.length,0)} supplications</span></div>
    </section>
    <section className="adhkar-toolbar" aria-label="Search adhkar topics">
      <input value={query} onChange={e=>{setQuery(e.target.value);setSelectedId(null);}} placeholder="Search topics or supplications…" aria-label="Search topics or supplications"/>
    </section>
    {selected ? <section className="adhkar-selected-topic" aria-live="polite">
      <button type="button" className="adhkar-back-button" onClick={()=>setSelectedId(null)}>← Back to all topics</button>
      <div className="adhkar-topic-heading"><div><span className="adhkar-kicker">TOPIC {String(selected.source_category_id).padStart(3,'0')}</span><h2>{selected.title_en}</h2><p className="adhkar-arabic-title" lang="ar" dir="rtl">{selected.title_ar}</p></div><button type="button" className="adhkar-bookmark" aria-pressed={saved.includes(selected.source_category_id)} onClick={()=>setSaved(old=>old.includes(selected.source_category_id)?old.filter(x=>x!==selected.source_category_id):[...old,selected.source_category_id])}>{saved.includes(selected.source_category_id)?'★ Saved':'☆ Save topic'}</button></div>
      <div className="adhkar-entry-list">{selected.items.map((item,index)=><article className="adhkar-record" key={item.source_item_id}>
        <div className="adhkar-record-top"><span className="adhkar-index">{String(index+1).padStart(2,'0')}</span><span className="adhkar-category">Supplication {index+1} of {selected.items.length}</span></div>
        <p className="adhkar-arabic-text" lang="ar" dir="rtl">{item.arabic}</p>
        {item.english && <div className="adhkar-translation"><span>ENGLISH MEANING</span><p>{item.english}</p></div>}
        <div className="adhkar-record-footer"><span>Repeat {item.repetition} {item.repetition===1?'time':'times'}</span><span className="adhkar-source-label">Hisnul Muslim · source dataset</span></div>
      </article>)}</div>
    </section> : filtered.length ? <section className="adhkar-topic-section">
      <div className="adhkar-topic-heading"><div><h2>Browse supplication topics</h2><p>Open a topic to read its Arabic text, English meaning and repetition guidance.</p></div><span>{filtered.length} topics</span></div>
      <div className="adhkar-topic-grid">{filtered.map((topic,index)=><button type="button" className="adhkar-topic-card" key={topic.source_category_id} onClick={()=>setSelectedId(topic.source_category_id)}>
        <span className="adhkar-topic-number">{String(index+1).padStart(3,'0')}</span><span className="adhkar-topic-card-title">{topic.title_en}</span><span className="adhkar-topic-card-arabic" lang="ar" dir="rtl">{topic.title_ar}</span><span className="adhkar-topic-card-meta">{topic.items.length} {topic.items.length===1?'supplication':'supplications'}{saved.includes(topic.source_category_id)?' · ★ Saved':''}</span><span className="adhkar-topic-open">Open topic →</span>
      </button>)}</div>
    </section> : <div className="empty-state"><h2>No matching topics</h2><p>Try a different search phrase.</p></div>}
    <p className="adhkar-editorial-note">Source dataset: Islamic Pro — Azkar API, attributed upstream to Hisn Al-Muslim by Sheikh Sa'eed Al-Qahtani. Imported Arabic and English texts have not yet completed independent scholarly review by MIFASK. Audio is not included. Please consult qualified scholarship for religious rulings.</p>
  </div>;
}
