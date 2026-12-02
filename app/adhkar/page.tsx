import Link from 'next/link';

export const metadata = {
  title: 'Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'The MIFASK Adhkar library is undergoing source-rights, attribution and scholarly review.',
};

export default function AdhkarPage() {
  return (
    <main className="page-shell">
      <header className="page-hero">
        <span className="section-kicker">MIFASK · Daily Remembrance</span>
        <h1>Adhkar Library</h1>
        <p>A carefully sourced library of daily remembrance is being prepared for publication.</p>
      </header>
      <section className="section">
        <div className="source-notice">
          <strong>Source and editorial review in progress</strong>
          <p>All 34 stored records were matched against the pinned upstream English dataset at commit 39d422fb3e3a6608b47a8f4e1040543220bfd215. The source classification is now preserved in each record: 16 entries for both morning and evening, 10 for morning only, and 8 for evening only. Each record also retains a snapshot of its previous metadata.</p>
          <p>The upstream repository declares an MIT licence, but the repository-level licence does not by itself establish redistribution rights for every underlying text, translation or external audio asset. Its README attributes the English translation and transliteration sources to Hisn Muslim and Sunnah. No audio is redistributed here.</p>
          <p>The upstream distinction between entries intended for the morning, the evening, or both has now been reconciled and preserved for all 34 records: 16 apply to both periods, 10 to morning only, and 8 to evening only. Each row retains a snapshot of its previous metadata.</p>
          <p>Adhkar entries are not displayed on this page yet. All 34 records remain pending scholarly review and are not independently scholarly verified. Their source citations, Hadith wording and grading statements have not been independently checked.</p>
          <div className="article-source-links">
            <Link href="https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB">Upstream dataset</Link>
            <Link href="https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/LICENSE">Upstream MIT licence</Link>
            <Link href="https://github.com/Seen-Arabic/Morning-And-Evening-Adhkar-DB/blob/39d422fb3e3a6608b47a8f4e1040543220bfd215/README_EN.md">Dataset documentation</Link>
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
