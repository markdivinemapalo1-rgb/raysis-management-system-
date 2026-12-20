# Raysis V3 guided development checkpoint

## Development approach
- Development continues through guided ChatGPT-assisted work with the user learning the implementation, reviewing decisions, and approving sensitive operations.
- Autonomous AI-agent setup has been removed: no Antigravity instructions, agent prompt, or autonomous-agent GitHub workflow remains.
- Ordinary GitHub Actions static validation remains enabled for code changes. It checks code; it does not write application code or deploy.
- Continue using the V3 development branch: `raysis-v3-retail-electronics`.
- Keep review through the existing draft pull request. Do not merge V3 application code to `main` without explicit approval.
- No Supabase migrations, database changes, or production deployment without explicit approval.

## Master countdown
**6/6 remaining.** Do not reduce until priority 1 is verified end-to-end.
1. Preserve and verify existing V3 work.
2. Complete retail and electronics modules.
3. Verify sales, inventory and branch separation.
4. Verify CEO monitoring and user permissions.
5. Complete security and offline-sync checks.
6. Commit and deploy the verified build, then test the live deployment.

## Last engineering checkpoint
- Existing V3 implementation includes retail inventory, serialized handset tracking, transfers, service cases, payment ledger, idempotent sale RPCs, branch-scoped access controls, and offline sale/payment queues.
- Recent offline queue work protects same-operation sale/payment state from stale snapshot overwrites and guards cache refreshes across account switches.
- Static validation previously passed in GitHub Actions run `50544194757`; the ordinary V3 static-validation workflow remains the CI safety net.
- Static checks do not prove browser multi-tab concurrency, real offline recovery, Supabase staging behavior, or branch-role isolation in live accounts.
- No Supabase migrations or database changes have been run. No production deployment or merge of V3 application code to main has occurred.

## Next guided engineering tasks
1. Continue from the current V3 code and inspect the next incomplete task together.
2. Add/execute deterministic browser tests for same-operation queue updates across tabs and account switches.
3. Review retry/network failure paths and local stock reservation transitions.
4. Audit awaited cache refreshes and account/branch session boundaries.
5. Implement remaining approved product workflows: handset supplier intake, V3 payment-to-cashbook integration, and historical opening-cost reconciliation.
6. Plan non-production Supabase staging only when the user approves a staging project and test accounts.

## Safety and learning approach
- Explain the purpose of each meaningful code change and the tests used to verify it.
- Work in small, reviewable commits on the V3 branch.
- Never access production credentials or expose secrets.
- Do not weaken RLS, branch isolation, authorization, idempotency, audit controls, or validation.
- Do not run SQL, migrations, seed data, or database tests without explicit approval.
- Do not deploy production, alter DNS/hosting, or merge to main without explicit approval.
- Keep the countdown at 6/6 until priority 1 has genuine acceptance evidence.
