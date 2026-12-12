# Github: https://github.com/AgentTooling/compose-helper
# Author: jpbaking (https://github.com/jpbaking)
#
# Thin wrapper around docker compose for PowerShell.
# Must live alongside docker-compose.yaml. Mirrors compose-helper (bash).
#
# WARNING: Intended for local development use only. Do not use in production
# or CI/CD pipelines without careful review -- 'down' removes volumes, env
# files are loaded into the process, and there is no dry-run mode.
#
# USAGE: .\compose-helper.ps1 <command> [args]
# If blocked by execution policy, run once:
#   Set-ExecutionPolicy -Scope CurrentUser RemoteSigned

# $PSScriptRoot is the directory containing this script (PowerShell 3+).
# Symlink resolution is not automatic; place the script directly in the
# project directory for reliable behaviour.
$ScriptDir  = $PSScriptRoot
$ScriptName = [System.IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Name)

Set-Location $ScriptDir

# Prefer v2 plugin ("docker compose") over standalone v1 binary.
$DC = $null
$null = docker compose version 2>&1
if ($LASTEXITCODE -eq 0) {
    $DC = @("docker", "compose")
} elseif (Get-Command docker-compose -ErrorAction SilentlyContinue) {
    $DC = @("docker-compose")
} else {
    Write-Error "neither 'docker compose' nor 'docker-compose' found"
    exit 1
}
# Clear the probe's exit code; the script exits with the last docker call's.
$global:LASTEXITCODE = 0

# Find compose file.
if (Test-Path "docker-compose.yaml") {
    $ComposeFile = "docker-compose.yaml"
} elseif (Test-Path "docker-compose.yml") {
    $ComposeFile = "docker-compose.yml"
} else {
    Write-Error "no docker-compose.yaml or docker-compose.yml found in $ScriptDir"
    exit 1
}

# Load (script_name).env -- configures DCH itself; overrides caller environment.
# Blank lines and lines beginning with # are skipped. One pair of matching
# surrounding quotes is stripped from a value, as bash's `source` would.
$ConfigFile = "$ScriptName.env"
if (Test-Path $ConfigFile) {
    Get-Content $ConfigFile | ForEach-Object {
        if ($_ -match '^\s*([^#][^=]*)=(.*)$') {
            $Name  = $Matches[1].Trim()
            $Value = $Matches[2].Trim()
            if ($Value -match '^"(.*)"$' -or $Value -match "^'(.*)'$") { $Value = $Matches[1] }
            [Environment]::SetEnvironmentVariable($Name, $Value, 'Process')
        }
    }
}

$ProjectName = if ($env:DCH_PROJECT_NAME) { $env:DCH_PROJECT_NAME } else { Split-Path -Leaf $ScriptDir }
$StopTimeout = if ($env:DCH_STOP_TIMEOUT) { $env:DCH_STOP_TIMEOUT } else { "30" }
$LogsTail    = if ($env:DCH_LOGS_TAIL)    { $env:DCH_LOGS_TAIL    } else { "10" }

# Base args applied to every docker compose invocation.
$DcOpts = @("-p", $ProjectName, "-f", $ComposeFile)

# Env files are passed to docker compose as --env-file for ${VAR} substitution
# in the compose file (not container environments; services need env_file: for
# that). Order matters: a later file overrides keys from an earlier one.
# DCH_ENV_FILES, if set, is an ordered whitespace-separated list of paths
# relative to this directory; missing entries are skipped with a warning.
# Otherwise: .env (or its .config/.env fallback), then .env.secrets last.
$EnvFiles = @()
if ($env:DCH_ENV_FILES) {
    foreach ($EnvFile in ($env:DCH_ENV_FILES -split '\s+' | Where-Object { $_ })) {
        if (Test-Path -LiteralPath $EnvFile -PathType Leaf) {
            $EnvFiles += $EnvFile
        } else {
            [Console]::Error.WriteLine("Warning: DCH_ENV_FILES entry '$EnvFile' not found; skipping")
        }
    }
} else {
    if (Test-Path ".env") {
        $EnvFiles += ".env"
    } elseif (Test-Path ".config/.env") {
        $EnvFiles += ".config/.env"
    }
    if (Test-Path -LiteralPath ".env.secrets" -PathType Leaf) {
        $EnvFiles += ".env.secrets"
    }
}
foreach ($EnvFile in $EnvFiles) {
    $DcOpts += @("--env-file", $EnvFile)
}
$EnvFilesText = if ($EnvFiles.Count -gt 0) { $EnvFiles -join " " } else { "(none)" }

function Invoke-DC {
    $extra = $args
    $full  = @()
    if ($DC.Count -gt 1) { $full += $DC[1..($DC.Count - 1)] }
    $full += $DcOpts
    if ($extra) { $full += $extra }
    & $DC[0] @full
}

function Show-Usage {
    Write-Host @"
Usage: $ScriptName <command> [args]

Commands:
  up       Rebuild, start detached, then follow logs
  rebuild  Rebuild, start detached
  build    Rebuild only (no start)
  pull     Pull images
  start    Start detached (no pull/build)
  restart  Stop then start detached (no pull/build)
  stop     Stop with ${StopTimeout}s timeout, remove orphans
  down     Stop with ${StopTimeout}s timeout, remove orphans and volumes
  logs     Follow logs from last ${LogsTail} lines
  <other>  Pass-through to docker compose

Note: passing 2 or more arguments always bypasses named commands and routes
directly to docker compose (e.g. 'up --build' skips the 'up' shorthand).

Environment (set in ${ConfigFile}):
  DCH_PROJECT_NAME  Override project name (default: directory name)
  DCH_STOP_TIMEOUT  Shutdown timeout in seconds (default: 30)
  DCH_LOGS_TAIL     Log tail line count (default: 10)
  DCH_ENV_FILES     Ordered, whitespace-separated --env-file list; later
                    files override earlier ones (default: .env, else
                    .config/.env, then .env.secrets; each only if present)

Env files only feed `${VAR} substitution in the compose file. To pass
variables into a container, the service also needs env_file: (for example
[.env, .env.secrets]).

Project: $ProjectName  Compose: $ComposeFile
Env files: $EnvFilesText
"@
}

# Parse command from $args (no param block so --help is not misread as a flag).
$Command   = if ($args.Count -gt 0) { [string]$args[0] } else { "" }
# @(...) keeps a single remaining argument an array; a bare string would be
# splatted character by character ('logs api' -> 'logs a p i').
$Remaining = @(if ($args.Count -gt 1) { $args[1..($args.Count - 1)] })

if ($args.Count -gt 1) {
    Invoke-DC $Command @Remaining
    exit $LASTEXITCODE
}

switch ($Command.ToLower()) {
    { $_ -in @("", "--help") } {
        Show-Usage
    }
    "up" {
        # Stop at the first failing step and exit with its code, so a failed
        # build does not leave the old containers running behind exit 0.
        Invoke-DC --profile build build --pull
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Invoke-DC up -d
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Invoke-DC logs -f "--tail=$LogsTail"
    }
    "start" {
        Invoke-DC up -d
    }
    "pull" {
        Invoke-DC pull
    }
    "build" {
        Invoke-DC --profile build build --pull
    }
    "rebuild" {
        Invoke-DC --profile build build --pull
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        Invoke-DC up -d
    }
    "restart" {
        # No fail-fast: after a failed stop, still attempt the start.
        Invoke-DC down -t $StopTimeout --remove-orphans
        Invoke-DC up -d
    }
    "stop" {
        Invoke-DC down -t $StopTimeout --remove-orphans
    }
    "down" {
        Invoke-DC down -t $StopTimeout --remove-orphans -v
    }
    "logs" {
        Invoke-DC logs -f "--tail=$LogsTail"
    }
    default {
        Invoke-DC $Command @Remaining
    }
}

exit $LASTEXITCODE
