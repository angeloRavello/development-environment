#Requires -Version 7.0
# Installs yazi (via mise), deploys its config files, and installs the
# official "y" shell wrapper function -
# https://yazi-rs.github.io/docs/quick-start#shell-wrapper - so that
# running `y` (instead of `yazi`) launches the file manager and, when you
# quit it, actually changes your shell's current directory to wherever you
# navigated to inside yazi. Without this, yazi only ever affects its own
# process - quitting always drops you back exactly where you started, no
# matter how far you browsed. Runs under pwsh7 on both Windows and Linux.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "yazi") -Label "mise use --global yazi"

# yazi's built-in zoxide plugin ("Z" / "g z": jump to a recently visited
# directory) needs zoxide and fzf on PATH. Both are installed by their own
# stages (zoxide/install.ps1, fzf/install.ps1), which main.ps1 runs
# before this one.

$paths = Get-BootstrapPaths

# On Windows yazi does NOT read ~/.config/yazi: with YAZI_CONFIG_HOME unset
# it reads %APPDATA%\yazi\config (confirmed with `yazi --debug`, "Config"
# section). Pointing YAZI_CONFIG_HOME at ~/.config/yazi keeps a single
# config path on both OSes, per this repo's "~/.config/<tool>" convention.
# Linux already defaults to ~/.config/yazi, so nothing to set there.
if ($IsWindows) {
  Set-UserEnvVar -Name "YAZI_CONFIG_HOME" -Value (Join-Path $env:USERPROFILE ".config" "yazi")

  # Any config left in the old Windows location is now dead (yazi no longer
  # reads it) - move it into BackupDir rather than leaving two configs, same
  # as tmux/install.ps1 does with a legacy ~/.tmux.conf. Only "config" moves;
  # yazi's "state" folder next to it is untouched.
  $legacyConfig = Join-Path $env:APPDATA "yazi" "config"
  if (Test-Path -LiteralPath $legacyConfig) {
    $backupPath = Join-Path $paths.BackupDir (Get-Date -Format "yyyyMMdd-HHmmss") "AppData-yazi-config"
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Write-Log -Tag "yazi" -Message "Moving legacy $legacyConfig -> $backupPath (yazi now reads YAZI_CONFIG_HOME)"
    Move-Item -LiteralPath $legacyConfig -Destination $backupPath -Force
  }
}

Sync-DotLink -Source (Join-Path $PSScriptRoot "yazi.toml") -Target "~/.config/yazi/yazi.toml" -BackupDir $paths.BackupDir
Sync-DotLink -Source (Join-Path $PSScriptRoot "theme.toml") -Target "~/.config/yazi/theme.toml" -BackupDir $paths.BackupDir
Sync-DotLink -Source (Join-Path $PSScriptRoot "init.lua") -Target "~/.config/yazi/init.lua" -BackupDir $paths.BackupDir

# keymap.toml: generated from the tracked file plus two kinds of dynamic
# "g" jumps, both appended as [[mgr.prepend_keymap]] blocks (the tracked file
# is the starting point on EVERY run, so re-running never duplicates entries):
#   - Windows: a "g" + <DRIVE LETTER> jump for every
# FIXED drive actually present on THIS machine (e.g. "g C" -> cd C:\) -
# generated here at install time, not hardcoded in the tracked file,
# since a different machine running this same repo could have completely
# different drive letters. yazi's config is plain TOML with no scripting
# (unlike wezterm.lua/java.lua, both Lua), so there's no way for yazi
# itself to detect drives at its own runtime - this has to happen here.
#
# Uppercase second key (g + Shift+C, not g + c) deliberately: checked
# yazi's real default keymap
# (github.com/sxyazi/yazi/blob/main/yazi-config/preset/keymap-default.toml)
# before picking this - lowercase "g c" is already bound to cd ~/.config
# and "g d" to cd ~/Downloads, so lowercase drive letters would have
# silently overridden those.
#   - Both OSes: "g 1" .. "g 9" for the folders listed in YAZI__SHORTCUTS
#     (application.properties; optional, ";"-separated, absolute or "~"
#     paths). Digits don't collide with any default "g" binding (checked
#     against keymap-default.toml of yazi 26.5.6: g g/h/c/d/<Space>/f only).
#     Missing folders are skipped with a WARN and numbering stays contiguous
#     among the usable ones; see Get-YaziShortcutBlocks in lib/common.ps1.
$keymapSource = Join-Path $PSScriptRoot "keymap.toml"
$extraBlocks = @()
if ($IsWindows) {
  $extraBlocks += @([System.IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq "Fixed" -and $_.IsReady } | ForEach-Object {
    $letter = $_.Name.Substring(0, 1).ToUpper()
    Write-Log -Tag "yazi" -Message "Drive shortcut: g $letter -> $($_.Name)"
    @"
[[mgr.prepend_keymap]]
on = [ "g", "$letter" ]
run = "cd ${letter}:\\"
desc = "Go to ${letter}:\\"
"@
  })
}
$extraBlocks += @(Get-YaziShortcutBlocks -Value ([string](Get-AppConfig)["YAZI__SHORTCUTS"]))
if ($extraBlocks.Count -gt 0) {
  $generatedKeymap = Join-Path ([System.IO.Path]::GetTempPath()) "yazi-keymap-generated.toml"
  $combined = (Get-Content -Path $keymapSource -Raw).TrimEnd() + "`n`n" + ($extraBlocks -join "`n`n") + "`n"
  Set-Content -Path $generatedKeymap -Value $combined -Encoding utf8 -NoNewline
  $keymapSource = $generatedKeymap
}
Sync-DotLink -Source $keymapSource -Target "~/.config/yazi/keymap.toml" -BackupDir $paths.BackupDir

# Idempotently writes $Content between two marker comment lines in
# $ProfilePath: if the markers are already there (from a previous run),
# everything between them is replaced in place - so re-running this after
# the wrapper's definition changes updates it instead of piling up
# duplicate function definitions. If the markers aren't there yet, the
# whole block is appended.
function Set-ManagedBlock {
  param(
    [Parameter(Mandatory)][string]$ProfilePath,
    [Parameter(Mandatory)][string]$BeginMarker,
    [Parameter(Mandatory)][string]$EndMarker,
    [Parameter(Mandatory)][string[]]$Content
  )

  $parent = Split-Path -Parent $ProfilePath
  if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
  if (-not (Test-Path $ProfilePath)) { New-Item -ItemType File -Path $ProfilePath -Force | Out-Null }

  # @() is load-bearing: Get-Content of an empty file (a brand new profile,
  # created just above) returns $null, and [array]::IndexOf($null, ...)
  # throws - which failed the whole yazi stage on fresh machines, so `y`
  # was never installed there.
  $existing = @(Get-Content -Path $ProfilePath)
  $beginIdx = [array]::IndexOf($existing, $BeginMarker)
  $endIdx = [array]::IndexOf($existing, $EndMarker)
  $block = @($BeginMarker) + $Content + @($EndMarker)

  if ($beginIdx -ge 0 -and $endIdx -gt $beginIdx) {
    Write-Log -Tag "yazi" -Message "Updating existing managed block in $ProfilePath"
    $before = $beginIdx -gt 0 ? $existing[0..($beginIdx - 1)] : @()
    $after = $endIdx -lt $existing.Count - 1 ? $existing[($endIdx + 1)..($existing.Count - 1)] : @()
    @($before + $block + $after) | Set-Content -Path $ProfilePath
  } else {
    Write-Log -Tag "yazi" -Message "Appending managed block to $ProfilePath"
    Add-Content -Path $ProfilePath -Value ""
    Add-Content -Path $ProfilePath -Value $block
  }
}

$beginMarker = "# >>> yazi shell wrapper (managed by development-environment/yazi) >>>"
$endMarker   = "# <<< yazi shell wrapper (managed by development-environment/yazi) <<<"

if ($IsWindows) {
  # pwsh7's CurrentUserAllHosts profile (Documents\PowerShell\profile.ps1):
  # loaded by every pwsh host - console (WezTerm, Windows Terminal) and the
  # VS Code / IntelliJ terminals alike - unlike $PROFILE (CurrentUserCurrentHost,
  # console host only). Windows PowerShell 5.1 uses a different folder and
  # is deliberately not touched: everything past prereq.ps1 assumes pwsh7.
  $allHostsProfile = $PROFILE.CurrentUserAllHosts
  Write-Log -Tag "yazi" -Message "Installing 'y' wrapper into pwsh profile: $allHostsProfile"
  $pwshWrapper = @(
    'function y {',
    '  $tmp = [System.IO.Path]::GetTempFileName()',
    '  yazi $args --cwd-file="$tmp"',
    '  $cwd = Get-Content -Path $tmp -Encoding UTF8',
    '  if (-not [String]::IsNullOrEmpty($cwd) -and $cwd -ne $PWD.Path) {',
    '    Set-Location -LiteralPath $cwd',
    '  }',
    '  Remove-Item -Path $tmp -Force',
    '}'
  )
  Set-ManagedBlock -ProfilePath $allHostsProfile -BeginMarker $beginMarker -EndMarker $endMarker -Content $pwshWrapper

  # Migration: earlier versions wrote the block into the console-only
  # $PROFILE. Remove it there so `y` isn't defined twice.
  $oldProfile = $PROFILE.CurrentUserCurrentHost
  if ((Test-Path -LiteralPath $oldProfile) -and ($oldProfile -ne $allHostsProfile)) {
    $old = @(Get-Content -Path $oldProfile)
    $b = [array]::IndexOf($old, $beginMarker)
    $e = [array]::IndexOf($old, $endMarker)
    if ($b -ge 0 -and $e -gt $b) {
      $kept = @()
      if ($b -gt 0) { $kept += $old[0..($b - 1)] }
      if ($e -lt $old.Count - 1) { $kept += $old[($e + 1)..($old.Count - 1)] }
      Set-Content -Path $oldProfile -Value $kept
      Write-Log -Tag "yazi" -Message "Moved the 'y' wrapper out of $oldProfile (now in $allHostsProfile)"
    }
  }
}
if ($IsLinux) {
  $bashrc = Join-Path $HOME ".bashrc"
  Write-Log -Tag "yazi" -Message "Installing 'y' wrapper into $bashrc"
  $bashWrapper = @(
    'function y() {',
    '  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"',
    '  yazi "$@" --cwd-file="$tmp"',
    '  if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then',
    '    cd -- "$cwd" || exit',
    '  fi',
    '  rm -f -- "$tmp"',
    '}'
  )
  Set-ManagedBlock -ProfilePath $bashrc -BeginMarker $beginMarker -EndMarker $endMarker -Content $bashWrapper
}

Write-Log -Tag "yazi" -Message "Done. Open a NEW terminal (or reload your profile) for the 'y' command to be available."
