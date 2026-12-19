-- Raysis V3 staging investigation (READ ONLY)
-- Run this because preflight reported public.retail_products already present.
-- This script does not alter data or schema.

-- 1) Confirm all V2 prerequisites. Share this result too.
select expected.object_name,
       case when to_regclass('public.'||expected.object_name) is null then 'MISSING' else 'present' end as status
from (values
 ('sales'),('quotations'),('payments'),('stock_movements'),
 ('profiles'),('audit_logs'),('correction_requests')
) as expected(object_name)
order by expected.object_name;

select
  to_regprocedure('public.capture_raysis_audit()') is not null as capture_raysis_audit_exists,
  exists(select 1 from information_schema.columns where table_schema='public' and table_name='profiles' and column_name='role') as profiles_role_column_exists,
  exists(select 1 from information_schema.columns where table_schema='public' and table_name='profiles' and column_name='branch_name') as profiles_branch_name_column_exists;

-- 2) List every V3-related public table currently present.
select table_name
from information_schema.tables
where table_schema='public'
  and (table_name like 'retail_%' or table_name like 'phone_%' or table_name like 'v3_%')
order by table_name;

-- 3) Inspect the existing retail_products table definition.
select ordinal_position,column_name,data_type,is_nullable,column_default
from information_schema.columns
where table_schema='public' and table_name='retail_products'
order by ordinal_position;

-- 4) Inspect constraints and indexes on retail_products.
select c.conname as constraint_name, c.contype as constraint_type, pg_get_constraintdef(c.oid) as definition
from pg_constraint c
where c.conrelid='public.retail_products'::regclass
order by c.conname;

select indexname,indexdef
from pg_indexes
where schemaname='public' and tablename='retail_products'
order by indexname;

-- 5) Inspect row-level security and policies.
select c.relrowsecurity as rls_enabled,c.relforcerowsecurity as rls_forced
from pg_class c
where c.oid='public.retail_products'::regclass;

select policyname,permissive,roles,cmd,qual,with_check
from pg_policies
where schemaname='public' and tablename='retail_products'
order by policyname;

-- 6) Check whether the table has any rows (count only; no customer data is exposed).
select count(*) as retail_products_row_count from public.retail_products;

-- 7) Inspect triggers on the existing table.
select trigger_name,event_manipulation,event_object_table,action_timing,action_statement
from information_schema.triggers
where trigger_schema='public' and event_object_table='retail_products'
order by trigger_name,event_manipulation;

-- 8) Check whether a migration history table exists and whether it records V3.
select to_regclass('supabase_migrations.schema_migrations') as supabase_migration_history_table;
