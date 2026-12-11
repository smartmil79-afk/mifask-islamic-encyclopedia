import Link from 'next/link';
import { ArrowUpRight, BookOpen, Brain, CalendarDays, Compass, GraduationCap, Heart, LibraryBig, MessageCircle, ScrollText, Search, Sparkles, Users, Wallet } from 'lucide-react';

const groups = [
 { title:'Read & study', intro:'Primary texts and structured learning resources.', items:[
  {name:'Qur’an reader',desc:'Read verses, compare available translations, search and save passages.',href:'/quran',icon:BookOpen,status:'Available'},
  {name:'Hadith library',desc:'Browse collections with edition-aware references and source notes.',href:'/hadith/library',icon:LibraryBig,status:'Available'},
  {name:'Islamic topics',desc:'Explore the growing encyclopedia of beliefs, worship and Muslim life.',href:'/explore',icon:ScrollText,status:'Available'},
  {name:'Arabic learning',desc:'Build familiarity with Arabic vocabulary and foundational reading.',href:'/learn',icon:GraduationCap,status:'Available'},
  {name:'Dictionary',desc:'Look up key Arabic and Islamic terms.',href:'/dictionary',icon:Search,status:'Available'},
 ]},
 { title:'Ask, connect & reflect', intro:'Tools that connect ideas, sources and personal study.', items:[
  {name:'Ask SI',desc:'Ask questions and explore answers grounded in the MIFASK knowledge library.',href:'/assistant',icon:MessageCircle,status:'Available'},
  {name:'Cross-references',desc:'Follow links between Qur’anic passages, narrations and topics.',href:'/cross-references',icon:Sparkles,status:'Available'},
  {name:'Knowledge graph',desc:'Explore relationships between people, places and concepts.',href:'/knowledge-graph',icon:Brain,status:'Available'},
  {name:'Daily reminders',desc:'Read and share reflections and reminders.',href:'/reminders',icon:Heart,status:'Available'},
  {name:'Saved study',desc:'Return to saved content and study references.',href:'/saved',icon:ScrollText,status:'Available'},
 ]},
 { title:'People & history', intro:'Learn about the messengers, companions and the Prophetic biography.', items:[
  {name:'Prophets',desc:'Explore the prophets mentioned in Islamic sources.',href:'/prophets',icon:Users,status:'Available'},
  {name:'Seerah',desc:'Study the life and mission of Prophet Muhammad ﷺ.',href:'/seerah',icon:BookOpen,status:'Available'},
  {name:'Creative gallery',desc:'Visual learning and shareable Islamic reflections.',href:'/gallery',icon:Sparkles,status:'Available'},
 ]},
];
const planned = [
 {name:'Prayer times & Qibla',desc:'Location-aware prayer schedule, Qibla direction and optional alerts.',icon:Compass},
 {name:'Zakat & inheritance tools',desc:'Transparent calculations with documented assumptions and scholarly review.',icon:Wallet},
 {name:'Hijri calendar & date tools',desc:'Calendar conversion and important-date references.',icon:CalendarDays},
 {name:'Learning plans & quizzes',desc:'Structured study paths, revision and progress tracking.',icon:GraduationCap},
];
export default function ToolkitPage(){
 return <main className="page-shell toolkit-page">
  <section className="page-hero"><span className="section-kicker">MIFASK · Learning tools</span><h1>Your Islamic learning workspace</h1><p>One place to read, research, learn and return to trusted references. Choose a tool to continue.</p><div className="toolkit-hero-actions"><Link className="button button-primary" href="/assistant">Ask SI <ArrowUpRight size={16}/></Link><Link className="button button-secondary" href="/quran">Open Qur’an <BookOpen size={16}/></Link></div></section>
  {groups.map(group=><section className="section toolkit-section" key={group.title}><div className="section-heading"><div><span className="section-kicker">Explore MIFASK</span><h2>{group.title}</h2><p className="muted">{group.intro}</p></div></div><div className="toolkit-grid">{group.items.map(item=>{const Icon=item.icon;return <Link href={item.href} className="toolkit-card" key={item.name}><span className="toolkit-icon"><Icon size={21}/></span><span className="toolkit-card-copy"><strong>{item.name}</strong><small>{item.desc}</small></span><span className="toolkit-arrow"><ArrowUpRight size={17}/></span></Link>})}</div></section>)}
  <section className="section toolkit-section toolkit-roadmap"><div className="section-heading"><div><span className="section-kicker">Expansion roadmap</span><h2>More tools in development</h2><p className="muted">These features are part of the uploaded site’s feature set. They will be added after source, calculation and privacy requirements are validated.</p></div></div><div className="toolkit-grid">{planned.map(item=>{const Icon=item.icon;return <article className="toolkit-card toolkit-planned" key={item.name}><span className="toolkit-icon"><Icon size={21}/></span><span className="toolkit-card-copy"><strong>{item.name}</strong><small>{item.desc}</small><em>In development</em></span></article>})}</div></section>
  <p className="toolkit-note">Content and tools are educational. For personal religious rulings, consult a qualified scholar; calculators and practical guidance will display their sources, assumptions and limitations.</p>
 </main>;
}
