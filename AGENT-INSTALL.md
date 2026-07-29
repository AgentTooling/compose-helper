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
`.cline/skills/`, `.clinerules/skills/`, and `.pi/skills/` if you are inside
one. Report any collision—a same-named skill in another location can shadow
or duplicate this one. Also check for this toolkit's legacy rule copies under
`~/.gemini/config/rules/` and the Cline Rules directories; they must not
remain active beside the new global pointer.

Confirm which of Antigravity CLI, Codex, Claude Code, Cline, and Pi the user
wants. Do not infer consent from detected configuration directories.

### A3. Install the skill (byte-identical copies)

Copy `.agents/skills/compose-helper/` as a whole to the selected global
locations, creating directories as needed:

| Harness | Destination |
| --- | --- |
| Antigravity CLI (`agy`) | `~/.gemini/antigravity-cli/skills/compose-helper/` |
| Codex | `~/.agents/skills/compose-helper/` |
| Claude Code | `~/.claude/skills/compose-helper/` |
| Cline | `~/.cline/skills/compose-helper/` |
| Pi | `~/.agents/skills/compose-helper/` |

Codex and Pi share one physical `~/.agents/skills/` copy. If both are
selected, install it once.

All copies must stay byte-identical to the canonical source.

### A4. Install the rules

The rule body self-gates: it only applies when a project contains
`compose-helper.sh` / `compose-helper.ps1`, so it is safe to load globally.

1. Copy `rules/shared/compose-helper.md` to
   `~/.agents/rules/compose-helper.md`. This neutral file is the one rule body
   every selected host points to.
2. For each selected harness, merge the marker-guarded block below into its
   user-owned global instruction file:

   | Harness | Instruction file |
   | --- | --- |
   | Antigravity CLI (`agy`) | `~/.gemini/GEMINI.md` |
   | Codex | `~/.codex/AGENTS.md` |
   | Claude Code | `~/.claude/CLAUDE.md` |
   | Cline | `~/.agents/AGENTS.md` |
   | Pi | `~/.pi/agent/AGENTS.md` |

   If the marker exists, replace that block with the current text. Otherwise
   append it once. Create a missing file, but never overwrite, reorder, or
   delete unrelated content.

   ```markdown
   <!-- compose-helper:global-rule -->
   If the project you are working in contains `compose-helper.sh` or
   `compose-helper.ps1`, read and follow `~/.agents/rules/compose-helper.md`
   before any container/compose operation. At minimum: never call
   `docker compose` directly, never run `down` unprompted (it deletes
   volumes), and never run the blocking `up` / `logs` shorthands.
   <!-- /compose-helper:global-rule -->
   ```

Never write anything to `~/.codex/rules` or a project's `.codex/rules` —
that path holds command-execution policy, not guidance.

If a legacy same-tool rule exists in `~/.gemini/config/rules/` or a Cline
Rules directory, report it and ask before removing it. Do not leave both
routes active.

### A5. Validate and report

1. Verify all global skill copies are byte-identical to the canonical source
   and `~/.agents/rules/compose-helper.md` matches its source.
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

   If Part C is also selected, merge the full self-gating rule there instead
   of adding this shorter pointer; never keep both.

5. Tell the user: run `./compose-helper.sh --help` to start, and ask their
   agent to use the `compose-helper` skill when editing
   `docker-compose.yaml`. Host shortcuts are optional: Codex uses its `$`
   selector; Antigravity CLI and Claude Code use `/compose-helper`; Cline
   also has the project shim `/compose-helper.md`; Pi uses
   `/skill:compose-helper` when skill commands are enabled.

## Part C — project-level adapter install (opt-in only)

Only on explicit user request (e.g. a team that wants the toolkit pinned in
one repo): copy the skill to `.agents/skills/compose-helper/` and
`.claude/skills/compose-helper/` byte-identically, and copy
`.clinerules/workflows/compose-helper.md`. Merge the self-gating rule body
from `rules/shared/compose-helper.md` once into the project's `AGENTS.md`.
Ensure `CLAUDE.md` imports `AGENTS.md` exactly once. Do not also copy the rule
into host rule directories.

Commit the root files, both skill trees, and Cline shim together. Never touch
the project's `.gitignore`; if existing ignore rules hide an adapter, report
the exact pattern instead of changing it.
