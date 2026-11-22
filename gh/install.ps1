#Requires -Version 7.0
# Installs the GitHub CLI (gh) via mise. Runs under pwsh7 on both Windows
# and Linux. No config files to deploy for this tool - just the mise
# install.
#
# gh has no first-party mise registry entry (verified against
# github.com/jdx/mise/registry/*.toml - no gh.toml/github-cli.toml), but
# cli/cli's releases ship prebuilt per-OS/arch archives (gh_<ver>_windows_amd64.zip,
# gh_<ver>_linux_amd64.tar.gz, ...), so mise's generic "github:" backend
# installs it directly - same approach as atac/install.ps1.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "github:cli/cli") -Label "mise use --global github:cli/cli"

# gh sends telemetry by default (config key "telemetry", default "enabled",
# internal/config/config.go) and checks for a new gh release once every 24h
# plus an extension update check on each extension run
# (pkg/cmd/root/help_topic.go). mise owns gh's version, so both notifiers
# are noise as well as network calls.
Set-UserEnvVar -Name "GH_TELEMETRY" -Value "false"
Set-UserEnvVar -Name "GH_NO_UPDATE_NOTIFIER" -Value "1"
Set-UserEnvVar -Name "GH_NO_EXTENSION_UPDATE_NOTIFIER" -Value "1"
