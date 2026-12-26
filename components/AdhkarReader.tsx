'use client';

import { useMemo, useState } from 'react';

type AdhkarItem = { source_item_id:number; arabic?:string; english?:string; repetition?:number };
type Topic = { source_category_id:number; title_ar:string; title_en:string; items:AdhkarItem[] };

const ARABIC_LATIN: Record<string,string> = {
  'ء':'ʾ','آ':'ā','أ':'ʾa','إ':'ʾi','ؤ':'ʾu','ئ':'ʾi','ا':'ā','ب':'b','ت':'t','ث':'th','ج':'j','ح':'ḥ','خ':'kh','د':'d','ذ':'dh','ر':'r','ز':'z','س':'s','ش':'sh','ص':'ṣ','ض':'ḍ','ط':'ṭ','ظ':'ẓ','ع':'ʿ','غ':'gh','ف':'f','ق':'q','ك':'k','ل':'l','م':'m','ن':'n','ه':'h','و':'w','ى':'ā','ي':'y','ة':'ah','پ':'p','چ':'ch','ژ':'zh','گ':'g',
  'َ':'a','ِ':'i','ُ':'u','ً':'an','ٍ':'in','ٌ':'un','ْ':'','ّ':'','ٰ':'ā','ـ':''
};
function transliterateArabic(value:string) {
  return Array.from(value).map(char => ARABIC_LATIN[char] ?? char).join('')
    .replace(/اللّٰه/g,'Allāh').replace(/اللَّه/g,'Allāh')
    .replace(/\s+/g,' ').trim();
}

export default function AdhkarReader({ topics }: { topics:Topic[] }) {
  const [query,setQuery] = useState('');
  const [selected,setSelected] = useState<number|null>(null);
  const [speaking,setSpeaking] = useState<string|null>(null);
  const filtered = useMemo(() => {
    const q=query.trim().toLocaleLowerCase();
    return topics.filter(t=>!q||t.title_en.toLocaleLowerCase().includes(q)||t.title_ar.includes(query.trim()));
  },[topics,query]);
  const current = topics.find(t=>t.source_category_id===selected)||null;
  const totalEntries = topics.reduce((count,topic)=>count+topic.items.length,0);

  function speak(id:string,text:string,lang:'ar-SA'|'en') {
    if (typeof window === 'undefined' || !('speechSynthesis' in window)) return;
    window.speechSynthesis.cancel();
    if (speaking===id) { setSpeaking(null); return; }
    const utterance = new SpeechSynthesisUtterance(text);
    utterance.lang = lang;
    utterance.rate = 0.88;
    utterance.onend = () => setSpeaking(null);
    utterance.onerror = () => setSpeaking(null);
    setSpeaking(id);
    window.speechSynthesis.speak(utterance);
  }

  return <div className="adhkar-reader">
    <section className="adhkar-intro-card"><div><span className="adhkar-kicker">MIFASK · HISNUL MUSLIM</span><h1>Hisnul Muslim</h1><p className="adhkar-arabic-title" lang="ar" dir="rtl">حصن المسلم</p><p>Read, recite and listen to supplications for everyday moments, worship and life.</p></div><div className="adhkar-stat"><strong>{topics.length}</strong><span>topics · {totalEntries} supplications</span></div></section>
    <section className="adhkar-toolbar" aria-label="Search topics"><input value={query} onChange={e=>{setQuery(e.target.value);setSelected(null);}} placeholder="Search topic titles…" aria-label="Search topic titles"/></section>
    {current ? <section className="adhkar-selected-topic">
      <button className="adhkar-back-button" type="button" onClick={()=>{window.speechSynthesis?.cancel();setSpeaking(null);setSelected(null);}}>← Back to topics</button>
      <div className="adhkar-topic-heading"><div><h2>{current.title_en}</h2><p className="adhkar-arabic-title" lang="ar" dir="rtl">{current.title_ar}</p></div><span>{current.items.length} supplications</span></div>
      <div className="adhkar-entry-list">{current.items.map((item,index)=>{
        const arabicId=`ar-${current.source_category_id}-${item.source_item_id}`;
        const englishId=`en-${current.source_category_id}-${item.source_item_id}`;
        return <article className="adhkar-record" key={item.source_item_id}>
          <div className="adhkar-record-top"><span className="adhkar-index">{index+1}</span><span className="adhkar-category">Supplication {item.source_item_id}</span></div>
          {item.arabic ? <><p className="adhkar-arabic-text" lang="ar" dir="rtl">{item.arabic}</p><div className="adhkar-audio-actions"><button type="button" onClick={()=>speak(arabicId,item.arabic!,'ar-SA')}>{speaking===arabicId?'Stop Arabic audio':'🔊 Listen to Arabic'}</button></div><div className="adhkar-transliteration"><span>TRANSLITERATION</span><p>{transliterateArabic(item.arabic)}</p><small>Readable letter-based transliteration; pronunciation may vary. Follow the Arabic text for exact recitation.</small></div></> : null}
          {item.english ? <div className="adhkar-translation"><span>ENGLISH TRANSLATION</span><p>{item.english}</p><div className="adhkar-audio-actions"><button type="button" onClick={()=>speak(englishId,item.english!,'en')}>{speaking===englishId?'Stop English audio':'🔊 Listen to translation'}</button></div></div> : null}
          <div className="adhkar-record-footer"><span>{item.repetition&&item.repetition>1?`Repeat ${item.repetition} times`:'Recitation'}</span><span className="adhkar-source-label">Hisnul Muslim · Source entry {item.source_item_id}</span></div>
        </article>;
      })}</div>
    </section> : <section className="adhkar-topic-section"><div className="adhkar-topic-heading"><div><h2>Browse topics</h2><p>Select a topic to read its Arabic supplications, transliteration and English translation.</p></div><span>{filtered.length} topics</span></div><div className="adhkar-topic-grid">{filtered.map((t,i)=><button type="button" className="adhkar-topic-card" key={t.source_category_id} onClick={()=>setSelected(t.source_category_id)}><span className="adhkar-topic-number">{String(i+1).padStart(3,'0')}</span><span className="adhkar-topic-card-title">{t.title_en}</span><span className="adhkar-topic-card-arabic" lang="ar" dir="rtl">{t.title_ar}</span><span className="adhkar-topic-card-meta">{t.items.length} supplications</span><span className="adhkar-topic-open">Read supplications →</span></button>)}</div></section>}
  </div>;
}
