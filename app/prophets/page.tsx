import Link from 'next/link';
import { createClient } from '@supabase/supabase-js';

export const dynamic = 'force-dynamic';

type ProphetReference = {
  surah: number;
  ayah: number;
  label?: string;
  url?: string;
  local_reader?: string;
};
type GroupedProphetReference = {
  surah: number;
  ayah: number;
  label: string;
  externalUrls: string[];
  sourceEntryCount: number;
  sourceRecordVariantCount: number;
};
type ProphetRow = {
  id: string;
  name: string;
  name_arabic: string | null;
  name_transliteration: string | null;
  quran_references: ProphetReference[] | null;
  metadata: Record<string, unknown> | null;
};

function groupReferences(refs: ProphetReference[] | null): GroupedProphetReference[] {
  const grouped = new Map<string, ProphetReference[]>();
  for (const ref of refs || []) {
    if (!Number.isInteger(ref.surah) || !Number.isInteger(ref.ayah)) continue;
    const key = `${ref.surah}:${ref.ayah}`;
    const entries = grouped.get(key) || [];
    entries.push(ref);
    grouped.set(key, entries);
  }

  return Array.from(grouped.values())
    .map((entries) => {
      const first = entries[0]!;
      return {
        surah: first.surah,
        ayah: first.ayah,
        label: first.label || `Qur’an ${first.surah}:${first.ayah}`,
        externalUrls: Array.from(new Set(
          entries
            .map((entry) => entry.url)
            .filter((url): url is string => typeof url === 'string' && url.length > 0),
        )),
        sourceEntryCount: entries.length,
        sourceRecordVariantCount: new Set(entries.map((entry) => JSON.stringify(entry))).size,
      };
    })
    .sort((a, b) => a.surah - b.surah || a.ayah - b.ayah);
}

async function getIndex(): Promise<ProphetRow[]> {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return [];
  const sb = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await sb
    .from('ie_prophets')
    .select('id,name,name_arabic,name_transliteration,quran_references,metadata')
    .order('name');
  if (error) {
    console.error('Prophet reference index query failed:', error.message);
    return [];
  }
  return (data || []) as ProphetRow[];
}

export default async function ProphetsIndexPage() {
  const prophets = await getIndex();
  return (
    <main className="page-shell">
      <header className="page-hero">
        <span className="section-kicker">Qur’an reference index</span>
        <h1>Prophets Mentioned in the Qur’an</h1>
        <p>Browse names with selected Qur’an references and open each verse in MIFASK’s reader or the external reference page.</p>
      </header>
      <section className="section">
        <div className="source-notice">
          <strong>Reference index only — editorial review pending</strong>
          <p>This page exposes names and selected verse links only. Brief story and lesson drafts are stored in the editorial records but are intentionally withheld from this public reference index pending qualified editorial review. None is marked scholarly verified; reference matching is not scholarly verification or editorial approval.</p>
          <p>Repeated entries for the same verse are grouped here for readability. Raw source records and their metadata variants remain unchanged in the editorial data.</p>
        </div>
        {prophets.length ? (
          <div className="article-grid">
            {prophets.map((prophet) => {
              const references = groupReferences(prophet.quran_references);
              return (
                <article className="article-card" key={prophet.id}>
                  <div className="article-top">
                    <span className="article-tag">Qur’an index</span>
                    <span className="verification-mini-unverified">Review pending</span>
                  </div>
                  <h2>{prophet.name}</h2>
                  {prophet.name_arabic && <p className="article-arabic" dir="rtl" lang="ar">{prophet.name_arabic}</p>}
                  <p className="article-summary">Selected Qur’an reference. The associated narrative draft is withheld from this reference-only page pending editorial review.</p>
                  <ul>
                    {references.map((ref) => (
                      <li key={`${ref.surah}:${ref.ayah}`}>
                        <strong>{ref.label}</strong>
                        <div className="article-source-links">
                          <Link href={`/quran?surah=${ref.surah}&ayah=${ref.ayah}`}>Read in MIFASK</Link>
                          {ref.externalUrls.map((url, index) => (
                            <a key={url} href={url} target="_blank" rel="noopener noreferrer">
                              {ref.externalUrls.length === 1 ? 'Open external reference ↗' : `Open external reference ${index + 1} ↗`}
                            </a>
                          ))}
                        </div>
                        {ref.sourceEntryCount > 1 && (
                          <p className="article-summary">
                            Source-index entries for this verse: {ref.sourceEntryCount}. Distinct source-record variants retained: {ref.sourceRecordVariantCount}. Raw source records remain unchanged; editorial review is pending.
                          </p>
                        )}
                      </li>
                    ))}
                  </ul>
                </article>
              );
            })}
          </div>
        ) : (
          <div className="empty-state">
            <h2>Reference index unavailable</h2>
            <p>The database could not return entries. Please try again later.</p>
          </div>
        )}
      </section>
      <div className="article-bottom">
        <Link href="/category/prophets" className="button button-outline">← Back to Prophets articles</Link>
      </div>
    </main>
  );
}
