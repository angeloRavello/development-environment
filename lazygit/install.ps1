#Requires -Version 7.0
# Installs lazygit via mise and deploys its config. Runs under pwsh7 on both
# Windows and Linux. LazyVim's <leader>gg opens it, so it must be on PATH
# before Neovim is used.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "lazygit") -Label "mise use --global lazygit"

# config.yml turns off lazygit's periodic release check. Target is the
# directory lazygit itself reports with --print-config-dir
# (~/.config/lazygit on both OSes here: XDG_CONFIG_HOME is set on Windows).
$paths = Get-BootstrapPaths
Sync-DotLink -Source (Join-Path $PSScriptRoot "config.yml") -Target "~/.config/lazygit/config.yml" -BackupDir $paths.BackupDir
