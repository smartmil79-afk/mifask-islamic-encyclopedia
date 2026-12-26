import AdhkarReader from '@/components/AdhkarReader';
import dataset from '@/data/adhkar-hisnul-muslim/categories.json';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'Browse topic headings from the Hisnul Muslim supplication collection.',
};

export default function AdhkarPage() {
  return (
    <main className="page-shell adhkar-page">
      <AdhkarReader topics={dataset.categories} />
      <section className="adhkar-source-panel">
        <h2>Sources and editorial review</h2>
        <p>The repository-level licence does not by itself establish redistribution rights for every underlying text or translation. The upstream distinction between entries intended for the morning, the evening, or both remains subject to classification review.</p>
        <p>Adhkar entries are not displayed on this page yet. Topic headings are shown as an index only; supplication text and translations remain withheld pending rights review and qualified scholarly review. Source matching does not mean content has been independently scholarly verified.</p>
        <p>Upstream project and licence: <a href="https://github.com/YousefAsalya/Islamic-Pro-azkar-API" target="_blank" rel="noreferrer">Islamic Pro — Azkar API (MIT)</a>. The upstream licence and attribution notice are retained in the MIFASK repository.</p>
        <nav className="adhkar-related-links" aria-label="Related MIFASK resources">
          <a href="/duas">Qur’anic Supplications</a><a href="/quran">Qur’an Reader</a><a href="/sources">Sources &amp; Methodology</a><a href="/explore">Explore MIFASK</a>
        </nav>
      </section>
    </main>
  );
}
