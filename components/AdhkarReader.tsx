'use client';

import { useMemo, useState } from 'react';

type Topic = { source_category_id:number; title_ar:string; title_en:string; items:unknown[] };

export default function AdhkarReader({ topics }: { topics:Topic[] }) {
  const [query,setQuery]=useState('');
  const [selected,setSelected]=useState<number|null>(null);
  const filtered=useMemo(()=>{const q=query.trim().toLocaleLowerCase();return topics.filter(t=>!q||t.title_en.toLocaleLowerCase().includes(q)||t.title_ar.includes(query.trim()));},[topics,query]);
  const current=topics.find(t=>t.source_category_id===selected)||null;
  return <div className="adhkar-reader">
    <section className="adhkar-intro-card"><div><span className="adhkar-kicker">MIFASK · HISNUL MUSLIM</span><h1>Hisnul Muslim</h1><p className="adhkar-arabic-title" lang="ar" dir="rtl">حصن المسلم</p><p>Browse supplication topics for everyday moments, worship and life.</p></div><div className="adhkar-stat"><strong>{topics.length}</strong><span>topic headings indexed</span></div></section>
    <section className="adhkar-toolbar" aria-label="Search topics"><input value={query} onChange={e=>{setQuery(e.target.value);setSelected(null);}} placeholder="Search topic titles…" aria-label="Search topic titles"/></section>
    {current ? <section className="adhkar-selected-topic"><button className="adhkar-back-button" type="button" onClick={()=>setSelected(null)}>← Back to topics</button><article className="adhkar-record"><span className="adhkar-kicker">TOPIC {String(current.source_category_id).padStart(3,'0')}</span><h2>{current.title_en}</h2><p className="adhkar-arabic-title" lang="ar" dir="rtl">{current.title_ar}</p><p className="adhkar-editorial-note">The supplication text and translation for this topic are withheld pending source-rights and scholarly review. This page currently provides a topic index only.</p></article></section> : <section className="adhkar-topic-section"><div className="adhkar-topic-heading"><div><h2>Browse topics</h2><p>Select a topic heading. Supplication entries will be added after editorial clearance.</p></div><span>{filtered.length} topics</span></div><div className="adhkar-topic-grid">{filtered.map((t,i)=><button type="button" className="adhkar-topic-card" key={t.source_category_id} onClick={()=>setSelected(t.source_category_id)}><span className="adhkar-topic-number">{String(i+1).padStart(3,'0')}</span><span className="adhkar-topic-card-title">{t.title_en}</span><span className="adhkar-topic-card-arabic" lang="ar" dir="rtl">{t.title_ar}</span><span className="adhkar-topic-open">View topic →</span></button>)}</div></section>}
    <p className="adhkar-editorial-note">Source dataset: Islamic Pro — Azkar API, attributed upstream to Hisn Al-Muslim by Sheikh Sa'eed Al-Qahtani. Topic headings are source-derived and remain subject to editorial review. No supplication text, translation or audio is published in this topic index.</p>
  </div>;
}
