# nav.ps1 - PowerShell 7 side of the folder navigator (nav/README.md).
# Deployed to ~/.config/nav/nav.ps1 by nav/install.ps1 and dot-sourced from
# your $PROFILE (managed block, also written by nav/install.ps1). Defines:
#   z / zi   zoxide's official init (zoxide init powershell)
#   t        the navigator (runs t.cmd /print, then Set-Location)
#   prompt   wrapped: records every folder change in the recent-folders file
#            shown by `t` (any cd/Set-Location/z/zi/t), and tells Windows
#            Terminal the current folder (OSC 9;9) so a duplicated tab or
#            pane opens in it.
# zoxide's own prompt hook does `zoxide add`; this file only adds the
# recent-folders list on top, so the two never record twice.

# Official init, unchanged (zoxide README, "PowerShell" section). It wraps
# the prompt function and defines the z/zi aliases.
if (Get-Command zoxide -CommandType Application -ErrorAction Ignore) {
  Invoke-Expression (& { (zoxide init powershell | Out-String) })
}

$global:NavRecentFile = if ($env:NAV_RECENT) { $env:NAV_RECENT } else { Join-Path $HOME ".local" "state" "nav" "recent-dirs.txt" }
$global:NavRecentMax = 30

# Puts $Path first in the recent-folders file: newest first, no duplicates
# (case-insensitive, like Windows paths), at most $NavRecentMax entries,
# folders that no longer exist dropped. UTF-8 without BOM (cmd reads the
# same file with `for /f` in code page 65001; a BOM would corrupt line 1),
# written to a temp file and moved over, so a crash never leaves half a file.
function global:Update-NavRecent {
  param([Parameter(Mandatory)][string]$Path)
  try {
    $file = $global:NavRecentFile
    $dir = Split-Path -Parent $file
    if (-not [System.IO.Directory]::Exists($dir)) { [void][System.IO.Directory]::CreateDirectory($dir) }
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $list = [System.Collections.Generic.List[string]]::new()
    [void]$seen.Add($Path)
    $list.Add($Path)
    if ([System.IO.File]::Exists($file)) {
      foreach ($line in [System.IO.File]::ReadAllLines($file, [System.Text.UTF8Encoding]::new($false))) {
        if ($list.Count -ge $global:NavRecentMax) { break }
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if (-not $seen.Add($line)) { continue }
        if (-not [System.IO.Directory]::Exists($line)) { continue }
        $list.Add($line)
      }
    }
    $tmp = "$file.$PID.tmp"
    [System.IO.File]::WriteAllLines($tmp, $list, [System.Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $tmp -Destination $file -Force
  } catch {
    # Never break the prompt over the history file.
    Write-Verbose "Update-NavRecent: $_"
  }
}

# Wrap whatever prompt exists now (zoxide's, or the default). Guarded so
# dot-sourcing this file twice does not wrap twice. The folder a new
# session starts in is not recorded (every new tab would push $HOME first).
if (-not $global:__nav_hooked) {
  $global:__nav_hooked = $true
  $global:__nav_prompt_old = $function:prompt
  $global:__nav_lastdir = $executionContext.SessionState.Path.CurrentFileSystemLocation.ProviderPath

  function global:prompt {
    $exitCode = $global:LASTEXITCODE
    $loc = $executionContext.SessionState.Path.CurrentLocation
    $osc = ""
    if ($loc.Provider.Name -eq "FileSystem") {
      $current = $loc.ProviderPath
      if ($current -ne $global:__nav_lastdir) {
        $global:__nav_lastdir = $current
        Update-NavRecent -Path $current
      }
      # Windows Terminal docs, "Opening a tab or pane in the same directory".
      $osc = "$([char]27)]9;9;`"$current`"$([char]27)\"
    }
    $global:LASTEXITCODE = $exitCode
    $out = if ($null -ne $global:__nav_prompt_old) { & $global:__nav_prompt_old } else { "PS $($loc.Path)> " }
    $global:LASTEXITCODE = $exitCode
    "$osc$($out -join '')"
  }
}

# t: the same navigator cmd uses. t.cmd /print prints the chosen folder
# instead of changing to it; exit code 0 = Esc/Ctrl+Q (go there), anything
# else = Ctrl+C or error (stay). The prompt hook above then records it.
function global:t {
  if (-not (Get-Command t.cmd -CommandType Application -ErrorAction Ignore)) {
    Write-Error "t: t.cmd not found on PATH - run: pwsh ./main.ps1 -Tool nav"
    return
  }
  # Saves t.cmd one extra cmd.exe start to compute the escape character.
  $env:NAV_ESC = [string][char]27
  $oldOut = [Console]::OutputEncoding
  $oldIn = [Console]::InputEncoding
  try {
    # t.cmd switches the console to code page 65001; decode what it prints
    # as UTF-8 and put the console back afterwards.
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
    $dir = & t.cmd /print | Select-Object -Last 1
    $code = $LASTEXITCODE
  } finally {
    [Console]::OutputEncoding = $oldOut
    [Console]::InputEncoding = $oldIn
  }
  if ($code -eq 0 -and $dir) { Set-Location -LiteralPath $dir }
}
