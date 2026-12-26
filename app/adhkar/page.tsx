import Link from 'next/link';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'Read Hisnul Muslim in Arabic and English and access externally hosted dua recitations.',
};

export default function AdhkarPage() {
  return (
    <main className="page-shell adhkar-page">
      <header className="page-hero adhkar-hero">
        <span className="section-kicker">MIFASK · DAILY REMEMBRANCE</span>
        <h1>Hisnul Muslim</h1>
        <p>حصن المسلم</p>
        <p>Fortress of the Muslim — daily supplications compiled by Shaykh Sa‘eed ibn ‘Ali ibn Wahf al-Qahtani.</p>
      </header>

      <section className="adhkar-reader-section" aria-labelledby="adhkar-reader-title">
        <div className="adhkar-reader-heading">
          <div>
            <span className="adhkar-eyebrow">READ · REFLECT · REMEMBER</span>
            <h2 id="adhkar-reader-title">The complete Hisnul Muslim reader</h2>
            <p>Browse the chapters, read Arabic supplications with English translations, and use the available recitation controls.</p>
          </div>
          <a className="adhkar-open-source" href="https://ummi.mg/en/hisnul-muslim/" target="_blank" rel="noopener noreferrer">Open reader in a new tab ↗</a>
        </div>

        <div className="adhkar-embed-frame">
          <iframe
            title="Hisnul Muslim Arabic and English reader with audio"
            src="https://ummi.mg/en/hisnul-muslim/"
            loading="lazy"
            referrerPolicy="strict-origin-when-cross-origin"
            allow="autoplay; clipboard-read; clipboard-write"
          />
        </div>
        <p className="adhkar-embed-fallback">If the reader does not load inside this page, <a href="https://ummi.mg/en/hisnul-muslim/" target="_blank" rel="noopener noreferrer">open the Hisnul Muslim reader directly</a>. The reader and its audio are served by the external provider, not hosted by MIFASK.</p>
      </section>

      <section className="adhkar-source-panel">
        <h2>Sources and publication notes</h2>
        <p>The external reader identifies the collection as Hisnul Muslim and provides Arabic text, English translation, repetition counts and individual audio recitations. Audio remains on the provider's service; MIFASK does not copy or redistribute those recordings.</p>
        <p><strong>Audio language:</strong> The provider documents audio recitations for individual supplications, but does not clearly identify a separate spoken-English recording for every dua. The available player is presented as the provider supplies it; no English narration is assumed.</p>
        <p><strong>Existing MIFASK records:</strong> The 34 previously stored records are separate from the complete Hisnul Muslim collection. Their upstream distinction between entries intended for the morning, the evening, or both remains preserved. The source-rights limitation and morning/evening classification limitation are still under review. Adhkar entries are not displayed on this page yet from that local dataset.</p>
        <p>Source matching does not constitute independent scholarly verification. No entry is presented as independently scholarly verified; wording, source citations and grading statements remain pending qualified review. A repository-level licence does not by itself establish redistribution rights for every underlying text, translation or audio asset.</p>
        <nav className="adhkar-related-links" aria-label="Related MIFASK resources">
          <Link href="/duas">Qur’anic Supplications</Link>
          <Link href="/quran">Qur’an Reader</Link>
          <Link href="/sources">Sources &amp; Methodology</Link>
          <Link href="/explore">Explore MIFASK</Link>
        </nav>
      </section>
    </main>
  );
}
