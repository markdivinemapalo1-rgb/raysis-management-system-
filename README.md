# Raysis Management System V3

Raysis Printing House operations system for Mansa and Chinsali.

## V3 retail and electronics upgrade
- Branch-separated product catalogue and stock quantities.
- Stock receipts and supplier purchases with line-level quantities, costs and supplier invoice references.
- Retail sales with server-side stock validation and atomic stock deduction.
- Two-stage branch transfers: dispatch reduces source stock; destination receipt adds stock.
- Weighted-average purchase costing, cost snapshots at sale time, and branch gross-profit summaries.
- Supabase row-level security limits branch users to their assigned branch; CEO accounts can view both branches.
- Retail products and retail sales remain separate from print-material stock and printing-job sales.

## Current implementation boundary

The development branch contains online quantity-based retail inventory for accessories, a serialized handset register, supplier purchasing for quantity-based retail products, and controlled branch transfers for matching SKUs. Every physical phone has its own inventory record, IMEI/serial uniqueness checks and a database-controlled sale transition.

The purchasing/transfers database migration is supabase/migrations/202612190002_raysis_v3_purchasing_transfers.sql. Costing and gross-profit reporting are added by supabase/migrations/202612190003_raysis_v3_costing_profit_reports.sql. It depends on the first V3 migration and existing V2 profiles/audit infrastructure. Supplier purchase receipts and transfer movements are transactionally recorded. Transfer destination SKUs must already exist and be active in the receiving branch.

Not yet complete: handset supplier purchase intake automation, handset transfers, warranty/repairs/returns, payment-ledger integration, historical opening-cost reconciliation, and offline retry for V3 retail/handset writes. Do not treat this branch as production-ready until all migrations and branch-security tests pass.

## Deployment requirements
1. Preserve the existing V2 Supabase schema and data. Confirm the V2 combined-upgrade migration has created profiles, audit_logs, and capture_raysis_audit() before applying V3.
2. Apply supabase/migrations/202612190001_raysis_v3_retail_electronics.sql.
3. Apply supabase/migrations/202612190002_raysis_v3_purchasing_transfers.sql.
4. Apply supabase/migrations/202612190003_raysis_v3_costing_profit_reports.sql.
5. Run docs/V3-POST-MIGRATION-VERIFICATION.sql and confirm supplier, purchase, purchase-line and transfer tables exist with RLS enabled; confirm RPC grants and the security-invoker profit view.
6. Deploy the updated index.html, manifest.webmanifest, and sw.js from branch raysis-v3-retail-electronics.
7. Sign in as CEO and verify both branches; then sign in with one test user per branch and verify cross-branch access is denied.
8. Test purchasing, transfer dispatch/receipt, retail sales, insufficient-stock rejection, and audit/backup procedures before operational use.

## Important
Do not use V3 for live retail transactions until the migrations and branch-access tests have passed. These additive migrations do not intentionally modify or delete V2 sales, quotations, payments or print-material stock records.
