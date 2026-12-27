'use client';
import { useState } from "react";

type Result = { kind: string; title: string; text: string; url: string; source: string; reference?: string; grade?: string; attribution?: string };
type SearchResponse = { mode: string; answer?: string; results: Result[]; note: string; externalSearch?: { label: string; url: string }[]; error?: string };

const suggestions = ["How do I perform wudu?", "What is salah?", "What nullifies fasting?", "What does the Qur’an say about kindness?"];

export default function SIChatbot() {
  const [open, setOpen] = useState(false);
  const [question, setQuestion] = useState("");
  const [loading, setLoading] = useState(false);
  const [response, setResponse] = useState<SearchResponse | null>(null);

  async function ask(value = question) {
    const prompt = value.trim();
    if (!prompt || loading) return;
    setQuestion(prompt);
    setLoading(true);
    setResponse(null);
    try {
      const res = await fetch("/api/asksi", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ question: prompt }) });
      const data = await res.json().catch(() => ({}));
      if (!res.ok) throw new Error(data.error || "ASKSi search is temporarily unavailable. Please try again.");
      if (!data || !Array.isArray(data.results)) throw new Error("ASKSi received an incomplete search response. Please try again.");
      setResponse({
        mode: typeof data.mode === "string" ? data.mode : "site",
        answer: typeof data.answer === "string" ? data.answer : undefined,
        results: data.results,
        note: typeof data.note === "string" ? data.note : "Search completed. Review the source references below.",
        externalSearch: Array.isArray(data.externalSearch) ? data.externalSearch : undefined,
      });
    } catch (error) {
      setResponse({ mode: "error", results: [], note: error instanceof Error ? error.message : "ASKSi could not search right now." });
    } finally { setLoading(false); }
  }

  return <div className="si-chat">
    <button className="si-launch" onClick={() => setOpen(v => !v)} aria-expanded={open}>
      <span className="si-orb">AI</span><span>Ask ASKSi</span><span className="si-launch-arrow">{open ? "−" : "+"}</span>
    </button>
    {open && <section className="si-panel" aria-label="ASKSi Islamic knowledge assistant">
      <header><div><strong>ASKSi · Islamic Knowledge Assistant</strong><small>Search MIFASK first, then trusted external sources</small></div><button onClick={() => setOpen(false)} aria-label="Close assistant">×</button></header>
      <div className="si-content" aria-live="polite">
        <p className="si-intro">Ask about worship, Qur’an, Hadith, Fiqh or Muslim life. ASKSi searches the encyclopedia and displays source references you can open.</p>
        {!response && <div className="si-suggestions">{suggestions.map(item => <button key={item} type="button" onClick={() => ask(item)}>{item}</button>)}</div>}
        {loading && <p className="si-loading">Searching MIFASK’s library and trusted sources…</p>}
        {response && <>
          <p className="si-note">{response.note}</p>{response.answer && <section className="si-answer-card"><strong>Answer</strong><p>{response.answer}</p></section>}
          {response.results.map((item, index) => <article className="si-result" key={item.kind + item.title + index}>
            <div className="si-result-meta"><span>{item.source}</span>{item.grade && <span>{item.grade}</span>}</div>
            <h3>{item.title}</h3>
            {item.attribution && <p className="si-attribution">{item.attribution}</p>}
            <p className="si-result-text">{item.text}</p>
            {item.reference && <small>Reference: {item.reference}</small>}
            <a href={item.url} target={item.kind === "external" ? "_blank" : undefined} rel={item.kind === "external" ? "noopener noreferrer" : undefined}>Open source {item.kind === "external" ? "↗" : "→"}</a>
          </article>)}
          {response.externalSearch?.length ? <div className="si-external"><strong>Continue searching trusted sources</strong>{response.externalSearch.map(item => <a key={item.label} href={item.url} target="_blank" rel="noopener noreferrer">{item.label} ↗</a>)}</div> : null}
          <button className="si-ask-again" onClick={() => { setResponse(null); setQuestion(""); }}>Ask another question</button>
        </>}
      </div>
      <form onSubmit={e => { e.preventDefault(); ask(); }}>
        <input value={question} onChange={e => setQuestion(e.target.value)} placeholder="e.g. What nullifies fasting?" aria-label="Ask ASKSi a question" maxLength={300}/>
        <button disabled={loading || question.trim().length < 3}>{loading ? "Searching…" : "Ask"}</button>
      </form>
      <footer>Educational reference only, not a fatwa. Differences of scholarly opinion should be presented fairly; consult qualified scholars for personal rulings.</footer>
    </section>}
  </div>;
}
