# Raysis V3 development checkpoint

## Automation and Antigravity status
- Paid OpenAI/Codex execution has been removed from `.github/workflows/raysis-v3-autonomous.yml` on both `main` and `raysis-v3-retail-electronics`.
- The GitHub Actions workflow now performs scheduled/manual static safety validation only. It does not run an AI coding agent.
- Free Antigravity local setup guide: `docs/ANTIGRAVITY-FREE-SETUP.md`.
- Repository instructions for Antigravity: `AGENTS.md`.
- Google Antigravity Individual is listed at $0/month and includes local app/CLI access. Google documentation says Remote Agents run in Google's cloud but are not available on the free plan; they require Google AI Pro/Ultra or eligible business plans.
- Therefore, free Antigravity can work on this repository only while the user's local computer/session is running. It does not satisfy unattended cloud development after the computer is off. Do not claim otherwise.
- No OpenAI API key is required by the updated GitHub Actions workflow. Do not ask the user to create one.
- Human approval remains required before Supabase work, migrations, merge to main, or production deployment.

## Master countdown
**6/6 remaining.** Do not reduce until priority 1 is verified end-to-end.
1. Preserve and verify existing V3 work.
2. Complete retail and electronics modules.
3. Verify sales, inventory and branch separation.
4. Verify CEO monitoring and user permissions.
5. Complete security and offline-sync checks.
6. Commit and deploy the verified build, then test the live deployment.

## Latest implementation evidence
- Latest V3 application work includes safeguards against stale same-operation sale/payment queue writes and account-switch cache refreshes.
- Static validation previously passed in GitHub Actions run `50544194757`; that run predates the Antigravity workflow replacement.
- New commits for the Antigravity transition:
  - `cd6314837bb4256802cd624f34b769f27982774f` — add free local Antigravity setup guide.
  - `aec905eb412ee57f8728dccf3ae937454bda833d` — add repository-level Antigravity guardrails.
  - `99017d963f7030cf9f3c430495badf2563aae69a` — replace V3 branch OpenAI workflow with scheduled static validation.
  - `f574d7fb96c99668f0064f686da2988a5342fd51` — correct inline JavaScript validation pattern.
- Default-branch workflow updates:
  - `e8e14de7e312080203af933865608777cb9191b2` — remove paid AI execution from default-branch workflow.
  - `fa1be9b1f3e844407b72b4937b9406d3c75dddac` — correct inline JavaScript validation pattern.
- The replacement workflow has not yet been confirmed by a fresh Actions run. Its purpose is CI validation only, not autonomous coding.
- Browser multi-tab, offline, and real Supabase staging tests remain outstanding.
- No Supabase migrations or database changes have been run. No production deployment or merge of V3 application code to main has occurred.

## Next engineering tasks
1. Run the new scheduled/manual static validation workflow and confirm it passes.
2. Use Antigravity locally on the V3 branch to implement the next safe engineering task, following `AGENTS.md` and the V3 engineering prompt.
3. Add/execute a deterministic browser test for same-operation queue updates across tabs and account switches.
4. Review retry/network failure paths and local stock reservation transitions.
5. Audit all awaited V3 cache refreshes and account/branch session boundaries.
6. Implement remaining approved product workflows: handset supplier intake, V3 payment-to-cashbook integration, historical opening-cost reconciliation.
7. Prepare non-production Supabase staging only when the user supplies/approves a staging project and test accounts.

## Important limitations
- The free Antigravity plan does not provide Google-managed Remote Agents. A local computer and Antigravity session must remain active during work.
- Google's Antigravity CLI can use a Gemini API key or Google Cloud ADC for headless automation, but those are separate API/cloud billing routes; do not configure them for this free setup.
- GitHub Actions static checks run on schedule and do not write application code. Runs are bounded by GitHub Actions usage limits.
- Static checks do not prove browser behavior, multi-tab concurrency, offline recovery, or live database behavior.
