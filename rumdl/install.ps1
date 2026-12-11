#Requires -Version 7.0
# Installs rumdl via mise. Runs under pwsh7 on both Windows and Linux.
# rumdl is a markdown linter/formatter written in Rust; this repo uses only
# its MD060 fix to align markdown tables: <leader>cT in Neovim (on demand,
# never on save) and `rumdl fmt` from the repo root (.rumdl.toml enables
# only that rule for this repo's docs).
#
# Registry `rumdl` = aqua:rvben/rumdl (checksummed release asset). No
# telemetry; its only update check is the `rumdl vscode` subcommand, which
# nothing here runs. Idempotent.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "rumdl") -Label "mise use --global rumdl"
