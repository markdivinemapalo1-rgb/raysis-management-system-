# Raysis V3 retail and handset staging test plan

Do not run these tests against live business data. Use a staging Supabase project and test accounts for CEO, Mansa and Chinsali.

## Database migration
- [ ] Confirm the V2 combined-upgrade migration is applied and public.capture_raysis_audit() exists.
- [ ] Apply 202612190001_raysis_v3_retail_electronics.sql, then 202612190002_raysis_v3_purchasing_transfers.sql, then 202612190003_raysis_v3_costing_profit_reports.sql.
- [ ] Confirm the V3 retail, handset, supplier, purchase, purchase-line and transfer tables exist.
- [ ] Confirm RLS is enabled on all V3 tables.
- [ ] Confirm retail, handset, purchase and transfer RPCs are executable by authenticated users but not anon.
- [ ] Confirm the v3_retail_profit_by_branch view is security-invoker and readable by authenticated users only.
- [ ] Confirm no service-role key is present in browser files.

## Access isolation
- [ ] CEO can read Mansa and Chinsali retail products, handset records, purchases, transfers and sales.
- [ ] Mansa user can read only Mansa retail stock, devices, purchases and sales, plus transfers involving Mansa.
- [ ] Chinsali user can read only Chinsali retail stock, devices, purchases and sales, plus transfers involving Chinsali.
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

## Supplier purchasing
- [ ] Create an active supplier and verify authenticated staff can read it.
- [ ] Receive a multi-line purchase into Mansa with supplier invoice/reference and unit costs.
- [ ] Confirm purchase header, line totals, supplier reference, stock increments and movement references agree.
- [ ] Confirm invalid product IDs, products from another branch, zero/negative quantities and invalid costs are rejected.
- [ ] Confirm Chinsali staff cannot receive a Mansa purchase and vice versa.
- [ ] Verify purchase history is branch-scoped and CEO can see both branches.
- [ ] Receive a second purchase of the same SKU at a different cost and verify weighted-average cost is updated correctly.

## Branch transfers
- [ ] Create the same active SKU in both branches.
- [ ] Create a draft transfer from Mansa to Chinsali; confirm no stock changes at draft.
- [ ] Dispatch it; confirm source quantity decreases and a negative transfer movement is recorded.
- [ ] Confirm destination quantity does not increase while the transfer is in transit.
- [ ] Receive it as Chinsali; confirm destination quantity increases and a positive movement is recorded.
- [ ] Attempt a second dispatch or second receipt; expect rejection.
- [ ] Attempt dispatch with insufficient stock; expect rejection and unchanged balances.
- [ ] Verify source users cannot receive for destination and destination users cannot dispatch for source.
- [ ] Verify transfer history is visible to both involved branches and CEO.

## Costing and gross-profit reporting
- [ ] Confirm each new retail sale snapshots the current weighted-average unit cost and total cost.
- [ ] Confirm a later purchase does not rewrite cost on historical sales.
- [ ] Confirm each new handset sale snapshots the handset purchase price.
- [ ] Confirm the CEO summary includes both branches and branch users see only their own branch.
- [ ] Reconcile revenue, amount collected, outstanding balance, cost of goods and gross profit against test transactions.
- [ ] Confirm old sales with no recorded cost are visibly treated as incomplete historical costing, not assumed zero-cost profit.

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
- [ ] No V2 production record is changed or deleted by the V3 migrations.
- [ ] CEO signs off on the staging evidence before production deployment.

## Known V3 gaps
Handset supplier intake automation, handset transfers, returns, warranty/repair workflows, payment-ledger/cashbook integration and offline retry for V3 retail/handset writes are not yet implemented. Gross-profit reporting is implemented from recorded purchase costs; historical stock/sales without cost records still need opening-cost reconciliation. Browser UI is available for supplier creation, single-line purchase receipts, purchase history and draft/dispatch/receive quantity transfers. Multi-line purchase entry and richer receiving reconciliation remain future improvements. Do not use the first V3 slices as a complete retail accounting system.
