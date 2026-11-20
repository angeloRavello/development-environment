#Requires -Version 7.0
# Installs zoxide via mise (registry: aqua:ajeetdsouza/zoxide). Runs under
# pwsh7 on both Windows and Linux. No config files to deploy and no shell
# hook (`zoxide init`): its database is fed only from inside yazi
# (yazi/init.lua, update_db), so it must be on PATH before yazi is used.
#
# Idempotent: `mise use --global` is a no-op when the version is already
# installed and already pinned in mise's global config. A rerun only
# downloads something when a newer release exists.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "zoxide") -Label "mise use --global zoxide"
