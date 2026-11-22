#Requires -Version 7.0
# Installs lazysql (terminal UI SQL client) via mise. Runs under pwsh7 on
# both Windows and Linux. No config files to deploy - saved connections
# live in lazysql's own config file, which is per machine.
#
# lazysql has no short name in mise's registry (`mise registry lazysql`
# fails), but it is in the aqua registry: aqua:jorgerojas26/lazysql. aqua
# is used instead of the generic "github:" backend because the aqua
# package maps the exact release asset per OS (Windows_x86_64.zip,
# Linux_x86_64.tar.gz) and verifies it against the release's
# checksums.txt.
#
# Idempotent: `mise use --global` is a no-op when the version is already
# installed and pinned. A rerun only downloads something when a newer
# release exists.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "aqua:jorgerojas26/lazysql") -Label "mise use --global aqua:jorgerojas26/lazysql"

# mise owns lazysql's version. lazysql's own background update check
# offers an in-app upgrade that, on Linux, replaces the executable in place
# (its README, "Upgrade notices and in-app upgrades") - that would leave
# mise pointing at a binary it didn't install. Turn the automatic check
# off; a manual F10 check still works. Upgrade by re-running this script.
Set-UserEnvVar -Name "LAZYSQL_NO_UPDATE_CHECK" -Value "1"

# Official release builds send anonymous usage counts by default (first-run
# disclosure, "Keep enabled" preselected; start/connection/heartbeat events).
# LAZYSQL_NO_TELEMETRY=1 sends nothing and also suppresses the disclosure
# (docs/telemetry.md at v0.7.0).
Set-UserEnvVar -Name "LAZYSQL_NO_TELEMETRY" -Value "1"
