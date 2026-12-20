-- Raysis V2/V3 merge-readiness audit
-- READ ONLY: run in Supabase SQL Editor. This script does not alter data or schema.
-- Returns one result set with one row per inspected object.

WITH
table_info AS (
  SELECT 'TABLE'::text AS section,
         jsonb_build_object(
           'table', c.relname,
           'rls_enabled', c.relrowsecurity,
           'force_rls', c.relforcerowsecurity
         ) AS details
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relkind IN ('r','p')
),
column_info AS (
  SELECT 'COLUMN'::text AS section,
         jsonb_build_object(
           'table', c.table_name,
           'column', c.column_name,
           'data_type', c.data_type,
           'udt_name', c.udt_name,
           'nullable', c.is_nullable,
           'default', c.column_default
         ) AS details
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
),
constraint_info AS (
  SELECT 'CONSTRAINT'::text AS section,
         jsonb_build_object(
           'table', t.relname,
           'name', con.conname,
           'type', con.contype,
           'definition', pg_get_constraintdef(con.oid, true)
         ) AS details
  FROM pg_constraint con
  JOIN pg_class t ON t.oid = con.conrelid
  JOIN pg_namespace n ON n.oid = t.relnamespace
  WHERE n.nspname = 'public'
),
index_info AS (
  SELECT 'INDEX'::text AS section,
         jsonb_build_object(
           'table', t.relname,
           'index', i.relname,
           'definition', pg_get_indexdef(i.oid)
         ) AS details
  FROM pg_index x
  JOIN pg_class t ON t.oid = x.indrelid
  JOIN pg_class i ON i.oid = x.indexrelid
  JOIN pg_namespace n ON n.oid = t.relnamespace
  WHERE n.nspname = 'public'
),
policy_info AS (
  SELECT 'POLICY'::text AS section,
         jsonb_build_object(
           'table', p.tablename,
           'policy', p.policyname,
           'command', p.cmd,
           'roles', p.roles,
           'using', p.qual,
           'with_check', p.with_check
         ) AS details
  FROM pg_policies p
  WHERE p.schemaname = 'public'
),
trigger_info AS (
  SELECT 'TRIGGER'::text AS section,
         jsonb_build_object(
           'table', c.relname,
           'trigger', tg.tgname,
           'enabled', tg.tgenabled,
           'definition', pg_get_triggerdef(tg.oid, true)
         ) AS details
  FROM pg_trigger tg
  JOIN pg_class c ON c.oid = tg.tgrelid
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND NOT tg.tgisinternal
),
function_info AS (
  SELECT 'FUNCTION'::text AS section,
         jsonb_build_object(
           'name', p.proname,
           'identity_arguments', pg_get_function_identity_arguments(p.oid),
           'returns', pg_get_function_result(p.oid),
           'security_definer', p.prosecdef,
           'volatility', p.provolatile,
           'definition', pg_get_functiondef(p.oid)
         ) AS details
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
),
all_rows AS (
  SELECT * FROM table_info
  UNION ALL SELECT * FROM column_info
  UNION ALL SELECT * FROM constraint_info
  UNION ALL SELECT * FROM index_info
  UNION ALL SELECT * FROM policy_info
  UNION ALL SELECT * FROM trigger_info
  UNION ALL SELECT * FROM function_info
)
SELECT section, details
FROM all_rows
ORDER BY section, details::text;
