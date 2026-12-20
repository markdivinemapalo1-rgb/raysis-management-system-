-- Raysis V3 staging preflight (READ ONLY)
-- Run this before applying any V3 migration.
-- Select the intended STAGING project in Supabase first. Do not run against production.

-- 1) V2 tables and V2 combined-upgrade prerequisites.
select expected.object_name,
       case when to_regclass('public.'||expected.object_name) is null then 'MISSING' else 'present' end as status
from (values
 ('sales'),('quotations'),('payments'),('stock_movements'),
 ('profiles'),('audit_logs'),('correction_requests')
) as expected(object_name)
order by expected.object_name;

-- 2) Required audit function and profile columns.
select
  to_regprocedure('public.capture_raysis_audit()') is not null as capture_raysis_audit_exists,
  exists (
    select 1 from information_schema.columns
    where table_schema='public' and table_name='profiles' and column_name='role'
  ) as profiles_role_column_exists,
  exists (
    select 1 from information_schema.columns
    where table_schema='public' and table_name='profiles' and column_name='branch_name'
  ) as profiles_branch_name_column_exists;

-- 3) V2 payment-ledger columns required by the unified cashbook migration.
select expected.column_name,
       exists (
         select 1 from information_schema.columns c
         where c.table_schema='public'
           and c.table_name='payments'
           and c.column_name=expected.column_name
       ) as column_exists
from (values
 ('sale_id'),('amount'),('payment_method'),('reference_number'),
 ('customer_phone'),('received_by'),('notes'),('created_at'),('client_operation_id')
) as expected(column_name)
order by expected.column_name;

-- 3) Confirm the existing V2 audit trigger infrastructure.
select event_object_table as table_name, trigger_name, action_timing, event_manipulation
from information_schema.triggers
where trigger_schema='public'
  and event_object_table in ('sales','quotations','stock_movements','payments','correction_requests')
order by event_object_table,trigger_name,event_manipulation;

-- 4) Confirm whether any V3 relations already exist before applying migrations.
-- If these are present, do not blindly re-run migrations: inspect migration history and
-- verify whether a prior partial application occurred.
select expected.object_name,
       case when to_regclass('public.'||expected.object_name) is null then 'not yet present' else 'already present' end as status
from (values
 ('retail_products'),('retail_sales'),('phone_catalogue'),('phone_devices'),
 ('retail_suppliers'),('retail_purchases'),('retail_transfers'),
 ('phone_transfers'),('phone_service_cases'),('v3_retail_payments'),('raysis_unified_cashbook')
) as expected(object_name)
order by expected.object_name;

-- Expected before V3: all V2 tables, profile role/branch columns, and
-- capture_raysis_audit() should be present. If any are missing, stop and
-- inspect the V2 setup before applying V3 migrations.
