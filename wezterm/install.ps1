#Requires -Version 7.0
# Installs WezTerm - always the NIGHTLY build. This is a deliberate,
# one-off exception: every other portable tool in this repo pins to the
# latest STABLE release, but WezTerm is kept on nightly specifically.
#
# WezTerm's nightly release reuses the same GitHub release tag ("nightly")
# and the same asset filenames on every build - only the CONTENTS change -
# and it's marked as a prerelease, so /releases/latest would never return
# it (that endpoint skips prereleases). Two consequences, both handled
# below and NOT shared with any other install script in this repo:
#   - Get-LatestGithubAsset is called with -Tag "nightly" to fetch that
#     specific release instead of "latest".
#   - Install-PortableZip is called with -Force so it always re-downloads
#     over the cached .zip in DownloadsDir, instead of assuming a
#     same-named file means "already have the latest" (true for every
#     other tool here, false for a rolling release).
#   - This script never short-circuits on "already installed" the way
#     every other install.ps1 does - it always re-checks and re-installs,
#     since the whole point is staying current with nightly.
#
# Runs under pwsh7 on both Windows and Linux.
#   Windows: WezTerm-windows-nightly.zip, extracted into <InstallDir>/wezterm.
#   Linux:   the nightly AppImage, also into <InstallDir>/wezterm. No apt
#            path here even when sudo is available - WezTerm's apt repo
#            only ever carries stable releases, which would silently
#            defeat "always nightly" for anyone with sudo.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

$paths = Get-BootstrapPaths
$destDir = Join-Path $paths.InstallDir "wezterm"

# Guarantees the result is the NIGHTLY build, which nothing checked before:
# a stable copy from an older setup sat earlier on PATH and quietly won
# while this script kept "succeeding". Fails the stage when:
#   1. the binary just installed doesn't report the nightly version that
#      was downloaded, or
#   2. a NEW shell would resolve `wezterm` to anything else (an old stable
#      install, winget, scoop, ...) - the message names that copy.
function Assert-WeztermNightly {
  param(
    [Parameter(Mandatory)][string]$Exe,
    [Parameter(Mandatory)][string]$ExpectedVersion
  )

  # Must look like a real WezTerm version: an empty or whitespace value
  # would match anything ($null -notmatch "" is false).
  if ($ExpectedVersion -notmatch "^\d{8}-\d{6}-[0-9a-f]+$") {
    throw "Expected nightly version '$ExpectedVersion' for $Exe is not a WezTerm version (yyyyMMdd-HHmmss-hash)"
  }
  $installed = (& $Exe --version 2>$null | Select-Object -First 1)
  if ($installed -notmatch [regex]::Escape($ExpectedVersion)) {
    throw "Installed WezTerm reports '$installed', expected nightly $ExpectedVersion ($Exe)"
  }
  Write-Log -Tag "wezterm" -Message "Installed nightly: $installed"

  $resolved = Resolve-CommandOnNewShell "wezterm"
  if (-not $resolved) {
    throw "A new shell would not find 'wezterm' on PATH (expected $Exe)"
  }
  if ((Get-NormalizedPathEntry (Split-Path -Parent $resolved)) -ne (Get-NormalizedPathEntry (Split-Path -Parent $Exe))) {
    $other = (& $resolved --version 2>$null | Select-Object -First 1)
    throw "A new shell would run $resolved ('$other') instead of the nightly at $Exe. Uninstall that copy (winget/scoop/apt package, or delete its folder) or remove its folder from PATH (machine PATH entries and /usr/bin need admin/sudo), then re-run."
  }
  Write-Log -Tag "wezterm" -Message "A new shell resolves 'wezterm' to the nightly: $resolved"
}

# CORPORATE__RESTRICTED=true (application.properties): a corporate machine
# whose antivirus/EDR or permissions get in WezTerm's way. The stage then
# installs nothing and removes every WezTerm trace this repo (or an earlier
# version of it) left behind, so picking "wezterm" in the menu or running -All
# is safe there:
#   - the install folders (<InstallDir>/wezterm and the legacy
#     ~/.local/opt/wezterm) and their user PATH entries;
#   - the cached downloads (WezTerm-* in DownloadsDir);
#   - the Start Menu shortcut (Windows);
#   - WezTerm's own data folder (logs, mux sockets): ~/.local/share/wezterm
#     and $XDG_DATA_HOME/wezterm;
#   - the config (~/.config/wezterm, ~/.wezterm.lua) is MOVED to
#     <BackupDir>/<timestamp>/..., never deleted, like every config this repo
#     replaces.
# Running WezTerm processes are never killed (this script may be running
# inside one): a locked folder is a WARN, and the next run finishes the job.
# A copy outside the user's folders (winget/machine-wide install) needs its
# own uninstaller or admin: reported with a WARN, not touched.
function Remove-WeztermEverywhere {
  param(
    [Parameter(Mandatory)][string[]]$InstallDirs,
    [Parameter(Mandatory)][string]$DownloadsDir,
    [Parameter(Mandatory)][string]$BackupDir,
    [Parameter(Mandatory)][string]$HomeDir
  )

  $removed = 0
  $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

  $seen = @{}
  foreach ($dir in $InstallDirs) {
    $key = Get-NormalizedPathEntry $dir
    if ($seen.ContainsKey($key)) { continue }
    $seen[$key] = $true
    Remove-UserPath $dir
    if (Test-Path -LiteralPath $dir) {
      Write-Log -Tag "wezterm" -Message "Removing install folder $dir"
      try {
        Remove-Item -LiteralPath $dir -Recurse -Force
        $removed++
      } catch {
        Write-Log -Tag "wezterm" -Level "WARN" -Message "Could not fully remove $dir (close every WezTerm window, then re-run): $($_.Exception.Message)"
      }
    }
  }

  if (Test-Path -LiteralPath $DownloadsDir) {
    foreach ($file in @(Get-ChildItem -LiteralPath $DownloadsDir -File -Filter "WezTerm-*")) {
      Write-Log -Tag "wezterm" -Message "Removing cached download $($file.FullName)"
      Remove-Item -LiteralPath $file.FullName -Force
      $removed++
    }
  }

  if ($IsWindows -and $env:APPDATA) {
    $shortcut = Join-Path $env:APPDATA "Microsoft" "Windows" "Start Menu" "Programs" "WezTerm.lnk"
    if (Test-Path -LiteralPath $shortcut) {
      Write-Log -Tag "wezterm" -Message "Removing Start Menu shortcut $shortcut"
      Remove-Item -LiteralPath $shortcut -Force
      $removed++
    }
  }

  $dataDirs = @(Join-Path $HomeDir ".local" "share" "wezterm")
  if ($env:XDG_DATA_HOME) { $dataDirs += Join-Path $env:XDG_DATA_HOME "wezterm" }
  foreach ($dir in ($dataDirs | Select-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $dir)) { continue }
    Write-Log -Tag "wezterm" -Message "Removing WezTerm data folder $dir (logs, mux sockets)"
    try {
      Remove-Item -LiteralPath $dir -Recurse -Force
      $removed++
    } catch {
      Write-Log -Tag "wezterm" -Level "WARN" -Message "Could not fully remove $dir (close every WezTerm window, then re-run): $($_.Exception.Message)"
    }
  }

  foreach ($relative in @((Join-Path ".config" "wezterm"), ".wezterm.lua")) {
    $config = Join-Path $HomeDir $relative
    if (-not (Test-Path -LiteralPath $config)) { continue }
    $backupPath = Join-Path $BackupDir $timestamp $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Write-Log -Tag "wezterm" -Message "Moving config $config -> $backupPath"
    Move-Item -LiteralPath $config -Destination $backupPath -Force
    $removed++
  }

  if ($removed -eq 0) {
    Write-Log -Tag "wezterm" -Message "Nothing of WezTerm found in your user folders - nothing to remove"
  }

  $other = Resolve-CommandOnNewShell "wezterm"
  if ($other) {
    Write-Log -Tag "wezterm" -Level "WARN" -Message "A new shell still finds WezTerm at $other - not installed by this repo (winget, scoop or a machine-wide install). Remove it with its own uninstaller (winget uninstall wez.wezterm, scoop uninstall wezterm, Settings > Apps) or ask IT if it needs admin."
  }
}

if (Test-CorporateRestricted) {
  Write-Log -Tag "wezterm" -Level "WARN" -Message "CORPORATE__RESTRICTED=true in application.properties: WezTerm is NOT installed on this machine, and anything of it found in your user folders is removed (config moved to $($paths.BackupDir))"
  Remove-WeztermEverywhere -InstallDirs @($destDir, (Join-Path (Get-HomeDir) ".local" "opt" "wezterm")) -DownloadsDir $paths.DownloadsDir -BackupDir $paths.BackupDir -HomeDir (Get-HomeDir)
  return
}

# Before INSTALL_DIR existed (application.properties), WezTerm was installed
# to ~/.local/opt/wezterm. With INSTALL_DIR pointing elsewhere, that old
# copy stays on PATH, ahead of the new one, so `wezterm` kept running a
# stable build from 2024 instead of nightly. Remove the old folder and
# every PATH spelling of it. If WezTerm is running from there, the delete
# fails on locked files: warn and retry on the next run.
$legacyDir = Join-Path (Get-HomeDir) ".local" "opt" "wezterm"
if ((Get-NormalizedPathEntry $legacyDir) -ne (Get-NormalizedPathEntry $destDir)) {
  Remove-UserPath $legacyDir
  if (Test-Path -LiteralPath $legacyDir) {
    Write-Log -Tag "wezterm" -Level "WARN" -Message "Removing old install $legacyDir (now installed to $destDir)"
    try {
      Remove-Item -LiteralPath $legacyDir -Recurse -Force
    } catch {
      Write-Log -Tag "wezterm" -Level "WARN" -Message "Could not fully remove $legacyDir (close any WezTerm started from it, then re-run): $($_.Exception.Message)"
    }
  }
}

if ($IsWindows) {
  # The Windows zip ships two relevant executables: wezterm.exe (console-
  # subsystem CLI wrapper - `wezterm cli ...`, `wezterm start`, etc.) and
  # wezterm-gui.exe (GUI-subsystem binary - the actual terminal window).
  # Launching wezterm.exe directly to open the terminal flashes/leaves a
  # console window behind it; wezterm-gui.exe is the one meant to be
  # launched directly (shortcut, taskbar, double-click). Both are kept on
  # PATH; only wezterm-gui.exe is used as the shortcut target below.
  $exe = Join-Path $destDir "wezterm.exe"
  $guiExe = Join-Path $destDir "wezterm-gui.exe"
  Write-Log -Tag "wezterm" -Message "Installing nightly build to $destDir"
  $url = Get-LatestGithubAsset -Repo "wezterm/wezterm" -Tag "nightly" -Pattern '^WezTerm-windows-nightly\.zip$'
  Install-PortableZip -Url $url -DestDir $destDir -DownloadsDir $paths.DownloadsDir -Force

  # The zip nests everything under a subfolder whose name embeds a
  # build-specific date+hash - a DIFFERENT name on every nightly build, so
  # a fresh nested folder appears on every single re-run (-Force above
  # means every run re-extracts). This must flatten EVERY run, not just
  # when wezterm.exe is missing at the top level - gating it behind
  # "already flattened once" (an earlier version of this script did that)
  # left every later nightly build sitting ignored in its own nested
  # folder forever, while the top-level wezterm.exe/wezterm-gui.exe
  # silently stayed on whatever build got flattened the very first time -
  # quietly defeating "-Force always re-installs to stay current".
  #
  # Moved item-by-item (not the whole folder tree in one Move-Item) and
  # removing any same-named destination first: WezTerm's zip includes its
  # own subfolders (e.g. "mesa"), and Move-Item refuses to move a
  # directory onto an already-existing same-named directory - which every
  # subfolder is, from the previous run's flatten - so a straight
  # "Move-Item -Force" would throw on the second run onward.
  $nightlyVersion = $null
  Get-ChildItem -Path $destDir -Directory | Where-Object { Test-Path (Join-Path $_.FullName "wezterm.exe") } | ForEach-Object {
    $inner = $_
    # The folder name carries the build's version, e.g.
    # "WezTerm-windows-20261121-002403-ee6f3044" -> "20261121-002403-ee6f3044".
    if ($inner.Name -match "(\d{8}-\d{6}-[0-9a-f]+)") { $nightlyVersion = $Matches[1] }
    Write-Log -Tag "wezterm" -Message "Flattening nested folder $($inner.FullName) into $destDir"
    foreach ($item in Get-ChildItem -Path $inner.FullName) {
      $target = Join-Path $destDir $item.Name
      if (Test-Path $target) { Remove-Item -Path $target -Recurse -Force }
      Move-Item -Path $item.FullName -Destination $destDir -Force
    }
    Remove-Item $inner.FullName -Recurse -Force
  }
  if (-not (Test-Path $exe)) { throw "wezterm.exe not found in $destDir after extracting/flattening WezTerm nightly zip" }
  if (-not (Test-Path $guiExe)) {
    throw "wezterm-gui.exe not found after extracting WezTerm nightly zip (searched $destDir) - this is the executable the Start Menu shortcut below points at"
  }

  Add-UserPath $destDir
  if (-not $nightlyVersion) {
    throw "Could not read the nightly version from the folder inside WezTerm-windows-nightly.zip - expected a name like WezTerm-windows-<yyyyMMdd-HHmmss-hash>"
  }
  Assert-WeztermNightly -Exe $exe -ExpectedVersion $nightlyVersion

  # A portable .exe isn't indexed by Windows Search on its own - only
  # things with a shortcut (.lnk) somewhere Windows looks, like the
  # per-user Start Menu Programs folder, are. Creating one there (no admin
  # needed, it's a per-user folder) is what actually makes "wezterm" show
  # up when you search the Start menu.
  $startMenuPrograms = Join-Path $env:APPDATA "Microsoft" "Windows" "Start Menu" "Programs"
  $shortcutPath = Join-Path $startMenuPrograms "WezTerm.lnk"
  Write-Log -Tag "wezterm" -Message "Creating Start Menu shortcut: $shortcutPath"
  $wshShell = New-Object -ComObject WScript.Shell
  $shortcut = $wshShell.CreateShortcut($shortcutPath)
  $shortcut.TargetPath = $guiExe
  $shortcut.WorkingDirectory = $destDir
  $shortcut.Description = "WezTerm - GPU-accelerated cross-platform terminal emulator"
  $shortcut.IconLocation = $guiExe
  $shortcut.Save()

  # Pinning to the TASKBAR, unlike Start Menu search, can't be automated on
  # modern Windows - Microsoft removed the scriptable "Pin to taskbar"
  # shell verb starting with Windows 10 2004 specifically so installers
  # can't silently modify the taskbar, and there's no supported replacement
  # for a plain portable .exe like this one (the newer pin API only exists
  # for a packaged app to pin itself). So: one manual click, once, ever -
  # not something any script can do for you on current Windows.
  Write-Log -Tag "wezterm" -Message "Shortcut created - WezTerm now shows up in Windows Search."
  Write-Log -Tag "wezterm" -Message "To pin it to the taskbar: search 'WezTerm' in the Start menu, right-click the result, choose 'Pin to taskbar'. This one step can't be scripted - Windows blocks taskbar changes from anything but the user."
}
if ($IsLinux) {
  New-Item -ItemType Directory -Force -Path $destDir | Out-Null
  $appImage = Join-Path $destDir "wezterm.AppImage"
  $wezSymlink = Join-Path $destDir "wezterm"
  Write-Log -Tag "wezterm" -Message "Installing nightly AppImage to $destDir"
  # Pinned to the Ubuntu 20.04 build for broad compatibility: an AppImage
  # linked against an older glibc generally still runs fine on newer
  # distros (glibc is backward-compatible), which isn't true the other way
  # around. Bump this if it ever stops working on whatever you're running.
  $url = Get-LatestGithubAsset -Repo "wezterm/wezterm" -Tag "nightly" -Pattern '^WezTerm-nightly-Ubuntu20\.04\.AppImage$'
  Write-Log -Tag "wezterm" -Message "Downloading to $appImage (timeout 300s, always re-fetched)"
  try {
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -Uri $url -OutFile $appImage
  } catch {
    throw "Timed out or failed downloading $url (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  # && (PS7 pipeline chain operator): only symlink if chmod actually
  # succeeded, instead of silently proceeding on a failed chmod like a
  # plain sequence of two statements would.
  chmod +x $appImage && ln -sf $appImage $wezSymlink
  if (-not (Test-Path $wezSymlink)) {
    throw "chmod +x / ln -sf on $appImage did not produce $wezSymlink - see the raw chmod/ln output above"
  }
  Add-UserPath $destDir

  # The AppImage file name carries no version, so the expected version is
  # whatever the just-downloaded AppImage itself reports. On Linux that only
  # proves the AppImage runs; the meaningful half of the check is that no
  # other wezterm shadows it on PATH.
  $appImageVersion = (& $wezSymlink --version 2>$null | Select-Object -First 1) -replace "^wezterm\s+", ""
  if (-not $appImageVersion) {
    throw "$appImage did not report a version - it can't run here (missing FUSE? glibc too old? truncated download?)"
  }
  Assert-WeztermNightly -Exe $wezSymlink -ExpectedVersion $appImageVersion
}

# wezterm.lua `require`s platform.lua/windows.lua/linux.lua relative to
# its own directory, so all four have to land together in
# ~/.config/wezterm/ - deployed as four separate Sync-DotLink calls rather
# than one directory link (matching how every other multi-file tool config
# in this repo - e.g. yazi's three .toml files - is deployed one file at a
# time), so each file gets its own up-to-date check/backup independently.
Sync-DotLink -Source (Join-Path $PSScriptRoot "wezterm.lua") -Target "~/.config/wezterm/wezterm.lua" -BackupDir $paths.BackupDir
Sync-DotLink -Source (Join-Path $PSScriptRoot "platform.lua") -Target "~/.config/wezterm/platform.lua" -BackupDir $paths.BackupDir
Sync-DotLink -Source (Join-Path $PSScriptRoot "windows.lua") -Target "~/.config/wezterm/windows.lua" -BackupDir $paths.BackupDir
Sync-DotLink -Source (Join-Path $PSScriptRoot "linux.lua") -Target "~/.config/wezterm/linux.lua" -BackupDir $paths.BackupDir
