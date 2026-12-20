# Raysis V3 Supabase staging runbook

This runbook is for the staging Supabase project only. Do not run V3 migrations against the live production project.

## 1. Open the correct project

1. Sign in to the Supabase dashboard on the PC.
2. Open the Raysis V3 staging project (confirm the project name and project reference in Project Settings).
3. Open **SQL Editor**.
4. Keep the production V2 project in a separate browser tab and do not select it for these steps.

## 2. Run the read-only preflight first

Open this repository file on the V3 development branch:

`docs/V3-PREFLIGHT.sql`

Copy the complete SQL into the staging SQL Editor and run it.

Expected results:
- V2 base tables `sales`, `quotations`, `payments`, and `stock_movements` exist.
- `profiles` includes `role` and `branch_name`.
- `audit_logs`, `correction_requests`, and `capture_raysis_audit()` exist.
- Existing V3 relations are reported as not yet present.

If a required V2 object is missing, stop. Do not try the V3 migrations until the V2 baseline has been repaired and verified. If some V3 relations already exist, stop and inspect whether a migration was partially applied; do not blindly rerun it.

## 3. Confirm the V2 prerequisite

The V3 migrations depend on the V2 profile and audit infrastructure. If the V2 combined-upgrade migration has not been applied, review and apply:

`supabase/migrations/202611090001_raysis_v2_combined_upgrade.sql`

Only do this if the V2 prerequisite is genuinely missing and the existing V2 base tables are present. Do not rerun it simply because it is in the repository. Re-run `docs/V3-PREFLIGHT.sql` and confirm all prerequisites before continuing.

Other V2 migrations in the folder are separate V2 features; do not apply them as part of this V3 sequence unless their own feature rollout requires them.

## 4. Confirm V2 payment-ledger prerequisites

Migration 009 (unified cashbook) reads individual V2 payment rows. Before applying it, confirm the staging project has the V2 payment-ledger schema, including `payments.reference_number`, `payments.customer_phone`, `payments.created_at` and `payments.client_operation_id`. The V2 combined-upgrade migration supplies the operation ID; the V2 payment-ledger and Airtel manual-reconciliation migrations supply the payment ledger behavior and customer phone field. If these prerequisites are missing, stop and review the relevant V2 migrations separately before continuing. Do not apply them to production as part of this V3 staging exercise.

## 5. Apply the nine V3 migrations one at a time

For each file below:
1. Open the file from branch `raysis-v3-retail-electronics`.
2. Copy the entire file.
3. Paste it into the staging SQL Editor.
4. Click **Run**.
5. Wait for a successful result before moving to the next migration.

Run in this exact order:

1. `supabase/migrations/202612190001_raysis_v3_retail_electronics.sql`
2. `supabase/migrations/202612190002_raysis_v3_purchasing_transfers.sql`
3. `supabase/migrations/202612190003_raysis_v3_costing_profit_reports.sql`
4. `supabase/migrations/202612190004_raysis_v3_handset_transfers.sql`
5. `supabase/migrations/202612190005_raysis_v3_handset_after_sales.sql`
6. `supabase/migrations/202612190006_raysis_v3_retail_payment_ledger.sql`
7. `supabase/migrations/202612190007_raysis_v3_idempotent_sales.sql`
8. `supabase/migrations/202612200001_raysis_v3_phone_supplier_intake.sql`
9. `supabase/migrations/202612200002_raysis_v3_unified_cashbook.sql`

Do not combine all seven into one large paste. Running each separately makes the first failing migration clear and prevents continuing after an error. Each migration contains its own transaction.

If a migration returns an error:
- Stop at that migration.
- Do not run later migrations.
- Copy the full error message and the migration filename.
- Do not manually delete tables or constraints to force it through.

## 6. Run post-migration verification

After all nine migrations succeed, run:

`docs/V3-POST-MIGRATION-VERIFICATION.sql`

Review the results:
- All expected V3 tables and views should exist.
- RLS should be enabled on V3 tables.
- `anon_can_execute` should be false for protected RPCs.
- `authenticated_can_execute` should be true for intended RPCs.
- The reporting views should use security-invoker behavior.
- Both idempotent sale RPCs and their unique operation indexes should exist.

The SQL checks are necessary but not sufficient: live role-isolation tests are still required.

## 7. Send back the results

Send:
- The full preflight output.
- A success screenshot or result for each migration (001–009).
- The full post-migration verification output.
- Any error message, without hiding the SQL error details.

Do not send passwords, service-role keys, database connection strings, or secret API keys.

## 8. After SQL succeeds

Only then proceed to staging PWA deployment and test with:
- CEO account
- Mansa branch account
- Chinsali branch account

Verify branch isolation, retail stock, purchases, transfers, handset supplier intake, handset sales, offline queue retry, payments, unified cashbook totals and branch isolation, profit reporting and V2 regression. Production rollout remains blocked until these tests pass and the CEO approves.
