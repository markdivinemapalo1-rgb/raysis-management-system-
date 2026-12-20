# Raysis V3 retail and handset staging test plan

## Before running SQL
- [ ] Select the intended staging Supabase project (not production).
- [ ] Run `docs/V3-PREFLIGHT.sql`; stop if any required V2 prerequisite is missing or unexpected V3 objects already exist.
- [ ] Apply the seven V3 migrations one at a time, in numeric order, waiting for success after each.
- [ ] Run `docs/V3-POST-MIGRATION-VERIFICATION.sql` after all seven migrations.


Do not run these tests against live business data. Use a staging Supabase project and test accounts for CEO, Mansa and Chinsali.

## Database migration
- [ ] Confirm the V2 combined-upgrade migration is applied and public.capture_raysis_audit() exists.
- [ ] Apply 202612190001_raysis_v3_retail_electronics.sql, then 202612190002_raysis_v3_purchasing_transfers.sql, then 202612190003_raysis_v3_costing_profit_reports.sql, then 202612190004_raysis_v3_handset_transfers.sql, then 202612190005_raysis_v3_handset_after_sales.sql, then 202612190006_raysis_v3_retail_payment_ledger.sql, then 202612190007_raysis_v3_idempotent_sales.sql.
- [ ] Confirm the V3 retail, handset, supplier, purchase, purchase-line, transfer and handset after-sales tables exist.
- [ ] Confirm RLS is enabled on all V3 tables.
- [ ] Confirm retail, handset, purchase and transfer RPCs are executable by authenticated users but not anon.
- [ ] Confirm the v3_retail_profit_by_branch view is security-invoker and readable by authenticated users only.
- [ ] Confirm handset transfer, after-sales and V3 payment RPCs are authenticated-only.
- [ ] Confirm initial payment triggers exist on retail_sales and phone_sales.
- [ ] Confirm retail_sales and phone_sales have unique client_operation_id indexes and the idempotent sale RPCs are authenticated-only.
- [ ] Confirm no service-role key is present in browser files.

## Unified branch collections report
- [ ] Select daily, weekly, monthly and yearly periods and verify V3 receipts use payment date.
- [ ] Confirm retail and handset deposits appear in the correct branch and payment-method totals.
- [ ] Record a later payment against an older sale; confirm it appears in the current collection period without moving the original sale into that period.
- [ ] Compare each branch's V3 collection breakdown with the underlying v3_retail_payments ledger rows.
- [ ] Record a payment using each supported method plus an unfamiliar/custom method; confirm the custom method is included under Other and all method columns sum to the branch ledger total.
- [ ] Confirm CEO sees both branches while each branch account sees only its permitted branch.
- [ ] Confirm the report clearly marks V3 finance data unavailable when migrations or permissions are missing; do not interpret missing data as zero collections.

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

## V3 additional payment retry queue
- [ ] Double-click Record Payment rapidly; confirm only one local payment operation is created and only one ledger entry is posted.
- [ ] Queue a payment while signed in as Mansa, switch to Chinsali on the same device, and confirm the Mansa queue item is neither displayed nor synced under the Chinsali session.
- [ ] Attempt a manual retry while signed into a different branch; confirm the client refuses to submit the queued operation.
- [ ] Confirm a branch-scoped user cannot create a payment from a cached sale belonging to the other branch.
- [ ] Record an additional retail payment and confirm it appears once in the V3 payment ledger.
- [ ] Simulate a response timeout after the payment is committed, then retry the saved operation; confirm the same payment ID is returned and the balance is not reduced twice.
- [ ] Reload the browser while a payment attempt is awaiting confirmation; sign in as the same user and verify the persisted queue retries with its original operation ID.
- [ ] Confirm an overpayment or branch-permission rejection is marked for attention and does not retry indefinitely.
- [ ] Verify payment queue entries are only visible to their originating user and permitted branch.
- [ ] With a sale sync request held in flight in browser tab A, enqueue a second sale in tab B; confirm both operation IDs remain in local storage after tab A completes.
- [ ] Repeat the in-flight enqueue test for the payment queue; confirm a newly added payment operation is not lost when an earlier payment sync completes.
- [ ] Remove one needs-attention queue item while another tab adds a new item; confirm removal affects only the selected operation and preserves the new item.
- [ ] While tab A is syncing a sale operation, have tab B append a different sale; confirm tab B's append cannot roll tab A's operation from confirmed back to sending/pending.
- [ ] Repeat the stale-snapshot append test for the V3 payment queue.
- [ ] While a sale/payment operation is in flight, manually retry or otherwise change that same operation in another tab; confirm the late response only updates it if it is still in the expected sending state.
- [ ] Confirm every sale/payment status update re-reads the latest persisted queue and preserves unrelated operations added by another tab.
- [ ] Switch accounts or branches while a queue request is in flight; confirm the response updates only its matching operation ID and does not overwrite other queued operations.
- [ ] Switch accounts or branches while a sale RPC is in flight; confirm the old session's response does not update queue status or refresh the newly signed-in user's cache.
- [ ] Hold the secondary retail_products stock-refresh request after a sale RPC succeeds, switch accounts or branches, then release it; confirm the old session does not write its stock snapshot or mark its queue row confirmed in the new session.
- [ ] Repeat the account/branch-switch test while an additional payment RPC is in flight; confirm the payment remains safely retryable under its original account with the same operation UUID.



## Offline-first V3 retail and handset sales
- [ ] Sign in online as Mansa and open Retail & Electronics; confirm the retail catalogue and in-stock handset register are cached for that user and branch.
- [ ] Reload and enter offline mode with the same account; confirm the cached product and handset selectors remain available.
- [ ] Record a retail sale offline; confirm a durable queue row and stable operation UUID are stored before any cloud request.
- [ ] Record another offline retail sale for the same SKU; confirm local available quantity is reduced by the first queued quantity and overselling the local snapshot is blocked.
- [ ] Record a handset sale offline; confirm the device is locally reserved and cannot be selected for another sale on that device.
- [ ] Close/reopen the PWA while offline; confirm queued sales and local reservations survive reload.
- [ ] Reconnect; confirm each operation retries with its original UUID, stock is deducted once and handset status changes once.
- [ ] Simulate a timeout after server commit; confirm retry returns the original sale ID and does not duplicate stock/payment entries.
- [ ] Create conflicting offline sales on two devices; confirm the server accepts only valid stock and rejected sales are marked needs_attention without silent deletion.
- [ ] Confirm queue records are scoped to the signed-in user and branch; another user cannot sync or inspect the first user's queued sales.
- [ ] On one shared device, sign in as a second user in the same branch while the first user has a pending offline sale; confirm the second user sees no private sale details but the local stock reservation still reduces available quantity.
- [ ] Confirm the first user's pending sale syncs only after that same user signs in again.
- [ ] Confirm the cache is refreshed from the server after a retail sale is confirmed; if refresh fails, local stock is decremented without falsely refreshing the snapshot timestamp.
- [ ] Confirm a handset disappears from the local available-device cache after its sale is confirmed.
- [ ] Confirm a provisional offline receipt reference remains visible in the queue and is replaced with the server receipt number after confirmation.
- [ ] Change a product price while a retail sale is queued offline; confirm sync rejects the stale price and does not sell at an undisclosed new price.
- [ ] Change a handset selling price while its sale is queued offline; confirm sync rejects the stale price and requires the cashier to refresh and re-enter the sale.

## Idempotent retail and handset sale retries
- [ ] Call record_retail_sale_idempotent with a new UUID; confirm exactly one sale and one stock deduction.
- [ ] Retry the identical request with the same UUID; confirm the same sale ID is returned and stock is not deducted again.
- [ ] Reuse the UUID with a different product, quantity, customer or payment details; expect rejection.
- [ ] Repeat the same checks for record_phone_sale_idempotent; confirm the handset is sold only once.
- [ ] Simulate a response timeout after the server commits, then retry with the original UUID; confirm the original sale ID is returned.

## Unified financial reporting
- [ ] Select a date range and confirm printing sales, retail sales and handset sales are included in total recorded sales.
- [ ] Confirm the branch table separates print, retail and handset sales and shows the combined total.
- [ ] Confirm V3 initial deposits and additional payments are included once from v3_retail_payments, grouped by actual payment receipt date.
- [ ] Confirm V3 outstanding balances are calculated from total_amount less amount_paid for retail/handset sales created in the selected period.
- [ ] Verify CEO sees both branches and each branch account sees only its own totals.
- [ ] Reconcile selected-period V3 receipts against v3_retail_payments rows and initial-deposit triggers; ensure no payment is counted twice.
- [ ] Confirm the report displays a clear warning when V3 migration/payment data is unavailable.

## Unified cashbook (Migration 009)
- [ ] Apply migration 009 only in the approved staging project; confirm the view exists and uses security_invoker=true.
- [ ] As CEO, compare cashbook rows with V2 public.payments and V3 public.v3_retail_payments for the same date range; each ledger row must appear exactly once.
- [ ] Confirm each row shows payment date, branch, source, sale receipt, customer, amount, method, reference and receiving user.
- [ ] As Mansa user, verify no Chinsali cashbook rows appear; repeat with Chinsali user and Mansa rows.
- [ ] Confirm the cashbook uses payment date, including later payments received against older sales.
- [ ] Confirm cashbook totals reconcile to the underlying payment ledgers; do not add sales.amount_paid or V3 sale.amount_paid on top of ledger entries.
- [ ] Export the performance report CSV and confirm it includes the visible unified cashbook rows and totals.
- [ ] Confirm the view is read-only, has no insert/update/delete grants, and does not copy V3 payments into the V2 payments table.

## V3 retail and handset payment ledger
- [ ] Create a retail sale with an initial deposit and confirm one initial payment ledger row is created.
- [ ] Create a handset sale with an initial deposit and confirm one initial payment ledger row is created.
- [ ] Record an additional payment against a retail sale and confirm amount_paid and outstanding balance update together.
- [ ] Record an additional payment against a handset sale and confirm amount_paid and outstanding balance update together.
- [ ] Retry the same payment with the same operation ID and identical details; confirm no duplicate ledger row or balance increase.
- [ ] Reuse an operation ID with a different sale, amount, method, transaction reference or notes; expect rejection without changing the original payment.
- [ ] As a Chinsali user, retry a known Mansa payment operation ID; expect branch-access rejection and no payment details returned. Repeat with a Mansa user against a Chinsali payment.
- [ ] As a Chinsali user, retry a known Mansa retail or handset sale operation ID; expect branch-access rejection and no sale details returned. Repeat in the opposite direction.
- [ ] Attempt a payment greater than the outstanding balance; expect rejection and unchanged sale balance.
- [ ] Confirm Mansa and Chinsali users cannot post payments to the other branch; CEO can see both.
- [ ] Confirm Airtel Money additional payments require a transaction reference.
- [ ] Reconcile ledger entries with initial deposits and subsequent payments against the unified cashbook view; ensure each underlying ledger row appears once.

## Costing and gross-profit reporting
- [ ] Confirm each new retail sale snapshots the current weighted-average unit cost and total cost.
- [ ] Confirm a later purchase does not rewrite cost on historical sales.
- [ ] Confirm each new handset sale snapshots the handset purchase price.
- [ ] Confirm the CEO summary includes both branches and branch users see only their own branch.
- [ ] Reconcile revenue, amount collected, outstanding balance, cost of goods and gross profit against test transactions.
- [ ] Confirm old sales with no recorded cost are visibly treated as incomplete historical costing, not assumed zero-cost profit.

## Serialized handset transfers
- [ ] Create a draft transfer for an in-stock handset; confirm the handset branch and status do not change at draft.
- [ ] Dispatch from the source branch; confirm the handset becomes in_transit and cannot be sold.
- [ ] Confirm the destination branch can see the transfer but the device remains associated with the source branch until receipt.
- [ ] Receive at the destination; confirm current_branch changes, stock_status returns to in_stock, and IMEI/inventory code remain unchanged.
- [ ] Confirm source staff cannot receive and destination staff cannot dispatch.
- [ ] Confirm a second open transfer for the same handset is rejected.
- [ ] Confirm a sold, reserved, under-repair or written-off handset cannot be dispatched.

## Returns, warranty and repairs
- [ ] Open a return case against the original handset sale; confirm device status becomes returned.
- [ ] Open a warranty case with a valid, unexpired warranty period and matching sale; confirm device status becomes under_repair.
- [ ] Attempt a warranty claim with a missing or future start date, or an expired end date; expect rejection.
- [ ] Confirm expired or missing warranty end date is rejected for warranty claims.
- [ ] Open a repair case for an eligible handset and verify branch ownership is enforced.
- [ ] Confirm a second active case for the same handset is rejected.
- [ ] Progress a case through diagnosing / awaiting parts and resolve it with an allowed disposition.
- [ ] Confirm restock returns an eligible device to in_stock; release-to-customer restores sold status for a previously sold device; write-off marks it written_off.
- [ ] Confirm a sold warranty/repair handset cannot be restocked as store inventory.
- [ ] Confirm refund amount is recorded only as case information and is not mistaken for an actual payment/refund posting.
- [ ] Attempt to record a refund on a warranty/repair case or an unresolved/rejected return; expect rejection.
- [ ] Confirm all case and device status changes create audit entries.
- [ ] Confirm branch users cannot open or update cases for another branch.

## Handset supplier intake and purchasing (Migration 008)
- [ ] Register an active handset supplier and confirm the shared supplier directory refreshes.
- [ ] Attempt to register a blank supplier name; expect client-side rejection.
- [ ] Record a handset purchase with supplier, invoice, purchase date, receiving branch, model, IMEI 1, optional IMEI 2/serial, cost and selling price.
- [ ] Confirm the purchase header, purchase item and individual phone device are created together and the device is in stock at the receiving branch.
- [ ] Confirm the purchase reference, supplier invoice, branch, item count and total acquisition cost appear in purchase history.
- [ ] Attempt a duplicate IMEI 1, IMEI 2 cross-match, duplicate serial or duplicate identifier within one batch; expect the entire transaction to roll back.
- [ ] Attempt invalid model, inactive supplier, negative price, malformed IMEI, future purchase date and empty item list; expect rejection with no partial handset record.
- [ ] Confirm a branch user cannot receive into the other branch; CEO can select either branch.
- [ ] Retry the exact same purchase operation after an uncertain network response; confirm the same purchase ID is returned and stock is not duplicated.
- [ ] Reuse the same operation ID with a changed payload; expect rejection.
- [ ] Confirm anonymous users cannot execute the purchase RPC and branch users cannot read another branch's purchase history.
- [ ] Confirm purchase header, supplier and device audit events are recorded.
- [ ] Confirm supplier purchase receiving is online-only; do not assume offline purchase queue support.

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
Historical opening-cost reconciliation remains outstanding. The initial handset supplier intake workflow is implemented in migration 008. The current browser form supports multiple serialized handsets on one supplier invoice; staging must still verify batch rollback and duplicate handling. The V3 payment ledger is included in the main branch performance/financial report but remains a separate source ledger; it is not merged into the V2 print-job payments table or V2 cashbook. The report uses V3 sale creation dates for revenue, actual V3 payment timestamps for collections, and current outstanding balances for V3 sales created during the selected period. Offline stock reservations are device-local; sales made on other devices while disconnected can cause a later server-side rejection that requires staff review. Return-case refund amounts remain informational and are not posted as payment/refund transactions. Richer receiving reconciliation (for example, partial deliveries, supplier credit notes and invoice balance tracking) remains a future improvement. Do not use the branch for live business until all migrations, RLS checks and staging acceptance tests pass.
