#Requires -Version 7.0
# JetBrains Toolbox App - Windows only. OPTIONAL stage: not in main.ps1's
# menu "A" nor in -All; only `pwsh ./main.ps1 -Tool toolbox`. See
# toolbox/README.md.
#
# Install (only when %LOCALAPPDATA%\JetBrains\Toolbox\bin\jetbrains-toolbox.exe
# is missing; an existing Toolbox is never reinstalled, it updates itself):
# the latest release from JetBrains' release API (code TBA), x64 or arm64,
# checked against the SHA-256 the API links to, then run with /headless
# (silent; the switch winget's manifest uses). Per-user, no admin: the
# installer registers under HKCU and installs into %LOCALAPPDATA%.
# Not mise: Toolbox is in neither mise's registry nor aqua.
#
# Settings: "statistics": {"allow": false} in
# %LOCALAPPDATA%\JetBrains\Toolbox\.settings.json (the "Send anonymous
# statistics" switch; the file is JSON, merged with Set-JsonSettingValues so
# the other keys stay). Skipped with a WARN while Toolbox runs, since it
# keeps its settings in memory. Its self-update is left on on purpose:
# keeping itself and the IDEs current is what Toolbox is for.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

$tag = "toolbox"

if (-not $IsWindows) {
  Write-Log -Tag $tag -Message "JetBrains Toolbox is only scripted on Windows - nothing to do"
  return
}

$paths = Get-BootstrapPaths
$toolboxDir = Join-Path $env:LOCALAPPDATA "JetBrains" "Toolbox"
$toolboxExe = Join-Path $toolboxDir "bin" "jetbrains-toolbox.exe"

function Install-Toolbox {
  $api = "https://data.services.jetbrains.com/products/releases?code=TBA&latest=true&type=release"
  Write-Log -Tag $tag -Message "Querying $api (timeout 60s)"
  try {
    $release = (Invoke-RestMethod -TimeoutSec 60 -Uri $api).TBA[0]
  } catch {
    throw "Timed out or failed querying $api (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  $arm = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq [System.Runtime.InteropServices.Architecture]::Arm64
  $download = $arm ? $release.downloads.windowsARM64 : $release.downloads.windows
  if (-not $download.link) { throw "The release API returned no Windows download for Toolbox $($release.build)" }

  $setup = Join-Path $paths.DownloadsDir (Split-Path -Leaf ([Uri]$download.link).AbsolutePath)
  try {
    $expected = ((Invoke-RestMethod -TimeoutSec 60 -Uri $download.checksumLink) -split "\s+")[0].ToLowerInvariant()
  } catch {
    throw "Timed out or failed fetching $($download.checksumLink): $($_.Exception.Message)"
  }
  $hashOk = { (Test-Path $setup) -and ((Get-FileHash -Algorithm SHA256 -Path $setup).Hash.ToLowerInvariant() -eq $expected) }
  if (& $hashOk) {
    Write-Log -Tag $tag -Message "Already downloaded at $setup (SHA-256 OK) - skipping download"
  } else {
    New-Item -ItemType Directory -Force -Path $paths.DownloadsDir | Out-Null
    Write-Log -Tag $tag -Message "Downloading Toolbox $($release.build) -> $setup (timeout 900s)"
    try {
      Invoke-WebRequest -UseBasicParsing -TimeoutSec 900 -Uri $download.link -OutFile $setup
    } catch {
      throw "Timed out or failed downloading $($download.link) (offline? behind a proxy/firewall?): $($_.Exception.Message)"
    }
    if (-not (& $hashOk)) {
      Remove-Item -LiteralPath $setup -Force -ErrorAction SilentlyContinue
      throw "SHA-256 of $setup does not match $($download.checksumLink) - deleted, nothing installed"
    }
    Write-Log -Tag $tag -Message "SHA-256 OK"
  }

  Write-Log -Tag "external" -Message "STARTING Toolbox setup /headless (timeout 600s)"
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $proc = Start-Process -FilePath $setup -ArgumentList "/headless" -PassThru
  if (-not $proc.WaitForExit(600000)) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    throw "Toolbox setup did not finish in 600s - killed"
  }
  $sw.Stop()
  Write-Log -Tag "external" -Message "FINISHED Toolbox setup (exit $($proc.ExitCode), elapsed $([math]::Round($sw.Elapsed.TotalSeconds, 3))s)"
  if ($proc.ExitCode -ne 0) { throw "Toolbox setup exited with code $($proc.ExitCode)" }
  if (-not (Test-Path $toolboxExe)) { throw "Toolbox setup finished but $toolboxExe is missing" }
}

if (Test-Path $toolboxExe) {
  Write-Log -Tag $tag -Message "Already installed: $toolboxExe ($((Get-Item $toolboxExe).VersionInfo.ProductVersion)) - Toolbox updates itself"
} else {
  Install-Toolbox
  Write-Log -Tag $tag -Message "Installed: $toolboxExe ($((Get-Item $toolboxExe).VersionInfo.ProductVersion))"
}

# Anonymous statistics off. "statistics" is a whole object in the file, so
# the user's other keys inside it (if any) are kept and only "allow" is set.
$settingsPath = Join-Path $toolboxDir ".settings.json"
if (Get-Process -Name "jetbrains-toolbox" -ErrorAction SilentlyContinue) {
  Write-Log -Tag $tag -Level "WARN" -Message "Toolbox is running - statistics setting skipped: quit it from its tray icon and re-run pwsh ./main.ps1 -Tool toolbox"
} else {
  $statistics = [ordered]@{}
  if (Test-Path $settingsPath) {
    try {
      $current = (Get-Content -Path $settingsPath -Raw | ConvertFrom-Json -AsHashtable)["statistics"]
      if ($current -is [System.Collections.IDictionary]) { $statistics = $current }
    } catch { }
  }
  $statistics["allow"] = $false
  Set-JsonSettingValues -Path $settingsPath -Values ([ordered]@{ statistics = $statistics }) -BackupDir $paths.BackupDir -Tag $tag | Out-Null
}

Write-Log -Tag $tag -Message "Done: open JetBrains Toolbox from the Start menu to install or update IDEs"
