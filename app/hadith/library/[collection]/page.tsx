'use client';
import Link from "next/link";
import { useParams, useSearchParams } from "next/navigation";
import { useState, useEffect } from "react";
import { Search, ShieldCheck, ExternalLink, ChevronLeft, ChevronRight } from "lucide-react";

const collections: Record<string,{name:string,arabic:string,compiler:string}> = {
 bukhari:{name:"Sahih al-Bukhari",arabic:"صحيح البخاري",compiler:"Muhammad ibn Isma’il al-Bukhari"},
 muslim:{name:"Sahih Muslim",arabic:"صحيح مسلم",compiler:"Muslim ibn al-Hajjaj"},
 abudawud:{name:"Sunan Abi Dawud",arabic:"سنن أبي داود",compiler:"Abu Dawud al-Sijistani"},
 tirmidhi:{name:"Jamiʿ al-Tirmidhi",arabic:"جامع الترمذي",compiler:"Muhammad ibn Isa al-Tirmidhi"},
 nasai:{name:"Sunan al-Nasa’i",arabic:"سنن النسائي",compiler:"Ahmad ibn Shu‘ayb al-Nasa’i"},
 ibnmajah:{name:"Sunan Ibn Majah",arabic:"سنن ابن ماجه",compiler:"Muhammad ibn Yazid Ibn Majah"},
 malik:{name:"Muwattaʾ Malik",arabic:"الموطأ",compiler:"Malik ibn Anas"},
 riyad:{name:"Riyad as-Salihin",arabic:"رياض الصالحين",compiler:"Yahya ibn Sharaf al-Nawawi"},
};
type RecordData = Record<string,any>;
function recordsFrom(data:any):RecordData[]{ if(Array.isArray(data))return data; for(const k of ["results","hadiths","items","data"])if(Array.isArray(data?.[k]))return data[k]; if(data&&typeof data==="object"&&(data.number!=null||data.hadith_number!=null||data.hadithnumber!=null||data.arabic||data.text_ar||data.hadith||data.english||data.translation||data.text_en))return [data];return [];}
export default function HadithCollectionPage(){
 const routeParams = useParams<{collection:string}>();
 const searchParams = useSearchParams();
 const collectionSlug = routeParams.collection;
 const c=collections[collectionSlug];
 const sourceInfoUrl=collectionSlug==="malik"?"https://github.com/fawazahmed0/hadith-api/tree/df57907be35291c91ad6a6691180e22ca9920784/editions":collectionSlug==="riyad"?"https://github.com/AhmedBaset/hadith-json/tree/70b83d6d21995bb32f8d7271cd75501be5a922a/db/by_book/other_books":"https://sahih-al-bukhari.com/api/"; const [query,setQuery]=useState(""); const [number,setNumber]=useState("1"); const [results,setResults]=useState<RecordData[]>([]); const [selected,setSelected]=useState<RecordData|null>(null); const [loading,setLoading]=useState(false); const [error,setError]=useState("");
 const supported=true;
 async function search(term:string, directNumber?:string){setLoading(true);setError("");setSelected(null);try{const searchParams=new URLSearchParams({book:collectionSlug,q:term});if(directNumber){searchParams.delete("q");searchParams.set("number",directNumber)}const res=await fetch("/api/hadith?"+searchParams.toString());const data=await res.json();if(!res.ok)throw new Error(data?.error?.message||data?.error||"Unable to retrieve records.");const list=recordsFrom(data);setResults(list);if(directNumber&&list.length)setSelected(list[0]);if(!list.length)setError("No records found. Try another reference or search term.");}catch(e:any){setError(e.message||"Search failed.");setResults([]);}finally{setLoading(false)}}
 async function selectRecord(record:RecordData){setSelected(record);const ref=record.number||record.hadithnumber||record.hadith_number||record.reference_number;if(!ref)return;try{const params=new URLSearchParams({book:collectionSlug,number:String(ref)});const response=await fetch("/api/hadith?"+params.toString());if(response.ok){const enriched=await response.json();setSelected((current)=>current===record?{...record,...enriched}:current);}}catch{/* keep the search result readable if translation lookup fails */}}
 useEffect(()=>{if(c&&supported){const requestedNumber=searchParams.get("number")||"1";setNumber(requestedNumber);search("", requestedNumber);}},[collectionSlug,searchParams]);
 if(!c)return <main className="page-shell"><h1>Collection not found</h1><Link href="/hadith/library">Back to library</Link></main>;
 const title=(r:RecordData)=>r.reference||r.collection_reference||r.hadith_reference||((r.book||r.collection||c.name)+" "+(r.number||r.hadith_number||""));
 const arabic=(r:RecordData)=>r.arabic||r.text_ar||r.arabic_text||r.text||r.hadith||"";
 const english=(r:RecordData)=>{const candidates=[r.english,r.text_en,r.translation,r.english_text,r.translated_text,r.translation_text,r.translations?.english,r.translations?.en,r.text?.english,r.text?.en,r.hadith?.english,r.hadith?.en];for(const value of candidates){if(typeof value==="string"&&value.trim())return value;if(value&&typeof value==="object"){const nested=value.english||value.en||value.text;if(typeof nested==="string"&&nested.trim())return nested;}}return "";};
 const chapter=(r:RecordData)=>r.chapter?.title||r.chapter_title||r.chapter||r.book_title||"";
 const grade=(r:RecordData)=>{
 const value=r.grade??r.grading;
 if(typeof value==="string")return value;
 if(value&&typeof value==="object"){
  const label=value.label??value.name??value.grade;
  return typeof label==="string"?label:"";
 }
 return "";
};
 const canonical=(r:RecordData)=>r.canonical||r.url||r.source_url||"";
 const sourceDataset=(r:RecordData)=>r.source_dataset||r.source_refs?.dataset||r.metadata?.source_dataset||"Imported source";
 const malikProvenance=(r:RecordData)=>collectionSlug==="malik"?r.source_refs?.phase17_source_provenance:null;
 const riyadChapterSource=(r:RecordData)=>{
  if(collectionSlug!=="riyad")return null;
  const p=r.source_refs?.phase17_chapter_source;
  const commit="70b83d6d21995bb32f8d7271cd75501be5a922a";
  const pathPrefix="db/by_chapter/other_books/riyad_assalihin/";
  const fileName=typeof p?.file_path==="string"?p.file_path.split("/").pop():"";
  const allowedFile=/^(?:introduction|[1-9]|1[0-9])[.]json$/.test(fileName||"");
  const expectedUrl="https://raw.githubusercontent.com/AhmedBaset/hadith-json/"+commit+"/"+pathPrefix+fileName;
  const recordNumber=Number(r.hadith_number||r.number);
  if(p?.repository!=="AhmedBaset/hadith-json"||p?.commit_sha!==commit||p?.file_path!==pathPrefix+fileName||!allowedFile||p?.file_url!==expectedUrl||! /^[0-9a-f]{40}$/.test(p?.git_blob_sha||"")||!Number.isInteger(p?.chapter_id)||!Number.isInteger(p?.record_count)||!Number.isInteger(p?.source_local_id_first)||!Number.isInteger(p?.source_local_id_last)||!Number.isInteger(p?.db_hadith_number_first)||!Number.isInteger(p?.db_hadith_number_last)||!Number.isInteger(recordNumber)||recordNumber<p.db_hadith_number_first||recordNumber>p.db_hadith_number_last)return null;
  return p;
 };
 const riyadChapterLabel=(r:RecordData)=>{const p=riyadChapterSource(r);return p?(p.chapter_id===0?"Introduction":"Chapter "+p.chapter_id):"";};
 const sourceSection=(r:RecordData)=>{const p=malikProvenance(r);return p?.section_status==="matched_to_pinned_section_index"&&p?.section&&Number.isInteger(p.section.number)?p.section:null;};
 const pinnedSourceUrl=(value:any)=>typeof value==="string"&&value.startsWith("https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/")?value:"";
 const sourceSectionIndexUrl=(r:RecordData)=>pinnedSourceUrl(malikProvenance(r)?.section_index?.url);
 const isUnsectionedPlaceholder=(r:RecordData)=>malikProvenance(r)?.section_status==="upstream_unsectioned_empty_text_placeholder";
 const placeholderSourceLinks=(r:RecordData)=>{const evidence=malikProvenance(r)?.placeholder_evidence;return [{label:"Arabic source record",url:pinnedSourceUrl(evidence?.arabic_record?.url)},{label:"English source record",url:pinnedSourceUrl(evidence?.english_record?.url)}].filter(link=>link.url);};
 const currentNum=Number(selected?.number||selected?.hadith_number||number||1);
 return <main className="page-shell hadith-reader-page">
 <nav className="hadith-reader-breadcrumb"><Link href="/hadith">Hadith Explorer</Link><span>›</span><Link href="/hadith/library">Library</Link><span>›</span><span>{c.name}</span></nav>
 <header className="page-hero hadith-reader-hero"><span className="section-kicker">MIFASK · Hadith Reader</span><div className="hadith-reader-arabic" lang="ar" dir="rtl">{c.arabic}</div><h1>{c.name}</h1><p className="hadith-reader-compiler">Compiled by {c.compiler}</p></header>
 <section className="hadith-reader-search-panel">
  <form onSubmit={e=>{e.preventDefault();search(query)}} className="hadith-reader-search-form"><label><Search size={18}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search Arabic text or topic" /></label><button type="submit" disabled={loading||!query.trim()||!supported}>{loading?"Searching…":"Search"}</button></form>
  <form onSubmit={e=>{e.preventDefault();search("",number)}} className="hadith-reader-number-form"><label>Jump to hadith number<input inputMode="numeric" pattern="[0-9]*" value={number} onChange={e=>setNumber(e.target.value)} placeholder="Hadith number" /></label><button type="submit" disabled={loading||!number.trim()||!supported}>Open</button></form>
  {!supported&&<p className="hadith-reader-unavailable">Reader data is not yet connected for this collection.</p>}
 </section>
 {loading&&!selected&&<div className="hadith-reader-loading"><span className="hadith-reader-spinner"/>Loading Hadith…</div>}
 {error&&<div className="hadith-reader-empty"><p>{error}</p></div>}
 {selected&&<article className="hadith-reader-record hadith-reader-selected"><div className="hadith-reader-record-meta"><span>{title(selected)||"Hadith record"}</span>{grade(selected)&&<span>{grade(selected)}</span>}</div>{chapter(selected)&&<h3>{chapter(selected)}</h3>}
  {sourceSection(selected)&&<div className="hadith-reader-source"><span>Upstream source section (not book/chapter numbering): {sourceSection(selected).number} — {sourceSection(selected).title} (Hadith {sourceSection(selected).first_hadith_number}–{sourceSection(selected).last_hadith_number})</span>{sourceSectionIndexUrl(selected)&&<a href={sourceSectionIndexUrl(selected)} target="_blank" rel="noreferrer">Pinned section index <ExternalLink size={14}/></a>}</div>}
  {riyadChapterSource(selected)&&<div className="hadith-reader-source"><span>Upstream chapter file (source provenance; not a local book-number claim): {riyadChapterLabel(selected)} · {riyadChapterSource(selected).record_count} records · source-local IDs {riyadChapterSource(selected).source_local_id_first}–{riyadChapterSource(selected).source_local_id_last} · database Hadith numbers {riyadChapterSource(selected).db_hadith_number_first}–{riyadChapterSource(selected).db_hadith_number_last}</span><a href={riyadChapterSource(selected).file_url} target="_blank" rel="noreferrer">Pinned chapter JSON <ExternalLink size={14}/></a></div>}
  {isUnsectionedPlaceholder(selected)&&<div className="hadith-reader-empty"><p>This number is recorded by the pinned upstream source as an unsectioned placeholder with no Arabic or English text. MIFASK has not supplied replacement text.</p><div className="hadith-reader-source">{placeholderSourceLinks(selected).map(link=><a key={link.label} href={link.url} target="_blank" rel="noreferrer">{link.label} <ExternalLink size={14}/></a>)}</div></div>}<p className="hadith-reader-text-ar" lang="ar" dir="rtl">{arabic(selected)||"Arabic text unavailable for this record."}</p>{<section className="hadith-reader-translation-block"><h4>English translation</h4>{english(selected)?<><p className="hadith-reader-translation">{english(selected)}</p>{selected.translationSource&&<small className="hadith-reader-translation-source">Translation source: {selected.translationSource}</small>}</>:<p className="hadith-reader-translation-unavailable">An English translation is not available in the returned source record for this narration.</p>}</section>}<div className="hadith-reader-navigation"><button type="button" onClick={()=>{const n=Math.max(1,currentNum-1);setNumber(String(n));search("",String(n))}} disabled={loading||currentNum<=1}><ChevronLeft size={17}/>Previous</button><span>Reference {currentNum||1}</span><button type="button" onClick={()=>{const n=currentNum+1;setNumber(String(n));search("",String(n))}} disabled={loading}><span>Next</span><ChevronRight size={17}/></button></div><div className="hadith-reader-source"><span>Source dataset: {sourceDataset(selected)}</span>{canonical(selected)&&<a href={canonical(selected)} target="_blank" rel="noreferrer">Pinned source file <ExternalLink size={14}/></a>}</div></article>}
 {results.length>0&&!selected&&<section className="section hadith-reader-section"><h2>Search results ({results.length})</h2><div className="hadith-reader-list">{results.map((r,i)=><button className="hadith-reader-result" key={i} onClick={()=>selectRecord(r)}><strong>{title(r)||"Hadith record"}</strong><p>{chapter(r)}</p><span>{arabic(r).slice(0,180)}{arabic(r).length>180?"…":""}</span></button>)}</div></section>}
 <details className="hadith-reader-source-policy"><summary><ShieldCheck size={19}/><strong>Source &amp; attribution</strong></summary><div><p>Muwatta Malik and Riyad as-Salihin are served from MIFASK’s local database copies, with source references retained. Other collections use their configured source APIs. MIFASK does not claim source texts as its own, and imported records are not automatically marked scholarly-verified. Search and metadata are not a substitute for scholarly review.</p>{collectionSlug==="malik"&&<><p>For Muwatta Malik, the reader labels pinned upstream section metadata as a source section, not as MIFASK book or chapter numbering. The two upstream unsectioned empty-text placeholders remain visibly identified and are not replaced with invented text. Repository-level licence metadata does not independently clear underlying text/translation rights.</p><p>The pinned upstream editions catalogue lists the Arabic and English edition author as "Unknown"; MIFASK therefore does not assert a named translator attribution. The repository-level Unlicense is recorded as repository-level provenance only, while underlying text and translation rights remain unverified.</p></>}{collectionSlug==="riyad"&&<><p>For Riyad as-Salihin, the reader exposes the pinned chapter JSON provenance recorded with each imported row. The chapter file and database-number range are source metadata, not a claim that the upstream internal book ID is MIFASK's local book number. The pinned repository README describes its data as scraped from Sunnah.com and no LICENSE file was found at the pinned revision; redistribution rights remain unresolved.</p></>}<a href={sourceInfoUrl} target="_blank" rel="noreferrer">View upstream source <ExternalLink size={13}/></a></div></details>
 </main>;
}