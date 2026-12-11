'use client';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useState } from 'react';
import { Menu, Search, X, BookOpen } from 'lucide-react';
import styles from './Header.module.css';

export default function Header() {
  const pathname = usePathname();
  const [open, setOpen] = useState(false);
  const isActive = (href: string) => href === '/'
    ? pathname === '/'
    : pathname === href || pathname.startsWith(href + '/');
  const closeMenu = () => {
    setOpen(false);
    document.querySelectorAll('.nav-group[open]').forEach((el) => el.removeAttribute('open'));
  };
  useEffect(() => {
    const handleOutside = (event: MouseEvent) => {
      const nav = document.getElementById('primary-navigation');
      if (nav && !nav.contains(event.target as Node)) {
        document.querySelectorAll('.nav-group[open]').forEach((el) => el.removeAttribute('open'));
      }
    };
    document.addEventListener('click', handleOutside);
    return () => document.removeEventListener('click', handleOutside);
  }, []);
  const closeOtherGroups = (current: HTMLElement) => {
    document.querySelectorAll('.nav-group[open]').forEach((el) => {
      if (el !== current) el.removeAttribute('open');
    });
  };
  const group = (title: string, links: Array<[string, string]>) => {
    const active = links.some(([, href]) => isActive(href));
    return (
      <details className="nav-group" key={title}>
        <summary data-active={active ? 'true' : undefined} onClick={(e) => closeOtherGroups(e.currentTarget.parentElement as HTMLElement)}>{title}</summary>
        <div className="nav-submenu">
          {links.map(([label, href]) => <Link href={href} key={href} aria-current={isActive(href) ? 'page' : undefined} onClick={closeMenu}>{label}</Link>)}
        </div>
      </details>
    );
  };
  return <header className="header"><div className="header-inner">
    <Link href="/" className="brand" aria-label="Mifask Islamic Encyclopedia home" onClick={closeMenu}>
      <span className="brand-mark" aria-hidden="true"><BookOpen size={20}/></span>
      <span><strong>MIFASK</strong><small>ISLAMIC ENCYCLOPEDIA</small></span>
    </Link>
    <nav id="primary-navigation" aria-label="Primary navigation" className={'nav ' + styles.navAligned + ' ' + (open ? 'nav-open' : '')}>
      <Link href="/" aria-current={isActive('/') ? 'page' : undefined} onClick={closeMenu}>Home</Link>
      <Link href="/explore" aria-current={isActive('/explore') ? 'page' : undefined} onClick={closeMenu}>Explore</Link>
      {group('Study', [['Learning Centre','/learn'],['Study Assistant','/assistant'],['Advanced Search','/search'],['Dictionary','/dictionary'],['Knowledge Graph','/knowledge-graph'],['Saved Items','/saved']])}
      {group('Qur’an & Hadith', [['Qur’an Reader','/quran'],['Qur’an Topics','/category/quran'],['Hadith','/hadith'],['Hadith Library','/hadith/library'],['Qur’anic Supplications','/duas'],['Adhkar Library','/adhkar']])}
      {group('History', [['Prophets','/category/prophets'],['Companions','/companions'],['Seerah','/seerah'],['Fiqh','/category/fiqh']])}
      {group('Resources', [['Toolkit','/toolkit'],['Daily Reminders','/reminders'],['Creative Gallery','/gallery'],['Sources & Methodology','/sources']])}
    </nav>
    <div className="header-actions">
      <Link className="search-shortcut" href="/search" aria-label="Open search"><Search size={17}/><span>Search</span></Link>
      <button type="button" className="icon-button mobile-menu" onClick={() => setOpen(!open)} aria-label={open ? 'Close navigation menu' : 'Open navigation menu'} aria-expanded={open} aria-controls="primary-navigation">{open ? <X size={19}/> : <Menu size={19}/>}</button>
    </div>
  </div></header>;
}
