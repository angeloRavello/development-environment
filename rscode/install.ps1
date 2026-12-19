#Requires -Version 7.0
# Installs RSCode (https://github.com/rokartur/rscode), VS Code 1.151 with
# the Electron workbench replaced by a native Rust process drawn with GPUI;
# extensions run in a Bun extension host. OPTIONAL stage: not in main.ps1's
# menu "A" nor in -All; only `pwsh ./main.ps1 -Tool rscode` installs it.
# Runs under pwsh7 on both Windows and Linux.
#
# RSCode is in neither mise's registry nor aqua (checked with mise 2026.12.9:
# `mise latest aqua:rokartur/rscode` -> no aqua-registry entry), so it comes
# from mise's generic "github:" backend, which picks the portable archive
# (RSCode-<v>-win32-x64.zip on Windows, checked with v1.151.0.4; the Linux
# release ships a .tar.gz). The github: backend verifies no checksum.
# `mise use --global` writes `"github:rokartur/rscode" = "latest"`, so a
# re-run is a no-op and `mise upgrade github:rokartur/rscode` moves to the
# newest release (see rscode/README.md).
#
# Update check: RSCode polls its GitHub release feed 30 s after start and then
# hourly (native/crates/app/src/update.rs at v1.151.0.4); an archive install
# like this one cannot replace itself and only offers the download. mise owns
# the version here, so `update.mode` is set to `none` in the user settings,
# which the update service treats as "disabled". Telemetry: no sender found
# at v1.151.0.4 (product.json has no telemetry keys), nothing to turn off.
#
# User data lives in $HOME/.rscode on both OSes (main.rs default_user_data:
# HOME, else USERPROFILE), so the settings file is ~/.rscode/User/settings.json.
# It is the user's own file: only the keys below are set, through
# Set-JsonSettingValues (rewritten after a backup only when a value differs;
# a file that does not parse is left alone with a WARN).
#
# Java: the five extensions of $EditorJavaExtensions (lib/common.ps1), from
# Open VSX (RSCode's gallery), through `rscode --install-extension` when
# missing, plus Get-EditorJavaSettings (mise JDKs as runtimes, jdtls on the
# highest JDK >= 21 with a 1G heap, LightWeight launch mode, Red Hat
# telemetry off) - the same as vscode/install.ps1. RSCode runs extensions in
# a Bun extension host: redhat.java running there is not tested by this repo.
#
# -UserDataDir / -ExtensionsDir: tests only, a throwaway --user-data-dir /
# --extensions-dir for the CLI and the settings file.
param([string]$UserDataDir, [string]$ExtensionsDir)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

$tag = "rscode"
$tool = "github:rokartur/rscode"

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", $tool) -Label "mise use --global $tool"

$paths = Get-BootstrapPaths
$cliArgs = @()
if ($UserDataDir) { $cliArgs += @("--user-data-dir", $UserDataDir) }
if ($ExtensionsDir) { $cliArgs += @("--extensions-dir", $ExtensionsDir) }

# The real launcher is the install's bin/rscode(.cmd), not mise's shim.
$cli = & mise which rscode 2>$null | Select-Object -First 1
if ($LASTEXITCODE -eq 0 -and $cli) {
  Install-EditorExtensions -Cli $cli.Trim() -Ids $EditorJavaExtensions -CliArgs $cliArgs -Tag $tag
} else {
  Write-Log -Tag $tag -Level "WARN" -Message "mise which rscode found nothing - Java extensions not installed; open a NEW terminal and re-run"
}

$dataDir = if ($UserDataDir) { $UserDataDir } else { Join-Path (Get-HomeDir) ".rscode" }
$settingsPath = Join-Path $dataDir "User" "settings.json"
$values = [ordered]@{ "update.mode" = "none" }
$javaSettings = Get-EditorJavaSettings
foreach ($key in $javaSettings.Keys) { $values[$key] = $javaSettings[$key] }
[void](Set-JsonSettingValues -Path $settingsPath -Values $values -BackupDir $paths.BackupDir -Tag $tag)

Write-Log -Tag $tag -Message "Done. Open a NEW terminal and run: rscode <folder>. Update/reinstall/remove: see rscode/README.md."
