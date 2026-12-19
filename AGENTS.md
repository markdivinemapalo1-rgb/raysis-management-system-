# Raysis repository instructions for Antigravity

For Raysis V3 engineering, first read:
- `.github/codex/RAYSIS-V3-AUTONOMOUS-PROMPT.md`
- `docs/V3-AUTONOMOUS-CHECKPOINT.md`
- `docs/ANTIGRAVITY-FREE-SETUP.md`

Follow the safety boundaries in the V3 prompt exactly. Work only on `raysis-v3-retail-electronics`. Implement the next safe task, run the required checks, and update the checkpoint with evidence. Do not merely produce a plan.

Never access Supabase, run SQL or migrations, use production credentials, deploy production, change DNS/hosting, merge to main, or expose secrets. Do not weaken security controls. Keep the 6/6 countdown unchanged until priority 1 is genuinely verified end-to-end.

This is a local free-plan workflow. Do not assume Antigravity Remote Agents or unattended cloud execution are available.
