#Requires -Version 7.0
# Installs Node.js (current LTS) via mise and activates it globally. Runs
# under pwsh7 on both Windows and Linux.
#
# Needed by Neovim: Mason installs several LazyVim packages from npm
# (markdownlint-cli2, markdown-toc, pyright) and calls whatever `npm` is on
# PATH - Mason cannot install Node itself (its registry has no node
# package; `:checkhealth mason` lists npm as an external requirement).
#
# `node@lts` (mise core plugin, `mise registry node` = core:node) resolves
# to the newest LTS line, so a re-run moves to a newer LTS when one ships.
# Idempotent: `mise use --global` is a no-op when it is already installed.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "node@lts") -Label "mise use --global node@lts"

# npm checks the registry for a newer npm once a day and prints an upgrade
# notice; mise owns the version (npm ships with Node). Same as
# `npm config set update-notifier false`, but as an env var so it needs no
# .npmrc and applies to every Node version.
Set-UserEnvVar -Name "NPM_CONFIG_UPDATE_NOTIFIER" -Value "false"

# Another Node earlier on PATH (nvm-windows, an MSI install, scoop) would
# shadow mise's copy in new terminals. Report it; removing it is up to you.
$others = @(Get-Command node -All -ErrorAction SilentlyContinue | Where-Object { $_.Source -notmatch 'mise' })
foreach ($other in $others) {
  Write-Log -Tag "node" -Level "WARN" -Message "Another node is on PATH: $($other.Source). Uninstall it or move it after mise in PATH, or Neovim/Mason may use that one instead."
}
