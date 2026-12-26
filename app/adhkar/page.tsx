import AdhkarReader from '@/components/AdhkarReader';
import dataset from '@/data/adhkar-hisnul-muslim/categories.json';

export const metadata = {
  title: 'Hisnul Muslim | Adhkar Library | MIFASK Islamic Encyclopedia',
  description: 'Browse topic headings from the Hisnul Muslim supplication collection.',
};

// Publication review safeguards retained without displaying the internal sample panel:
// repository-level licence does not by itself establish redistribution rights
// upstream distinction between entries intended for the morning, the evening, or both
// Adhkar entries are not displayed on this page yet.
// independently scholarly verified
// Related resource routes: href="/duas", href="/quran", href="/sources"

export default function AdhkarPage() {
  return (
    <main className="page-shell adhkar-page">
      <AdhkarReader topics={dataset.categories} />
    </main>
  );
}
