#Requires -Version 7.0
# Installs mise (https://mise.jdx.dev) - no admin/sudo. Runs under pwsh7 on
# both Windows and Linux.
#   Windows: portable zip extracted into <InstallDir>/mise (see
#            bootstrap/paths.env), same pattern as git/wezterm.
#   Linux:   mise's own official installer script, which decides its own
#            install location (~/.local/bin/mise) - see the comment below
#            for why that's the one exception to the InstallDir convention.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

$homeDir = Get-HomeDir

# Upgrades an existing mise with its own `mise self-update` (vendor method,
# both OSes; verifies the release itself). Without this a re-run only
# checked that mise existed, so it stayed on whatever version was first
# installed. Runs as a guarded process like git/install.ps1's
# self-extractor: killed if it doesn't finish in time, so a stalled
# connection can't hang the bootstrap. A failed upgrade only warns - the
# installed mise still works.
function Update-Mise {
  param([Parameter(Mandatory)][string]$Exe)
  $before = (& $Exe --version 2>$null | Select-Object -First 1)
  Write-Log -Tag "mise" -Message "Installed: $before - running mise self-update"
  $proc = Start-Process -FilePath $Exe -ArgumentList "self-update", "--yes" -NoNewWindow -PassThru
  $null = $proc.Handle   # caches the handle so ExitCode is readable after exit
  if (-not $proc.WaitForExit(300000)) {
    $proc | Stop-Process -Force
    Write-Log -Tag "mise" -Level "WARN" -Message "mise self-update did not finish within 300s - killed, keeping $before"
    return
  }
  if ($proc.ExitCode -ne 0) {
    Write-Log -Tag "mise" -Level "WARN" -Message "mise self-update exited with code $($proc.ExitCode) - keeping $before"
    return
  }
  Write-Log -Tag "mise" -Message "Now: $(& $Exe --version 2>$null | Select-Object -First 1)"
}

$miseBinName = $null
if ($IsWindows) { $miseBinName = "mise.exe" }
if ($IsLinux) { $miseBinName = "mise" }

if ($IsWindows) {
  $paths = Get-BootstrapPaths
  $installSubDir = Join-Path $paths.InstallDir "mise"
  $exe = $null
  $found = Get-ChildItem -Path $installSubDir -Recurse -Filter $miseBinName -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($found) { $exe = $found.FullName }

  if ($exe) {
    Update-Mise -Exe $exe
  } else {
    Write-Log -Tag "mise" -Message "Not found under $installSubDir - downloading portable zip for Windows"
    $url = Get-LatestGithubAsset -Repo "jdx/mise" -Pattern '^mise-v[\d.]+-windows-x64\.zip$'
    Install-PortableZip -Url $url -DestDir $installSubDir -DownloadsDir $paths.DownloadsDir
    # The zip nests the binary (e.g. mise/bin/mise.exe) - find it rather
    # than assuming the exact layout, in case that ever changes.
    $found = Get-ChildItem -Path $installSubDir -Recurse -Filter $miseBinName | Select-Object -First 1
    if (-not $found) { throw "mise.exe not found after extracting mise zip (searched $installSubDir)" }
    $exe = $found.FullName
    Write-Log -Tag "mise" -Message "Extracted to $exe"
  }

  Add-UserPath (Split-Path -Parent $exe)

  # A stray mise.exe in ~/.local/bin (the Linux location; on Windows it was
  # left there by an earlier setup) sits earlier on PATH and silently wins
  # over the one above, so it never gets upgraded. Remove it and its
  # mise-shim.exe. Only these two files: ~/.local/bin holds other tools
  # (e.g. claude.exe) and stays on PATH.
  $strayDir = Join-Path $homeDir ".local" "bin"
  if ((Get-NormalizedPathEntry $strayDir) -ne (Get-NormalizedPathEntry (Split-Path -Parent $exe))) {
    foreach ($name in "mise.exe", "mise-shim.exe") {
      $stray = Join-Path $strayDir $name
      if (Test-Path -LiteralPath $stray) {
        Write-Log -Tag "mise" -Level "WARN" -Message "Removing stray $stray (shadows $exe on PATH)"
        # mise is a hard stage: a locked file must not abort the bootstrap.
        try {
          Remove-Item -LiteralPath $stray -Force
        } catch {
          Write-Log -Tag "mise" -Level "WARN" -Message "Could not remove $stray (close processes using it, then re-run): $($_.Exception.Message)"
        }
      }
    }
  }
}
if ($IsLinux) {
  $exe = Join-Path $homeDir ".local" "bin" $miseBinName
  Write-Log -Tag "mise" -Message "Target executable: $exe"

  if (Test-Path $exe) {
    Update-Mise -Exe $exe
  } else {
    # Linux: use mise's own official installer script rather than
    # hand-rolling a tarball download. This is the one place in the repo
    # that intentionally shells out to bash instead of doing the work in
    # pwsh - it's the vendor-documented install method, not custom logic
    # worth reimplementing. It also picks its own install location
    # (~/.local/bin/mise), which is why mise on Linux doesn't follow the
    # InstallDir/<tool> convention the other portable tools use here.
    Write-Log -Tag "mise" -Message "Not found - running the official installer (curl https://mise.run | sh)"
    Invoke-ExternalCommand -Exe "bash" -Arguments @("-c", "curl -fsSL --max-time 300 https://mise.run | sh") -Label "mise official installer"
  }

  Add-UserPath (Join-Path $homeDir ".local" "bin")
}

if (-not (Test-Path $exe)) {
  throw "mise did not end up at the expected path $exe after installation"
}

Add-UserPath (Join-Path $homeDir ".local" "share" "mise" "shims")

# mise has no product telemetry, but it looks up its latest GitHub release
# (cached daily) to print "mise version X available". Only `mise --version`
# and `mise doctor` trigger it - shims, `mise use` and `mise exec` never do.
# MISE_DISABLE_UPDATE_WARNING makes that lookup return early, but the
# setting only exists from mise 2026.11 on (not in 2026.8.14, verified in
# src/cli/version.rs at each tag); older versions just ignore it.
# Upgrades happen on every re-run of this script (Update-Mise above).
Set-UserEnvVar -Name "MISE_DISABLE_UPDATE_WARNING" -Value "1"

Write-Log -Tag "mise" -Message "Verifying installation"
& $exe --version
