import { createClient } from '@supabase/supabase-js';

export type AdhkarRecord = {
  id: string; title: string; category: string | null; arabic: string | null;
  transliteration: string | null; translations: Record<string, { text?: string } | string> | null;
  repetition: number | null; source_refs: Record<string, unknown> | null; metadata: Record<string, unknown> | null;
};

export async function getAdhkarRecords(): Promise<{ records: AdhkarRecord[]; error: boolean }> {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return { records: [], error: true };
  try {
    const supabase = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data, error } = await supabase.from('ie_adhkar')
      .select('id,title,category,arabic,transliteration,translations,repetition,source_refs,metadata')
      .order('id');
    if (error) return { records: [], error: true };
    return { records: (data || []) as AdhkarRecord[], error: false };
  } catch {
    return { records: [], error: true };
  }
}
