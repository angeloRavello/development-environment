#Requires -Version 7.0
# Installs fzf via mise (registry: aqua:junegunn/fzf). Runs under pwsh7 on
# both Windows and Linux. No config files to deploy. Used by yazi's zoxide
# jump (`zoxide query -i` runs fzf) and by tmux's command palette
# (sainnhe/tmux-fzf), so it must be on PATH before either is used.
#
# Idempotent: `mise use --global` is a no-op when the version is already
# installed and already pinned in mise's global config. A rerun only
# downloads something when a newer release exists.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "fzf") -Label "mise use --global fzf"
