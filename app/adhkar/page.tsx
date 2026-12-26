import Link from 'next/link';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'Browse Hisnul Muslim supplications with Arabic text, English translation, repetition guidance and externally hosted audio.',
};

export default function AdhkarPage() {
  return (
    <main className="page-shell">
      <header className="page-hero">
        <span className="section-kicker">MIFASK · Daily Remembrance</span>
        <h1>Hisnul Muslim</h1>
        <p>Fortress of the Muslim — daily supplications and remembrance compiled by Shaykh Sa‘eed ibn ‘Ali ibn Wahf al-Qahtani.</p>
      </header>

      <section className="section">
        <div className="source-notice">
          <strong>Read and listen to Hisnul Muslim</strong>
          <p>Use the external reader below to browse the collection with Arabic supplication text, English translation, repetition guidance and individual audio recitations. Audio is streamed from the external provider; MIFASK does not copy or host those recordings.</p>
          <div className="article-source-links">
            <a href="https://ummi.mg/en/hisnul-muslim/" target="_blank" rel="noopener noreferrer">Open Hisnul Muslim reader and audio</a>
            <a href="https://hisnulmuslim.org/" target="_blank" rel="noopener noreferrer">Original Hisnul Muslim source</a>
          </div>
          <p><strong>Audio language note:</strong> The external reader confirms individual audio recitations and English translations. It does not clearly document a separate spoken-English track for every supplication. Please use its audio controls for the available recitation; MIFASK will not label a recording as English narration unless that is verified.</p>
        </div>
      </section>

      <section className="section">
        <div className="source-notice">
          <strong>Source and editorial review</strong>
          <p>The 34 previously stored records were reconciled against a pinned upstream dataset. The upstream distinction between entries intended for the morning, the evening, or both is preserved: 16 entries are for both periods, 10 are morning-only, and 8 are evening-only. Existing metadata snapshots have been retained.</p>
          <p>The upstream repository declares an MIT licence, but a repository-level licence does not by itself establish redistribution rights for every underlying text, translation, or external audio asset. Arabic text from Hisnul Muslim will be preserved without alteration; English translations and audio remain on their respective external sources unless redistribution permissions are confirmed.</p>
          <p>Adhkar entries are not displayed on this page yet. The 34-record dataset is separate and is not represented as the complete Hisnul Muslim collection. Source matching does not constitute independent scholarly verification. No entry is presented as independently scholarly verified; wording, source citations, and grading statements remain pending qualified review.</p>
          <div className="article-source-links">
            <Link href="/duas">Open Qur’anic Supplications</Link>
            <Link href="/quran">Open Qur’an Reader</Link>
            <Link href="/sources">Sources &amp; Methodology</Link>
          </div>
        </div>
      </section>

      <div className="article-bottom">
        <Link href="/explore" className="button button-outline">← Back to Explore</Link>
      </div>
    </main>
  );
}
