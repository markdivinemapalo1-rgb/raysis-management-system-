-- Raysis V3 finance integration: one read-only cashbook across V2 printing and V3 retail/handsets.
-- Additive reporting view only. It does not write to either payment ledger.
begin;

create or replace view public.raysis_unified_cashbook
with (security_invoker=true)
as
select
  'V2_PRINT'::text as source_system,
  'printing'::text as sale_type,
  p.id as payment_id,
  p.sale_id,
  s.branch_name,
  s.receipt_number,
  s.customer_name,
  coalesce(nullif(p.customer_phone,''),s.customer_phone) as customer_phone,
  p.amount,
  p.payment_method,
  p.reference_number,
  p.notes,
  p.received_by,
  p.created_at as payment_date,
  p.client_operation_id
from public.payments p
join public.sales s on s.id=p.sale_id
where exists (
  select 1 from public.profiles viewer
  where viewer.id=auth.uid()
    and (viewer.role='ceo' or viewer.branch_name=s.branch_name)
)

union all

select
  case when p.sale_type='retail' then 'V3_RETAIL' else 'V3_HANDSET' end as source_system,
  p.sale_type,
  p.id as payment_id,
  p.sale_id,
  p.branch_name,
  coalesce(r.receipt_number,h.receipt_number) as receipt_number,
  coalesce(r.customer_name,h.customer_name) as customer_name,
  coalesce(r.customer_phone,h.customer_phone) as customer_phone,
  p.amount,
  p.payment_method,
  p.reference_number,
  p.notes,
  p.received_by,
  p.created_at as payment_date,
  p.client_operation_id
from public.v3_retail_payments p
left join public.retail_sales r
  on p.sale_type='retail' and r.id=p.sale_id
left join public.phone_sales h
  on p.sale_type='handset' and h.id=p.sale_id
where exists (
  select 1 from public.profiles viewer
  where viewer.id=auth.uid()
    and (viewer.role='ceo' or viewer.branch_name=p.branch_name)
);

revoke all on public.raysis_unified_cashbook from public,anon;
grant select on public.raysis_unified_cashbook to authenticated;

notify pgrst, 'reload schema';

commit;
