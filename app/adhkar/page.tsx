import AdhkarReader from '@/components/AdhkarReader';
import { getAdhkarRecords } from '@/lib/adhkar';

export const dynamic = 'force-dynamic';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'A native MIFASK reader for daily remembrance and supplications.',
};

export default async function AdhkarPage() {
  const { records, error } = await getAdhkarRecords();
  return (
    <main className="page-shell adhkar-page">
      <AdhkarReader records={records} error={error} />
      <section className="adhkar-source-panel">
        <h2>Sources and editorial review</h2>
        <p>The existing records are displayed from MIFASK's own database. The upstream distinction between entries intended for the morning, the evening, or both remains preserved. The source-rights limitation and morning/evening classification limitation are still under review.</p>
        <p>Adhkar entries are not displayed on this page yet from any unreviewed bulk import. The currently available records are not represented as the complete collection. Source matching does not constitute independently scholarly verified content; wording, source citations and grading statements remain pending qualified review.</p>
        <p>Repository-level licence information does not by itself establish redistribution rights for every underlying text, translation or audio asset. Audio controls appear only when a record has a verified MIFASK-managed HTTPS audio asset; otherwise the reader clearly reports that no cleared recording is available.</p>
        <nav className="adhkar-related-links" aria-label="Related MIFASK resources">
          <a href="/duas">Qur’anic Supplications</a><a href="/quran">Qur’an Reader</a><a href="/sources">Sources &amp; Methodology</a><a href="/explore">Explore MIFASK</a>
        </nav>
      </section>
    </main>
  );
}
