# Raysis Management System V3

Raysis Printing House operations system for Mansa and Chinsali.

## V3 retail and electronics upgrade
- Branch-separated product catalogue and stock quantities.
- Stock receipts with immutable movement history.
- Retail sales with server-side stock validation and atomic stock deduction.
- Supabase row-level security limits branch users to their assigned branch; CEO accounts can view both branches.
- Retail products and retail sales remain separate from print-material stock and printing-job sales.

## Current implementation boundary

The current V3 branch contains online quantity-based retail inventory for accessories and a serialized handset register. Each physical phone has its own inventory record, IMEI/serial uniqueness checks and a database-controlled sale transition. It is not the complete phone/electronics workflow described in the design specification. Supplier purchasing, branch transfers, warranty/repairs/returns, payment-ledger integration, profit reporting and offline retail retry remain future implementation phases. Do not treat this first slice as production-ready until database and branch-security tests pass.

## Deployment requirements
1. Preserve the existing V2 Supabase schema and data. Confirm the V2 combined-upgrade migration has created `profiles`, `audit_logs`, and `capture_raysis_audit()` before applying V3.
2. In the Supabase SQL Editor, apply `supabase/migrations/202612190001_raysis_v3_retail_electronics.sql` after its V2 dependencies.
3. Confirm the three retail tables exist and RLS is enabled.
4. Deploy the updated `index.html`, `manifest.webmanifest`, and `sw.js` from branch `raysis-v3-retail-electronics`.
5. Sign in as CEO and verify both branches; then sign in with one test user per branch and verify cross-branch access is denied.
6. Test product creation, stock receipt, sale, insufficient-stock rejection, and audit/backup procedures before operational use.

## Important
The retail module requires the SQL migration above. Do not use it for live sales until the migration and branch-access tests have passed. The migration does not modify or delete V2 sales, quotations, payments or print-material stock records.
