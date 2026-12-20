-- Read-only verification queries for Raysis V3 migrations.
-- Run after V2 prerequisites and V3 migrations 001 through 009 in the staging Supabase SQL Editor.

-- 1) Required tables and row-level security.
select c.relname as table_name,
       c.relrowsecurity as rls_enabled,
       c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relname in (
    'retail_products','retail_stock_movements','retail_sales',
    'phone_catalogue','phone_devices','phone_sales',
    'retail_suppliers','retail_purchases','retail_purchase_lines','retail_transfers',
    'phone_transfers','phone_service_cases','v3_retail_payments'
  )
order by c.relname;

-- 2) V3 RPC execution grants: anon must be false; authenticated must be true.
select p.proname as function_name,
       pg_get_function_identity_arguments(p.oid) as arguments,
       has_function_privilege('anon',p.oid,'EXECUTE') as anon_can_execute,
       has_function_privilege('authenticated',p.oid,'EXECUTE') as authenticated_can_execute
from pg_proc p
join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public'
  and p.proname in (
    'receive_retail_stock','record_retail_sale','record_phone_sale',
    'receive_retail_purchase','create_retail_transfer',
    'dispatch_retail_transfer','receive_retail_transfer',
    'create_phone_transfer','dispatch_phone_transfer','receive_phone_transfer',
    'open_phone_service_case','update_phone_service_case',
    'v3_record_additional_retail_payment'
  )
order by p.proname;

-- 3) The reporting view must use invoker permissions so base-table RLS applies.
select c.relname as view_name,
       c.reloptions,
       pg_get_viewdef(c.oid,true) as view_definition
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in ('v3_retail_profit_by_branch','v3_retail_payment_summary')
  and c.relkind='v';

-- 4) Critical constraints and indexes.
select conrelid::regclass as table_name, conname, contype,
       pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid in (
  'public.retail_products'::regclass,
  'public.retail_stock_movements'::regclass,
  'public.retail_transfers'::regclass,
  'public.phone_devices'::regclass
)
order by table_name::text,conname;

-- 5) RLS policy inventory for the V3 tables.
select tablename,policyname,cmd,roles,qual,with_check
from pg_policies
where schemaname='public'
  and tablename in (
    'retail_products','retail_stock_movements','retail_sales',
    'phone_catalogue','phone_devices','phone_sales',
    'retail_suppliers','retail_purchases','retail_purchase_lines','retail_transfers',
    'phone_transfers','phone_service_cases','v3_retail_payments'
  )
order by tablename,policyname;


-- 6) Migration 007 expected-price arguments and grants (prevents stale-price offline sales).
select
  has_function_privilege('anon','public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as anon_can_record_retail_sale,
  has_function_privilege('authenticated','public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as authenticated_can_record_retail_sale,
  has_function_privilege('anon','public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as anon_can_record_handset_sale,
  has_function_privilege('authenticated','public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as authenticated_can_record_handset_sale;

-- 7) Confirm all expected V3 relations exist, including payment and reporting objects.
select expected.object_name,
       case when to_regclass('public.'||expected.object_name) is null then 'MISSING' else 'present' end as status
from (values
 ('retail_products'),('retail_stock_movements'),('retail_sales'),
 ('phone_catalogue'),('phone_devices'),('phone_sales'),
 ('retail_suppliers'),('retail_purchases'),('retail_purchase_lines'),
 ('retail_transfers'),('phone_transfers'),('phone_service_cases'),
 ('v3_retail_payments'),('v3_retail_profit_by_branch'),('v3_retail_payment_summary')
) as expected(object_name)
order by expected.object_name;

-- These catalog checks do not replace live tests with CEO, Mansa and Chinsali
-- test accounts. Run the role-isolation and concurrent-sale cases in the
-- V3-RETAIL-STAGING-TEST-PLAN.md before any production rollout.


-- V3 Phase 7: idempotent retail and handset sale retries
select
  to_regclass('public.retail_sales_client_operation_id_uidx') is not null as retail_sale_operation_index_exists,
  to_regclass('public.phone_sales_client_operation_id_uidx') is not null as handset_sale_operation_index_exists,
  to_regprocedure('public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric)') is not null as retail_idempotent_rpc_exists,
  to_regprocedure('public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric)') is not null as handset_idempotent_rpc_exists;

select
  has_function_privilege('anon','public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as anon_can_record_retail_sale,
  has_function_privilege('authenticated','public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as authenticated_can_record_retail_sale,
  has_function_privilege('anon','public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as anon_can_record_handset_sale,
  has_function_privilege('authenticated','public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric)','EXECUTE') as authenticated_can_record_handset_sale;


-- 8) Handset supplier intake: atomic RPC, idempotency, branch RLS and audit.
select
 to_regclass('public.phone_suppliers') is not null as phone_suppliers_exists,
 to_regclass('public.phone_purchases') is not null as phone_purchases_exists,
 to_regclass('public.phone_purchase_items') is not null as phone_purchase_items_exists,
 to_regclass('public.phone_purchases_branch_date_idx') is not null as phone_purchases_branch_date_index_exists,
 to_regprocedure('public.receive_phone_purchase(bigint,text,text,date,text,jsonb,uuid)') is not null as receive_phone_purchase_rpc_exists;

select
 has_function_privilege('anon','public.receive_phone_purchase(bigint,text,text,date,text,jsonb,uuid)','EXECUTE') as anon_can_receive_phone_purchase,
 has_function_privilege('authenticated','public.receive_phone_purchase(bigint,text,text,date,text,jsonb,uuid)','EXECUTE') as authenticated_can_receive_phone_purchase;

select tablename,policyname,cmd,roles,qual,with_check
from pg_policies
where schemaname='public'
 and tablename in ('phone_suppliers','phone_purchases','phone_purchase_items')
order by tablename,policyname;


-- 9) Unified cashbook: one row per V2/V3 ledger payment, invoker permissions,
-- branch-filtered by the signed-in profile. No payment rows are copied between ledgers.
select
  to_regclass('public.raysis_unified_cashbook') is not null as unified_cashbook_exists,
  coalesce(has_table_privilege('anon',to_regclass('public.raysis_unified_cashbook'),'select'),false) as anon_can_read_cashbook,
  coalesce(has_table_privilege('authenticated',to_regclass('public.raysis_unified_cashbook'),'select'),false) as authenticated_can_read_cashbook,
  coalesce(has_table_privilege('authenticated',to_regclass('public.raysis_unified_cashbook'),'insert'),false) as authenticated_can_insert_cashbook,
  coalesce(has_table_privilege('authenticated',to_regclass('public.raysis_unified_cashbook'),'update'),false) as authenticated_can_update_cashbook,
  coalesce(has_table_privilege('authenticated',to_regclass('public.raysis_unified_cashbook'),'delete'),false) as authenticated_can_delete_cashbook;

select c.relname as view_name,
       c.reloptions,
       pg_get_viewdef(c.oid,true) as view_definition
from pg_class c
join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public'
  and c.relname='raysis_unified_cashbook'
  and c.relkind='v';
