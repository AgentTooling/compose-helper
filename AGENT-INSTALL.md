# compose-helper — agent-guided install

You are an AI coding agent installing compose-helper into the project at the
current working directory. Follow these steps exactly. This procedure is
merge-aware: it never blindly overwrites files the project already owns, which
is why it is preferred over the shell installer.

Source repository: `https://github.com/jpbaking/compose-helper` (raw base:
`https://raw.githubusercontent.com/jpbaking/compose-helper/main`). If the user
named a fork or tag, substitute it in every URL below.

## 1. Survey before writing

1. Confirm you are at the project root, next to `docker-compose.yaml` (or
   `.yml`). If neither exists, ask the user whether to continue.
2. Note whether these exist: `compose-helper.sh` / `.ps1`,
   `compose-helper.env`, `AGENTS.md`, `CLAUDE.md`, `.gitignore`.
3. Check for a same-named `compose-helper` skill under `.agents/skills/`,
   `.claude/skills/`, `.cline/skills/`, and the user-global equivalents
   (`~/.agents/skills/`, `~/.claude/skills/`, `~/.cline/skills/`). Report any
   collision you find.

## 2. Install the wrapper script

1. Fetch `compose-helper.sh` (and `compose-helper.ps1` if the user is on
   Windows or asks for both) from the raw base into the project root, and make
   the shell script executable. Overwriting an existing copy is correct — it
   is a generated, tool-owned file.
2. `compose-helper.env`: if missing, create it from
   `compose-helper.env.example` (raw base). If present, never overwrite it;
   instead diff its keys against the example and report any missing keys.

## 3. Install the skill and rule adapters

1. Fetch `skills/shared/compose-helper/SKILL.md` and write byte-identical
   copies to `.agents/skills/compose-helper/SKILL.md` (Codex, Antigravity,
   current Cline) and `.claude/skills/compose-helper/SKILL.md` (Claude Code).
2. Fetch `rules/shared/compose-helper.md` and write identical copies to
   `.agents/rules/compose-helper.md`, `.claude/rules/compose-helper.md`, and
   `.clinerules/compose-helper.md`. Never write to `.codex/rules`.

## 4. Bridge files — merge, never overwrite

- `AGENTS.md`: if it already mentions compose-helper, leave it. Otherwise
  create it (heading `# Project rules`) if missing, then append this section
  once, preserving all existing content:

  > ## compose-helper
  >
  > This project manages containers through `./compose-helper.sh` (or
  > `.\compose-helper.ps1` on Windows). If `.agents/rules/compose-helper.md`
  > exists, read and follow it before any compose operation. If it is missing
  > (fresh clone — the adapters are gitignored), re-run the compose-helper
  > installer; at minimum: never call `docker compose` directly, never run
  > `down` unprompted (it deletes volumes), and never run the blocking
  > `up` / `logs` shorthands.

- `CLAUDE.md`: if missing, create it containing only `@AGENTS.md`. If it
  exists and already imports `AGENTS.md` or mentions compose-helper, leave it;
  otherwise prepend the `@AGENTS.md` line once and preserve the rest.
- If the project uses `GEMINI.md`, apply the same merge logic there
  (an `@.agents/rules/compose-helper.md` import or the pointer section).

## 5. Gitignore the generated adapters

Add this block to `.gitignore` once (skip if the marker line already exists);
create the file if missing and never delete existing rules:

```gitignore
# compose-helper installer-managed agent adapters (generated; do not edit or commit)
.agents/skills/compose-helper/
.claude/skills/compose-helper/
.agents/rules/compose-helper.md
.claude/rules/compose-helper.md
.clinerules/compose-helper.md
```

Do NOT gitignore `AGENTS.md`, `CLAUDE.md`, `compose-helper.sh`/`.ps1`, or
`compose-helper.env`* — those stay committable (env per the project's own
policy). Because the adapters are gitignored, a fresh clone will not have
them; the committed bridge text above degrades safely, and re-running this
procedure (or `install.sh`) regenerates them.

## 6. Validate and report

1. Verify the `.agents` and `.claude` skill copies match, and the three rule
   copies match.
2. Verify `AGENTS.md` contains the compose-helper pointer and `CLAUDE.md`
   reaches it.
3. Report every file created, changed, or intentionally left alone, plus any
   collisions from step 1.
4. Tell the user: run `./compose-helper.sh --help` to start, and ask their
   agent to use the `compose-helper` skill when editing `docker-compose.yaml`
   (Codex: `$` mention; Claude Code, Antigravity, Cline: `/compose-helper`).
