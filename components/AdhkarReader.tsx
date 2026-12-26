'use client';

import { useMemo, useState } from 'react';

type Adhkar = {
  id: string;
  title: string;
  category: string | null;
  arabic: string | null;
  transliteration: string | null;
  translations: Record<string, { text?: string } | string> | null;
  repetition: number | null;
  source_refs: Record<string, unknown> | null;
  metadata: Record<string, unknown> | null;
};

function textValue(value: unknown): string {
  if (typeof value === 'string') return value;
  if (value && typeof value === 'object' && 'text' in value && typeof (value as {text?: unknown}).text === 'string') return (value as {text:string}).text;
  return '';
}

function safeAudio(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  try {
    const url = new URL(value);
    const ownStorage = url.protocol === 'https:' && url.hostname === 'honsqapwikfghoubwhcf.supabase.co' && url.pathname.startsWith('/storage/v1/object/public/adhkar-audio/');
    return ownStorage ? url.toString() : null;
  } catch { return null; }
}

export default function AdhkarReader({ records, error }: { records: Adhkar[]; error: boolean }) {
  const [period, setPeriod] = useState('all');
  const [query, setQuery] = useState('');
  const [expanded, setExpanded] = useState<string | null>(null);
  const [bookmarks, setBookmarks] = useState<string[]>([]);
  const filtered = useMemo(() => records.filter((item) => {
    const classification = item.metadata?.phase17_source_classification as
      | { source_type_label?: string }
      | undefined;
    const sourceType = (classification?.source_type_label || '').toLowerCase();
    const periodMatch = period === 'all' ||
      (period === 'morning' && (sourceType === 'morning_only' || sourceType === 'both_morning_and_evening')) ||
      (period === 'evening' && (sourceType === 'evening_only' || sourceType === 'both_morning_and_evening'));
    const needle = query.trim().toLowerCase();
    const searchMatch = !needle || [item.title, item.arabic, item.transliteration, textValue(item.translations?.en)].some((v) => (v || '').toLowerCase().includes(needle));
    return periodMatch && searchMatch;
  }), [records, period, query]);

  return (
    <div className="adhkar-reader">
      <section className="adhkar-intro-card">
        <div><span className="adhkar-kicker">MIFASK · DAILY REMEMBRANCE</span><h1>Hisnul Muslim</h1><p className="adhkar-arabic-title" lang="ar" dir="rtl">حصن المسلم</p><p>Fortress of the Muslim — an independent MIFASK reading experience for daily supplications.</p></div>
        <div className="adhkar-stat"><strong>{records.length}</strong><span>records currently available</span></div>
      </section>
      <section className="adhkar-toolbar" aria-label="Adhkar filters">
        <div className="adhkar-period-tabs">
          {['all','morning','evening'].map((item) => <button key={item} type="button" className={period===item?'active':''} onClick={()=>setPeriod(item)}>{item==='all'?'All available':item[0].toUpperCase()+item.slice(1)}</button>)}
        </div>
        <input value={query} onChange={(e)=>setQuery(e.target.value)} placeholder="Search supplications…" aria-label="Search supplications"/>
      </section>
      {error ? <div className="empty-state"><h2>Adhkar library temporarily unavailable</h2><p>MIFASK could not reach its content database. Please try again later.</p></div> : filtered.length ? <div className="adhkar-record-list">
        {filtered.map((item,index) => {
          const translation = textValue(item.translations?.en);
          // Current rows store one legacy audio_url field. It is usually an
          // externally hosted Arabic recitation, so safeAudio deliberately
          // rejects it. Only future MIFASK-owned storage URLs may play.
          const audio = item.metadata?.audio_urls && typeof item.metadata.audio_urls === 'object'
            ? item.metadata.audio_urls as Record<string, unknown>
            : {};
          const arabicAudio = safeAudio(audio.ar || audio.arabic || item.metadata?.audio_url);
          const englishAudio = safeAudio(audio.en || audio.english || item.metadata?.audio_url_en);
          const source = item.source_refs && Object.keys(item.source_refs).length ? JSON.stringify(item.source_refs) : '';
          return <article className="adhkar-record" key={item.id}>
            <div className="adhkar-record-top"><span className="adhkar-index">{String(index+1).padStart(2,'0')}</span><span className="adhkar-category">{(() => {
                const classification = item.metadata?.phase17_source_classification as { source_type_label?: string } | undefined;
                const label = classification?.source_type_label;
                return label === 'both_morning_and_evening' ? 'Morning & evening' : label === 'morning_only' ? 'Morning' : label === 'evening_only' ? 'Evening' : 'Supplication';
              })()}</span><button type="button" className="adhkar-bookmark" aria-pressed={bookmarks.includes(item.id)} onClick={()=>setBookmarks(old=>old.includes(item.id)?old.filter(x=>x!==item.id):[...old,item.id])}>{bookmarks.includes(item.id)?'★ Saved':'☆ Save'}</button></div>
            <h2>{item.title}</h2>
            {item.arabic && <p className="adhkar-arabic-text" lang="ar" dir="rtl">{item.arabic}</p>}
            {item.transliteration && <p className="adhkar-transliteration">{item.transliteration}</p>}
            {translation && <div className="adhkar-translation"><span>ENGLISH MEANING</span><p>{translation}</p></div>}
            <div className="adhkar-record-footer"><span>Repeat {item.repetition && item.repetition > 0 ? item.repetition : 'as indicated in source'}</span><button type="button" onClick={()=>setExpanded(expanded===item.id?null:item.id)}>{expanded===item.id?'Hide details':'Source & audio'}</button></div>
            {expanded===item.id && <div className="adhkar-details">
              {source && <p><strong>Source references:</strong> {source}</p>}
              <div className="adhkar-audio-grid">
                <div><strong>Arabic recitation</strong>{arabicAudio?<audio controls preload="none" src={arabicAudio}/>:<p>Recording not yet cleared for MIFASK hosting.</p>}</div>
                <div><strong>English narration</strong>{englishAudio?<audio controls preload="none" src={englishAudio}/>:<p>No verified English narration is available for this record.</p>}</div>
              </div>
            </div>}
          </article>;
        })}
      </div> : <div className="empty-state"><h2>No matching supplications</h2><p>Try another search or select a different period.</p></div>}
      <p className="adhkar-editorial-note">Collection status: these are the records currently stored in MIFASK, not a claim that the full Hisnul Muslim collection has been imported. Source wording, translation rights, audio permissions and scholarly references require review before a complete public edition can be declared.</p>
    </div>
  );
}
