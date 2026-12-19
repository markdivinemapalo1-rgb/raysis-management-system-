# Raysis V3 autonomous development checkpoint

## Automation bootstrap
- Workflow: `.github/workflows/raysis-v3-autonomous.yml`
- Agent instructions: `.github/codex/RAYSIS-V3-AUTONOMOUS-PROMPT.md`
- Target branch: `raysis-v3-retail-electronics`
- Agent: OpenAI Codex GitHub Action
- Review branch: `codex/raysis-v3-autonomous`
- Human approval remains required before merge, Supabase work, or deployment.
- Required repository Actions secret: `OPENAI_API_KEY`. Do not store the key in this file or any repository file.
- The workflow is committed on the V3 branch. GitHub scheduled workflows run only when the workflow file exists on the repository's default branch; until the workflow is deliberately installed on the default branch, use `workflow_dispatch` on the V3 branch to test it. Do not merge application code to main to activate scheduling.

## Master countdown
**6/6 remaining.** Do not reduce until priority 1 is verified end-to-end.
1. Preserve and verify existing V3 work.
2. Complete retail and electronics modules.
3. Verify sales, inventory and branch separation.
4. Verify CEO monitoring and user permissions.
5. Complete security and offline-sync checks.
6. Commit and deploy the verified build, then test the live deployment.

## Last engineering checkpoint
- Latest pre-automation application fix: `ebfb53a0a4bf340252cdd41ca8226557d2f67aaa` — guards the retail stock-cache refresh after its awaited request against account/branch changes.
- Latest pre-automation staging test update: `3b1c5d3838fcc506ab599e7dfad0cd2da65c8d3e` — adds the delayed secondary stock-refresh session-switch test.
- Static validation for the application fix completed successfully in GitHub Actions.
- The test-plan commit's CI was still running at last inspection.
- No Supabase migrations or database changes have been run. No production deployment or merge to main has occurred.

## Next engineering tasks for the agent
1. Investigate same-operation stale queue state writes for both sale and payment queues without breaking legitimate manual retry transitions.
2. Review retry/network failure paths and local stock reservation transitions.
3. Continue session-boundary audit around asynchronous cache refreshes.
4. Add static contract tests and staging acceptance cases; distinguish static evidence from live runtime/staging evidence.

## Human prerequisites and limitations
- Add `OPENAI_API_KEY` under repository Settings → Secrets and variables → Actions → New repository secret.
- The workflow has not been executed yet; Codex API usage may incur API billing separate from a ChatGPT subscription.
- A workflow on a non-default branch supports manual dispatch when selected in GitHub Actions. GitHub scheduled triggers are only evaluated from the default branch. Schedule activation therefore requires a separately approved installation of this automation workflow on the default branch; it must not merge the V3 application branch.
- The agent can propose code in a review PR only. The separate validation job checks the patch before creating/updating that PR. Human review is still required.
- GitHub Actions run only when triggered and do not guarantee indefinite uninterrupted execution. Runs are bounded by workflow timeouts and GitHub Actions usage limits.
