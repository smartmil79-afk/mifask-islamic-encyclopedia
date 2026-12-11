'use client';
import Link from 'next/link';
import { useMemo, useState } from 'react';
import { BookOpen, Search, ArrowRight, Bookmark, Languages } from 'lucide-react';

type Collection={id:string;name:string;short:string;description:string;tradition:string;topics:string[];status:string};
const collections:Collection[]=[
 {id:'bukhari',name:'Sahih al-Bukhari',short:'البخاري',description:'A major collection of hadith compiled by Imam Muhammad ibn Isma’il al-Bukhari.',tradition:'Six major collections',topics:['Faith','Worship','Character','Transactions'],status:'Planned'},
 {id:'muslim',name:'Sahih Muslim',short:'مسلم',description:'A major collection compiled by Imam Muslim ibn al-Hajjaj.',tradition:'Six major collections',topics:['Faith','Worship','Character','Knowledge'],status:'Planned'},
 {id:'abudawud',name:'Sunan Abi Dawud',short:'أبو داود',description:'A collection especially known for narrations relevant to legal and practical topics.',tradition:'Six major collections',topics:['Prayer','Transactions','Family','Adab'],status:'Planned'},
 {id:'tirmidhi',name:'Jamiʿ al-Tirmidhi',short:'الترمذي',description:'A collection with chapter organization and transmitted grading discussions.',tradition:'Six major collections',topics:['Worship','Virtues','Knowledge','Adab'],status:'Planned'},
 {id:'nasai',name:'Sunan al-Nasa’i',short:'النسائي',description:'A collection of narrations arranged by topics and chapters.',tradition:'Six major collections',topics:['Worship','Purification','Prayer','Character'],status:'Planned'},
 {id:'ibnmajah',name:'Sunan Ibn Majah',short:'ابن ماجه',description:'A collection commonly studied alongside the other major Sunni collections.',tradition:'Six major collections',topics:['Worship','Knowledge','Trials','Adab'],status:'Planned'},
 {id:'malik',name:'Muwattaʾ Malik',short:'الموطأ',description:'An early work preserving reports and practice associated with Madinah.',tradition:'Early collection',topics:['Worship','Practice','Transactions','Adab'],status:'Available'},
 {id:'riyad',name:'Riyad as-Salihin',short:'رياض الصالحين',description:'A thematic compilation widely read for spiritual guidance and conduct.',tradition:'Thematic collection',topics:['Character','Worship','Patience','Duas'],status:'Available'},
];
const topics=['All topics','Faith','Worship','Character','Transactions','Knowledge','Prayer','Family','Adab','Duas','Patience'];
export default function HadithLibrary(){
 const [query,setQuery]=useState('');
 const [topic,setTopic]=useState('All topics');
 const [hadithQuery,setHadithQuery]=useState('');
 const [hadithResults,setHadithResults]=useState<any[]>([]);
 const [hadithLoading,setHadithLoading]=useState(false);
 const [hadithError,setHadithError]=useState('');
 const [unavailable,setUnavailable]=useState<string[]>([]);
 async function searchAllHadith(e:React.FormEvent){
  e.preventDefault(); const term=hadithQuery.trim(); if(!term)return;
  setHadithLoading(true);setHadithError('');setHadithResults([]);setUnavailable([]);
  const found:any[]=[];const failed:string[]=[];
  for(let i=0;i<collections.length;i+=2){
   const batch=collections.slice(i,i+2);
   const settled=await Promise.allSettled(batch.map(async c=>{
    const response=await fetch('/api/hadith?'+new URLSearchParams({book:c.id,q:term}));
    const data=await response.json();
    if(!response.ok)throw new Error(data?.error?.message||data?.error||'Source unavailable');
    const rows=Array.isArray(data)?data:Array.isArray(data?.results)?data.results:Array.isArray(data?.hadiths)?data.hadiths:[];
    return rows.map((record:any)=>({...record,collectionSlug:c.id,collectionName:c.name,sourceKind:c.id==='malik'||c.id==='riyad'?'MIFASK local import':'External source'}));
   }));
   settled.forEach((result,index)=>{if(result.status==='fulfilled')found.push(...result.value);else failed.push(batch[index].name);});
  }
  setHadithResults(found);setUnavailable(failed);
  if(!found.length)setHadithError(failed.length?'No results returned; some collection sources were unavailable.':'No matching narrations found in the searched sources.');
  setHadithLoading(false);
 }
 const results=useMemo(()=>collections.filter(c=>(!query||[c.name,c.short,c.description,c.topics.join(' ')].join(' ').toLowerCase().includes(query.toLowerCase()))&&(topic==='All topics'||c.topics.includes(topic))),[query,topic]);
 return <main className="page-shell hadith-library-page">
  <section className="page-hero hadith-library-hero"><span className="section-kicker">MIFASK · Hadith Library</span><h1>Hadith Collection</h1><p>Explore the collections, study narrations with source details, and build a searchable library connected to Qur’anic references and Islamic topics.</p><div className="hadith-library-actions"><Link href="/hadith" className="button button-secondary">Citation & Reference Tools</Link><Link href="/search?type=hadith" className="button button-primary">Search MIFASK <ArrowRight size={15}/></Link></div></section>
  <div className="hadith-library-notice"><strong>Library development in progress</strong><p>Local imports: Muwatta Malik and Riyad as-Salihin. External-source readers: the other six collections. The other six collections are currently retrieved from external source APIs; they are not local imports. Availability and completeness depend on those providers. Text, translations, and grading remain source-attributed and should be checked against editions.</p></div>
  <section className="section hadith-library-section">
   <div className="section-heading"><div><h2>Search all collections</h2><p className="muted">Search narration text and chapter metadata across the eight connected collections. Results may be partial when an external source is unavailable.</p></div></div>
   <form className="hadith-library-controls" onSubmit={searchAllHadith}>
    <label className="hadith-library-search"><Search size={17}/><input value={hadithQuery} onChange={e=>setHadithQuery(e.target.value)} placeholder="Search a topic, phrase, or Arabic text" aria-label="Search all Hadith collections"/></label>
    <button className="button button-primary" type="submit" disabled={hadithLoading||!hadithQuery.trim()}>{hadithLoading?'Searching collections…':'Search all Hadith'}</button>
   </form>
   {hadithLoading&&<p className="muted" role="status">Searching in batches to reduce load on source providers…</p>}
   {hadithError&&<div className="empty-state"><p>{hadithError}</p></div>}
   {unavailable.length>0&&<p className="muted">Unavailable sources in this search: {unavailable.join(', ')}. Results below may be incomplete.</p>}
   {hadithResults.length>0&&<div className="hadith-reader-list">{hadithResults.map((r:any,i:number)=>{
    const number=r.number??r.hadith_number??r.hadithnumber??r.idInBook??'';
    const arabic=r.arabic??r.text_ar??r.arabic_text??'';
    const english=typeof r.english==='string'?r.english:typeof r.translation==='string'?r.translation:typeof r.text_en==='string'?r.text_en:'';
    return <article className="hadith-reader-result" key={r.collectionSlug+'-'+number+'-'+i}>
     <strong>{r.collectionName} · Reference {number||'not supplied'}</strong>
     <p>{r.chapter_title||r.chapter?.title||r.book?.name||''}</p>
     {arabic&&<p lang="ar" dir="rtl">{String(arabic).slice(0,220)}{String(arabic).length>220?'…':''}</p>}
     {english&&<p>{english.slice(0,320)}{english.length>320?'…':''}</p>}
     <small>{r.sourceKind} · {r.source_dataset||r.source_refs?.dataset||'Source attribution shown in reader'}</small>
     <div><Link className="hadith-library-open" href={'/hadith/library/'+r.collectionSlug+(number?'?number='+encodeURIComponent(String(number)):'')}>Open in reader <ArrowRight size={14}/></Link></div>
    </article>;
   })}</div>}
  </section>
  <section className="section hadith-library-section"><div className="section-heading"><div><h2>Browse collections</h2><p className="muted">Choose a collection to browse narrations. Source availability is shown on each collection.</p></div></div>
   <div className="hadith-library-controls"><label className="hadith-library-search"><Search size={17}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search collection or topic" aria-label="Search collections"/></label><label className="hadith-library-topic">Topic<select value={topic} onChange={e=>setTopic(e.target.value)}>{topics.map(t=><option key={t}>{t}</option>)}</select></label></div>
   <div className="hadith-library-grid">{results.map(c=><article className="hadith-library-card" key={c.id}><div className="hadith-library-card-top"><span className="hadith-library-icon"><BookOpen size={19}/></span><span className="hadith-library-status">{c.status}</span></div><div className="hadith-library-arabic" lang="ar" dir="rtl">{c.short}</div><h3>{c.name}</h3><p>{c.description}</p><div className="hadith-library-tags">{c.topics.slice(0,4).map(t=><span key={t}>{t}</span>)}</div><Link className="hadith-library-open" href={'/hadith/library/'+c.id} aria-label={'Open '+c.name+' collection'}>Collection reader <ArrowRight size={14}/></Link></article>)}</div>
   {!results.length&&<div className="empty-state"><h3>No collections match</h3><p>Try another search or topic.</p></div>}
  </section>
  <section className="hadith-library-next"><div><Bookmark size={18}/><h2>Personal study tools</h2><p>Bookmarks, reading progress, Arabic/translation display, and shareable citations are planned for the reader.</p></div><div><Languages size={18}/><h2>Translation roadmap</h2><p>English first, followed by Hausa where reliable translation sources and permissions can be confirmed.</p></div></section>
  <div className="quran-source hadith-guidance"><strong>Source policy:</strong> Each narration will display collection, book/chapter, reference numbering, translation/source attribution, and grading attribution where available. Numbering may differ by edition. MIFASK will distinguish source text from commentary and will not automatically declare authenticity.</div>
 </main>;
}
