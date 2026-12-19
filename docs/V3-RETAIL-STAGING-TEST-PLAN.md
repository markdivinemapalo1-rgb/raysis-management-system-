# Raysis V3 retail and handset staging test plan

Do not run these tests against live business data. Use a staging Supabase project and test accounts for CEO, Mansa and Chinsali.

## Database migration
- [ ] Confirm the V2 combined-upgrade migration is applied and `public.capture_raysis_audit()` exists.
- [ ] Apply `supabase/migrations/202612190001_raysis_v3_retail_electronics.sql`.
- [ ] Confirm these tables exist: `retail_products`, `retail_stock_movements`, `retail_sales`, `phone_catalogue`, `phone_devices`, `phone_sales`.
- [ ] Confirm RLS is enabled on all six tables.
- [ ] Confirm retail RPCs and `record_phone_sale` are executable by authenticated users but not anon.
- [ ] Confirm no service-role key is present in browser files.

## Access isolation
- [ ] CEO can read Mansa and Chinsali retail products, handset records and sales.
- [ ] Mansa user can read only Mansa retail stock, devices and sales.
- [ ] Chinsali user can read only Chinsali retail stock, devices and sales.
- [ ] Mansa user cannot create or receive stock for Chinsali.
- [ ] Chinsali user cannot create or receive stock for Mansa.
- [ ] Unauthenticated and anon requests cannot read or mutate V3 tables.

## Quantity-based retail stock
- [ ] Create a product in Mansa and verify it is not visible to the Chinsali account.
- [ ] Create the same SKU in Chinsali and verify branch-level uniqueness is independent.
- [ ] Receive stock and confirm quantity and movement history increase together.
- [ ] Sell available quantity and confirm sale, receipt and stock deduction are committed together.
- [ ] Attempt to sell more than available; confirm the sale is rejected and stock is unchanged.
- [ ] Attempt Airtel Money without customer phone/reference; confirm database rejects it.
- [ ] Confirm a V3 retail audit row is written for product, movement and sale events.

## Serialized handset controls
- [ ] Create a phone catalogue model with brand, model, RAM, storage and colour.
- [ ] Register a handset with IMEI 1 and optional IMEI 2.
- [ ] Confirm a generated inventory code is unique.
- [ ] Try registering a duplicate IMEI 1; expect rejection.
- [ ] Try using an existing IMEI 1 as another handset's IMEI 2; expect rejection.
- [ ] Try registering a duplicate manufacturer serial number (case and punctuation differences); expect rejection.
- [ ] Confirm single-SIM handset registration works with IMEI 2 blank.
- [ ] Complete a handset sale and confirm the handset changes to Sold.
- [ ] Try selling the same handset again; expect rejection.
- [ ] Simulate two concurrent sale requests for one handset; exactly one may succeed.
- [ ] Confirm phone sale and handset status change are atomic and audited.
- [ ] Confirm branch users cannot directly edit handset sale status or delete device records.

## V2 regression and release gate
- [ ] Existing printing sales, quotations, payment ledger and material stock still work.
- [ ] Existing V2 offline queue and retry behavior still works.
- [ ] Existing CEO/Mansa/Chinsali permissions still pass.
- [ ] Backup snapshot includes the V2 records and is retained securely.
- [ ] No V2 production record is changed or deleted by the V3 migration.
- [ ] CEO signs off on the staging evidence before production deployment.

## Known V3 gaps
Supplier purchase orders, transfers, returns, warranty/repair workflows, payment-ledger/cashbook integration, gross-profit reporting and offline retry for V3 retail/handset writes are not yet implemented. Do not use the first V3 slice as a complete retail accounting system.
