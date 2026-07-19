# Github: https://github.com/jpbaking/compose-helper
# Installs compose-helper.ps1 into the current directory, plus universal agent
# rule/skill adapters for Codex, Claude Code, Google Antigravity, and Cline.
# Run from inside your project directory (alongside docker-compose.yaml):
#   irm https://raw.githubusercontent.com/jpbaking/compose-helper/main/install.ps1 | iex
#
# Prefer the agent-guided install (AGENT-INSTALL.md) when an AI agent is
# available. Override the source with $env:COMPOSE_HELPER_REPO and
# $env:COMPOSE_HELPER_REF.

$ErrorActionPreference = "Stop"

$Repo = if ($env:COMPOSE_HELPER_REPO) { $env:COMPOSE_HELPER_REPO } else { "jpbaking/compose-helper" }
$Ref  = if ($env:COMPOSE_HELPER_REF)  { $env:COMPOSE_HELPER_REF }  else { "main" }
$Base           = "https://raw.githubusercontent.com/$Repo/$Ref"
$Script         = "compose-helper.ps1"
$EnvFile        = "compose-helper.env"
$EnvExampleUrl  = "$Base/compose-helper.env.example"

function Has-Text {
    param([string]$Path, [string]$Text)
    return (Test-Path $Path -PathType Leaf) -and [bool](Select-String -Path $Path -SimpleMatch $Text -Quiet)
}

Write-Host "==> Downloading $Script..."
Invoke-WebRequest "$Base/$Script" -OutFile $Script
Write-Host "    OK"

Write-Host "==> Checking $EnvFile..."
$TempExample = [System.IO.Path]::GetTempFileName()
try {
    Invoke-WebRequest $EnvExampleUrl -OutFile $TempExample

    if (-not (Test-Path $EnvFile)) {
        Copy-Item $TempExample $EnvFile
        Write-Host "    Created $EnvFile"
    } else {
        # Extract key names from the example, handling both active and commented-out keys.
        $exampleKeys = Get-Content $TempExample | ForEach-Object {
            if ($_ -match '^\s*#?\s*([A-Za-z_][A-Za-z0-9_]*)\s*=') { $Matches[1] }
        }

        $existingContent = Get-Content $EnvFile -Raw
        $newKeys = $exampleKeys | Where-Object {
            $_ -and ($existingContent -notmatch "(?m)^\s*#?\s*$([regex]::Escape($_))\s*=")
        }

        if ($newKeys) {
            Write-Host "    $EnvFile already exists -- not overwritten."
            Write-Host "    New keys in the latest example missing from your ${EnvFile}:"
            $newKeys | ForEach-Object { Write-Host "      $_" }
            Write-Host "    See $EnvExampleUrl to add them manually."
        } else {
            Write-Host "    $EnvFile is up to date -- not overwritten."
        }
    }
} finally {
    Remove-Item $TempExample -ErrorAction SilentlyContinue
}

Write-Host "==> Agent assets (rule + skill for Codex, Claude Code, Antigravity, Cline)..."
# Read-Host prompts on the console even under `irm | iex`; in a truly
# non-interactive session, default to Yes.
$InstallAgents = $true
if ([Environment]::UserInteractive) {
    $reply = Read-Host "    Install universal agent rule & skill adapters? [Y/n]"
    $InstallAgents = $reply -notmatch '^[Nn]'
} else {
    Write-Host "    No interactive session -- installing by default."
}
if ($InstallAgents) {
    # Skill: .agents/skills is shared by Codex, Antigravity, and current
    # Cline; Claude Code needs its own byte-identical copy.
    New-Item -ItemType Directory -Force -Path ".agents\skills\compose-helper", ".claude\skills\compose-helper", ".agents\rules", ".claude\rules", ".clinerules" | Out-Null
    Invoke-WebRequest "$Base/skills/shared/compose-helper/SKILL.md" -OutFile ".agents\skills\compose-helper\SKILL.md"
    Copy-Item ".agents\skills\compose-helper\SKILL.md" ".claude\skills\compose-helper\SKILL.md" -Force
    Write-Host "    Installed .agents\skills\compose-helper\ and .claude\skills\compose-helper\"

    # Rule: same body, one copy per host discovery directory.
    Invoke-WebRequest "$Base/rules/shared/compose-helper.md" -OutFile ".agents\rules\compose-helper.md"
    Copy-Item ".agents\rules\compose-helper.md" ".claude\rules\compose-helper.md" -Force
    Copy-Item ".agents\rules\compose-helper.md" ".clinerules\compose-helper.md" -Force
    Write-Host "    Installed rule to .agents\rules\, .claude\rules\, .clinerules\"

    # Bridge pointers: append once, conditional wording so a fresh clone
    # (where the gitignored adapters are absent) still degrades safely.
    $Pointer = @"

## compose-helper

This project manages containers through ``./compose-helper.sh`` (or
``.\compose-helper.ps1`` on Windows). If ``.agents/rules/compose-helper.md``
exists, read and follow it before any compose operation. If it is missing
(fresh clone -- the adapters are gitignored), re-run the compose-helper
installer; at minimum: never call ``docker compose`` directly, never run
``down`` unprompted (it deletes volumes), and never run the blocking
``up`` / ``logs`` shorthands.
"@
    if (-not (Has-Text "AGENTS.md" "compose-helper")) {
        if (-not (Test-Path "AGENTS.md")) { Set-Content -Path "AGENTS.md" -Value "# Project rules" }
        Add-Content -Path "AGENTS.md" -Value $Pointer
        Write-Host "    Updated AGENTS.md (appended compose-helper pointer)"
    } else {
        Write-Host "    Kept existing AGENTS.md (already mentions compose-helper)"
    }
    if (-not (Test-Path "CLAUDE.md")) {
        Set-Content -Path "CLAUDE.md" -Value "@AGENTS.md"
        Write-Host "    Created CLAUDE.md (@AGENTS.md import)"
    } elseif (-not (Has-Text "CLAUDE.md" "AGENTS.md") -and -not (Has-Text "CLAUDE.md" "compose-helper")) {
        Write-Host "    ! Kept existing CLAUDE.md; add @AGENTS.md or a compose-helper pointer yourself"
    } else {
        Write-Host "    Kept existing CLAUDE.md"
    }

    # Generated adapters stay out of the target's git history; the root
    # bridges above remain committable.
    $GitignoreMark = "# compose-helper installer-managed agent adapters (generated; do not edit or commit)"
    if (Has-Text ".gitignore" $GitignoreMark) {
        Write-Host "    Kept existing .gitignore compose-helper block"
    } else {
        $entries = @(
            $GitignoreMark,
            ".agents/skills/compose-helper/", ".claude/skills/compose-helper/",
            ".agents/rules/compose-helper.md", ".claude/rules/compose-helper.md", ".clinerules/compose-helper.md"
        )
        $block = ($entries -join "`n") + "`n"
        if ((Test-Path ".gitignore") -and (Get-Item ".gitignore").Length -gt 0) { $block = "`n" + $block }
        Add-Content -Path ".gitignore" -Value $block -NoNewline
        Write-Host "    Updated .gitignore (adapter entries; AGENTS.md / CLAUDE.md stay tracked)"
    }
} else {
    Write-Host "    Skipped."
}

Write-Host ""
Write-Host "Done. Run: .\$Script --help"
Write-Host "Agents: ask your agent to use the compose-helper skill when editing docker-compose.yaml."
