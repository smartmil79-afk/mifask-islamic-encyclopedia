'use client';

import { useMemo, useState } from 'react';

type AdhkarItem = {
  source_item_id: number;
  arabic?: string;
  english?: string;
  repetition?: number;
};
type Topic = {
  source_category_id: number;
  title_ar: string;
  title_en: string;
  items: AdhkarItem[];
};

export default function AdhkarReader({ topics }: { topics: Topic[] }) {
  const [query, setQuery] = useState('');
  const [selected, setSelected] = useState<number | null>(null);
  const filtered = useMemo(() => {
    const q = query.trim().toLocaleLowerCase();
    return topics.filter(t => !q || t.title_en.toLocaleLowerCase().includes(q) || t.title_ar.includes(query.trim()));
  }, [topics, query]);
  const current = topics.find(t => t.source_category_id === selected) || null;
  const totalEntries = topics.reduce((count, topic) => count + topic.items.length, 0);

  return <div className="adhkar-reader">
    <section className="adhkar-intro-card">
      <div><span className="adhkar-kicker">MIFASK · HISNUL MUSLIM</span><h1>Hisnul Muslim</h1><p className="adhkar-arabic-title" lang="ar" dir="rtl">حصن المسلم</p><p>Authentic supplication topics for everyday moments, worship and life.</p></div>
      <div className="adhkar-stat"><strong>{topics.length}</strong><span>topics · {totalEntries} supplications</span></div>
    </section>
    <section className="adhkar-toolbar" aria-label="Search topics"><input value={query} onChange={e => { setQuery(e.target.value); setSelected(null); }} placeholder="Search topic titles…" aria-label="Search topic titles" /></section>
    {current ? <section className="adhkar-selected-topic">
      <button className="adhkar-back-button" type="button" onClick={() => setSelected(null)}>← Back to topics</button>
      <div className="adhkar-topic-heading"><div><h2>{current.title_en}</h2><p className="adhkar-arabic-title" lang="ar" dir="rtl">{current.title_ar}</p></div><span>{current.items.length} supplications</span></div>
      {current.items.length ? <div className="adhkar-entry-list">{current.items.map((item, index) => <article className="adhkar-record" key={item.source_item_id}>
        <div className="adhkar-record-top"><span className="adhkar-index">{index + 1}</span><span className="adhkar-category">Supplication {item.source_item_id}</span></div>
        {item.arabic ? <p className="adhkar-arabic-text" lang="ar" dir="rtl">{item.arabic}</p> : null}
        {item.english ? <div className="adhkar-translation"><span>ENGLISH TRANSLATION</span><p>{item.english}</p></div> : <p className="adhkar-editorial-note">An English translation is not available in the imported source for this entry.</p>}
        <div className="adhkar-record-footer"><span>{item.repetition && item.repetition > 1 ? `Repeat ${item.repetition} times` : 'Recitation'}</span><span className="adhkar-source-label">Hisnul Muslim · Source entry {item.source_item_id}</span></div>
      </article>)}</div> : <p className="adhkar-editorial-note">No supplication entries are available for this topic in the imported dataset.</p>}
    </section> : <section className="adhkar-topic-section">
      <div className="adhkar-topic-heading"><div><h2>Browse topics</h2><p>Select a topic to read its Arabic supplications and English translations.</p></div><span>{filtered.length} topics</span></div>
      <div className="adhkar-topic-grid">{filtered.map((t, i) => <button type="button" className="adhkar-topic-card" key={t.source_category_id} onClick={() => setSelected(t.source_category_id)}>
        <span className="adhkar-topic-number">{String(i + 1).padStart(3, '0')}</span><span className="adhkar-topic-card-title">{t.title_en}</span><span className="adhkar-topic-card-arabic" lang="ar" dir="rtl">{t.title_ar}</span><span className="adhkar-topic-card-meta">{t.items.length} supplications</span><span className="adhkar-topic-open">Read supplications →</span>
      </button>)}</div>
    </section>}
  </div>;
}
