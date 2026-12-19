# Raysis V3 autonomous development checkpoint

## Automation bootstrap
- Workflow: `.github/workflows/raysis-v3-autonomous.yml`
- Agent instructions: `.github/codex/RAYSIS-V3-AUTONOMOUS-PROMPT.md`
- Target branch: `raysis-v3-retail-electronics`
- Review branch: `codex/raysis-v3-autonomous`
- The workflow file is present on the default branch for schedule evaluation and on the V3 branch for manual dispatch.
- Codex execution is optional and requires a separately billed OpenAI API key. Do not ask the user to add billing unless they explicitly choose that route.
- The current workflow has not been verified as executing a Codex development run. Regular ChatGPT-assisted GitHub development and static CI continue without this API setup.
- Human approval remains required before merge, Supabase work, or production deployment.

## Master countdown
**6/6 remaining.** Do not reduce until priority 1 is verified end-to-end.
1. Preserve and verify existing V3 work.
2. Complete retail and electronics modules.
3. Verify sales, inventory and branch separation.
4. Verify CEO monitoring and user permissions.
5. Complete security and offline-sync checks.
6. Commit and deploy the verified build, then test the live deployment.

## Last engineering checkpoint
- Latest V3 application commit: `b6f0fb00a7366edfc7c24837a217d368d94fae8a` — append-only queue writes prevent stale snapshots from overwriting same-operation state; sale/payment sync now re-reads the latest local queue before each status transition and only applies a response while that operation remains in the expected `sending` state.
- Static contract validation was updated in `5ab63c003a9f859b71e837bbc9c8690dfc74315a`.
- GitHub Actions run `50544194757` completed successfully, including service-worker syntax, V3 migration/verification contracts, and all inline application JavaScript syntax checks.
- Earlier intermediate commits `ff4c121` and `b6f0fb0` failed the old static contract assertion because it expected the previous queue implementation; the validator was updated and the latest run passes.
- This is static evidence only. Browser multi-tab, offline, and real Supabase staging tests remain outstanding.
- No Supabase migrations or database changes have been run. No production deployment or merge of V3 application code to main has occurred.

## Next engineering tasks
1. Add/execute a deterministic browser test for same-operation queue updates across tabs and account switches.
2. Review retry/network failure paths and local stock reservation transitions.
3. Audit all awaited V3 cache refreshes and account/branch session boundaries.
4. Implement remaining approved product workflows: handset supplier intake, V3 payment-to-cashbook integration, historical opening-cost reconciliation.
5. Prepare a non-production Supabase staging run only when the user supplies/approves a staging project and test accounts.

## Human prerequisites and limitations
- Add `OPENAI_API_KEY` under repository Settings → Secrets and variables → Actions → New repository secret.
- The workflow has not been executed yet; Codex API usage may incur API billing separate from a ChatGPT subscription.
- A workflow on a non-default branch supports manual dispatch when selected in GitHub Actions. GitHub scheduled triggers are only evaluated from the default branch. Schedule activation therefore requires a separately approved installation of this automation workflow on the default branch; it must not merge the V3 application branch.
- The agent can propose code in a review PR only. The separate validation job checks the patch before creating/updating that PR. Human review is still required.
- GitHub Actions run only when triggered and do not guarantee indefinite uninterrupted execution. Runs are bounded by workflow timeouts and GitHub Actions usage limits.
