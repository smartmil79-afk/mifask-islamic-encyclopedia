-- Phase 17: the article revision RPC is browser-CMS-only.
-- Remove the project's default service_role EXECUTE grant; keep authenticated EXECUTE.
REVOKE ALL ON FUNCTION public.ie_update_article_with_revision(uuid, timestamp with time zone, jsonb, text)
  FROM service_role;
