#Requires -Version 7.0
# Applies the per-user (HKCU, no admin) tweaks from windows/README.md.
# Optional bootstrap stages: main.ps1 "Other installs" runs it as
# windows-optimize (every tweak) and edge-tabs (-Tweak EdgeTabsAltTab); it
# also runs standalone. Every value it changes is backed up
# first to <BackupDir>/<timestamp>/windows-optimize.json, and -Restore puts
# those exact values back. Nothing here needs admin: only HKCU is touched.
#
#   pwsh windows/optimize.ps1 -WhatIf                     # preview only
#   pwsh windows/optimize.ps1                             # apply
#   pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam
#   pwsh windows/optimize.ps1 -ListStartup                # show startup entries
#   pwsh windows/optimize.ps1 -Restore <backup .json>
#   pwsh windows/optimize.ps1 -Tweak EdgeTabsAltTab,FileExtensions  # only these (Key column)
[CmdletBinding(SupportsShouldProcess)]
param(
  [string[]]$Tweak = @(),
  [string[]]$DisableStartup = @(),
  [switch]$ListStartup,
  [string]$Restore
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

# No-op elsewhere, like the other Windows-only stages (main.ps1 may run it
# on Linux through -All/-Tool).
if (-not $IsWindows) {
  Write-Log -Tag "windows" -Message "Not Windows - nothing to optimize"
  return
}

$tag = "windows"
$cv = "HKCU:\Software\Microsoft\Windows\CurrentVersion"
$startupApprovedKey = Join-Path $cv "Explorer" "StartupApproved" "Run"
$runKey = Join-Path $cv "Run"

# Each tweak is the registry form of a Settings toggle (checked present and
# writable without elevation on Windows 11 build 26300). Value = the
# "optimized" state. Widgets (TaskbarDa) is deliberately absent: Windows
# blocks non-elevated writes to it ("unauthorized operation"), so it is
# left to the Settings toggle.
$tweaks = @(
  @{ Key = "AdvertisingId"; Path = (Join-Path $cv "AdvertisingInfo"); Name = "Enabled"; Value = 0; Why = "Advertising ID off" }
  @{ Key = "TailoredExperiences"; Path = (Join-Path $cv "Privacy"); Name = "TailoredExperiencesWithDiagnosticDataEnabled"; Value = 0; Why = "Tailored experiences off" }
  @{ Key = "Transparency"; Path = (Join-Path $cv "Themes" "Personalize"); Name = "EnableTransparency"; Value = 0; Why = "Transparency effects off" }
  @{ Key = "RecentFiles"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_TrackDocs"; Value = 0; Why = "No recent files in Start/Explorer" }
  @{ Key = "StartRecommendations"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_IrisRecommendations"; Value = 0; Why = "No tips/recommendations in Start" }
  @{ Key = "AccountNotifications"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_AccountNotifications"; Value = 0; Why = "No account notifications in Start" }
  @{ Key = "FileExtensions"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "HideFileExt"; Value = 0; Why = "Show file extensions" }
  @{ Key = "HiddenFiles"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Hidden"; Value = 1; Why = "Show hidden files" }
  # Settings > System > Multitasking > "Show tabs from apps when snapping or
  # pressing Alt+Tab": 0 = 20 recent tabs, 1 = 5, 2 = 3, 3 = open windows
  # only. Stops Edge tabs showing up as separate windows in Alt+Tab/Snap.
  @{ Key = "EdgeTabsAltTab"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "MultiTaskingAltTabFilter"; Value = 3; Why = "Alt+Tab shows windows only, no Edge tabs" }
  # Remote Desktop / Cloud PC: every animated frame is sent over the
  # connection. Window dragging (DragFullWindows) is deliberately left on:
  # without it you cannot see the window move.
  @{ Key = "MinimizeAnimation"; Path = "HKCU:\Control Panel\Desktop\WindowMetrics"; Name = "MinAnimate"; Value = "0"; Type = "String"; Why = "No minimize/maximize animation" }
  @{ Key = "TaskbarAnimations"; Path = (Join-Path $cv "Explorer" "Advanced"); Name = "TaskbarAnimations"; Value = 0; Why = "No taskbar animations" }
  @{ Key = "TipsNotifications"; Path = (Join-Path $cv "ContentDeliveryManager"); Name = "SubscribedContent-338389Enabled"; Value = 0; Why = "Tips and suggestions notifications off" }
  @{ Key = "StartSuggestions"; Path = (Join-Path $cv "ContentDeliveryManager"); Name = "SystemPaneSuggestionsEnabled"; Value = 0; Why = "Suggestions in Start off" }
)

function Get-RegValue {
  param([string]$Path, [string]$Name)
  $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
  if ($null -eq $item) { return $null }
  return $item.$Name
}

# Type: DWord (default) or String (REG_SZ, e.g. WindowMetrics\MinAnimate).
function Set-RegValue {
  param([string]$Path, [string]$Name, $Value, [string]$Type = "DWord")
  if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
  $typed = $Type -eq "String" ? [string]$Value : [int]$Value
  Set-ItemProperty -LiteralPath $Path -Name $Name -Type $Type -Value $typed
}

# StartupApproved\Run is what Settings > Apps > Startup and Task Manager
# toggle: 12 bytes, first byte 0x02 = enabled, 0x03 = disabled (rest is a
# FILETIME of when it was disabled). The Run entry itself is left intact,
# so re-enabling from Settings works as usual.
function Get-StartupEntries {
  $run = Get-ItemProperty -LiteralPath $runKey -ErrorAction SilentlyContinue
  $approved = Get-ItemProperty -LiteralPath $startupApprovedKey -ErrorAction SilentlyContinue
  if ($null -eq $run) { return @() }
  # Skip only the provider properties: a real entry may start with "PS".
  $providerProps = "PSPath", "PSParentPath", "PSChildName", "PSDrive", "PSProvider"
  foreach ($p in $run.PSObject.Properties | Where-Object { $providerProps -notcontains $_.Name }) {
    $state = "enabled"
    if ($approved -and $approved.PSObject.Properties[$p.Name]) {
      $bytes = [byte[]]$approved.($p.Name)
      if ($bytes.Length -gt 0 -and ($bytes[0] % 2) -eq 1) { $state = "disabled" }
    }
    [pscustomobject]@{ Name = $p.Name; State = $state; Command = $p.Value }
  }
}

if ($ListStartup) {
  Get-StartupEntries | Format-Table -AutoSize
  return
}

if ($Restore) {
  if (-not (Test-Path -LiteralPath $Restore)) { throw "Backup file not found: $Restore" }
  $saved = Get-Content -LiteralPath $Restore -Raw | ConvertFrom-Json
  foreach ($entry in $saved.Registry) {
    $label = "$($entry.Path)\$($entry.Name)"
    if ($null -eq $entry.Value) {
      if ($PSCmdlet.ShouldProcess($label, "Remove (was absent)")) {
        Remove-ItemProperty -LiteralPath $entry.Path -Name $entry.Name -ErrorAction SilentlyContinue
        Write-Log -Tag $tag -Message "Restored $label (removed)"
      }
    } elseif ($PSCmdlet.ShouldProcess($label, "Set $($entry.Value)")) {
      # Backups from before the Type field only hold DWORDs.
      $type = $entry.PSObject.Properties["Type"] ? $entry.Type : "DWord"
      Set-RegValue -Path $entry.Path -Name $entry.Name -Value $entry.Value -Type $type
      Write-Log -Tag $tag -Message "Restored $label = $($entry.Value)"
    }
  }
  foreach ($entry in $saved.Startup) {
    if ($PSCmdlet.ShouldProcess("startup $($entry.Name)", "Restore")) {
      if ($null -eq $entry.Bytes) {
        Remove-ItemProperty -LiteralPath $startupApprovedKey -Name $entry.Name -ErrorAction SilentlyContinue
      } else {
        Set-ItemProperty -LiteralPath $startupApprovedKey -Name $entry.Name -Type Binary -Value ([byte[]]$entry.Bytes)
      }
      Write-Log -Tag $tag -Message "Restored startup entry $($entry.Name)"
    }
  }
  Write-Log -Tag $tag -Message "Restore done - sign out/in (or restart explorer) to see every change"
  return
}

# -Tweak: apply only the named tweaks (Key, case-insensitive). `pwsh -File`
# passes "A,B" as one string, so split it. An unknown key fails before
# anything is changed.
$tweakNames = @($Tweak | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($tweakNames.Count -gt 0) {
  $unknown = @($tweakNames | Where-Object { $_ -notin $tweaks.Key })
  if ($unknown.Count -gt 0) { throw "Unknown tweak(s): $($unknown -join ', '). Valid: $($tweaks.Key -join ', ')" }
  $tweaks = @($tweaks | Where-Object { $_.Key -in $tweakNames })
}

$backup = [ordered]@{ Registry = @(); Startup = @() }
$changed = 0

foreach ($t in $tweaks) {
  $current = Get-RegValue -Path $t.Path -Name $t.Name
  $label = "$($t.Path)\$($t.Name)"
  $type = $t.Type ? $t.Type : "DWord"
  if ($null -ne $current -and "$current" -eq "$($t.Value)") {
    Write-Log -Tag $tag -Message "OK   $($t.Why)"
    continue
  }
  if ($PSCmdlet.ShouldProcess($label, "Set $($t.Value) ($($t.Why))")) {
    try {
      Set-RegValue -Path $t.Path -Name $t.Name -Value $t.Value -Type $type
      $backup.Registry += [ordered]@{ Path = $t.Path; Name = $t.Name; Value = $current; Type = $type }
      $changed++
      Write-Log -Tag $tag -Message "SET  $($t.Why) (${label}: $current -> $($t.Value))"
    } catch {
      Write-Log -Tag $tag -Level "WARN" -Message "Could not set $label ($($t.Why)): $($_.Exception.Message)"
    }
  }
}

$entries = @(Get-StartupEntries)
# `pwsh -File` passes "A,B" as one string, so split it here.
$startupNames = @($DisableStartup | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
foreach ($name in $startupNames) {
  $entry = $entries | Where-Object Name -eq $name
  if (-not $entry) {
    Write-Log -Tag $tag -Level "WARN" -Message "No startup entry named '$name' - see -ListStartup"
    continue
  }
  if ($entry.State -eq "disabled") {
    Write-Log -Tag $tag -Message "OK   startup '$name' already disabled"
    continue
  }
  if ($PSCmdlet.ShouldProcess("startup $name", "Disable")) {
    $previous = (Get-ItemProperty -LiteralPath $startupApprovedKey -Name $name -ErrorAction SilentlyContinue).$name
    if (-not (Test-Path -LiteralPath $startupApprovedKey)) { New-Item -Path $startupApprovedKey -Force | Out-Null }
    $bytes = [byte[]]::new(12)
    $bytes[0] = 3
    [BitConverter]::GetBytes([DateTime]::UtcNow.ToFileTimeUtc()).CopyTo($bytes, 4)
    Set-ItemProperty -LiteralPath $startupApprovedKey -Name $name -Type Binary -Value $bytes
    $backup.Startup += [ordered]@{ Name = $name; Bytes = $previous }
    $changed++
    Write-Log -Tag $tag -Message "SET  startup '$name' disabled"
  }
}

if ($changed -gt 0) {
  $paths = Get-BootstrapPaths
  $dir = Join-Path $paths.BackupDir (Get-Date -Format "yyyyMMdd-HHmmss")
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  $file = Join-Path $dir "windows-optimize.json"
  $backup | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $file -Encoding utf8
  Write-Log -Tag $tag -Message "$changed change(s). Undo with: pwsh windows/optimize.ps1 -Restore `"$file`""
  Write-Log -Tag $tag -Message "Sign out/in (or restart explorer) for Start/Explorer changes to apply"
} elseif ($WhatIfPreference) {
  Write-Log -Tag $tag -Message "WhatIf: nothing was changed"
} else {
  Write-Log -Tag $tag -Message "Nothing to change"
}
