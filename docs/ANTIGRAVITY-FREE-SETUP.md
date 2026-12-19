# Raysis V3 with Google Antigravity (Free Local Setup)

## What this setup does
Use the free individual Antigravity plan on a Windows computer to work on the Raysis V3 repository locally. The agent can inspect the repository, edit code, run local checks, and prepare commits on the V3 development branch.

**Important limitation:** this is a local workflow. The computer and Antigravity session must be running while work is being done. Google's cloud Remote Agents are not included in the free plan. Do not treat this setup as unattended cloud execution.

## Install and sign in
1. On the Windows 11 computer, open the official Antigravity getting-started page: https://antigravity.google/docs/getting-started/
2. Install the Antigravity app or CLI. For CLI in PowerShell, Google's documented installer is:
   `irm https://antigravity.google/cli/install.ps1 | iex`
3. Open PowerShell and verify:
   `agy --version`
4. Start Antigravity and sign in with a personal Google account. Choose the Individual/free plan. Do not add a Gemini API key or enable pay-as-you-go billing.
5. Open the local repository folder in Antigravity. If using CLI, change directory to the cloned repository and run `agy`.

## Start a Raysis V3 work session
1. Ensure the checked-out branch is `raysis-v3-retail-electronics`.
2. Ask Antigravity to read `AGENTS.md`, `.github/codex/RAYSIS-V3-AUTONOMOUS-PROMPT.md`, and `docs/V3-AUTONOMOUS-CHECKPOINT.md`.
3. Ask it to continue the next safe engineering task in the checkpoint, implement code (not just a plan), run all checks listed in the instructions, and update the checkpoint with exact evidence.
4. Review the diff before committing or pushing. Keep changes on the V3 branch and use a pull request for review.

## Required local checks
- `node --check sw.js`
- `python scripts/validate-v3-contracts.py`
- Run the inline JavaScript syntax validation from `.github/workflows/raysis-v3-static-validation.yml`, if present.

## Safety boundaries
- No Supabase access, SQL execution, migrations, seed data, or database tests.
- No production credentials, production deployment, DNS/hosting changes, release publishing, or merge to `main`.
- Never print or commit secrets, API keys, tokens, passwords, or local authentication files.
- Do not weaken RLS, branch isolation, authorization, idempotency, audit controls, or validation.
- Static checks do not prove browser multi-tab, offline, or live Supabase behavior.
- Keep the master countdown at 6/6 until priority 1 has passed its actual acceptance checks.

## Running after the chat ends
Antigravity can continue a task while its local session and computer remain active. The free plan does not provide Google-managed Remote Agents, so this setup does not run when the computer is off and does not create a guaranteed daily cloud coding worker.
