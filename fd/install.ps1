#Requires -Version 7.0
# Installs fd via mise. Runs under pwsh7 on both Windows and Linux. Neovim's
# file pickers (<leader><space>, <leader>ff) use fd when present (falling
# back to rg --files, then find); neither Neovim nor LazyVim installs it.
#
# Registry `fd` = aqua:sharkdp/fd (checksummed release asset). No
# telemetry, no update check. Idempotent.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "fd") -Label "mise use --global fd"
