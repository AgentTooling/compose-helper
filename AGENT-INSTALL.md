# compose-helper — agent-guided install

You are an AI coding agent installing compose-helper. Follow these steps
exactly. This procedure is merge-aware — it never blindly overwrites files
the user already owns — and it is the only install path; there are no
install scripts.

compose-helper is a **user-global** toolkit: its skill and rules install
once per user into each harness's global discovery paths, not into
projects. The only per-project footprint is the wrapper script and env file
(Part B), which are committed project files. Project-level adapter install
is an explicit opt-in (Part C) — do it only when the user asks for it.

Source repository: `https://github.com/jpbaking/compose-helper`. If the user
named a fork or tag, substitute it below.

## Part A — user-global toolkit install (default)

### A1. Acquire the sources

Obtain the sources in a temporary directory (never inside a project):

- `git clone --depth 1 https://github.com/jpbaking/compose-helper <tmp>/compose-helper`
  (add `--branch <tag>` for a pinned tag), or
- download and extract `https://github.com/jpbaking/compose-helper/archive/refs/heads/main.zip`, or
- `gh repo clone jpbaking/compose-helper <tmp>/compose-helper`.

Copy from this staging directory in the steps below; delete it when done.

### A2. Survey

Check for a same-named `compose-helper` skill in every global location
below, and in the current project's `.agents/skills/`, `.claude/skills/`,
`.cline/skills/` if you are inside one. Report any collision — a same-named
skill in another location can shadow or duplicate this one.

### A3. Install the skill (byte-identical copies)

Copy `skills/shared/compose-helper/SKILL.md` to each of these, creating
directories as needed, only for the harnesses the user actually uses (ask if
unclear; installing for all four is a safe default):

| Harness | Destination |
| --- | --- |
| Codex | `~/.agents/skills/compose-helper/SKILL.md` |
| Claude Code | `~/.claude/skills/compose-helper/SKILL.md` |
| Antigravity | `~/.gemini/config/skills/compose-helper/SKILL.md` |
| Cline | `~/.cline/skills/compose-helper/SKILL.md` |

Cursor needs **no separate copy**: it natively discovers `~/.agents/skills/`
(and `~/.claude/skills/` / `~/.codex/skills/` as compatibility paths). Do
not install to `~/.cursor/skills/` — that would create a duplicate.

All copies must stay byte-identical to the canonical source.

### A4. Install the rules

The rule body self-gates: it only applies when a project contains
`compose-helper.sh` / `compose-helper.ps1`, so it is safe to load globally.

1. Copy `rules/shared/compose-helper.md` to `~/.agents/rules/compose-helper.md`
   (neutral shared location) and `~/.gemini/config/rules/compose-helper.md`
   (auto-loaded by Antigravity).
2. Cline: copy it to `~/Cline/Rules/compose-helper.md` on Linux, or
   `~/Documents/Cline/Rules/compose-helper.md` on macOS/Windows (create the
   directory if missing; if both exist, use the one already populated).
3. Codex and Claude Code load global guidance from user-owned files — merge,
   never overwrite. Append this marker-guarded block once (skip if the marker
   is present) to **both** `~/.codex/AGENTS.md` and `~/.claude/CLAUDE.md`
   (create either file if missing):

   ```markdown
   <!-- compose-helper:global-rule -->
   If the project you are working in contains `compose-helper.sh` or
   `compose-helper.ps1`, read and follow `~/.agents/rules/compose-helper.md`
   before any container/compose operation. At minimum: never call
   `docker compose` directly, never run `down` unprompted (it deletes
   volumes), and never run the blocking `up` / `logs` shorthands.
   <!-- /compose-helper:global-rule -->
   ```

Cursor has no file-based global rules (User Rules are app settings). If
the user works in Cursor, print the pointer block above and ask them to
paste it into Cursor Settings → Rules once; the committed project
`AGENTS.md` pointer from Part B is read by Cursor natively.

Never write anything to `~/.codex/rules` or a project's `.codex/rules` —
that path holds command-execution policy, not guidance.

### A5. Validate and report

1. Verify all global skill copies are byte-identical to the canonical source
   and the rule copies match.
2. Remove the temporary staging directory.
3. Report every file created, changed, or intentionally left alone, plus any
   collisions from A2. Note that this install is per-user and per-machine.

## Part B — per-project setup (the wrapper script)

Do this in each project that should use compose-helper. These are
**committed project files — never gitignore them**.

1. Confirm you are at the project root, next to `docker-compose.yaml` (or
   `.yml`). If neither exists, ask the user whether to continue.
2. Copy `compose-helper.sh` (and `compose-helper.ps1` on Windows or on
   request) from the staging directory into the project root; make the shell
   script executable. Overwriting an existing copy is correct — it is a
   tool-owned file.
3. `compose-helper.env`: if missing, create it from
   `compose-helper.env.example`. If present, never overwrite it; diff its
   keys against the example and report any missing keys.
4. Optionally (ask the user) add a one-line pointer to the project's
   `AGENTS.md`, merged and never overwriting existing content:

   > This project manages containers through `./compose-helper.sh` (or
   > `.\compose-helper.ps1` on Windows). If the compose-helper rules are not
   > available to you, they are an optional user-global install — offer to
   > install them (https://github.com/jpbaking/compose-helper) and proceed
   > only if the user agrees. At minimum: never call `docker compose`
   > directly, never run `down` unprompted, never run the blocking
   > `up` / `logs` shorthands.

5. Tell the user: run `./compose-helper.sh --help` to start, and ask their
   agent to use the `compose-helper` skill when editing
   `docker-compose.yaml` (Codex: `$` mention; Claude Code, Antigravity,
   Cline: `/compose-helper`).

## Part C — project-level adapter install (opt-in only)

Only on explicit user request (e.g. a team that wants the toolkit pinned in
one repo): copy the skill to `.agents/skills/compose-helper/` and
`.claude/skills/compose-helper/`, and the rule to
`.agents/rules/compose-helper.md`, `.claude/rules/compose-helper.md`, and
`.clinerules/compose-helper.md`, all byte-identical. Whether the team
commits or gitignores those adapters is the project's own policy — never
touch the project's `.gitignore` yourself; if existing ignore rules hide the
adapters from a harness, report the exact pattern instead of changing it.
