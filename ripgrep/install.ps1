#Requires -Version 7.0
# Installs ripgrep (`rg`) via mise. Runs under pwsh7 on both Windows and
# Linux. Neovim's grep pickers (<leader>/, <leader>sg, <leader>sw; snacks
# picker source grep.lua runs "rg") and grug-far need it on PATH; neither
# Neovim nor LazyVim installs it.
#
# Registry `ripgrep` = aqua:BurntSushi/ripgrep (checksummed release asset).
# No telemetry, no update check. Idempotent.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "ripgrep") -Label "mise use --global ripgrep"
