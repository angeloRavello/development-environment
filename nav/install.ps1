#Requires -Version 7.0
# Installs the folder navigator `t` and its cmd/pwsh helpers (nav/README.md).
# Windows only: the helpers are cmd batch files and the shell integration
# targets Windows Terminal. fzf and zoxide come from their own stages
# (mise), which main.ps1 runs before this one.
#   - every nav/*.cmd -> ~/.local/bin (added to the user PATH), so `t`,
#     `z`, `zi`, `pw5`, `pw7` and cmd-init.cmd resolve in cmd and pwsh;
#   - nav.ps1 -> ~/.config/nav/nav.ps1, dot-sourced from the pwsh profile
#     (managed block, profile backed up first when it changes);
#   - the FOLDER__SHORTCUTS folders (application.properties, same key as
#     yazi's g 1..g 9) -> ~/.config/nav/shortcuts.txt, listed by `t`.
# No registry AutoRun: cmd loads cmd-init.cmd only through the Windows
# Terminal "cmd" profile (`cmd /k`), written by windows-terminal/install.ps1.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

if (-not $IsWindows) {
  Write-Log -Tag "nav" -Message "Windows only (cmd + Windows Terminal); nothing to do on this OS"
  return
}

$paths = Get-BootstrapPaths
$binDir = Join-Path (Get-HomeDir) ".local" "bin"
New-Item -ItemType Directory -Force -Path $binDir | Out-Null

foreach ($script in Get-ChildItem -LiteralPath $PSScriptRoot -Filter "*.cmd" -File) {
  Sync-DotLink -Source $script.FullName -Target "~/.local/bin/$($script.Name)" -BackupDir $paths.BackupDir
}
Add-UserPath -Dir $binDir

$stateDir = Join-Path (Get-HomeDir) ".local" "state" "nav"
New-Item -ItemType Directory -Force -Path $stateDir | Out-Null

Sync-DotLink -Source (Join-Path $PSScriptRoot "nav.ps1") -Target "~/.config/nav/nav.ps1" -BackupDir $paths.BackupDir

# One folder per line, UTF-8 without BOM (nav-list.cmd reads it with
# `for /f`). A folder that does not exist is kept: `t` checks on every
# listing, so e.g. an external drive shows up once it is plugged in.
$shortcuts = @(foreach ($raw in @(ConvertTo-LocalPathList -Value ([string](Get-AppConfig)["FOLDER__SHORTCUTS"]))) {
  $shapeError = Get-ShortcutPathShapeError -Path $raw
  if ($shapeError) { Write-Log -Tag "nav" -Level "WARN" -Message "FOLDER__SHORTCUTS: skipping $shapeError"; continue }
  $full = if ($raw.StartsWith('~')) { (Get-HomeDir) + $raw.Substring(1) } else { $raw }
  $full = $full.Replace('/', '\').TrimEnd('\')
  if ($full -match '^[A-Za-z]:$') { $full += '\' }
  Write-Log -Tag "nav" -Message "Shortcut: $full"
  $full
})
$generatedShortcuts = Join-Path ([System.IO.Path]::GetTempPath()) "nav-shortcuts-generated.txt"
[System.IO.File]::WriteAllLines($generatedShortcuts, [string[]]$shortcuts, [System.Text.UTF8Encoding]::new($false))
Sync-DotLink -Source $generatedShortcuts -Target "~/.config/nav/shortcuts.txt" -BackupDir $paths.BackupDir

# CurrentUserAllHosts, like yazi's `y`: also loaded by VS Code/IntelliJ
# terminals. The block only dot-sources the deployed file, so changes to
# nav.ps1 never touch the profile again.
$beginMarker = "# >>> nav (managed by development-environment/nav) >>>"
$endMarker = "# <<< nav (managed by development-environment/nav) <<<"
$block = @(
  '$navProfile = Join-Path $HOME ".config" "nav" "nav.ps1"'
  'if (Test-Path -LiteralPath $navProfile) { . $navProfile }'
)
Set-ManagedBlock -ProfilePath $PROFILE.CurrentUserAllHosts -BeginMarker $beginMarker -EndMarker $endMarker -Content $block -BackupDir $paths.BackupDir -Tag "nav"

foreach ($tool in @("fzf", "zoxide")) {
  if (-not (Get-Command $tool -CommandType Application -ErrorAction Ignore)) {
    Write-Log -Tag "nav" -Level "WARN" -Message "$tool not found on PATH: t/z/zi need it - run: pwsh ./main.ps1 -Tool $tool"
  }
}
Write-Log -Tag "nav" -Message "Done. Open a NEW terminal: t, z, zi, pw5, pw7 (cmd tab: also ll, .., e)"
