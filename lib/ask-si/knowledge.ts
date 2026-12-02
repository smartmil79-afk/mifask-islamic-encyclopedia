import { extendedKnowledgeTopics } from "./extended-knowledge";

export type KnowledgeReference = {
  kind: "quran" | "hadith" | "encyclopedia";
  label: string;
  surah?: number;
  ayah?: number;
  collection?: string;
  number?: string;
  note: string;
};

export type KnowledgeTopic = {
  id: string;
  aliases: string[];
  title: string;
  definition: string;
  whenRelevant?: string;
  steps?: { title: string; detail: string; status: "core" | "sunnah" | "adab" }[];
  importantNotes?: string[];
  references: KnowledgeReference[];
  scopeNote: string;
};

export const knowledgeTopics: KnowledgeTopic[] = [
  {
    id: "wudu",
    aliases: ["wudu", "wudhu", "ablution", "minor purification", "ritual washing", "how to make wudu", "how to perform wudu"],
    title: "Wudu (Wuḍūʾ) — ritual purification before prayer",
    definition:
      "Wudu is the prescribed minor ritual washing performed for a state of purity before acts of worship such as salah. It involves washing particular parts of the body and wiping the head in the manner taught in Islam. It is different from ghusl, which is the full ritual bath required in certain states.",
    whenRelevant:
      "The Qur’an sets out the principal acts of wudu in Surah al-Ma’idah 5:6: washing the face, washing the arms up to the elbows, wiping the head, and washing the feet up to the ankles. The same verse also mentions tayammum when water cannot be used or found in the stated circumstances.",
    steps: [
      {
        title: "Make the intention and begin with Bismillah",
        detail:
          "Intend in your heart that you are performing wudu for purification. Begin by saying “Bismillah”. The verbal formula and its legal status are treated differently by the schools of law; do not present it as a universally agreed condition for validity.",
        status: "adab"
      },
      {
        title: "Wash both hands",
        detail:
          "Wash the hands, including between the fingers. The reported description in Muwatta Malik 32 begins with washing the hands before continuing.",
        status: "sunnah"
      },
      {
        title: "Rinse the mouth",
        detail:
          "Take water into the mouth, rinse it, and expel it.",
        status: "sunnah"
      },
      {
        title: "Clean the nose",
        detail:
          "Gently draw water into the nostrils and blow it out. Muwatta Malik 33–34 records the instruction to draw water into the nose and expel it.",
        status: "sunnah"
      },
      {
        title: "Wash the face",
        detail:
          "Wash the whole face within its recognised boundaries. Washing the face is one of the principal acts stated in Qur’an 5:6.",
        status: "core"
      },
      {
        title: "Wash both arms up to and including the elbows",
        detail:
          "Wash the right arm and then the left, ensuring water reaches the elbows. Qur’an 5:6 explicitly mentions the arms up to the elbows.",
        status: "core"
      },
      {
        title: "Wipe the head",
        detail:
          "Wipe the head with wet hands. The extent of the head that must be wiped differs among the schools of law; follow a reliable teaching tradition.",
        status: "core"
      },
      {
        title: "Wash both feet up to and including the ankles",
        detail:
          "Wash the right foot and then the left, ensuring water reaches the ankles and between the toes. Qur’an 5:6 explicitly mentions the feet up to the ankles.",
        status: "core"
      },
      {
        title: "Complete the wudu in order",
        detail:
          "The description in Muwatta Malik 32 reports the Prophet’s wudu as demonstrated by a Companion, including the sequence of washing and wiping. The legal status of sequence and some details differs among schools.",
        status: "sunnah"
      }
    ],
    importantNotes: [
      "The four principal body actions named in Qur’an 5:6 are washing the face, washing the arms to the elbows, wiping the head, and washing the feet to the ankles.",
      "The Sunnah description includes additional actions such as washing the hands first, rinsing the mouth and nose, and repeating some washes. Do not confuse recommended details with the minimum validity requirements in every madhhab.",
      "Do not claim that every school agrees on every detail. In particular, the legal status of intention, saying Bismillah, sequence, continuity, and the amount of the head wiped has recognised differences.",
      "Use water gently and avoid waste."
    ],
    references: [
      { kind: "quran", label: "Qur’an 5:6", surah: 5, ayah: 6, note: "The Qur’anic foundation for the principal acts of wudu and the concession of tayammum." },
      { kind: "quran", label: "Qur’an 4:43", surah: 4, ayah: 43, note: "Mentions purification and tayammum in specified circumstances." },
      { kind: "hadith", label: "Muwatta Malik — Book 2, Section 1, Hadith 1 (MIFASK record 32)", collection: "malik", number: "32", note: "A Companion demonstrates the Prophet’s wudu, including washing the hands, mouth and nose, face, arms, wiping the head, and washing the feet. Numbering differs across editions; this is MIFASK’s imported record number 32." },
      { kind: "hadith", label: "Muwatta Malik, Hadith 33", collection: "malik", number: "33", note: "Reports the instruction to draw water into the nose and expel it." },
      { kind: "hadith", label: "Muwatta Malik, Hadith 34", collection: "malik", number: "34", note: "Also reports the instruction to draw water into the nose and expel it." }
    ],
    scopeNote:
      "This is a general introductory guide, not a madhhab-specific fatwa. Details of obligation and recommended practice differ among recognised schools. Ask which madhhab or trusted teacher's method the user follows when a ruling depends on those differences."
  }
];

const normalize = (value: string) =>
  value.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
    .replace(/[’']/g, "").replace(/[^\p{L}\p{N}\s]/gu, " ")
    .replace(/\s+/g, " ").trim();

export function detectKnowledgeTopic(question: string): KnowledgeTopic | null {
  const q = normalize(question);
  if (!q) return null;
  for (const topic of knowledgeTopics) {
    if (topic.aliases.some(alias => {
      const a = normalize(alias);
      return q === a || q.includes(a) || (a.length > 3 && a.split(" ").every(word => q.includes(word)));
    })) return topic;
  }
  return null;
}

export function detectQuestionIntent(question: string): "definition" | "procedure" | "evidence" | "general" {
  const q = normalize(question);
  if (/\b(how|steps|step by step|perform|make|do|method|procedure|way)\b/.test(q)) return "procedure";
  if (/\b(why|proof|evidence|reference|verse|hadith|source|dalil)\b/.test(q)) return "evidence";
  if (/\b(what is|define|meaning|definition|explain|describe)\b/.test(q)) return "definition";
  return "general";
}
