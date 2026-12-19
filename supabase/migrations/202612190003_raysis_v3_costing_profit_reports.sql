-- Raysis V3 phase 3: cost snapshots and gross-profit reporting
-- Apply after 202612190001 and 202612190002 in staging first.
begin;

alter table public.retail_products
 add column if not exists average_cost numeric(12,2) not null default 0 check (average_cost>=0);
alter table public.retail_sales
 add column if not exists unit_cost numeric(12,2) not null default 0 check (unit_cost>=0),
 add column if not exists cost_total numeric(12,2) not null default 0 check (cost_total>=0);
alter table public.phone_sales
 add column if not exists cost_total numeric(12,2) not null default 0 check (cost_total>=0);

-- Rebuild purchase receiving to maintain a weighted-average cost for quantity stock.
create or replace function public.receive_retail_purchase(
 p_branch text,p_supplier_id bigint,p_supplier_invoice text,p_lines jsonb,p_notes text default null
) returns bigint
language plpgsql security definer set search_path=public,auth
as $$
declare
 v_role text; v_branch text; v_purchase_id bigint; v_ref text;
 v_line jsonb; v_product public.retail_products%rowtype;
 v_qty numeric; v_cost numeric; v_total numeric:=0; v_line_total numeric; v_new_qty numeric;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_branch not in ('Mansa','Chinsali') then raise exception 'Invalid branch'; end if;
 if jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines)=0 then raise exception 'At least one purchase line is required'; end if;
 select role,branch_name into v_role,v_branch from public.profiles where id=auth.uid();
 if v_role is null then raise exception 'Raysis profile not found'; end if;
 if v_role<>'ceo' and v_branch<>p_branch then raise exception 'Branch access denied'; end if;
 if not exists(select 1 from public.retail_suppliers s where s.id=p_supplier_id and s.active) then raise exception 'Active supplier not found'; end if;
 for v_line in select value from jsonb_array_elements(p_lines) loop
  select * into v_product from public.retail_products where id=(v_line->>'product_id')::bigint for update;
  if not found or v_product.branch_name<>p_branch then raise exception 'Purchase product does not belong to receiving branch'; end if;
  v_qty:=nullif(v_line->>'quantity','')::numeric; v_cost:=nullif(v_line->>'unit_cost','')::numeric;
  if v_qty is null or v_qty<=0 or v_cost is null or v_cost<0 then raise exception 'Invalid purchase quantity or unit cost'; end if;
  v_total:=v_total+(v_qty*v_cost);
 end loop;
 v_ref:='RYS-PO-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10));
 insert into public.retail_purchases(purchase_reference,branch_name,supplier_id,supplier_invoice,subtotal,notes,received_by)
 values(v_ref,p_branch,p_supplier_id,nullif(trim(p_supplier_invoice),''),v_total,nullif(trim(p_notes),''),auth.uid())
 returning id into v_purchase_id;
 for v_line in select value from jsonb_array_elements(p_lines) loop
  select * into v_product from public.retail_products where id=(v_line->>'product_id')::bigint for update;
  v_qty:=(v_line->>'quantity')::numeric; v_cost:=(v_line->>'unit_cost')::numeric;
  v_line_total:=v_qty*v_cost; v_new_qty:=v_product.quantity_on_hand+v_qty;
  insert into public.retail_purchase_lines(purchase_id,product_id,sku,product_name,quantity,unit_cost,line_total)
  values(v_purchase_id,v_product.id,v_product.sku,v_product.product_name,v_qty,v_cost,v_line_total);
  update public.retail_products
   set average_cost=case when v_new_qty>0 then round(((quantity_on_hand*average_cost)+(v_qty*v_cost))/v_new_qty,2) else v_cost end,
       quantity_on_hand=v_new_qty,updated_at=now()
   where id=v_product.id;
  insert into public.retail_stock_movements(product_id,branch_name,movement_type,quantity_delta,reason,reference,recorded_by)
  values(v_product.id,p_branch,'purchase',v_qty,'Supplier purchase received',v_ref,auth.uid());
 end loop;
 return v_purchase_id;
end $$;

-- Snapshot weighted-average cost at sale time. Later purchase prices cannot rewrite past profit.
create or replace function public.record_retail_sale(
 p_product_id bigint, p_quantity numeric, p_customer_name text,
 p_customer_phone text default null, p_amount_paid numeric default 0,
 p_payment_method text default 'Cash', p_payment_reference text default null
) returns bigint
language plpgsql security definer set search_path=public,auth
as $$
declare v_product public.retail_products%rowtype; v_role text; v_branch text;
 v_total numeric(12,2); v_cost_total numeric(12,2); v_sale_id bigint; v_receipt text;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_quantity is null or p_quantity<=0 then raise exception 'Quantity must be greater than zero'; end if;
 if nullif(trim(p_customer_name),'') is null then raise exception 'Customer name is required'; end if;
 select role,branch_name into v_role,v_branch from public.profiles where id=auth.uid();
 if v_role is null then raise exception 'Raysis profile not found'; end if;
 select * into v_product from public.retail_products where id=p_product_id and active=true for update;
 if not found then raise exception 'Active product not found'; end if;
 if v_role<>'ceo' and v_branch<>v_product.branch_name then raise exception 'Branch access denied'; end if;
 if v_product.quantity_on_hand<p_quantity then raise exception 'Insufficient stock'; end if;
 v_total:=round(v_product.selling_price*p_quantity,2);
 v_cost_total:=round(v_product.average_cost*p_quantity,2);
 if coalesce(p_amount_paid,0)<0 or coalesce(p_amount_paid,0)>v_total then raise exception 'Invalid amount paid'; end if;
 if p_payment_method='Airtel Money' and (nullif(trim(p_payment_reference),'') is null or nullif(trim(p_customer_phone),'') is null) then raise exception 'Airtel Money requires customer phone and transaction reference'; end if;
 v_receipt:='RYS-'||case when v_product.branch_name='Mansa' then 'M' else 'C' end||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
 insert into public.retail_sales(receipt_number,product_id,branch_name,sku,product_name,quantity,unit_price,total_amount,amount_paid,customer_name,customer_phone,payment_method,payment_reference,recorded_by,unit_cost,cost_total)
 values(v_receipt,v_product.id,v_product.branch_name,v_product.sku,v_product.product_name,p_quantity,v_product.selling_price,v_total,coalesce(p_amount_paid,0),trim(p_customer_name),nullif(trim(p_customer_phone),''),nullif(trim(p_payment_method),''),nullif(trim(p_payment_reference),''),auth.uid(),v_product.average_cost,v_cost_total)
 returning id into v_sale_id;
 update public.retail_products set quantity_on_hand=quantity_on_hand-p_quantity,updated_at=now() where id=v_product.id;
 insert into public.retail_stock_movements(product_id,branch_name,movement_type,quantity_delta,reason,reference,recorded_by)
 values(v_product.id,v_product.branch_name,'sale',-p_quantity,'Retail sale',v_receipt,auth.uid());
 return v_sale_id;
end $$;

-- Snapshot handset acquisition cost when the phone sale is committed.
create or replace function public.record_phone_sale(
 p_device_id bigint, p_customer_name text, p_customer_phone text default null,
 p_amount_paid numeric default 0, p_payment_method text default 'Cash',
 p_payment_reference text default null
) returns bigint
language plpgsql security definer set search_path=public,auth
as $$
declare v_device public.phone_devices%rowtype; v_role text; v_branch text;
 v_sale_id bigint; v_receipt text;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if nullif(trim(p_customer_name),'') is null then raise exception 'Customer name is required'; end if;
 select role,branch_name into v_role,v_branch from public.profiles where id=auth.uid();
 if v_role is null then raise exception 'Raysis profile not found'; end if;
 select * into v_device from public.phone_devices where id=p_device_id for update;
 if not found then raise exception 'Phone device not found'; end if;
 if v_role<>'ceo' and v_branch<>v_device.current_branch then raise exception 'Branch access denied'; end if;
 if v_device.stock_status<>'in_stock' then raise exception 'This handset is not available for sale'; end if;
 if coalesce(p_amount_paid,0)<0 or coalesce(p_amount_paid,0)>v_device.selling_price then raise exception 'Invalid amount paid'; end if;
 if p_payment_method='Airtel Money' and (nullif(trim(p_payment_reference),'') is null or nullif(trim(p_customer_phone),'') is null) then raise exception 'Airtel Money requires customer phone and transaction reference'; end if;
 v_receipt:='RYS-P-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
 insert into public.phone_sales(receipt_number,device_id,inventory_code,branch_name,brand,model,imei1,serial_number,total_amount,amount_paid,customer_name,customer_phone,payment_method,payment_reference,recorded_by,cost_total)
 values(v_receipt,v_device.id,v_device.inventory_code,v_device.current_branch,v_device.brand_snapshot,v_device.model_snapshot,v_device.imei1,v_device.serial_number,v_device.selling_price,coalesce(p_amount_paid,0),trim(p_customer_name),nullif(trim(p_customer_phone),''),nullif(trim(p_payment_method),''),nullif(trim(p_payment_reference),''),auth.uid(),v_device.purchase_price)
 returning id into v_sale_id;
 update public.phone_devices set stock_status='sold',sold_date=current_date,sold_to=trim(p_customer_name),updated_at=now() where id=v_device.id;
 return v_sale_id;
end $$;

create or replace view public.v3_retail_profit_by_branch
with (security_invoker=true)
as
select branch_name,
       sum(revenue)::numeric(14,2) as revenue,
       sum(collected)::numeric(14,2) as collected,
       sum(outstanding)::numeric(14,2) as outstanding,
       sum(cost_total)::numeric(14,2) as cost_of_goods,
       sum(revenue-cost_total)::numeric(14,2) as gross_profit
from (
 select branch_name,total_amount as revenue,amount_paid as collected,
        total_amount-amount_paid as outstanding,cost_total
 from public.retail_sales
 union all
 select branch_name,total_amount as revenue,amount_paid as collected,
        total_amount-amount_paid as outstanding,cost_total
 from public.phone_sales
) s
group by branch_name;

revoke all on public.v3_retail_profit_by_branch from anon,public;
grant select on public.v3_retail_profit_by_branch to authenticated;
revoke all on function public.receive_retail_purchase(text,bigint,text,jsonb,text) from public,anon;
revoke all on function public.record_retail_sale(bigint,numeric,text,text,numeric,text,text) from public,anon;
revoke all on function public.record_phone_sale(bigint,text,text,numeric,text,text) from public,anon;
grant execute on function public.receive_retail_purchase(text,bigint,text,jsonb,text) to authenticated;
grant execute on function public.record_retail_sale(bigint,numeric,text,text,numeric,text,text) to authenticated;
grant execute on function public.record_phone_sale(bigint,text,text,numeric,text,text) to authenticated;

commit;
