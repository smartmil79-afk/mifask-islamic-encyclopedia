import type { Metadata } from 'next';
import './globals.css';
import './phase15-refinements.css';
import Header from '@/components/Header';
import Footer from '@/components/Footer';
import ScrollMotion from '@/components/ScrollMotion';
export const metadata: Metadata = {
  title: { default: 'Mifask Islamic Encyclopedia', template: '%s | Mifask Islamic Encyclopedia' },
  description: 'A comprehensive digital repository of Islamic knowledge — Qur’an, Hadith, Prophets, history, teachings and Muslim life.',
  applicationName: 'Mifask Islamic Encyclopedia',
  icons: { icon: '/favicon.svg', shortcut: '/favicon.svg', apple: '/favicon.svg' },
  metadataBase: new URL('https://mifask-islamic-encyclopedia-liha.vercel.app'),
  openGraph: { title: 'Mifask Islamic Encyclopedia', description: 'Explore Islamic knowledge with context, references and connected learning.', type: 'website' },
};
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body><a className="skip-link" href="#main-content">Skip to main content</a><Header/><ScrollMotion/><main id="main-content" tabIndex={-1}>{children}</main><Footer/></body></html>; }
