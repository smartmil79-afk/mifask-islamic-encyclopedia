import Link from 'next/link';

export const metadata = {
  title: 'Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'The MIFASK Adhkar library is being held for source-rights and scholarly review before publication.',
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
          <p>The 34 stored records have been reconciled against the pinned upstream dataset. The upstream distinction between entries intended for the morning, the evening, or both is now preserved: 16 entries are for both periods, 10 are morning-only, and 8 are evening-only. Existing metadata snapshots have been retained.</p>
          <p>The upstream repository declares an MIT licence, but a repository-level licence does not by itself establish redistribution rights for every underlying text, translation, or external audio asset. The rights and attribution of the underlying materials still require review.</p>
          <p>Adhkar entries are not displayed on this page yet. Source matching and classification reconciliation do not amount to scholarly verification. No entry is presented as independently scholarly verified; the wording, source citations, and grading statements remain pending qualified review.</p>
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
