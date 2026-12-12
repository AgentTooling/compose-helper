# compose-helper repository instructions

Follow the
[Portable Agent Authoring](https://github.com/AgentTooling/portable-agent-authoring)
guides — especially *Agent toolkit repositories* — for every skill or harness
change.

- Edit the portable skill only under `.agents/skills/compose-helper/`.
- Regenerate `.claude/skills/compose-helper/` as a byte-identical
  full-directory mirror; never edit it independently.
- The root `compose-helper.sh`, `compose-helper.ps1`, and
  `compose-helper.env.example` are the wrapper sources. Keep the copies in
  `.agents/skills/compose-helper/assets/` byte-identical to them (the `.sh`
  stays executable); the skill sets up projects from those bundled copies.
- No skill may fetch this repository's files over raw HTTP.
- Keep the Bash and PowerShell wrappers behaviorally equivalent.
- Keep the distributable self-gating rule in
  `rules/shared/compose-helper.md`; host global instruction files point to
  that rule once.
- Update `AGENT-INSTALL.md` and `README.md` whenever discovery, invocation, or
  installation changes.
- Dogfooding collision: with compose-helper installed globally, every harness
  also sees this repository's skill. Claude Code and Cline prefer the global
  copy (your edits seem to have no effect), Codex lists both, and Gemini CLI
  and OpenCode prefer the workspace copy. Test changes in a fresh session with
  the global copy temporarily removed or disabled.
