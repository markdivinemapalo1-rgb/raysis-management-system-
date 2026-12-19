# Raysis Management System V3

Raysis Printing House operations system for Mansa and Chinsali.

## V3 retail and electronics upgrade
- Branch-separated product catalogue and stock quantities.
- Stock receipts and supplier purchases with line-level quantities, costs and supplier invoice references.
- Retail sales with server-side stock validation and atomic stock deduction.
- Two-stage branch transfers: dispatch reduces source stock; destination receipt adds stock.
- Weighted-average purchase costing, cost snapshots at sale time, and branch gross-profit summaries.
- Serialized handset transfers preserve each device's inventory code and IMEI, with an in-transit state and destination receipt.
- Handset return, warranty and repair cases use controlled case resolution and audited stock-status transitions.
- Retail and handset sale RPCs support client operation UUIDs, allowing safe retries after interrupted or uncertain network responses.
- Supabase row-level security limits branch users to their assigned branch; CEO accounts can view both branches.
- Retail products and retail sales remain separate from print-material stock and printing-job sales.

## Current implementation boundary

The development branch contains online quantity-based retail inventory for accessories, a serialized handset register, supplier purchasing for quantity-based retail products, quantity-stock transfers, serialized handset transfers and after-sales case management. Every physical phone has its own inventory record, IMEI/serial uniqueness checks and database-controlled sale, transfer and service-case transitions.

The purchasing/transfers database migration is supabase/migrations/202612190002_raysis_v3_purchasing_transfers.sql. Costing and gross-profit reporting are added by supabase/migrations/202612190003_raysis_v3_costing_profit_reports.sql. It depends on the first V3 migration and existing V2 profiles/audit infrastructure. Supplier purchase receipts and transfer movements are transactionally recorded. Transfer destination SKUs must already exist and be active in the receiving branch.

Not yet complete: handset supplier purchase intake automation, historical opening-cost reconciliation, multi-device offline stock coordination and full end-to-end staging verification. The V3 payment ledger is now included in the main branch performance/financial report, but remains a separate source ledger and is not merged into the V2 print-job payments table or cashbook. The report includes V3 retail/handset revenue by sale date, V3 payment receipts by actual payment date, and current outstanding balances for V3 sales created during the selected period. Offline retail and handset sales can be created from the last saved branch catalogue/device snapshot while disconnected. Sale requests and stable operation UUIDs are persisted locally before sync; same-device reservations are shared across accounts in the same branch, while queue visibility and syncing remain account-scoped. The server remains authoritative and can reject conflicts caused by another device selling stock while this device was offline. Return case refund amounts are recorded for reference only; actual refund posting is not yet integrated. Do not treat this branch as production-ready until migrations, branch-security checks and full staging tests pass.

## Deployment requirements
1. Select the intended staging Supabase project, then run the read-only preflight script `docs/V3-PREFLIGHT.sql`. Stop if required V2 tables, profile columns or audit function are missing, or if unexpected V3 objects already exist.\n2. Preserve the existing V2 Supabase schema and data. Confirm the V2 combined-upgrade migration has created profiles, audit_logs, and capture_raysis_audit() before applying V3.
2. Apply supabase/migrations/202612190001_raysis_v3_retail_electronics.sql.
3. Apply supabase/migrations/202612190002_raysis_v3_purchasing_transfers.sql.
4. Apply supabase/migrations/202612190003_raysis_v3_costing_profit_reports.sql.
5. Apply supabase/migrations/202612190004_raysis_v3_handset_transfers.sql.
6. Apply supabase/migrations/202612190005_raysis_v3_handset_after_sales.sql.
7. Apply supabase/migrations/202612190006_raysis_v3_retail_payment_ledger.sql.
8. Apply supabase/migrations/202612190007_raysis_v3_idempotent_sales.sql.
9. Run docs/V3-POST-MIGRATION-VERIFICATION.sql and confirm supplier, purchase, purchase-line and transfer tables exist with RLS enabled; confirm RPC grants and the security-invoker profit view.
10. Deploy the updated index.html, manifest.webmanifest, and sw.js from branch raysis-v3-retail-electronics.
11. Sign in as CEO and verify both branches; then sign in with one test user per branch and verify cross-branch access is denied.
12. Test purchasing, transfer dispatch/receipt, retail sales, insufficient-stock rejection, and audit/backup procedures before operational use.

## Important
Do not use V3 for live retail transactions until the migrations and branch-access tests have passed. These additive migrations do not intentionally modify or delete V2 sales, quotations, payments or print-material stock records.
