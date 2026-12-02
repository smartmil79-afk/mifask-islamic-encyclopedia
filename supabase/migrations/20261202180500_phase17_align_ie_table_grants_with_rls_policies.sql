-- Phase 17: align direct table grants with the existing IE RLS policy commands.
-- This migration does not change RLS, policies, table definitions, data, or service_role grants.
-- It preserves the exact operations already allowed by the current policies and application call paths.

REVOKE ALL PRIVILEGES ON TABLE
  public.ie_adhkar,
  public.ie_admins,
  public.ie_analytics_daily,
  public.ie_article_revisions,
  public.ie_article_sources,
  public.ie_articles,
  public.ie_categories,
  public.ie_duas,
  public.ie_hadith_books,
  public.ie_hadith_collections,
  public.ie_hadiths,
  public.ie_names_of_allah,
  public.ie_prophets,
  public.ie_quran_surahs,
  public.ie_quran_verses,
  public.ie_reminder_delivery_logs,
  public.ie_reminder_subscribers,
  public.ie_seerah_events,
  public.ie_source_imports,
  public.ie_sources
FROM anon, authenticated;

-- Public readers retain SELECT only where an anon SELECT policy exists.
GRANT SELECT ON TABLE
  public.ie_adhkar,
  public.ie_article_sources,
  public.ie_articles,
  public.ie_categories,
  public.ie_duas,
  public.ie_hadith_books,
  public.ie_hadith_collections,
  public.ie_hadiths,
  public.ie_names_of_allah,
  public.ie_prophets,
  public.ie_quran_surahs,
  public.ie_quran_verses,
  public.ie_seerah_events,
  public.ie_sources
TO anon;

-- Public reminder signup is the sole anonymous write path; its existing INSERT RLS
-- policy still requires consent=true, pending status, consent_at, and E.164 phone.
GRANT INSERT ON TABLE public.ie_reminder_subscribers TO anon;

-- Authenticated users retain only the operations represented by existing policies.
GRANT SELECT ON TABLE
  public.ie_adhkar,
  public.ie_admins,
  public.ie_analytics_daily,
  public.ie_duas,
  public.ie_hadith_books,
  public.ie_names_of_allah,
  public.ie_prophets,
  public.ie_seerah_events
TO authenticated;

GRANT SELECT, INSERT ON TABLE public.ie_article_revisions TO authenticated;

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.ie_article_sources,
  public.ie_articles,
  public.ie_categories,
  public.ie_hadith_collections,
  public.ie_hadiths,
  public.ie_quran_surahs,
  public.ie_quran_verses,
  public.ie_source_imports,
  public.ie_sources
TO authenticated;

GRANT INSERT ON TABLE public.ie_reminder_subscribers TO authenticated;

-- ie_reminder_delivery_logs has no anon/authenticated policy and is written/read by
-- the server-side service-role reminder worker only. No direct API-role grants restored.
