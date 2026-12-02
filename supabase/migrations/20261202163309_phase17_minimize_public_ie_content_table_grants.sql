-- Narrow direct table ACLs to the operations allowed by the existing RLS policies.
-- No RLS policy, table definition, row, function, Auth setting or service_role grant is changed.

REVOKE ALL PRIVILEGES ON TABLE public.ie_article_sources FROM anon;
GRANT SELECT ON TABLE public.ie_article_sources TO anon;

REVOKE ALL PRIVILEGES ON TABLE public.ie_sources FROM anon;
GRANT SELECT ON TABLE public.ie_sources TO anon;

-- The existing ie_source_imports policy is administrator-only for authenticated users.
REVOKE ALL PRIVILEGES ON TABLE public.ie_source_imports FROM anon;

-- ie_hadith_books has a public SELECT policy and no INSERT/UPDATE/DELETE policy.
REVOKE ALL PRIVILEGES ON TABLE public.ie_hadith_books FROM anon, authenticated;
GRANT SELECT ON TABLE public.ie_hadith_books TO anon, authenticated;
