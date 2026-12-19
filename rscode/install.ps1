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
# User data lives in ~/.rscode on both OSes (main.rs default_user_data), so
# the settings file is ~/.rscode/User/settings.json. It is the user's own
# file: only `update.mode` is touched, and the file is rewritten (after a
# backup) only when that value differs. A file that does not parse is left
# alone with a WARN.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

$tag = "rscode"
$tool = "github:rokartur/rscode"

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", $tool) -Label "mise use --global $tool"

$paths = Get-BootstrapPaths
$settingsPath = Join-Path (Get-HomeDir) ".rscode" "User" "settings.json"
$settings = [ordered]@{}
if (Test-Path $settingsPath) {
  $raw = Get-Content -Path $settingsPath -Raw
  if (-not [string]::IsNullOrWhiteSpace($raw)) {
    try {
      $settings = $raw | ConvertFrom-Json -AsHashtable -Depth 64
    } catch {
      Write-Log -Tag $tag -Level "WARN" -Message "$settingsPath does not parse ($($_.Exception.Message)) - left untouched; add `"update.mode`": `"none`" to it by hand"
      $settings = $null
    }
  }
}

if ($null -ne $settings) {
  if ($settings["update.mode"] -eq "none") {
    Write-Log -Tag $tag -Message "OK update.mode = none in $settingsPath"
  } else {
    if (Test-Path $settingsPath) {
      $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
      $backupPath = Join-Path $paths.BackupDir $timestamp "rscode-settings.json"
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
      Copy-Item -Path $settingsPath -Destination $backupPath -Force
      Write-Log -Tag $tag -Message "Backed up $settingsPath -> $backupPath (comments in it are not kept by the rewrite)"
    } else {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $settingsPath) | Out-Null
    }
    $settings["update.mode"] = "none"
    [System.IO.File]::WriteAllText($settingsPath, ($settings | ConvertTo-Json -Depth 64), [System.Text.UTF8Encoding]::new($false))
    Write-Log -Tag $tag -Message "SET update.mode = none in $settingsPath (mise owns the version)"
  }
}

Write-Log -Tag $tag -Message "Done. Open a NEW terminal and run: rscode <folder>. Update/reinstall/remove: see rscode/README.md."
