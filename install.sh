#!/bin/bash
# Github: https://github.com/jpbaking/compose-helper
# Installs compose-helper.sh into the current directory, plus universal agent
# rule/skill adapters for Codex, Claude Code, Google Antigravity, and Cline.
# Run from inside your project directory (alongside docker-compose.yaml):
#   curl -fsSL https://raw.githubusercontent.com/jpbaking/compose-helper/main/install.sh | bash
#
# Prefer the agent-guided install (AGENT-INSTALL.md) when an AI agent is
# available — it merges with existing project files instead of colliding.
# Existing compose-helper-owned adapters are refreshed on re-run. Existing
# root AGENTS.md / CLAUDE.md files are appended to at most once, never
# overwritten. Override the source with COMPOSE_HELPER_REPO and
# COMPOSE_HELPER_REF (owner/repo and branch/tag).

set -e

REPO="${COMPOSE_HELPER_REPO:-jpbaking/compose-helper}"
REF="${COMPOSE_HELPER_REF:-main}"
BASE="https://raw.githubusercontent.com/$REPO/$REF"
SCRIPT="compose-helper.sh"
ENV_FILE="compose-helper.env"
ENV_EXAMPLE_URL="$BASE/compose-helper.env.example"

_download() {
    if command -v curl &>/dev/null; then
        curl -fsSL "$1" -o "$2"
    elif command -v wget &>/dev/null; then
        wget -qO "$2" "$1"
    else
        echo "Error: neither curl nor wget found" >&2
        exit 1
    fi
}

echo "==> Downloading $SCRIPT..."
_download "$BASE/$SCRIPT" "$SCRIPT"
chmod +x "$SCRIPT"
echo "    OK"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

echo "==> Checking $ENV_FILE..."
_download "$ENV_EXAMPLE_URL" "$tmp"

if [[ ! -f "$ENV_FILE" ]]; then
    cp "$tmp" "$ENV_FILE"
    echo "    Created $ENV_FILE"
else
    # Extract key names from a KEY=value file, handling # commented-out keys.
    _keys() {
        grep -E '^[[:space:]]*#?[[:space:]]*[A-Za-z_][A-Za-z0-9_]*=' "$1" \
            | sed 's/^[[:space:]]*#*[[:space:]]*//' \
            | cut -d= -f1 \
            | tr -d ' \t'
    }

    new_keys=()
    while IFS= read -r key; do
        [[ -z "$key" ]] && continue
        grep -qE "^[[:space:]]*#?[[:space:]]*${key}[[:space:]]*=" "$ENV_FILE" || new_keys+=("$key")
    done < <(_keys "$tmp")

    if [[ ${#new_keys[@]} -gt 0 ]]; then
        echo "    $ENV_FILE already exists — not overwritten."
        echo "    New keys in the latest example missing from your $ENV_FILE:"
        printf "      %s\n" "${new_keys[@]}"
        echo "    See $ENV_EXAMPLE_URL to add them manually."
    else
        echo "    $ENV_FILE is up to date — not overwritten."
    fi
fi

# Yes/no prompt that works when the script is piped (curl | bash): stdin is
# the script itself, so read from the controlling terminal instead. With no
# terminal at all (CI), use the default.
_prompt_yn() {
    local reply="" default="${2:-N}" hint="[y/N]"
    [[ "$default" == "Y" ]] && hint="[Y/n]"
    if [[ -t 0 ]]; then
        read -r -p "$1 $hint " reply
    elif { exec 3</dev/tty; } 2>/dev/null; then
        read -r -u 3 -p "$1 $hint " reply
        exec 3<&-
    else
        echo "$1 $hint $default (no terminal — using default)"
        reply="$default"
    fi
    [[ -z "$reply" ]] && reply="$default"
    [[ "$reply" =~ ^[Yy] ]]
}

_has_text() {
    [[ -f "$1" ]] && grep -qF "$2" "$1"
}

GI_MARK="# compose-helper installer-managed agent adapters (generated; do not edit or commit)"

echo "==> Agent assets (rule + skill for Codex, Claude Code, Antigravity, Cline)..."
if _prompt_yn "    Install universal agent rule & skill adapters?" Y; then
    # Skill: .agents/skills is shared by Codex, Antigravity, and current
    # Cline; Claude Code needs its own byte-identical copy.
    mkdir -p ".agents/skills/compose-helper" ".claude/skills/compose-helper"
    _download "$BASE/skills/shared/compose-helper/SKILL.md" ".agents/skills/compose-helper/SKILL.md"
    cp ".agents/skills/compose-helper/SKILL.md" ".claude/skills/compose-helper/SKILL.md"
    echo "    Installed .agents/skills/compose-helper/ and .claude/skills/compose-helper/"

    # Rule: same body, one copy per host discovery directory.
    mkdir -p ".agents/rules" ".claude/rules" ".clinerules"
    _download "$BASE/rules/shared/compose-helper.md" ".agents/rules/compose-helper.md"
    cp ".agents/rules/compose-helper.md" ".claude/rules/compose-helper.md"
    cp ".agents/rules/compose-helper.md" ".clinerules/compose-helper.md"
    echo "    Installed rule to .agents/rules/, .claude/rules/, .clinerules/"

    # Bridge pointers: append once, conditional wording so a fresh clone
    # (where the gitignored adapters are absent) still degrades safely.
    read -r -d '' POINTER <<'EOF' || true

## compose-helper

This project manages containers through `./compose-helper.sh` (or
`.\compose-helper.ps1` on Windows). If `.agents/rules/compose-helper.md`
exists, read and follow it before any compose operation. If it is missing
(fresh clone — the adapters are gitignored), re-run the compose-helper
installer; at minimum: never call `docker compose` directly, never run `down`
unprompted (it deletes volumes), and never run the blocking `up` / `logs`
shorthands.
EOF
    if ! _has_text "AGENTS.md" "compose-helper"; then
        [[ -f AGENTS.md ]] || printf '# Project rules\n' > AGENTS.md
        printf '%s\n' "$POINTER" >> AGENTS.md
        echo "    Updated AGENTS.md (appended compose-helper pointer)"
    else
        echo "    Kept existing AGENTS.md (already mentions compose-helper)"
    fi
    if [[ ! -f CLAUDE.md ]]; then
        printf '@AGENTS.md\n' > CLAUDE.md
        echo "    Created CLAUDE.md (@AGENTS.md import)"
    elif ! _has_text "CLAUDE.md" "AGENTS.md" && ! _has_text "CLAUDE.md" "compose-helper"; then
        echo "    ! Kept existing CLAUDE.md; add @AGENTS.md or a compose-helper pointer yourself"
    else
        echo "    Kept existing CLAUDE.md"
    fi

    # Generated adapters stay out of the target's git history; the root
    # bridges above remain committable.
    if _has_text ".gitignore" "$GI_MARK"; then
        echo "    Kept existing .gitignore compose-helper block"
    else
        if [[ -s .gitignore ]]; then printf '\n' >> .gitignore; fi
        {
            printf '%s\n' "$GI_MARK"
            printf '.agents/skills/compose-helper/\n.claude/skills/compose-helper/\n'
            printf '.agents/rules/compose-helper.md\n.claude/rules/compose-helper.md\n.clinerules/compose-helper.md\n'
        } >> .gitignore
        echo "    Updated .gitignore (adapter entries; AGENTS.md / CLAUDE.md stay tracked)"
    fi
else
    echo "    Skipped."
fi

echo ""
echo "Done. Run: ./$SCRIPT --help"
echo "Agents: ask your agent to use the compose-helper skill when editing docker-compose.yaml."
