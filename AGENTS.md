# compose-helper repository instructions

Follow the
[Portable Agent Authoring](https://github.com/jpbaking/portable-agent-authoring)
guides for every skill or harness change.

- Edit the portable skill only under `.agents/skills/compose-helper/`.
- Keep `.claude/skills/compose-helper/` byte-identical to the authoritative
  skill and `.clinerules/workflows/compose-helper.md` as a thin invocation
  shim.
- Keep the distributable self-gating rule in
  `rules/shared/compose-helper.md`; host global instruction files point to
  that rule once.
- Keep the Bash and PowerShell wrappers behaviorally equivalent.
- Update `AGENT-INSTALL.md` and README whenever discovery, invocation, or
  installation changes.
