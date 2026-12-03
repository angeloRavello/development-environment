#Requires -Version 7.0
# Installs the Azure CLI (`az`) via mise. OPTIONAL stage: not in main.ps1's
# menu nor in -All; only `pwsh ./main.ps1 -Tool azure-cli` installs it.
# Runs under pwsh7 on both Windows and Linux. Login (browser, device code,
# certificate, proxy) is a manual per-machine step: see README.md.
#
# mise registry `azure-cli` = github:Azure/azure-cli, which picks the
# portable release asset per OS (azure-cli-<v>-x64.zip on Windows,
# azure-cli-<v>-linux-x86_64.tar.gz on Linux). Both bundle their own Python,
# so no MSI, no admin and no dependency on this repo's python stage.
# Checked with mise 2026.11.12: azure-cli 2.94.0 installs to
# installs/azure-cli/<v>/bin/az.cmd and `az version` runs.
#
# Idempotent: `mise use --global` is a no-op when the newest version is
# already installed. Upgrade by re-running this script (never `az upgrade`,
# which would replace files mise owns).
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "azure-cli") -Label "mise use --global azure-cli"

# Telemetry is on by default (core.collect_telemetry) and some commands print
# a survey prompt (output.show_survey_message). The CLI reads any config key
# from AZURE_<SECTION>_<OPTION>; both overrides were checked against the
# bundled azure-cli-core 2.94.0 (cli.config reports False with them set,
# True without). Auto-upgrade is opt-in (auto-upgrade.enable unset), so
# nothing to turn off there.
Set-UserEnvVar -Name "AZURE_CORE_COLLECT_TELEMETRY" -Value "false"
Set-UserEnvVar -Name "AZURE_OUTPUT_SHOW_SURVEY_MESSAGE" -Value "false"

# Corporate proxy with SSL inspection: trust-corporate-ca.ps1 saved the
# company CA and built a bundle from az's own certifi bundle. An upgrade
# ships a new certifi, so rebuild it (offline, from the saved certificates).
if (Test-Path -LiteralPath (Join-Path (Get-HomeDir) ".config" "azure-cli" "corporate-ca.pem")) {
  & (Join-Path $PSScriptRoot "trust-corporate-ca.ps1") -Refresh
}

Write-Log -Tag "azure-cli" -Message "Done. Open a NEW terminal, then log in: az login (see azure-cli/README.md)."
