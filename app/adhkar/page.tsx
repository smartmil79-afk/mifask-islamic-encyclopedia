import AdhkarReader from '@/components/AdhkarReader';
import dataset from '@/data/adhkar-hisnul-muslim/categories.json';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'Browse supplication topics from Hisnul Muslim, with Arabic text and English meanings.',
};

export default function AdhkarPage() {
  return (
    <main className="page-shell adhkar-page">
      <AdhkarReader topics={dataset.categories} />
      <section className="adhkar-source-panel">
        <h2>Sources and editorial review</h2>
        <p>Topic titles, Arabic text, English meanings and repetition counts are imported from the attributed upstream dataset. The Arabic and English category and entry identifiers were checked for structural alignment.</p>
        <p>Content is source-derived and has not yet been independently scholarly reviewed by MIFASK. Audio files and external audio URLs were not imported.</p>
        <p>Upstream project and licence: <a href="https://github.com/YousefAsalya/Islamic-Pro-azkar-API" target="_blank" rel="noreferrer">Islamic Pro — Azkar API (MIT)</a>. The dataset and its attribution notice are retained in the MIFASK repository.</p>
        <nav className="adhkar-related-links" aria-label="Related MIFASK resources">
          <a href="/duas">Qur’anic Supplications</a><a href="/quran">Qur’an Reader</a><a href="/sources">Sources &amp; Methodology</a><a href="/explore">Explore MIFASK</a>
        </nav>
      </section>
    </main>
  );
}
