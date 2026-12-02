'use client';
import { useEffect, useState } from 'react';
import { getSupabaseClient } from '@/lib/supabase';
import transliterationManifest from '@/lib/data/quran-transliteration-manifest.json';
type Surah={number:number;name:string;englishName:string;englishNameTranslation:string;numberOfAyahs:number;revelationType:string};
type Ayah={number:number;numberInSurah:number;text:string;surah?:Surah;footnotes?:string;transliteration?:string;translation?:string;translationSource?:string};
type ApiResponse<T>={code:number;status:string;data:T};
type SavedVerse={key:string;surahNo:number;surahName:string;ayahNo:number;arabic:string;translation:string;footnotes?:string;transliteration?:string;edition:string};
const editions=[{id:'mifask-quranenc',name:'QuranEnc English Saheeh (MIFASK local copy)'},{id:'en.sahih',name:'Sahih International (online fallback)'},{id:'en.pickthall',name:'Pickthall (online fallback)'},{id:'en.yusufali',name:'Yusuf Ali (online fallback)'}];
const savedKey='mifask-quran-bookmarks-v1';
const onlineSearchTranslationSource='Saheeh International (AlQuranCloud online fallback)';
async function gitBlobSha1(bytes:ArrayBuffer):Promise<string>{
 const header=new TextEncoder().encode('blob '+bytes.byteLength+String.fromCharCode(0));
 const payload=new Uint8Array(header.byteLength+bytes.byteLength);
 payload.set(header,0);payload.set(new Uint8Array(bytes),header.byteLength);
 const digest=await crypto.subtle.digest('SHA-1',payload.buffer as ArrayBuffer);
 return Array.from(new Uint8Array(digest),value=>value.toString(16).padStart(2,'0')).join('');
}
async function fetchVerifiedTransliteration(surahNumber:number,expectedAyahCount:number,signal:AbortSignal):Promise<Record<number,string>>{
 const expected=transliterationManifest.surahs.find(entry=>entry.surah===surahNumber);
 if(!expected||expected.ayahCount!==expectedAyahCount||!/^[0-9a-f]{40}$/.test(expected.blobSha))throw new Error('No matching pinned transliteration manifest entry.');
 const urls=[transliterationManifest.cdnBaseUrl+'/'+surahNumber+'.json',transliterationManifest.fallbackBaseUrl+'/'+surahNumber+'.json'];
 let lastError:unknown;
 for(const url of urls){
  try{
   const response=await fetch(url,{cache:'force-cache',signal});
   if(!response.ok)throw new Error('Transliteration source request failed.');
   const bytes=await response.arrayBuffer();
   if((await gitBlobSha1(bytes))!==expected.blobSha)throw new Error('Transliteration source blob did not match the pinned manifest.');
   const payload=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes));
   if(!Array.isArray(payload?.chapter)||payload.chapter.length!==expected.ayahCount)throw new Error('Transliteration chapter length mismatch.');
   const result:Record<number,string>={};
   for(let index=0;index<payload.chapter.length;index++){
    const row=payload.chapter[index];
    if(row.chapter!==surahNumber||row.verse!==index+1||typeof row.text!=='string'||!row.text.trim())throw new Error('Transliteration coordinates or text failed validation.');
    result[row.verse]=row.text;
   }
   return result;
  }catch(error){if(signal.aborted)throw error;lastError=error;}
 }
 throw lastError instanceof Error?lastError:new Error('Pinned transliteration source unavailable.');
}
async function lookupOnlineTranslations(matches:Ayah[]):Promise<Ayah[]>{
 const limit=8;
 const translated=await Promise.all(matches.slice(0,limit).map(async a=>{
  const reference=a.surah?.number&&a.numberInSurah?String(a.surah.number)+':'+String(a.numberInSurah):String(a.number);
  try{
   const r=await fetch('https://api.alquran.cloud/v1/ayah/'+encodeURIComponent(reference)+'/en.sahih');
   const x=await r.json();
   if(x.code===200&&typeof x.data?.text==='string'&&x.data.text.trim())return {...a,translation:x.data.text,translationSource:onlineSearchTranslationSource};
  }catch{}
  return {...a,translationSource:'Online translation lookup unavailable'};
 }));
 return [...translated,...matches.slice(limit).map(a=>({...a,translationSource:'Translation fallback not fetched (per-search limit: 8)'}))];
}
export default function QuranReader(){
 const [surahs,setSurahs]=useState<Surah[]>([]);const [surahNo,setSurahNo]=useState(1);const [targetAyah,setTargetAyah]=useState<number|null>(null);
 const [ayahs,setAyahs]=useState<Ayah[]>([]);const [translations,setTranslations]=useState<Ayah[]>([]);
 const [edition,setEdition]=useState('mifask-quranenc');const [dataSource,setDataSource]=useState<'local'|'online'>('online');const [loading,setLoading]=useState(true);const [search,setSearch]=useState('');
 const [results,setResults]=useState<Ayah[]>([]);const [searching,setSearching]=useState(false);const [error,setError]=useState('');
 const [saved,setSaved]=useState<SavedVerse[]>([]);const [showSaved,setShowSaved]=useState(false);const [audioState,setAudioState]=useState<{key:string;url?:string;loading:boolean;error?:string}>({key:'',loading:false});const [transliterationByAyah,setTransliterationByAyah]=useState<Record<number,string>>({});const [transliterationStatus,setTransliterationStatus]=useState<'loading'|'ready'|'unavailable'>('loading');
 useEffect(()=>{try{const raw=localStorage.getItem(savedKey);if(raw)setSaved(JSON.parse(raw));}catch{}const params=new URLSearchParams(window.location.search);const s=Number(params.get('surah'));const a=Number(params.get('ayah'));if(s>=1&&s<=114)setSurahNo(s);if(a>0)setTargetAyah(a);},[]);
 useEffect(()=>{try{localStorage.setItem(savedKey,JSON.stringify(saved));}catch{}},[saved]);
 useEffect(()=>{(async()=>{const sb=getSupabaseClient();try{if(sb){const {data,error}=await sb.from('ie_quran_surahs').select('surah_number,name_arabic,name_transliteration,name_english,revelation_type,ayah_count').order('surah_number');if(!error&&data?.length){setSurahs(data.map((s:any)=>({number:s.surah_number,name:s.name_arabic,englishName:s.name_transliteration,englishNameTranslation:s.name_english,numberOfAyahs:s.ayah_count,revelationType:s.revelation_type})));setDataSource('local');setEdition('mifask-quranenc');setLoading(false);return;}}const r=await fetch('https://api.alquran.cloud/v1/surah');const x=await r.json();if(x.code===200){setSurahs(x.data);setDataSource('online');}else throw new Error();}catch{setError('Could not load Surah list from MIFASK database or online fallback.');}finally{setLoading(false);}})();},[]);
 useEffect(()=>{if(!surahNo)return;setLoading(true);setError('');setDataSource(edition==='mifask-quranenc'?'local':'online');(async()=>{try{const sb=getSupabaseClient();if(edition==='mifask-quranenc'&&sb){const {data,error}=await sb.from('ie_quran_verses').select('ayah_number,arabic,transliteration,translations').eq('surah_number',surahNo).order('ayah_number');if(!error&&data?.length){const expectedAyahCount=surahs.find(s=>s.number===surahNo)?.numberOfAyahs;const completeLocalData=!!expectedAyahCount&&data.length===expectedAyahCount&&data.every((v:any,index:number)=>v.ayah_number===index+1&&typeof v.arabic==='string'&&v.arabic.trim().length>0&&typeof v.translations?.en?.text==='string'&&v.translations.en.text.trim().length>0);if(completeLocalData){setAyahs(data.map((v:any)=>({number:v.ayah_number,numberInSurah:v.ayah_number,text:v.arabic,transliteration:v.transliteration||undefined,surah:surahs.find(s=>s.number===surahNo)})));setTranslations(data.map((v:any)=>({number:v.ayah_number,numberInSurah:v.ayah_number,text:v.translations?.en?.text||'',footnotes:v.translations?.en?.footnotes||''})));setDataSource('local');return;}}}const fallbackEdition=edition==='mifask-quranenc'?'en.sahih':edition;const [arabic,translation]=await Promise.all([fetch('https://api.alquran.cloud/v1/surah/'+surahNo+'/quran-uthmani').then(r=>r.json()),fetch('https://api.alquran.cloud/v1/surah/'+surahNo+'/'+fallbackEdition).then(r=>r.json())]);if(arabic.code===200&&translation.code===200){setAyahs(arabic.data.ayahs);setTranslations(translation.data.ayahs);setDataSource('online');}else throw new Error();}catch{setError('Could not load selected Surah from MIFASK database or online fallback.');}finally{setLoading(false);}})();},[surahNo,edition,surahs]);
 useEffect(()=>{const expectedAyahCount=surahs.find(s=>s.number===surahNo)?.numberOfAyahs;if(!expectedAyahCount)return;const controller=new AbortController();let active=true;setTransliterationByAyah({});setTransliterationStatus('loading');(async()=>{try{const result=await fetchVerifiedTransliteration(surahNo,expectedAyahCount,controller.signal);if(active){setTransliterationByAyah(result);setTransliterationStatus('ready');}}catch{if(active&&!controller.signal.aborted){setTransliterationByAyah({});setTransliterationStatus('unavailable');}}})();return()=>{active=false;controller.abort();};},[surahNo,surahs]);
 useEffect(()=>{if(!loading&&targetAyah){const node=document.getElementById('ayah-'+targetAyah);if(node){node.scrollIntoView({behavior:'smooth',block:'center'});node.classList.add('ayah-target-highlight');}}},[loading,targetAyah,ayahs]);
 async function doSearch(e:React.FormEvent){
  e.preventDefault();
  const term=search.trim();
  if(!term)return;
  setSearching(true);setError('');setResults([]);
  try{
   const sb=getSupabaseClient();
   if(edition==='mifask-quranenc'&&sb){
    const {data,error:localError}=await sb.rpc('ie_search_quran',{p_query:term,p_limit:50});
    if(!localError&&data?.length){
     const resultSurahs=[...new Set(data.map((v:any)=>v.surah_number))];
     const {data:verseDetails,error:detailsError}=await sb.from('ie_quran_verses').select('surah_number,ayah_number,translations').in('surah_number',resultSurahs);
     const translationByKey=new Map<string,{text?:string;footnotes?:string}>();
     if(!detailsError&&verseDetails){
      for(const detail of verseDetails as any[]){const en=detail.translations?.en;if(en&&typeof en.text==='string')translationByKey.set(detail.surah_number+':'+detail.ayah_number,{text:en.text,footnotes:en.footnotes||undefined});}
     }
     const localMatches=data.map((v:any)=>{const en=translationByKey.get(v.surah_number+':'+v.ayah_number);return {number:v.surah_number*100000+v.ayah_number,numberInSurah:v.ayah_number,text:v.arabic,translation:en?.text,footnotes:en?.footnotes,surah:surahs.find(s=>s.number===v.surah_number),translationSource:en?.text?'QuranEnc English Saheeh (local edition v1.1.2)':undefined};});
     const missingTranslations=localMatches.filter((match:any)=>!match.translation);
     if(missingTranslations.length){const fallbackMatches=await lookupOnlineTranslations(missingTranslations);const fallbackByKey=new Map(fallbackMatches.map((match:any)=>[match.surah?.number+':'+match.numberInSurah,match]));for(const match of localMatches){if(!match.translation){const fallback=fallbackByKey.get(match.surah?.number+':'+match.numberInSurah) as any;if(fallback){match.translation=fallback.translation;match.translationSource=fallback.translationSource;}}}}
     setResults(localMatches);
     return;
    }
   }
   const r=await fetch('https://api.alquran.cloud/v1/search/'+encodeURIComponent(term)+'/all/quran-uthmani');
   const x=await r.json();
   if(x.code===200){const matches=x.data.matches||[];setResults(await lookupOnlineTranslations(matches));if(!matches.length)setError('No matches found.');}
   else setError('No search results available.');
  }catch{setError('Qur’an search is temporarily unavailable.');}
  finally{setSearching(false);}
 }
 const selected=surahs.find(s=>s.number===surahNo);
 const savedIds=new Set(saved.map(v=>v.key));
 function toggleSave(a:Ayah,t:Ayah){if(!selected)return;const key=surahNo+':'+a.numberInSurah;if(savedIds.has(key))setSaved(prev=>prev.filter(v=>v.key!==key));else setSaved(prev=>[{key,surahNo,surahName:selected.englishName,ayahNo:a.numberInSurah,arabic:a.text,translation:t?.text||'',footnotes:t?.footnotes||'',transliteration:transliterationByAyah[a.numberInSurah]||a.transliteration||'',edition},...prev]);}
 const displayed=showSaved?saved.filter(v=>v.surahNo===surahNo).map(v=>({...v,transliteration:v.transliteration||transliterationByAyah[v.ayahNo]||''})):ayahs.map((a,i)=>({key:surahNo+':'+a.numberInSurah,surahNo,surahName:selected?.englishName||'',ayahNo:a.numberInSurah,arabic:a.text,translation:translations[i]?.text||'',footnotes:translations[i]?.footnotes||'',transliteration:transliterationByAyah[a.numberInSurah]||a.transliteration||'',edition}));
 async function playAyah(ayahNo:number,key:string){setAudioState({key,loading:true});try{const globalNo=surahs.slice(0,surahNo-1).reduce((n,s)=>n+s.numberOfAyahs,0)+ayahNo;const r=await fetch('https://api.alquran.cloud/v1/ayah/'+globalNo+'/ar.alafasy');if(!r.ok)throw new Error();const x=await r.json();const audioUrl=typeof x.data?.audio==='string'?new URL(x.data.audio):null;if(x.code===200&&audioUrl instanceof URL&&audioUrl.protocol==='https:')setAudioState({key,url:audioUrl.toString(),loading:false});else throw new Error();}catch{setAudioState({key,loading:false,error:'Audio unavailable. Please try again.'});}}
 return <div className="page-shell quran-reader"><div className="page-hero"><span className="section-kicker">Qur’an Reader</span><h1>Read & explore the Qur’an</h1><p>Read Arabic text alongside a selected English translation, search Arabic words, and save verses privately on this device.</p><form className="quran-search" onSubmit={doSearch}><input value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search an Arabic word or phrase…" aria-label="Search Arabic Qur'an text"/><button className="button" type="submit" disabled={searching}>{searching?'Searching…':'Search'}</button></form></div>
 {error&&<div className="admin-error quran-error">{error}</div>}
 {search.trim()&&results.length>0&&<section className="quran-results"><div className="section-heading"><div><h2>Search matches</h2><p className="muted">{results.length} match{results.length===1?'':'es'}</p></div><button className="admin-secondary" onClick={()=>{setResults([]);setSearch('');}}>Clear</button></div>{results.map((a,i)=><div className="quran-ayah" key={a.number||i}><div className="ayah-meta">{a.surah?.englishName||'Surah'} · {a.numberInSurah}</div><p dir="rtl" lang="ar" className="ayah-arabic">{a.text}</p>{a.translation&&<p className="ayah-translation">{a.translation}</p>}{a.translationSource&&<small className="ayah-translation-source">Translation source: {a.translationSource}</small>}{a.footnotes&&<details className="ayah-footnotes"><summary>Translation footnotes</summary><p>{a.footnotes}</p></details>}<button className="admin-secondary" type="button" onClick={()=>{const targetSurah=a.surah?.number||surahNo;setResults([]);setSearch('');setShowSaved(false);if(targetSurah===surahNo){setTargetAyah(a.numberInSurah);document.getElementById('ayah-'+a.numberInSurah)?.scrollIntoView({behavior:'smooth',block:'center'});}else{setSurahNo(targetSurah);setTargetAyah(a.numberInSurah);}}}>Read in context</button></div>)}</section>}
 <section className="quran-reading"><div className="quran-controls"><label>Surah<select value={surahNo} onChange={e=>{setSurahNo(Number(e.target.value));setShowSaved(false);}}>{surahs.map(s=><option key={s.number} value={s.number}>{s.number}. {s.englishName} — {s.englishNameTranslation}</option>)}</select></label><label>English translation<select value={edition} onChange={e=>setEdition(e.target.value)}>{editions.map(e=><option key={e.id} value={e.id}>{e.name}</option>)}</select></label><button className="admin-secondary" onClick={()=>setShowSaved(v=>!v)}>{showSaved?'Show Surah':'Saved verses ('+saved.length+')'}</button>{selected&&<div className="surah-meta"><span>{selected.revelationType}</span><span>{selected.numberOfAyahs} ayahs</span></div>}</div>
 {selected&&<div className="surah-title"><h2>{selected.englishName}</h2><p>{selected.englishNameTranslation}</p><div dir="rtl" lang="ar">{selected.name}</div></div>}{!loading&&transliterationStatus==='loading'&&<p className="quran-source-note">Loading the pinned Tanzil transliteration for this Surah…</p>}{!loading&&transliterationStatus==='unavailable'&&<p className="quran-source-note">The pinned Tanzil transliteration could not be fetched and verified for this Surah. No unverified fallback is shown.</p>}{!loading&&transliterationStatus==='ready'&&<p className="quran-transliteration-attribution">Latin transliteration: Tanzil Project, served by fawazahmed0/quran-api (edition ara-quran-la). The pinned UmmahLibrary attribution identifies this verbatim edition as CC BY 3.0 and applies a 2007–2024 Tanzil notice. Tanzil’s current general Text License page displays a 2007–2021 notice; it does not explicitly identify this transliteration edition. This notice mismatch and transliteration-specific terms remain unresolved. Direct Tanzil clarification has not been independently obtained. <a href="https://tanzil.net/docs/Text_License" target="_blank" rel="noreferrer">Tanzil text licence</a> · <a href="https://tanzil.net/updates/" target="_blank" rel="noreferrer">Tanzil updates</a> · <a href="https://github.com/UmmahLibrary/ummah-library/blob/2e0250d136553d0363fc00b6ef247c3cfa7e2f1a/packages/data/ATTRIBUTION.md" target="_blank" rel="noreferrer">Pinned data attribution</a>. This is a mechanical romanisation, not a translation or tafsir.</p>}
 {loading?<div className="empty-state">Loading Qur’an text and translation…</div>:<div className="quran-ayah-list">{displayed.map((v,i)=><article id={"ayah-"+v.ayahNo} className="quran-ayah" key={v.key}><div className="ayah-meta"><span>Ayah {v.ayahNo}</span><div className="ayah-actions"><button className="ayah-audio-button" onClick={()=>playAyah(v.ayahNo,v.key)} disabled={audioState.key===v.key&&audioState.loading}>{audioState.key===v.key&&audioState.loading?'Loading audio…':'▶ Listen'}</button><button className="ayah-bookmark" onClick={()=>{if(showSaved){setSaved(prev=>prev.filter(s=>s.key!==v.key));}else toggleSave(ayahs[i],translations[i]);}}>{savedIds.has(v.key)?'★ Saved':'☆ Save verse'}</button></div></div><p className="ayah-arabic" dir="rtl" lang="ar">{v.arabic}</p>{v.transliteration&&<p className="ayah-transliteration" lang="en">{v.transliteration}</p>}{v.translation&&<p className="ayah-translation">{v.translation}</p>}{v.footnotes&&<details className="ayah-footnotes"><summary>Translation footnotes</summary><p>{v.footnotes}</p></details>}{audioState.key===v.key&&audioState.url&&<audio className="ayah-audio-player" controls autoPlay src={audioState.url}>Your browser does not support audio playback.</audio>}{audioState.key===v.key&&audioState.url&&<small className="quran-audio-attribution">Reciter: Mishary Rashid Alafasy. Stream source: <a href="https://alquran.cloud" target="_blank" rel="noreferrer">AlQuran Cloud / Islamic Network</a>. Recordings remain copyrighted by their respective reciters and rights holders. <a href="https://alquran.cloud/terms-and-conditions" target="_blank" rel="noreferrer">Audio terms</a>.</small>}{audioState.key===v.key&&audioState.error&&<p className="quran-audio-error">{audioState.error}</p>}</article>)}</div>}
 <div className="quran-nav"><button className="admin-secondary" disabled={surahNo<=1} onClick={()=>{setSurahNo(surahNo-1);setShowSaved(false);}}>← Previous Surah</button><button className="admin-secondary" disabled={surahNo>=114} onClick={()=>{setSurahNo(surahNo+1);setShowSaved(false);}}>Next Surah →</button></div></section>
 <div className="quran-source"><strong>Content source:</strong> {dataSource==='local'&&edition==='mifask-quranenc'?'MIFASK’s local copy of QuranEnc English Saheeh (Noor International Center), version 1.1.2. Arabic text, English translation, and supplied footnotes are retained unchanged.':'Online fallback from AlQuran Cloud; selected edition: '+(editions.find(e=>e.id===edition)?.name||edition)+(edition==='mifask-quranenc'?' (Sahih International fallback)':'')+'.'} <strong>Surah metadata:</strong> AlQuran Cloud. QuranEnc permits republication under its terms: unchanged text, source/publisher and version attribution, footnotes retained, updates to the latest edition, and no inappropriate ads. <a href="https://quranenc.com/en/browse/english_saheeh/" target="_blank" rel="noreferrer">QuranEnc source edition and terms</a> · <a href="https://alquran.cloud/api" target="_blank" rel="noreferrer">AlQuran Cloud API</a>. Translation is not the Arabic Qur’an or a substitute for tafsir or scholarly explanation; check recitation and textual details with a trusted Mushaf. {transliterationStatus==='ready'&&' Latin transliteration is fetched live and checked against per-Surah Git blob hashes; it is not stored in MIFASK.'}</div>
 </div>;
}
