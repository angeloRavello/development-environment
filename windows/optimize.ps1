#Requires -Version 7.0
# Applies the per-user (HKCU, no admin) tweaks from windows/README.md.
# Standalone: not a bootstrap stage. Every value it changes is backed up
# first to <BackupDir>/<timestamp>/windows-optimize.json, and -Restore puts
# those exact values back. Nothing here needs admin: only HKCU is touched.
#
#   pwsh windows/optimize.ps1 -WhatIf                     # preview only
#   pwsh windows/optimize.ps1                             # apply
#   pwsh windows/optimize.ps1 -DisableStartup OneDrive,Steam
#   pwsh windows/optimize.ps1 -ListStartup                # show startup entries
#   pwsh windows/optimize.ps1 -Restore <backup .json>
[CmdletBinding(SupportsShouldProcess)]
param(
  [string[]]$DisableStartup = @(),
  [switch]$ListStartup,
  [string]$Restore
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

if (-not $IsWindows) { throw "windows/optimize.ps1 only runs on Windows" }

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
  @{ Path = (Join-Path $cv "AdvertisingInfo"); Name = "Enabled"; Value = 0; Why = "Advertising ID off" }
  @{ Path = (Join-Path $cv "Privacy"); Name = "TailoredExperiencesWithDiagnosticDataEnabled"; Value = 0; Why = "Tailored experiences off" }
  @{ Path = (Join-Path $cv "Themes" "Personalize"); Name = "EnableTransparency"; Value = 0; Why = "Transparency effects off" }
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_TrackDocs"; Value = 0; Why = "No recent files in Start/Explorer" }
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_IrisRecommendations"; Value = 0; Why = "No tips/recommendations in Start" }
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Start_AccountNotifications"; Value = 0; Why = "No account notifications in Start" }
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "HideFileExt"; Value = 0; Why = "Show file extensions" }
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "Hidden"; Value = 1; Why = "Show hidden files" }
  # Settings > System > Multitasking > "Show tabs from apps when snapping or
  # pressing Alt+Tab": 0 = 20 recent tabs, 1 = 5, 2 = 3, 3 = open windows
  # only. Stops Edge tabs showing up as separate windows in Alt+Tab/Snap.
  @{ Path = (Join-Path $cv "Explorer" "Advanced"); Name = "MultiTaskingAltTabFilter"; Value = 3; Why = "Alt+Tab shows windows only, no Edge tabs" }
  @{ Path = (Join-Path $cv "ContentDeliveryManager"); Name = "SubscribedContent-338389Enabled"; Value = 0; Why = "Tips and suggestions notifications off" }
  @{ Path = (Join-Path $cv "ContentDeliveryManager"); Name = "SystemPaneSuggestionsEnabled"; Value = 0; Why = "Suggestions in Start off" }
)

function Get-RegValue {
  param([string]$Path, [string]$Name)
  $item = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
  if ($null -eq $item) { return $null }
  return $item.$Name
}

function Set-RegDword {
  param([string]$Path, [string]$Name, [int]$Value)
  if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force | Out-Null }
  Set-ItemProperty -LiteralPath $Path -Name $Name -Type DWord -Value $Value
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
      Set-RegDword -Path $entry.Path -Name $entry.Name -Value ([int]$entry.Value)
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

$backup = [ordered]@{ Registry = @(); Startup = @() }
$changed = 0

foreach ($t in $tweaks) {
  $current = Get-RegValue -Path $t.Path -Name $t.Name
  $label = "$($t.Path)\$($t.Name)"
  if ($null -ne $current -and [int]$current -eq $t.Value) {
    Write-Log -Tag $tag -Message "OK   $($t.Why)"
    continue
  }
  if ($PSCmdlet.ShouldProcess($label, "Set $($t.Value) ($($t.Why))")) {
    try {
      Set-RegDword -Path $t.Path -Name $t.Name -Value $t.Value
      $backup.Registry += [ordered]@{ Path = $t.Path; Name = $t.Name; Value = $current }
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
