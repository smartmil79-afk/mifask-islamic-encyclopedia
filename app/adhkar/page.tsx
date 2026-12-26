import Link from 'next/link';
import { createClient } from '@supabase/supabase-js';

export const dynamic = 'force-dynamic';

type AdhkarRow = {
  id: string;
  title: string;
  category: string | null;
  arabic: string | null;
  transliteration: string | null;
  translations: Record<string, { text?: string } | string> | null;
  repetition: number | null;
  source_refs: unknown;
  metadata: Record<string, unknown> | null;
};

type Period = 'morning' | 'evening' | 'both' | 'unknown';

function getPeriod(row: AdhkarRow): Period {
  const raw = row.metadata?.type ?? row.metadata?.source_type ?? row.metadata?.period_type;
  if (raw === 0 || raw === '0' || raw === 'both') return 'both';
  if (raw === 1 || raw === '1' || raw === 'morning') return 'morning';
  if (raw === 2 || raw === '2' || raw === 'evening') return 'evening';
  const label = String(raw ?? '').toLowerCase();
  if (label.includes('morning') && label.includes('evening')) return 'both';
  if (label === 'morning') return 'morning';
  if (label === 'evening') return 'evening';
  return 'unknown';
}

function english(row: AdhkarRow): string {
  const value = row.translations?.en;
  if (typeof value === 'string') return value;
  return value?.text || '';
}

function sourceLinks(row: AdhkarRow) {
  const refs = Array.isArray(row.source_refs) ? row.source_refs : [];
  return refs.map((ref) => {
    if (typeof ref === 'string') return { label: ref, url: null as string | null };
    if (ref && typeof ref === 'object') {
      const item = ref as Record<string, unknown>;
      return {
        label: String(item.title || item.name || item.reference || item.source || 'Source reference'),
        url: typeof item.url === 'string' && /^https:\/\//i.test(item.url) ? item.url : null,
      };
    }
    return null;
  }).filter((item): item is { label: string; url: string | null } => item !== null);
}

async function getAdhkar(): Promise<{ rows: AdhkarRow[]; error: boolean }> {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return { rows: [], error: true };
  const sb = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await sb
    .from('ie_adhkar')
    .select('id,title,category,arabic,transliteration,translations,repetition,source_refs,metadata')
    .order('id');
  if (error) {
    console.error('Adhkar library query failed:', error.message);
    return { rows: [], error: true };
  }
  return { rows: (data || []) as AdhkarRow[], error: false };
}

const sourceCommit = '39d422fb3e3a6608b47a8f4e1040543220bfd215';
const sourceRepo = 'https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB';

export default async function AdhkarPage() {
  const { rows, error } = await getAdhkar();
  const prepared = rows.map((row) => ({ ...row, period: getPeriod(row), translation: english(row), sources: sourceLinks(row) }));
  const morning = prepared.filter((row) => row.period === 'morning' || row.period === 'both');
  const evening = prepared.filter((row) => row.period === 'evening' || row.period === 'both');

  return (
    <main className="page-shell">
      <header className="page-hero">
        <span className="section-kicker">MIFASK · Daily Remembrance</span>
        <h1>Adhkar Library</h1>
        <p>Daily remembrances for the morning and evening, presented with their Arabic text, transliteration, English meaning and source references.</p>
      </header>

      <section className="section">
        <div className="source-notice">
          <strong>Source and editorial status</strong>
          <p>These records are matched to the pinned upstream dataset at commit <code>{sourceCommit.slice(0, 12)}</code>. Their source classification is preserved as 16 entries for both periods, 10 for morning only, and 8 for evening only. Stored metadata snapshots have not been discarded.</p>
          <p>The upstream repository declares an MIT licence. That repository-level licence does not by itself establish redistribution rights for every underlying text, translation or external audio asset. Its README attributes English translation and transliteration sources to Hisn Muslim and Sunnah. Audio is not redistributed here; audio links are not exposed by this page.</p>
          <p><strong>Important:</strong> source matching is not independent scholarly verification. All records remain pending scholarly review; source citations, Hadith wording and grading statements have not been independently checked.</p>
          <div className="article-source-links">
            <a href={sourceRepo} target="_blank" rel="noopener noreferrer">Upstream dataset ↗</a>
            <a href={`${sourceRepo}/blob/${sourceCommit}/LICENSE`} target="_blank" rel="noopener noreferrer">Upstream MIT licence ↗</a>
            <a href={`${sourceRepo}/blob/${sourceCommit}/README_EN.md`} target="_blank" rel="noopener noreferrer">Dataset documentation ↗</a>
            <Link href="/duas">Open Qur’anic Supplications</Link>
            <Link href="/quran">Open Qur’an Reader</Link>
            <Link href="/sources">Sources &amp; Methodology</Link>
          </div>
        </div>

        {error ? (
          <div className="empty-state"><h2>Adhkar library unavailable</h2><p>The database could not return the stored records. Please try again later.</p></div>
        ) : rows.length ? (
          <>
            <div className="article-top" style={{ margin: '1.5rem 0' }}>
              <span className="article-tag">{rows.length} stored entries</span>
              <span className="verification-mini-unverified">Scholarly review pending</span>
            </div>
            <div className="adhkar-period-summary">
              <div><strong>{morning.length}</strong><span>For morning</span></div>
              <div><strong>{evening.length}</strong><span>For evening</span></div>
              <div><strong>{prepared.filter((row) => row.period === 'both').length}</strong><span>Both periods</span></div>
            </div>
            <div className="article-grid">
              {prepared.map((row) => (
                <article className="article-card adhkar-card" key={row.id}>
                  <div className="article-top">
                    <span className="article-tag">{row.period === 'both' ? 'Morning & evening' : row.period === 'morning' ? 'Morning only' : row.period === 'evening' ? 'Evening only' : 'Period not classified'}</span>
                    <span className="verification-mini-unverified">Review pending</span>
                  </div>
                  <h2>{row.title}</h2>
                  {row.arabic && <p className="article-arabic" dir="rtl" lang="ar">{row.arabic}</p>}
                  {row.transliteration && <p className="ayah-transliteration" lang="en">{row.transliteration}</p>}
                  {row.translation && <p className="article-summary">{row.translation}</p>}
                  {row.repetition !== null && row.repetition > 0 && <p className="muted">Recitation count: {row.repetition}</p>}
                  {row.metadata?.explanation_of_hadith_vocabulary && <details className="ayah-footnotes"><summary>Vocabulary explanation (source text; review pending)</summary><p>{String(row.metadata.explanation_of_hadith_vocabulary)}</p></details>}
                  {row.sources.length > 0 && <div className="article-source-links">{row.sources.map((source, index) => source.url ? <a key={index} href={source.url} target="_blank" rel="noopener noreferrer">{source.label} ↗</a> : <span key={index}>{source.label}</span>)}</div>}
                  <p className="muted">Source order: {String(row.metadata?.source_order ?? 'Not recorded')} · Scholarly verification pending</p>
                </article>
              ))}
            </div>
          </>
        ) : (
          <div className="empty-state"><h2>No Adhkar records found</h2><p>The database returned no records for this library.</p></div>
        )}
      </section>
      <div className="article-bottom"><Link href="/explore" className="button button-outline">← Back to Explore</Link></div>
    </main>
  );
}
