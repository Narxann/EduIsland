-- 0009: 2026 onoos shine Supabase tusul deer public husnegtuud Data API-d
-- avtomataar neegdehgui bolson (changelog #45329). Tiimees backend-iin
-- service_role-d l erh ogno. anon/authenticated-d ogohgui: suragchdiin
-- medeelel zovhon backend-eer damjina.
grant usage on schema public to service_role;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
-- daraa nemegdeh husnegtuuded ch avtomataar
alter default privileges in schema public grant select, insert, update, delete on tables to service_role;
alter default privileges in schema public grant usage, select on sequences to service_role;
