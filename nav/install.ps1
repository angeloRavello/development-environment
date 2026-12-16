#Requires -Version 7.0
# Installs the folder navigator `t` and its cmd/pwsh helpers (nav/README.md).
# Windows only: the helpers are cmd batch files and the shell integration
# targets Windows Terminal. fzf and zoxide come from their own stages
# (mise), which main.ps1 runs before this one.
#   - every nav/*.cmd -> ~/.local/bin (added to the user PATH), so `t`,
#     `z`, `zi`, `pw5`, `pw7` and cmd-init.cmd resolve in cmd and pwsh;
#   - nav.ps1 -> ~/.config/nav/nav.ps1, dot-sourced from the pwsh profile
#     (managed block, profile backed up first when it changes).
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
