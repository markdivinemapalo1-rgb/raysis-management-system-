-- Raysis V3 Phase 7: idempotent retail and handset sale operations
-- Additive migration. Existing sale rows and legacy RPC signatures remain intact.
begin;

alter table public.retail_sales
  add column if not exists client_operation_id uuid;
alter table public.phone_sales
  add column if not exists client_operation_id uuid;

create unique index if not exists retail_sales_client_operation_id_uidx
  on public.retail_sales(client_operation_id);
create unique index if not exists phone_sales_client_operation_id_uidx
  on public.phone_sales(client_operation_id);

create or replace function public.record_retail_sale_idempotent(
  p_product_id bigint,
  p_quantity numeric,
  p_customer_name text,
  p_customer_phone text,
  p_amount_paid numeric,
  p_payment_method text,
  p_payment_reference text,
  p_client_operation_id uuid,
  p_expected_unit_price numeric
) returns bigint
language plpgsql security definer set search_path=public,auth
as $$
declare
  v_product public.retail_products%rowtype;
  v_role text;
  v_branch text;
  v_total numeric(12,2);
  v_sale_id bigint;
  v_receipt text;
  v_existing public.retail_sales%rowtype;
  v_method text;
  v_reference text;
  v_phone text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_client_operation_id is null then raise exception 'Client operation ID is required'; end if;
  if p_expected_unit_price is null or p_expected_unit_price<=0 then raise exception 'Expected product price is required'; end if;
  if p_quantity is null or p_quantity <= 0 then raise exception 'Quantity must be greater than zero'; end if;
  if nullif(trim(p_customer_name),'') is null then raise exception 'Customer name is required'; end if;
  v_method := nullif(trim(p_payment_method),'');
  v_reference := nullif(trim(p_payment_reference),'');
  v_phone := nullif(trim(p_customer_phone),'');
  if coalesce(p_amount_paid,0)<0 then raise exception 'Invalid amount paid'; end if;

  select role,branch_name into v_role,v_branch from public.profiles where id=auth.uid();
  if v_role is null then raise exception 'Raysis profile not found'; end if;
  select * into v_existing from public.retail_sales where client_operation_id=p_client_operation_id;
  if found then
    if v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if v_existing.product_id<>p_product_id or v_existing.quantity<>p_quantity or v_existing.unit_price<>p_expected_unit_price
       or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different retail sale';
    end if;
    return v_existing.id;
  end if;

  select * into v_product from public.retail_products where id=p_product_id and active=true for update;
  if not found then raise exception 'Active product not found'; end if;
  if v_role<>'ceo' and v_branch is distinct from v_product.branch_name then raise exception 'Branch access denied'; end if;
  -- Recheck after the product row lock: a concurrent retry may have committed while this request waited.
  select * into v_existing from public.retail_sales where client_operation_id=p_client_operation_id;
  if found then
    if v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if v_existing.product_id<>p_product_id or v_existing.quantity<>p_quantity or v_existing.unit_price<>p_expected_unit_price
       or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different retail sale';
    end if;
    return v_existing.id;
  end if;
  if v_product.selling_price<>p_expected_unit_price then raise exception 'Product price changed since this device cached the catalogue. Refresh and enter the sale again.'; end if;
  if v_product.quantity_on_hand<p_quantity then raise exception 'Insufficient stock'; end if;
  v_total:=round(v_product.selling_price*p_quantity,2);
  if coalesce(p_amount_paid,0)>v_total then raise exception 'Invalid amount paid'; end if;
  if v_method='Airtel Money' and (v_reference is null or v_phone is null) then
    raise exception 'Airtel Money requires customer phone and transaction reference';
  end if;

  v_receipt:='RYS-'||case when v_product.branch_name='Mansa' then 'M' else 'C' end||'-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
  insert into public.retail_sales(
    receipt_number,product_id,branch_name,sku,product_name,quantity,unit_price,
    total_amount,amount_paid,customer_name,customer_phone,payment_method,
    payment_reference,recorded_by,client_operation_id
  ) values (
    v_receipt,v_product.id,v_product.branch_name,v_product.sku,v_product.product_name,
    p_quantity,v_product.selling_price,v_total,coalesce(p_amount_paid,0),
    trim(p_customer_name),v_phone,v_method,v_reference,auth.uid(),p_client_operation_id
  ) on conflict (client_operation_id) do nothing returning id into v_sale_id;

  if v_sale_id is null then
    select * into v_existing from public.retail_sales where client_operation_id=p_client_operation_id;
    if found and v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if not found or v_existing.product_id<>p_product_id or v_existing.quantity<>p_quantity or v_existing.unit_price<>p_expected_unit_price
       or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different retail sale';
    end if;
    return v_existing.id;
  end if;

  update public.retail_products set quantity_on_hand=quantity_on_hand-p_quantity,updated_at=now()
    where id=v_product.id;
  insert into public.retail_stock_movements(product_id,branch_name,movement_type,quantity_delta,reason,reference,recorded_by)
    values(v_product.id,v_product.branch_name,'sale',-p_quantity,'Retail sale',v_receipt,auth.uid());
  return v_sale_id;
end $$;

create or replace function public.record_phone_sale_idempotent(
  p_device_id bigint,
  p_customer_name text,
  p_customer_phone text,
  p_amount_paid numeric,
  p_payment_method text,
  p_payment_reference text,
  p_client_operation_id uuid,
  p_expected_selling_price numeric
) returns bigint
language plpgsql security definer set search_path=public,auth
as $$
declare
  v_device public.phone_devices%rowtype;
  v_role text;
  v_branch text;
  v_sale_id bigint;
  v_receipt text;
  v_existing public.phone_sales%rowtype;
  v_method text;
  v_reference text;
  v_phone text;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if p_client_operation_id is null then raise exception 'Client operation ID is required'; end if;
  if p_expected_selling_price is null or p_expected_selling_price<=0 then raise exception 'Expected handset price is required'; end if;
  if nullif(trim(p_customer_name),'') is null then raise exception 'Customer name is required'; end if;
  v_method:=nullif(trim(p_payment_method),'');
  v_reference:=nullif(trim(p_payment_reference),'');
  v_phone:=nullif(trim(p_customer_phone),'');
  if coalesce(p_amount_paid,0)<0 then raise exception 'Invalid amount paid'; end if;

  select role,branch_name into v_role,v_branch from public.profiles where id=auth.uid();
  if v_role is null then raise exception 'Raysis profile not found'; end if;
  select * into v_existing from public.phone_sales where client_operation_id=p_client_operation_id;
  if found then
    if v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if v_existing.device_id<>p_device_id or v_existing.total_amount<>p_expected_selling_price or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different handset sale';
    end if;
    return v_existing.id;
  end if;

  select * into v_device from public.phone_devices where id=p_device_id for update;
  if not found then raise exception 'Phone device not found'; end if;
  if v_role<>'ceo' and v_branch is distinct from v_device.current_branch then raise exception 'Branch access denied'; end if;
  -- Recheck after the device row lock so an in-flight duplicate returns the committed sale.
  select * into v_existing from public.phone_sales where client_operation_id=p_client_operation_id;
  if found then
    if v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if v_existing.device_id<>p_device_id or v_existing.total_amount<>p_expected_selling_price or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different handset sale';
    end if;
    return v_existing.id;
  end if;
  if v_device.selling_price<>p_expected_selling_price then raise exception 'Handset price changed since this device cached the register. Refresh and enter the sale again.'; end if;
  if v_device.stock_status<>'in_stock' then raise exception 'This handset is not available for sale'; end if;
  if coalesce(p_amount_paid,0)>v_device.selling_price then raise exception 'Invalid amount paid'; end if;
  if v_method='Airtel Money' and (v_reference is null or v_phone is null) then
    raise exception 'Airtel Money requires customer phone and transaction reference';
  end if;

  v_receipt:='RYS-P-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,8));
  insert into public.phone_sales(
    receipt_number,device_id,inventory_code,branch_name,brand,model,imei1,serial_number,
    total_amount,amount_paid,customer_name,customer_phone,payment_method,payment_reference,
    recorded_by,client_operation_id
  ) values (
    v_receipt,v_device.id,v_device.inventory_code,v_device.current_branch,v_device.brand_snapshot,
    v_device.model_snapshot,v_device.imei1,v_device.serial_number,v_device.selling_price,
    coalesce(p_amount_paid,0),trim(p_customer_name),v_phone,v_method,v_reference,auth.uid(),p_client_operation_id
  ) on conflict (client_operation_id) do nothing returning id into v_sale_id;

  if v_sale_id is null then
    select * into v_existing from public.phone_sales where client_operation_id=p_client_operation_id;
    if found and v_role<>'ceo' and v_branch is distinct from v_existing.branch_name then raise exception 'Branch access denied'; end if;
    if not found or v_existing.device_id<>p_device_id or v_existing.total_amount<>p_expected_selling_price or v_existing.customer_name<>trim(p_customer_name)
       or v_existing.customer_phone is distinct from v_phone
       or v_existing.amount_paid<>coalesce(p_amount_paid,0)
       or v_existing.payment_method is distinct from v_method
       or v_existing.payment_reference is distinct from v_reference then
      raise exception 'Client operation ID already belongs to a different handset sale';
    end if;
    return v_existing.id;
  end if;

  update public.phone_devices set stock_status='sold',sold_date=current_date,
    sold_to=trim(p_customer_name),updated_at=now() where id=v_device.id;
  return v_sale_id;
end $$;

revoke all on function public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric) from public,anon;
revoke all on function public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric) from public,anon;
grant execute on function public.record_retail_sale_idempotent(bigint,numeric,text,text,numeric,text,text,uuid,numeric) to authenticated;
grant execute on function public.record_phone_sale_idempotent(bigint,text,text,numeric,text,text,uuid,numeric) to authenticated;

commit;
