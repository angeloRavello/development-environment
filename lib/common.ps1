# Shared helpers for main.ps1 and every tool's install.ps1 in this
# repo. This file targets pwsh7 (PowerShell Core) and runs unmodified on
# both Windows and Linux - it uses the $IsWindows/$IsLinux automatic
# variables, which only exist under pwsh7 (NOT Windows PowerShell 5.1).
# That's why prereq.ps1 and prereq.sh, which install
# pwsh7 itself, deliberately do NOT dot-source this file.
#
# Everything here installs into the current user's profile only - no
# admin/sudo required. There is no external orchestration tool (rotz or
# otherwise) anywhere in this repo - main.ps1 calls every tool's
# install.ps1 directly, in an explicit, hardcoded order.

# Standard log line format used by every script in this repo:
#   [yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message
# The millisecond timestamp is the point - it's what lets you look at two
# consecutive lines and see exactly how long the gap between them was,
# which is the main tool for figuring out where a hang or a slow step is
# when something goes wrong. Level is one of INFO/WARN/ERROR, padded to a
# fixed width so lines stay aligned in the terminal, and color-coded
# (Yellow/Red) so a WARN/ERROR jumps out when scanning a long scrollback -
# `-ForegroundColor` renders correctly in both Windows Terminal and Linux
# terminals under pwsh7.
function Write-Log {
  param(
    [Parameter(Mandatory)][AllowEmptyString()][string]$Message,
    [ValidateSet("INFO", "WARN", "ERROR")][string]$Level = "INFO",
    [string]$Tag = "common"
  )
  $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
  $line = "[$timestamp] [$($Level.PadRight(5))] [$Tag] $Message"
  switch ($Level) {
    "WARN"  { Write-Host $line -ForegroundColor Yellow }
    "ERROR" { Write-Host $line -ForegroundColor Red }
    default { Write-Host $line }
  }
}

# Resolves the current user's home directory the same way everywhere in
# this repo that needs one (Get-BootstrapPaths, Sync-DotLink, and several
# install.ps1 scripts all used to repeat this same "$IsWindows ? USERPROFILE
# : HOME" pair inline) - one place to get it right instead of five.
function Get-HomeDir {
  if ($IsWindows) { return $env:USERPROFILE }
  if ($IsLinux) { return $HOME }
}

# Runs $Action as a named, timed stage: logs when it starts, how long it
# took, and whether it succeeded or failed - the single mechanism behind
# every "step" main.ps1 runs, so every stage is logged exactly the
# same way with no copy-pasted try/catch boilerplate per call site.
#
# -ContinueOnError: log the failure (as ERROR) and return $false instead
# of throwing. Used for every stage except the ones later stages can't
# possibly succeed without (mise, git) - those are left to throw and abort
# the whole bootstrap, since continuing past them would just produce a
# longer, more confusing cascade of unrelated failures.
function Invoke-Stage {
  param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][scriptblock]$Action,
    [switch]$ContinueOnError
  )
  Write-Log -Tag "bootstrap" -Message "Starting stage: $Name"
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  try {
    & $Action
    $sw.Stop()
    Write-Log -Tag "bootstrap" -Message "Finished stage: $Name (elapsed $([math]::Round($sw.Elapsed.TotalSeconds, 3))s)"
    return $true
  } catch {
    $sw.Stop()
    Write-Log -Tag "bootstrap" -Level "ERROR" -Message "Stage FAILED: $Name (elapsed $([math]::Round($sw.Elapsed.TotalSeconds, 3))s) - $($_.Exception.Message)"
    if (-not $ContinueOnError) { throw }
    return $false
  }
}

# Resolves one raw directory value from application.properties into a final
# absolute path:
#   - Already absolute FOR THE CURRENT OS (Windows: "D:\..."/"D:/..." or a
#     "\\server\share" UNC path; Linux: starts with "/") -> used exactly as
#     given, never joined with home.
#   - Absolute but shaped for the OTHER OS (a leading "/" path under a
#     WINDOWS__ key, a drive-letter path under a LINUX__ key) -> throws a
#     clear error naming the key. Windows and Linux paths are never
#     interchangeable - backslashes and drive letters mean nothing on Linux,
#     and a leading "/" is just another path segment on Windows, not root.
#   - Otherwise (e.g. ".local/downloads") -> relative, joined with $HomeDir.
function Resolve-ConfiguredPath {
  param(
    [Parameter(Mandatory)][string]$Value,
    [Parameter(Mandatory)][string]$HomeDir,
    [Parameter(Mandatory)][string]$KeyName   # full key (e.g. WINDOWS__INSTALL_DIR), only used to make error messages point at the right key
  )
  $looksWindowsAbsolute = ($Value -match '^[A-Za-z]:[\\/]') -or ($Value -match '^\\\\')
  $looksLinuxAbsolute = $Value -match '^/'

  if ($IsWindows) {
    if ($looksWindowsAbsolute) { return $Value }
    if ($looksLinuxAbsolute) {
      throw "$KeyName is set to '$Value', which looks like a Linux absolute path, but $KeyName is read on Windows. Use a Windows path (e.g. D:\tools\...) or a path relative to your home folder."
    }
  }
  if ($IsLinux) {
    if ($looksLinuxAbsolute) { return $Value }
    if ($looksWindowsAbsolute) {
      throw "$KeyName is set to '$Value', which looks like a Windows absolute path, but $KeyName is read on Linux. Use a Linux path (e.g. /opt/tools/...) or a path relative to your home folder."
    }
  }

  # $Value comes straight from application.properties and may use either
  # slash style (e.g. ".local/downloads") - normalize it to this OS's
  # separator before joining, so the result is never a Windows base path
  # with a stray "/" spliced in (or vice versa on Linux).
  $normalized = $Value -replace '[\\/]', [System.IO.Path]::DirectorySeparatorChar
  return Join-Path $HomeDir $normalized
}

# Reads <repo root>/application.properties (per machine, gitignored; created
# from application.properties.sample when missing) into a hashtable of every
# KEY=value pair (keys like WINDOWS__INSTALL_DIR, LINUX__BACKUP_DIR,
# GIT__NAME). Plain text on purpose: prereq.ps1 (Windows PowerShell 5.1) and
# prereq.sh (bash) parse the same file by hand, before pwsh7 exists.
# Blank lines and lines starting with "#" are ignored; values are trimmed
# and need no quoting. Empty values are kept (as empty strings).
function Get-AppConfig {
  # $PSScriptRoot is lib/ here (this file is dot-sourced from there), so the
  # repo root is one level up.
  $repoRoot = Split-Path -Parent $PSScriptRoot
  $configPath = Join-Path $repoRoot "application.properties"
  $samplePath = Join-Path $repoRoot "application.properties.sample"

  # application.properties is per machine and gitignored; the tracked sample
  # holds safe defaults relative to home. First run on a machine: create it
  # from the sample (prereq.ps1/prereq.sh do the same, in their own runtimes).
  if (-not (Test-Path -LiteralPath $configPath)) {
    if (-not (Test-Path -LiteralPath $samplePath)) {
      throw "Missing config file $configPath and its template $samplePath"
    }
    Copy-Item -LiteralPath $samplePath -Destination $configPath
    Write-Log -Message "Created $configPath from application.properties.sample - edit it to change install locations and your git identity."
  }

  $config = @{}
  foreach ($line in (Get-Content -LiteralPath $configPath)) {
    if ($line -match '^\s*#' -or $line -match '^\s*$') { continue }
    if ($line -match '^\s*([A-Za-z0-9_]+)\s*=(.*)$') { $config[$matches[1]] = $matches[2].Trim() }
  }
  return $config
}

# Returns one value from application.properties (see Get-AppConfig). A
# missing key throws; an empty value is returned as "" unless -Required is
# given, which also throws on empty - with an error naming the key.
function Get-AppConfigValue {
  param(
    [Parameter(Mandatory)][string]$Key,
    [switch]$Required
  )
  $config = Get-AppConfig
  if (-not $config.ContainsKey($Key)) {
    throw "application.properties is missing key $Key (see application.properties.sample)"
  }
  if ($Required -and [string]::IsNullOrWhiteSpace($config[$Key])) {
    throw "application.properties has an empty value for $Key (see application.properties.sample)"
  }
  return $config[$Key]
}

# CORPORATE__RESTRICTED (optional key): $true when application.properties
# says "true" (any case) - a corporate machine (antivirus/EDR, restricted
# permissions) where some tools must not be installed (today: WezTerm, whose
# stage removes it instead). Absent, empty or "false" -> $false.
function Test-CorporateRestricted {
  $value = [string](Get-AppConfig)["CORPORATE__RESTRICTED"]
  return ($value.Trim() -ieq "true")
}

# Parses the raw JAVA__VERSIONS ("8, 11,17") and JAVA__DEFAULT ("25") strings
# into [pscustomobject]@{ Versions = [int[]] sorted ascending, no duplicates;
# Default = [int] }. Throws a clear error when a version is not a positive
# integer, the list is empty, or the default is not in the list.
function ConvertTo-JavaConfig {
  param([string]$Versions, [string]$Default, [string]$LocalPaths = "")
  if ([string]::IsNullOrWhiteSpace($Versions)) { throw "JAVA__VERSIONS is empty (expected e.g. 8,11,17,21,25)" }
  if ([string]::IsNullOrWhiteSpace($Default)) { throw "JAVA__DEFAULT is empty (expected one of JAVA__VERSIONS)" }
  $list = @()
  foreach ($part in ($Versions -split ',')) {
    $p = $part.Trim()
    if ($p -notmatch '^[1-9][0-9]{0,3}$') { throw "JAVA__VERSIONS entry '$p' is not a positive integer (in '$Versions')" }
    $list += [int]$p
  }
  $list = @($list | Sort-Object -Unique)
  $d = $Default.Trim()
  if ($d -notmatch '^[1-9][0-9]{0,3}$') { throw "JAVA__DEFAULT '$d' is not a positive integer" }
  if ($list -notcontains [int]$d) { throw "JAVA__DEFAULT $d is not in JAVA__VERSIONS ($($list -join ','))" }
  return [pscustomobject]@{ Versions = [int[]]$list; Default = [int]$d; LocalPaths = [string[]]@(ConvertTo-LocalPathList -Value $LocalPaths) }
}

# Splits a JAVA__LOCAL_PATHS value ("C:\jdk8; C:\jdk21") on ";" (both OSes),
# trims spaces and surrounding double quotes, and drops empty items. Returns
# an array (possibly empty - wrap the call in @() to be safe).
function ConvertTo-LocalPathList {
  param([AllowEmptyString()][string]$Value)
  $list = @()
  foreach ($part in ($Value -split ';')) {
    $p = $part.Trim().Trim('"').Trim()
    if ($p) { $list += $p }
  }
  return $list
}

# Error message when $Path is not a valid FOLDER__SHORTCUTS entry shape for the
# current OS ("~", "~/...", "~\...", or an absolute path: X:\... / X:/... /
# \\server\share on Windows, /... on Linux), else $null. Existence is NOT
# checked here (yazi/install.ps1 warns and skips a missing folder).
function Get-ShortcutPathShapeError {
  param([Parameter(Mandatory)][string]$Path)
  if ($Path -match '^~([\\/]|$)') { return $null }
  if ($IsWindows) {
    if (($Path -match '^[A-Za-z]:[\\/]') -or ($Path -match '^\\\\')) { return $null }
    return "'$Path' must be an absolute Windows path (X:\... or \\server\share) or start with ~."
  }
  if ($Path.StartsWith('/')) { return $null }
  return "'$Path' must be an absolute Linux path (starting with /) or start with ~."
}

# Turns a FOLDER__SHORTCUTS value ("<path>[;<path>...]") into yazi keymap
# blocks: the i-th USABLE folder (1-based, contiguous) becomes
# `g <i>` -> `cd "<path>"`, described as "Go to <leaf folder name>". "~"
# resolves to $HomeDir; paths are written with forward slashes inside a
# double-quoted yazi argument (yazi splits `run` with shell-words rules, where
# a backslash is an escape and double quotes keep spaces together), then the
# whole `run` is a TOML basic string. An entry with the wrong shape for this
# OS, one containing a double quote (or a backslash on Linux), or one that is
# not an existing folder is skipped with a WARN and does NOT consume a number.
# At most 9 are used (keys 1-9); the rest are ignored with a WARN.
function Get-YaziShortcutBlocks {
  param([AllowEmptyString()][string]$Value, [string]$HomeDir = (Get-HomeDir))
  $max = 9
  $blocks = @()
  $items = @(ConvertTo-LocalPathList -Value $Value)
  for ($i = 0; $i -lt $items.Count; $i++) {
    $raw = $items[$i]
    if ($blocks.Count -ge $max) {
      Write-Log -Tag "yazi" -Level "WARN" -Message "FOLDER__SHORTCUTS: only $max shortcuts (g 1 - g 9) are supported - ignoring the remaining $($items.Count - $i) entr$(if ($items.Count - $i -eq 1) { 'y' } else { 'ies' }) starting at '$raw'"
      break
    }
    $shapeError = Get-ShortcutPathShapeError -Path $raw
    if ($shapeError) { Write-Log -Tag "yazi" -Level "WARN" -Message "FOLDER__SHORTCUTS: skipping $shapeError"; continue }
    $full = if ($raw.StartsWith('~')) { $HomeDir + $raw.Substring(1) } else { $raw }
    if ($IsWindows) { $full = $full.Replace('\', '/') }
    # Drop trailing slashes, but keep a root ("D:/" - "D:" alone is
    # drive-relative - or "/") intact.
    if ($full -match '^[A-Za-z]:/*$') { $full = $full.Substring(0, 2) + '/' }
    elseif ($full -match '^/+$') { $full = '/' }
    else { $full = $full.TrimEnd('/') }
    if ($full -match '["\\]') { Write-Log -Tag "yazi" -Level "WARN" -Message "FOLDER__SHORTCUTS: skipping '$raw' (a double quote or backslash in the path cannot be passed to yazi's cd)"; continue }
    if (-not (Test-Path -LiteralPath $full -PathType Container)) { Write-Log -Tag "yazi" -Level "WARN" -Message "FOLDER__SHORTCUTS: skipping '$raw' ('$full' does not exist or is not a folder)"; continue }
    $leaf = ($full -split '/') | Where-Object { $_ } | Select-Object -Last 1
    if (-not $leaf -or $leaf -match '^[A-Za-z]:$') { $leaf = $full }
    $n = $blocks.Count + 1
    Write-Log -Tag "yazi" -Message "Shortcut: g $n -> $full"
    $blocks += ('[[mgr.prepend_keymap]]' + "`n" + 'on = [ "g", "' + $n + '" ]' + "`n" + 'run = "cd \"' + $full + '\""' + "`n" + 'desc = "Go to ' + $leaf + '"')
  }
  return $blocks
}

# Makes Windows' own curl.exe (Schannel) tolerate an unreachable revocation
# server, the curl twin of git's http.schannelCheckRevoke=best-effort: behind
# SSL inspection / a proxy the CRL/OCSP servers often cannot be reached, and
# every download then fails with CRYPT_E_NO_REVOCATION_CHECK - e.g.
# nvim-treesitter's parser downloads ("Error during download"). Revocation is
# still checked when the servers answer; a revoked or untrusted certificate is
# still rejected. The option is Schannel-only (curl docs,
# cmdline-opts/ssl-revoke-best-effort.md), so this runs on Windows only.
# $Path is the curl config file; on Windows curl reads %USERPROFILE%\.curlrc
# (curl docs, cmdline-opts/config.md: after $CURL_HOME/.curlrc,
# $XDG_CONFIG_HOME/curlrc and $HOME/.curlrc, first file found wins).
# Idempotent and non-destructive: only appends the one line when it is
# missing, every other line of an existing file is kept.
function Set-CurlRevokeBestEffort {
  param([Parameter(Mandatory)][string]$Path)
  $option = "ssl-revoke-best-effort"
  $lines = @(if (Test-Path -LiteralPath $Path) { Get-Content -LiteralPath $Path })
  if ($lines | Where-Object { $_.Trim() -match "^-{0,2}$option(\s*$|\s*=)" }) {
    Write-Log -Tag "bootstrap" -Message "OK  curl $option already in $Path"
    return
  }
  $block = @(
    "# Added by development-environment (main.ps1): ignore an unreachable"
    "# revocation server (proxy / SSL inspection), still reject revoked certs."
    $option
  )
  if ($lines.Count -gt 0 -and $lines[-1].Trim() -ne "") { $block = @("") + $block }
  Add-Content -LiteralPath $Path -Value $block -Encoding utf8NoBOM
  Write-Log -Tag "bootstrap" -Message "SET curl $option in $Path"
}

# Reads the "g <key>" jumps out of a yazi keymap.toml text (the generated
# one yazi/install.ps1 deploys), so the `y` shell wrapper can offer the same
# jumps from the command line (`y gz`, `y g1`, ...) and can never drift from
# what `g <key>` does inside yazi. Only two-key sequences "g" + one letter or
# digit are taken, and only two kinds of `run`: "plugin zoxide" (Kind
# zoxide) and "cd <path>" / "cd \"<path>\"" (Kind cd, "~" expanded to
# $HomeDir). Anything else is ignored. Returns objects with Keys ("gz"),
# Kind and Path, in file order; a later duplicate of the same Keys is
# dropped (prepend_keymap: the first entry wins inside yazi too).
function Get-YaziJumpTable {
  param([AllowEmptyString()][string]$KeymapText, [string]$HomeDir = (Get-HomeDir))
  $jumps = [System.Collections.Generic.List[object]]::new()
  $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
  foreach ($section in ($KeymapText -split '\[\[mgr\.prepend_keymap\]\]' | Select-Object -Skip 1)) {
    $on = [regex]::Match($section, '(?m)^\s*on\s*=\s*\[\s*"g"\s*,\s*"([A-Za-z0-9])"\s*\]')
    $run = [regex]::Match($section, '(?m)^\s*run\s*=\s*"((?:[^"\\]|\\.)*)"')
    if (-not $on.Success -or -not $run.Success) { continue }
    $keys = "g" + $on.Groups[1].Value
    if (-not $seen.Add($keys)) { continue }
    # TOML basic-string escapes used in these files: \\ and \"
    $cmd = [regex]::Replace($run.Groups[1].Value, '\\(["\\])', '$1').Trim()
    if ($cmd -eq "plugin zoxide") {
      $jumps.Add([pscustomobject]@{ Keys = $keys; Kind = "zoxide"; Path = $null })
      continue
    }
    $cd = [regex]::Match($cmd, '^cd\s+(.+)$')
    if (-not $cd.Success) { continue }
    $path = $cd.Groups[1].Value.Trim()
    if ($path.Length -ge 2 -and $path.StartsWith('"') -and $path.EndsWith('"')) { $path = $path.Substring(1, $path.Length - 2) }
    if ($path -match '^~([\\/]|$)') { $path = $HomeDir + $path.Substring(1) }
    $jumps.Add([pscustomobject]@{ Keys = $keys; Kind = "cd"; Path = $path })
  }
  return $jumps.ToArray()
}

# Idempotently writes $Content between two marker comment lines in
# $ProfilePath (a shell profile: $PROFILE.CurrentUserAllHosts, ~/.bashrc):
# if the markers are already there (from a previous run), everything between
# them is replaced in place - so re-running a stage after its block changes
# updates it instead of piling up duplicate definitions. If the markers
# aren't there yet, the whole block is appended. Everything outside the
# markers is left alone. Used by yazi (the `y` wrapper) and nav (t, zoxide,
# recent folders).
# An existing profile is copied to <BackupDir>/<timestamp>/ before it is
# changed; nothing is written (and nothing backed up) when the block is
# already identical.
function Set-ManagedBlock {
  param(
    [Parameter(Mandatory)][string]$ProfilePath,
    [Parameter(Mandatory)][string]$BeginMarker,
    [Parameter(Mandatory)][string]$EndMarker,
    [Parameter(Mandatory)][string[]]$Content,
    [Parameter(Mandatory)][string]$BackupDir,
    [string]$Tag = "common"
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
    $current = @($existing[$beginIdx..$endIdx])
    if (($current -join "`n") -ceq ($block -join "`n")) {
      Write-Log -Tag $Tag -Message "OK: managed block in $ProfilePath is up to date"
      return
    }
  }

  if ($existing.Count -gt 0) {
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $backupPath = Join-Path $BackupDir $timestamp (Split-Path -Leaf $ProfilePath)
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Copy-Item -LiteralPath $ProfilePath -Destination $backupPath -Force
    Write-Log -Tag $Tag -Message "Backed up $ProfilePath -> $backupPath"
  }

  if ($beginIdx -ge 0 -and $endIdx -gt $beginIdx) {
    Write-Log -Tag $Tag -Message "Updating existing managed block in $ProfilePath"
    $before = $beginIdx -gt 0 ? $existing[0..($beginIdx - 1)] : @()
    $after = $endIdx -lt $existing.Count - 1 ? $existing[($endIdx + 1)..($existing.Count - 1)] : @()
    @($before + $block + $after) | Set-Content -Path $ProfilePath
  } else {
    Write-Log -Tag $Tag -Message "Appending managed block to $ProfilePath"
    Add-Content -Path $ProfilePath -Value ""
    Add-Content -Path $ProfilePath -Value $block
  }
}

# Body lines of the `y` shell wrapper (yazi's official cwd-file wrapper)
# for "pwsh" or "bash", extended with the jumps from Get-YaziJumpTable:
# `y gz` picks a recent directory with zoxide + fzf and opens yazi there
# (Esc = nothing opens), `y g1` / `y ge` / ... opens yazi in that jump's
# folder. Only a single argument that is not an existing path is treated as
# a jump (an existing folder named "gz" wins), and matching is
# case-sensitive (`g C` is a drive, `g c` yazi's ~/.config). Any other
# arguments are passed to yazi unchanged.
function New-YaziWrapperLines {
  param(
    [Parameter(Mandatory)][ValidateSet("pwsh", "bash")][string]$Shell,
    [object[]]$Jumps = @()
  )
  if ($Shell -eq "pwsh") {
    $lines = @(
      'function y {',
      '  $yaziArgs = @($args)',
      '  if ($args.Count -eq 1 -and -not (Test-Path -LiteralPath ([string]$args[0]))) {',
      '    $jump = switch -CaseSensitive -Exact ([string]$args[0]) {'
    )
    foreach ($j in $Jumps) {
      $value = if ($j.Kind -eq "zoxide") { ':zoxide' } else { $j.Path }
      $lines += "      '$($j.Keys)' { '$($value.Replace("'", "''"))' }"
    }
    $lines += @(
      '    }',
      "    if (`$jump -eq ':zoxide') {",
      '      $jump = zoxide query -i',
      '      if ([string]::IsNullOrEmpty($jump)) { return }',
      '    }',
      '    if ($jump) { $yaziArgs = @($jump) }',
      '  }',
      '  $tmp = [System.IO.Path]::GetTempFileName()',
      '  yazi @yaziArgs --cwd-file="$tmp"',
      '  $cwd = Get-Content -Path $tmp -Encoding UTF8',
      '  if (-not [String]::IsNullOrEmpty($cwd) -and $cwd -ne $PWD.Path) {',
      '    Set-Location -LiteralPath $cwd',
      '  }',
      '  Remove-Item -Path $tmp -Force',
      '}'
    )
    return $lines
  }
  $lines = @(
    'function y() {',
    '  if [ "$#" -eq 1 ] && [ ! -e "$1" ]; then',
    '    local jump=""',
    '    case "$1" in'
  )
  foreach ($j in $Jumps) {
    if ($j.Kind -eq "zoxide") {
      $lines += "      $($j.Keys)) jump=`"`$(zoxide query -i)`" || return ;;"
    } else {
      $lines += "      $($j.Keys)) jump='$($j.Path.Replace("'", "'\''"))' ;;"
    }
  }
  $lines += @(
    '    esac',
    '    [ -n "$jump" ] && set -- "$jump"',
    '  fi',
    '  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"',
    '  yazi "$@" --cwd-file="$tmp"',
    '  if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then',
    '    cd -- "$cwd" || exit',
    '  fi',
    '  rm -f -- "$tmp"',
    '}'
  )
  return $lines
}

# Reads and validates JAVA__VERSIONS / JAVA__DEFAULT (required) and
# JAVA__LOCAL_PATHS (optional, may be absent or empty) from application.properties.
function Get-JavaConfig {
  $config = Get-AppConfig
  foreach ($key in @("JAVA__VERSIONS", "JAVA__DEFAULT")) {
    if (-not $config.ContainsKey($key)) { throw "application.properties is missing key $key (see application.properties.sample)" }
  }
  return ConvertTo-JavaConfig -Versions $config["JAVA__VERSIONS"] -Default $config["JAVA__DEFAULT"] -LocalPaths ([string]$config["JAVA__LOCAL_PATHS"])
}

# Sort key that orders patch releases numerically: every digit group is
# zero-padded, so "17.0.20+101" sorts after "17.0.20+8" and "17.0.21+9"
# after both. The part before "+" (the version) is padded to a fixed number
# of groups before the build number is appended, so a Temurin respin "17.0.21.1+2"
# sorts after "17.0.21+9" (comparing all digit groups flat would put "+9"
# above ".1+2", the opposite of mise's own order).
function Get-VersionSortKey {
  param([Parameter(Mandatory)][string]$Version)
  $parts = $Version -split '\+', 2
  $main = @([regex]::Matches($parts[0], "\d+") | ForEach-Object { $_.Value })
  while ($main.Count -lt 8) { $main += "0" }
  $build = @(if ($parts.Count -gt 1) { [regex]::Matches($parts[1], "\d+") | ForEach-Object { $_.Value } })
  return (@($main + $build) | ForEach-Object { $_.PadLeft(10, "0") }) -join "."
}

# Runs an external program with stdout/stderr CAPTURED and a hard timeout
# (killed when it does not finish in time - same rule as every network call
# in this repo). Returns ExitCode/StdOut/StdErr. For short probes such as
# `java -version` / `mvn -v`; use Invoke-ExternalCommand when the program's
# own output should reach the console.
function Invoke-ProcessWithTimeout {
  param(
    [Parameter(Mandatory)][string]$FilePath,
    [string[]]$Arguments = @(),
    [int]$TimeoutSec = 30
  )
  $psi = [System.Diagnostics.ProcessStartInfo]::new($FilePath)
  foreach ($a in $Arguments) { $psi.ArgumentList.Add($a) }
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.UseShellExecute = $false
  $psi.CreateNoWindow = $true
  $proc = [System.Diagnostics.Process]::Start($psi)
  $outTask = $proc.StandardOutput.ReadToEndAsync()
  $errTask = $proc.StandardError.ReadToEndAsync()
  if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
    try { $proc.Kill($true) } catch { }
    throw "$FilePath $($Arguments -join ' ') did not finish within ${TimeoutSec}s and was killed"
  }
  $proc.WaitForExit()
  return [pscustomobject]@{ ExitCode = $proc.ExitCode; StdOut = $outTask.Result; StdErr = $errTask.Result }
}

# Major version from a JAVA_VERSION string: "1.8.0_402" -> 8, "21.0.2" -> 21,
# "25" -> 25, "17.0.1-ea" -> 17. Throws on anything else.
function ConvertTo-JavaMajor {
  param([Parameter(Mandatory)][string]$Version)
  if ($Version -match '^1\.(\d+)') { return [int]$Matches[1] }
  if ($Version -match '^(\d+)') { return [int]$Matches[1] }
  throw "Cannot read a Java major version from '$Version'"
}

# Describes a JDK home the user already has on disk (JAVA__LOCAL_PATHS entry).
# Validates bin/java(.exe) exists, then reads the version from
# <path>/release (JAVA_VERSION="...") and, when that file is missing or has no
# such line, from `bin/java -version` (stderr, with a timeout).
# Returns [pscustomobject]@{ Path; Major = [int]; FullVersion = [string] }.
function Get-LocalJdkInfo {
  param([Parameter(Mandatory)][string]$Path, [int]$TimeoutSec = 30)
  $p = $Path.Trim()
  if (-not (Test-Path -LiteralPath $p -PathType Container)) { throw "JDK path '$p' does not exist or is not a directory" }
  $exe = Join-Path $p "bin" ($IsWindows ? "java.exe" : "java")
  if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "'$p' is not a JDK home: $exe not found" }

  $full = $null
  $release = Join-Path $p "release"
  if (Test-Path -LiteralPath $release -PathType Leaf) {
    $line = Select-String -LiteralPath $release -Pattern '^\s*JAVA_VERSION\s*=\s*"?([^"\r\n]+?)"?\s*$' | Select-Object -First 1
    if ($line) { $full = $line.Matches[0].Groups[1].Value.Trim() }
  }
  if (-not $full) {
    $run = Invoke-ProcessWithTimeout -FilePath $exe -Arguments @("-version") -TimeoutSec $TimeoutSec
    $text = $run.StdErr + "`n" + $run.StdOut
    if ($text -match 'version "([^"]+)"') { $full = $Matches[1] }
    else { throw "Could not read the Java version of '$p' (no JAVA_VERSION in $release and `java -version` printed: $($text.Trim()))" }
  }
  return [pscustomobject]@{ Path = $p; Major = (ConvertTo-JavaMajor -Version $full); FullVersion = $full }
}

# Turns the JAVA__LOCAL_PATHS entries into major -> info (string keys, so
# `.Contains("21")` works - integer keys of an ordered dictionary are read as
# positions). Throws when a JDK's major is not in JAVA__VERSIONS (that list
# stays the single source of truth) or when two paths are the same major.
function Resolve-LocalJdks {
  param([string[]]$Paths = @(), [Parameter(Mandatory)][int[]]$Versions)
  $map = [ordered]@{}
  foreach ($path in $Paths) {
    $info = Get-LocalJdkInfo -Path $path
    if ($Versions -notcontains $info.Major) {
      throw "JAVA__LOCAL_PATHS entry '$($info.Path)' is JDK $($info.FullVersion) (major $($info.Major)), but $($info.Major) is not in JAVA__VERSIONS ($($Versions -join ',')). Add $($info.Major) to JAVA__VERSIONS or remove the path."
    }
    if ($map.Contains("$($info.Major)")) {
      throw "JAVA__LOCAL_PATHS has two JDKs of major $($info.Major): '$($map["$($info.Major)"].Path)' and '$($info.Path)'. Keep one per major."
    }
    $map["$($info.Major)"] = $info
  }
  return $map
}

# Describes a Maven home the user already has on disk (MAVEN__LOCAL_PATH).
# Validates bin/mvn (Linux) / bin/mvn.cmd (Windows), then reads the version
# from lib/maven-core-<version>.jar and, when there is none, from
# `bin/mvn -v` (needs a JDK: JAVA_HOME or java on PATH).
# Returns [pscustomobject]@{ Path; Version }.
function Get-LocalMavenInfo {
  param([Parameter(Mandatory)][string]$Path, [int]$TimeoutSec = 60)
  $p = $Path.Trim()
  if (-not (Test-Path -LiteralPath $p -PathType Container)) { throw "Maven path '$p' does not exist or is not a directory" }
  $exe = Join-Path $p "bin" ($IsWindows ? "mvn.cmd" : "mvn")
  if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "'$p' is not a Maven home: $exe not found" }

  $version = $null
  $lib = Join-Path $p "lib"
  if (Test-Path -LiteralPath $lib -PathType Container) {
    $jar = Get-ChildItem -LiteralPath $lib -File -Filter "maven-core-*.jar" | Select-Object -First 1
    if ($jar -and $jar.Name -match '^maven-core-(\d.*)\.jar$') { $version = $Matches[1] }
  }
  if (-not $version) {
    $run = Invoke-ProcessWithTimeout -FilePath $exe -Arguments @("-v") -TimeoutSec $TimeoutSec
    if (($run.StdOut + "`n" + $run.StdErr) -match 'Apache Maven (\d[^\s]*)') { $version = $Matches[1] }
    else { throw "Could not read the Maven version of '$p' (no lib/maven-core-*.jar and `mvn -v` printed: $(($run.StdOut + $run.StdErr).Trim())). mvn needs JAVA_HOME or java on PATH." }
  }
  return [pscustomobject]@{ Path = $p; Version = $version }
}

# Installed versions of a mise tool as reported by mise: objects with
# .version (e.g. "temurin-17.0.21+9", "local-21") and .install_path.
function Get-MiseInstalled {
  param([Parameter(Mandatory)][string]$Tool)
  $json = & mise ls $Tool --installed --json
  if ($LASTEXITCODE -ne 0) { throw "mise ls $Tool --installed --json exited with code $LASTEXITCODE" }
  $text = ($json -join "`n").Trim()
  if (-not $text) { return @() }
  return @($text | ConvertFrom-Json)
}

# Throws when a JAVA__LOCAL_PATHS / MAVEN__LOCAL_PATH entry lies inside mise's
# own installs directory for that tool (the parent of the install_path of any
# entry in $Installed, from Get-MiseInstalled), either as given or via the final
# target when $Path is itself a link. Such a path (e.g. installs/java/temurin-21
# or a concrete temurin-21.0.x dir) would be linked as local-<N> and then
# deleted by the uninstall step ("superseded"), leaving a dangling link and a
# broken JAVA_HOME. With nothing installed there is nothing to compare against
# (and nothing that could be uninstalled), so it returns.
function Assert-OutsideMiseInstalls {
  param(
    [Parameter(Mandatory)][string]$Path,
    [AllowNull()]$Installed,
    [Parameter(Mandatory)][string]$Key
  )
  $first = @($Installed) | Where-Object { $_ -and $_.install_path } | Select-Object -First 1
  if (-not $first) { return }
  $toolDir = Get-NormalizedPathEntry (Split-Path -Parent ([string]$first.install_path))
  $candidates = @(Get-NormalizedPathEntry $Path)
  try {
    $target = [System.IO.Directory]::ResolveLinkTarget($Path, $true)
    if ($target) { $candidates += Get-NormalizedPathEntry $target.FullName }
  } catch { }
  $sep = [string][System.IO.Path]::DirectorySeparatorChar
  foreach ($c in $candidates) {
    if ($c -eq $toolDir -or $c.StartsWith($toolDir + $sep)) {
      throw "$Key entry '$Path' is inside mise's own install directory ($toolDir). Point it at a home outside mise's data dir (a mise-managed install would be uninstalled by this script and the link left dangling), or leave $Key empty to let mise manage it."
    }
  }
}

# Target of a junction/symlink, or $null when $Path is not a link. Windows
# junction targets can carry a "\\?\" prefix - removed so they compare.
function Get-LinkTarget {
  param([Parameter(Mandatory)][string]$Path)
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  if (-not $item -or -not $item.LinkType) { return $null }
  $target = [string](@($item.Target) | Select-Object -First 1)
  return $target -replace '^\\\\\?\\', ''
}

# Registers an existing directory as `<Tool>@<Version>` in mise
# (`mise link --force`: a junction on Windows, a symlink on Linux under
# <mise installs>/<tool>/<version>). Idempotent: when that version is already
# linked to $Path nothing is run (returns $false); a link to a different
# directory is replaced (returns $true). mise only ever creates/removes the
# link - the target directory is never touched (mise uninstall of a linked
# version removes the link only).
function Set-MiseLink {
  param(
    [Parameter(Mandatory)][string]$Tool,
    [Parameter(Mandatory)][string]$Version,
    [Parameter(Mandatory)][string]$Path,
    [string]$Tag = "common"
  )
  $existing = Get-MiseInstalled -Tool $Tool | Where-Object { $_.version -eq $Version } | Select-Object -First 1
  if ($existing) {
    $current = Get-LinkTarget -Path $existing.install_path
    if ($current -and (Get-NormalizedPathEntry $current) -eq (Get-NormalizedPathEntry $Path)) {
      Write-Log -Tag $Tag -Message "$Tool@$Version already linked to $Path - skipping"
      return $false
    }
    Write-Log -Tag $Tag -Message "$Tool@$Version currently points at '$current' - relinking to $Path"
  }
  Invoke-ExternalCommand -Exe "mise" -Arguments @("link", "--force", "$Tool@$Version", $Path) -Label "mise link --force $Tool@$Version $Path"
  return $true
}

# --- TLS chains behind SSL inspection (azure-cli/kubectl trust-corporate-ca.ps1) ---

function Import-PemCertificates {
  param([Parameter(Mandatory)][string]$Path)
  $collection = [System.Security.Cryptography.X509Certificates.X509Certificate2Collection]::new()
  $collection.ImportFromPemFile($Path)
  return @($collection)
}

# The chain a TLS endpoint presents, as .NET builds it (Windows store +
# what the server sent), leaf first. Goes through the system proxy, like
# az and kubectl. A C# helper because the validation callback runs on a
# thread with no PowerShell runspace. Every certificate is accepted: this
# only LOOKS at the chain, nothing is trusted because of it.

# Target: a host name (https://<host>/) or a full https URL (an AKS API
# server, with port).
# -NoProxy connects directly (TCP + TLS to the host), the way Go tools such as
# kubectl do when HTTPS_PROXY is not set. Default: .NET's proxy resolution
# (HTTPS_PROXY env var, else the Windows/system proxy, like the browser).
function Get-TlsChain {
  param([Parameter(Mandatory)][string]$Target, [int]$TimeoutSec = 20, [switch]$NoProxy)
  # Compiled on first use only: every install script dot-sources this file.
  # (The here-string terminator must stay at column 0.)
  if (-not ("DevEnv.TlsChainProbe2" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Linq;
using System.Net.Http;
using System.Security.Cryptography.X509Certificates;
namespace DevEnv {
  public static class TlsChainProbe2 {
    public static X509Certificate2[] Get(string url, int timeoutSec, bool useProxy) {
      X509Certificate2[] result = null;
      var handler = new HttpClientHandler();
      handler.UseProxy = useProxy;
      handler.ServerCertificateCustomValidationCallback = (req, cert, chain, errors) => {
        if (chain != null && chain.ChainElements.Count > 0) {
          result = chain.ChainElements.Cast<X509ChainElement>().Select(e => new X509Certificate2(e.Certificate)).ToArray();
        } else if (cert != null) {
          result = new[] { new X509Certificate2(cert) };
        }
        return true;
      };
      using (var client = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(timeoutSec) }) {
        try { client.GetAsync(url).GetAwaiter().GetResult().Dispose(); }
        catch (Exception) { if (result == null) throw; }
      }
      return result;
    }
  }
}
"@
  }
  $url = $Target -match '^https://' ? $Target : "https://$Target/"
  return @([DevEnv.TlsChainProbe2]::Get($url, $TimeoutSec, -not $NoProxy))
}

# Pure decision, tested with fixtures: from one chain (leaf first, root
# last) and the thumbprints already trusted (az's certifi bundle), the
# certificates to add. Empty when the root is already trusted (no SSL
# inspection on that host).
function Get-MissingChainCertificates {
  param(
    [Parameter(Mandatory)][object[]]$Chain,
    [Parameter(Mandatory)][AllowEmptyCollection()][System.Collections.Generic.HashSet[string]]$TrustedThumbprints
  )
  if ($Chain.Count -lt 2) { return @($Chain | Where-Object { -not $TrustedThumbprints.Contains($_.Thumbprint) }) }
  $rootCert = $Chain[-1]
  if ($TrustedThumbprints.Contains($rootCert.Thumbprint)) { return @() }
  return @($Chain[1..($Chain.Count - 1)] | Where-Object { -not $TrustedThumbprints.Contains($_.Thumbprint) })
}

# Throws unless every required application.properties value is filled in: the
# current OS section's DOWNLOADS_DIR/INSTALL_DIR/BACKUP_DIR plus GIT__NAME and
# GIT__EMAIL (the email must contain "@"), GIT__SSL_VERIFY (true|false) and JAVA__VERSIONS/JAVA__DEFAULT
# (numeric list, default inside it). main.ps1 calls this first, so a
# hand-edited file cannot skip what prereq.ps1/prereq.sh ask for. The error
# lists every missing/empty/invalid key.
function Test-AppConfigComplete {
  $section = $null
  if ($IsWindows) { $section = "WINDOWS" }
  if ($IsLinux) { $section = "LINUX" }
  if (-not $section) { throw "Unsupported OS: only Windows and Linux are supported." }

  $config = Get-AppConfig
  $keys = @("${section}__DOWNLOADS_DIR", "${section}__INSTALL_DIR", "${section}__BACKUP_DIR", "GIT__NAME", "GIT__EMAIL", "GIT__SSL_VERIFY", "JAVA__VERSIONS", "JAVA__DEFAULT")
  # Only this OS's block + GIT__* are required. The other OS's keys are
  # ignored (a warning, not an error); prereq removes them when it saves.
  $otherPrefix = if ($section -eq "WINDOWS") { "LINUX__" } else { "WINDOWS__" }
  $otherKeys = @($config.Keys | Where-Object { $_.StartsWith($otherPrefix) } | Sort-Object)
  if ($otherKeys.Count -gt 0) {
    Write-Log -Tag "bootstrap" -Level "WARN" -Message "application.properties still has $otherPrefix keys ($($otherKeys -join ', ')) for the other OS - they are ignored here; the next interactive prereq run removes them."
  }
  if ([string]$config["YAZI__SHORTCUTS"]) {
    Write-Log -Tag "bootstrap" -Level "WARN" -Message "application.properties: YAZI__SHORTCUTS was renamed to FOLDER__SHORTCUTS and is ignored - rename the key to keep your shortcuts."
  }
  $bad = @()
  foreach ($key in $keys) {
    $value = $config[$key]
    if ([string]::IsNullOrWhiteSpace($value)) { $bad += "$key (missing or empty)"; continue }
    if ($key -eq "GIT__EMAIL" -and $value -notmatch '@') { $bad += "$key (must contain '@')" }
    if ($key -eq "GIT__SSL_VERIFY" -and $value.Trim() -notmatch '^(?i:true|false)$') { $bad += "$key (must be true or false)" }
  }
  # JAVA__VERSIONS / JAVA__DEFAULT: when both are present, validate them
  # together (numeric list, default inside it).
  if ($config["JAVA__VERSIONS"] -and $config["JAVA__DEFAULT"]) {
    try { $null = ConvertTo-JavaConfig -Versions $config["JAVA__VERSIONS"] -Default $config["JAVA__DEFAULT"] }
    catch { $bad += "JAVA__VERSIONS/JAVA__DEFAULT ($($_.Exception.Message))" }
  }
  # JAVA__LOCAL_PATHS / MAVEN__LOCAL_PATH / FOLDER__SHORTCUTS (and CORPORATE__RESTRICTED,
  # below) are the OPTIONAL keys: absent
  # or empty is fine (the tool is downloaded instead). When set, every path
  # must be an existing JDK / Maven home. Which major a JDK is (and that it
  # is in JAVA__VERSIONS) is checked later, by java/install.ps1.
  $javaExe = $IsWindows ? "java.exe" : "java"
  foreach ($p in @(ConvertTo-LocalPathList -Value ([string]$config["JAVA__LOCAL_PATHS"]))) {
    if (-not (Test-Path -LiteralPath (Join-Path $p "bin" $javaExe) -PathType Leaf)) { $bad += "JAVA__LOCAL_PATHS ('$p' is not an existing JDK home: bin/$javaExe not found)" }
  }
  $mvnExe = $IsWindows ? "mvn.cmd" : "mvn"
  foreach ($p in @(ConvertTo-LocalPathList -Value ([string]$config["MAVEN__LOCAL_PATH"]))) {
    if (-not (Test-Path -LiteralPath (Join-Path $p "bin" $mvnExe) -PathType Leaf)) { $bad += "MAVEN__LOCAL_PATH ('$p' is not an existing Maven home: bin/$mvnExe not found)" }
  }
  # FOLDER__SHORTCUTS is optional too: absent or empty is fine. When set, only
  # the SHAPE of each path is validated (existence is yazi/install.ps1's
  # business: a missing folder is skipped with a WARN there).
  foreach ($p in @(ConvertTo-LocalPathList -Value ([string]$config["FOLDER__SHORTCUTS"]))) {
    $shapeError = Get-ShortcutPathShapeError -Path $p
    if ($shapeError) { $bad += "FOLDER__SHORTCUTS ($shapeError)" }
  }
  # CORPORATE__RESTRICTED is optional: absent or empty means false. When set
  # it must be true or false.
  $corporate = [string]$config["CORPORATE__RESTRICTED"]
  if ($corporate.Trim() -and $corporate.Trim() -notmatch '^(?i:true|false)$') { $bad += "CORPORATE__RESTRICTED (must be true or false, or empty)" }
  if ($bad.Count -gt 0) {
    $path = Join-Path (Split-Path -Parent $PSScriptRoot) "application.properties"
    throw "$path is incomplete - fill in: $($bad -join ', '). Re-run prereq.ps1 (Windows) / prereq.sh (Linux) to be asked for them, or edit the file by hand (see application.properties.sample)."
  }
}

# Resolves where downloaded archives, extracted tools and config backups
# live, from the current OS's section of application.properties
# (WINDOWS__DOWNLOADS_DIR/INSTALL_DIR/BACKUP_DIR or the LINUX__ equivalents)
# - the single source of truth, so no script hardcodes ".local/downloads"
# or ".local/opt". Each value is either an absolute path for this OS or a
# fragment relative to home (see Resolve-ConfiguredPath). Creates the three
# directories if they don't exist yet.
function Get-BootstrapPaths {
  $homeDir = Get-HomeDir
  $section = $null
  if ($IsWindows) { $section = "WINDOWS" }
  if ($IsLinux) { $section = "LINUX" }
  if (-not $section) { throw "Unsupported OS: only Windows and Linux are supported." }

  $config = Get-AppConfig
  $resolved = @{}
  foreach ($name in @("DOWNLOADS_DIR", "INSTALL_DIR", "BACKUP_DIR")) {
    $key = "${section}__$name"
    if (-not $config.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($config[$key])) {
      throw "application.properties is missing or has an empty value for $key (see application.properties.sample)"
    }
    $resolved[$name] = Resolve-ConfiguredPath -Value $config[$key] -HomeDir $homeDir -KeyName $key
  }

  $downloadsDir = $resolved["DOWNLOADS_DIR"]
  $installDir = $resolved["INSTALL_DIR"]
  $backupDir = $resolved["BACKUP_DIR"]

  New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
  New-Item -ItemType Directory -Force -Path $installDir | Out-Null
  New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

  Write-Log -Message "DownloadsDir: $downloadsDir"
  Write-Log -Message "InstallDir:   $installDir"
  Write-Log -Message "BackupDir:    $backupDir"

  return [pscustomobject]@{
    DownloadsDir = $downloadsDir
    InstallDir   = $installDir
    BackupDir    = $backupDir
  }
}

# Prints the browser_download_url of the first release asset whose name
# matches the given regex pattern. By default queries /releases/latest
# (GitHub's "latest" endpoint, which skips prereleases). Pass -Tag to
# instead fetch a specific release by tag (e.g. "nightly") - needed for
# rolling/prerelease channels that /releases/latest would never return.
function Get-LatestGithubAsset {
  param(
    [Parameter(Mandatory)][string]$Repo,     # "owner/name"
    [Parameter(Mandatory)][string]$Pattern,  # regex matched against the asset file name
    [string]$Tag,                            # optional: e.g. "nightly" - fetches /releases/tags/<Tag> instead of /releases/latest
    [int]$TimeoutSec = 30
  )
  $uri = $Tag ? "https://api.github.com/repos/$Repo/releases/tags/$Tag" : "https://api.github.com/repos/$Repo/releases/latest"
  $what = $Tag ? "tag '$Tag'" : "latest release"
  Write-Log -Message "Querying GitHub API for $what of $Repo (timeout ${TimeoutSec}s)"
  try {
    $release = Invoke-RestMethod -UseBasicParsing -TimeoutSec $TimeoutSec -Uri $uri -Headers @{ "User-Agent" = "dotfiles-bootstrap" }
  } catch {
    throw "Timed out or failed reaching GitHub API for $Repo after ${TimeoutSec}s (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  $asset = $release.assets | Where-Object { $_.name -match $Pattern } | Select-Object -First 1
  if (-not $asset) {
    throw "No release asset matching '$Pattern' found in $what of $Repo"
  }
  Write-Log -Message "Resolved asset: $($asset.name)"
  return $asset.browser_download_url
}

# Downloads a .zip into $DownloadsDir (skipping the download if a file by
# that name is already there - cheap caching, since GitHub release asset
# names virtually always include the version) and extracts it into
# $DestDir. Works on both Windows and Linux (Expand-Archive is pure .NET,
# not Windows-only). The downloaded .zip is kept, not deleted, so re-runs
# don't re-fetch it and you can always see what actually got downloaded.
#
# Pass -Force to always re-download and re-extract even if a same-named
# file already exists - needed for rolling releases (e.g. WezTerm's
# "nightly" tag) whose asset filename never changes even though its
# contents do, which would otherwise make the filename-based cache above
# stick forever on the first build ever downloaded.
function Install-PortableZip {
  param(
    [Parameter(Mandatory)][string]$Url,
    [Parameter(Mandatory)][string]$DestDir,
    [Parameter(Mandatory)][string]$DownloadsDir,
    [switch]$Force,
    [int]$TimeoutSec = 300
  )
  New-Item -ItemType Directory -Force -Path $DestDir | Out-Null
  New-Item -ItemType Directory -Force -Path $DownloadsDir | Out-Null

  $fileName = Split-Path -Leaf ([Uri]$Url).AbsolutePath
  $dest = Join-Path $DownloadsDir $fileName

  if ((Test-Path $dest) -and -not $Force) {
    Write-Log -Message "Already downloaded at $dest - skipping download"
  } else {
    if ($Force -and (Test-Path $dest)) {
      Write-Log -Message "-Force set (rolling release) - re-downloading over cached $dest"
    } else {
      Write-Log -Message "Downloading $Url"
    }
    Write-Log -Message "-> $dest (timeout ${TimeoutSec}s)"
    try {
      Invoke-WebRequest -UseBasicParsing -TimeoutSec $TimeoutSec -Uri $Url -OutFile $dest
    } catch {
      throw "Timed out or failed downloading $Url after ${TimeoutSec}s (offline? behind a proxy/firewall?): $($_.Exception.Message)"
    }
  }

  $size = (Get-Item $dest).Length
  Write-Log -Message "$size bytes - extracting to $DestDir"
  Expand-Archive -Path $dest -DestinationPath $DestDir -Force
}

# Downloads a .tar.gz into $DownloadsDir (same caching/keep-the-file
# behavior as Install-PortableZip) and extracts it into $DestDir.
# Linux-only (shells out to `tar`, which ships by default on virtually
# every distro - unlike .zip handling, .tar.gz needs no pure-.NET
# equivalent worth hand-rolling here).
function Install-PortableTarGz {
  param(
    [Parameter(Mandatory)][string]$Url,
    [Parameter(Mandatory)][string]$DestDir,
    [Parameter(Mandatory)][string]$DownloadsDir,
    [int]$TimeoutSec = 300
  )
  if (-not $IsLinux) {
    throw "Install-PortableTarGz is Linux-only"
  }
  New-Item -ItemType Directory -Force -Path $DestDir | Out-Null
  New-Item -ItemType Directory -Force -Path $DownloadsDir | Out-Null

  $fileName = Split-Path -Leaf ([Uri]$Url).AbsolutePath
  $dest = Join-Path $DownloadsDir $fileName

  if (Test-Path $dest) {
    Write-Log -Message "Already downloaded at $dest - skipping download"
  } else {
    Write-Log -Message "Downloading $Url"
    Write-Log -Message "-> $dest (timeout ${TimeoutSec}s)"
    try {
      Invoke-WebRequest -UseBasicParsing -TimeoutSec $TimeoutSec -Uri $Url -OutFile $dest
    } catch {
      throw "Timed out or failed downloading $Url after ${TimeoutSec}s (offline? behind a proxy/firewall?): $($_.Exception.Message)"
    }
  }

  $size = (Get-Item $dest).Length
  Write-Log -Message "$size bytes - extracting to $DestDir"
  & tar -xzf $dest -C $DestDir
  if ($LASTEXITCODE -ne 0) {
    throw "tar exited with code $LASTEXITCODE while extracting $dest"
  }
}

# Persists a directory to the user's PATH and to the current session.
#   Windows: HKCU\Environment (registry), never the machine-wide PATH.
#   Linux:   ~/.profile and ~/.bashrc (idempotent), same spirit - user-scope
#            only, no /etc/environment, no sudo.
#
# Windows entries are compared NORMALIZED (Get-NormalizedPathEntry), so
# "C:\x\bin", "C:\x\bin\" and "C:\x/bin" count as the same directory. An
# earlier exact-string comparison let each spelling in, which is how the
# user PATH ended up with three copies of ~/.local/bin.
function Add-UserPath {
  param([Parameter(Mandatory)][string]$Dir)

  Write-Log -Message "Add-UserPath: $Dir"

  if ($IsWindows) {
    $parts = Get-UserPathEntries
    $target = Get-NormalizedPathEntry $Dir
    if (-not ($parts | Where-Object { (Get-NormalizedPathEntry $_) -eq $target })) {
      Set-UserPathEntries -Entries (@($parts) + $Dir)
      Write-Log -Message "-> written to HKCU\Environment\Path"
    } else {
      Write-Log -Message "-> already present in HKCU\Environment\Path"
    }
    if (-not (($env:Path -split ";") | Where-Object { $_ -and (Get-NormalizedPathEntry $_) -eq $target })) {
      $env:Path = "$env:Path;$Dir"
    }
  }
  if ($IsLinux) {
    if (($env:Path -split ":") -notcontains $Dir) {
      $env:Path = "$env:Path`:$Dir"
    }
    foreach ($rc in @("$HOME/.profile", "$HOME/.bashrc")) {
      if (-not (Test-Path $rc)) { New-Item -ItemType File -Path $rc -Force | Out-Null }
      $marker = "PATH=`"`$PATH:$Dir`""
      if (-not (Select-String -Path $rc -Pattern ([regex]::Escape($marker)) -Quiet -ErrorAction SilentlyContinue)) {
        Add-Content -Path $rc -Value "`nexport PATH=`"`$PATH:$Dir`""
        Write-Log -Message "-> appended to $rc"
      } else {
        Write-Log -Message "-> already present in $rc"
      }
    }
  }
}

# Removes a directory from the user's PATH (every spelling of it) and from
# the current session. Used to clean up after a tool moved location, e.g.
# the old ~/.local/opt/<tool> default before INSTALL_DIR existed.
#   Windows: HKCU\Environment\Path.
#   Linux:   the `export PATH="$PATH:<dir>"` lines Add-UserPath wrote.
function Remove-UserPath {
  param([Parameter(Mandatory)][string]$Dir)

  if ($IsWindows) {
    $target = Get-NormalizedPathEntry $Dir
    $parts = Get-UserPathEntries
    $kept = @($parts | Where-Object { (Get-NormalizedPathEntry $_) -ne $target })
    if ($kept.Count -ne @($parts).Count) {
      Set-UserPathEntries -Entries $kept
      Write-Log -Message "Remove-UserPath: removed $(@($parts).Count - $kept.Count) entr(y/ies) for $Dir from HKCU\Environment\Path"
    }
    $env:Path = (($env:Path -split ";") | Where-Object { $_ -and (Get-NormalizedPathEntry $_) -ne $target }) -join ";"
  }
  if ($IsLinux) {
    foreach ($rc in @("$HOME/.profile", "$HOME/.bashrc")) {
      if (-not (Test-Path $rc)) { continue }
      $line = "export PATH=`"`$PATH:$Dir`""
      $content = Get-Content $rc
      if ($content -contains $line) {
        $content | Where-Object { $_ -ne $line } | Set-Content $rc
        Write-Log -Message "Remove-UserPath: removed $Dir from $rc"
      }
    }
    $env:Path = (($env:Path -split ":") | Where-Object { $_ -and $_ -ne $Dir }) -join ":"
  }
}

# Canonical form of a path for comparisons: full path, no trailing
# separator. On Windows also: environment variables expanded, "/" turned
# into "\", lowercased (Windows paths are case-insensitive). Linux paths
# are case-sensitive and "\" is a valid file name character there, so they
# are left alone.
function Get-NormalizedPathEntry {
  param([Parameter(Mandatory)][AllowEmptyString()][string]$Entry)
  if (-not $Entry.Trim()) { return "" }
  if ($IsWindows) {
    $expanded = [Environment]::ExpandEnvironmentVariables($Entry.Trim()) -replace "/", "\"
    try { $expanded = [System.IO.Path]::GetFullPath($expanded) } catch { }
    return $expanded.TrimEnd("\").ToLowerInvariant()
  }
  $full = $Entry.Trim()
  try { $full = [System.IO.Path]::GetFullPath($full) } catch { }
  return ($full.Length -gt 1) ? $full.TrimEnd("/") : $full
}

# Full path of the executable a NEW shell would run for $Name, or $null.
# Windows: walks the PATH a new process gets (machine entries first, then
# user, read from the registry) instead of this process's $env:Path, which
# can be stale or extended in ways a new terminal never sees. That is what
# catches an older copy elsewhere on PATH shadowing the one just installed.
# Linux: the PATH comes from shell profiles, so this process's $env:Path is
# used.
function Resolve-CommandOnNewShell {
  param([Parameter(Mandatory)][string]$Name)

  if ($IsWindows) {
    $machine = [Environment]::GetEnvironmentVariable("Path", "Machine") -split ";"
    $exts = @(".exe", ".cmd", ".bat", ".com")
    foreach ($entry in @($machine) + @(Get-UserPathEntries)) {
      if (-not $entry.Trim()) { continue }
      $dir = [Environment]::ExpandEnvironmentVariables($entry.Trim())
      foreach ($ext in $exts) {
        $candidate = Join-Path $dir "$Name$ext"
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
      }
    }
    return $null
  }
  $cmd = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  return $cmd ? $cmd.Source : $null
}

# Windows only. The user PATH entries exactly as stored, WITHOUT expanding
# %VARIABLES% (the Environment API expands them, and writing that back
# would replace e.g. %USERPROFILE% with a fixed path).
function Get-UserPathEntries {
  $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment")
  try {
    $raw = $key.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
  } finally {
    $key.Close()
  }
  return @($raw -split ";" | Where-Object { $_.Trim() })
}

# Windows only. Writes the user PATH back, keeping it REG_EXPAND_SZ so
# %VARIABLES% keep working, then broadcasts WM_SETTINGCHANGE (via a no-op
# Environment API write) so new processes see the change without a logoff.
function Set-UserPathEntries {
  param([Parameter(Mandatory)][AllowEmptyCollection()][string[]]$Entries)
  $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
  try {
    $key.SetValue("Path", ($Entries -join ";"), [Microsoft.Win32.RegistryValueKind]::ExpandString)
  } finally {
    $key.Close()
  }
  [Environment]::SetEnvironmentVariable("DEVENV_PATH_REFRESH", $null, "User")
}

# True if $Source and $Target are files with identical content (compared
# by hash) or directories whose files all match (same relative paths, same
# hashes). False if $Target doesn't exist, or differs in any way. Used by
# Sync-DotLink to decide whether a link needs (re)deploying at all.
#
# -Force / -LiteralPath everywhere on purpose: on Linux EVERY target this
# repo deploys is a dotfile (~/.gitconfig, ~/.config/...), and PowerShell
# treats a leading-dot name as "hidden" - so a bare `Get-Item ~/.gitconfig`
# throws "Could not find item" and a bare `Get-ChildItem -Recurse` silently
# skips every dotfile inside a synced folder. Test-Path still finds hidden
# items without -Force; Get-Item / Get-ChildItem do not.
function Test-DotLinkUpToDate {
  param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$Target
  )
  if (-not (Test-Path -LiteralPath $Target)) { return $false }

  $sourceIsDir = (Get-Item -Force -LiteralPath $Source).PSIsContainer
  $targetIsDir = (Get-Item -Force -LiteralPath $Target).PSIsContainer
  if ($sourceIsDir -ne $targetIsDir) { return $false }

  if (-not $sourceIsDir) {
    return (Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $Target).Hash
  }

  $sourceFiles = @(Get-ChildItem -Path $Source -Recurse -File -Force)
  $targetFiles = @(Get-ChildItem -Path $Target -Recurse -File -Force)
  if ($sourceFiles.Count -ne $targetFiles.Count) { return $false }

  foreach ($sf in $sourceFiles) {
    $relative = $sf.FullName.Substring($Source.Length).TrimStart('\', '/')
    $tf = Join-Path $Target $relative
    if (-not (Test-Path -LiteralPath $tf)) { return $false }
    if ((Get-FileHash -LiteralPath $sf.FullName).Hash -ne (Get-FileHash -LiteralPath $tf).Hash) { return $false }
  }
  return $true
}

# Deploys ONE config file/folder by COPYING (not symlinking) $Source onto
# $Target (accepts "~/..." - expanded against the current OS's home dir).
# Every tool's install.ps1 calls this directly for whatever config it owns
# - there's no repo-wide manifest of links to auto-discover, each script
# just declares its own.
#
# Copying, not symlinking: a real symlink needs either Windows Developer
# Mode (itself needs admin to turn on) or same-volume hard links/junctions
# (which fail the moment the dotfiles repo and $HOME are on different
# drives - an ordinary setup, not an edge case). Copying works everywhere
# with no admin and across drives, at the cost of live sync: editing a
# tracked file in this repo needs another Sync-DotLink call (i.e. another
# bootstrap run) to reach the deployed copy.
#
# Behavior per call:
#   - Target missing entirely -> just copy, nothing to back up.
#   - Target already matches Source (Test-DotLinkUpToDate) -> skip
#     entirely, so re-running this on an unchanged repo doesn't churn out
#     a fresh backup and a fresh copy every single time.
#   - Target exists and differs -> back it up to
#     <BackupDir>/<timestamp>/<same relative path under home> first (never
#     silently discard whatever was actually there, whether that's the
#     user's own pre-existing file or a stale previous deploy from before
#     the repo's tracked version changed), then copy the current source
#     over it.
function Sync-DotLink {
  param(
    [Parameter(Mandatory)][string]$Source,
    [Parameter(Mandatory)][string]$Target,
    [Parameter(Mandatory)][string]$BackupDir
  )

  $homeDir = Get-HomeDir

  # Call sites write $Target as "~/some/relative/path" using "/" regardless
  # of OS (it reads better than picking a separator per call site) - so
  # normalize to this OS's separator before Join-Path, otherwise Windows
  # ends up with a backslash home dir plus a literal "/" splice.
  $resolvedTarget = $Target
  if ($Target.StartsWith("~")) {
    $relative = ($Target.Substring(1).TrimStart('/', '\')) -replace '[\\/]', [System.IO.Path]::DirectorySeparatorChar
    $resolvedTarget = Join-Path $homeDir $relative
  }

  if (-not (Test-Path -LiteralPath $Source)) {
    Write-Log -Level "WARN" -Message "Sync-DotLink source $Source does not exist - skipping"
    return
  }

  if (Test-DotLinkUpToDate -Source $Source -Target $resolvedTarget) {
    Write-Log -Message "$resolvedTarget already matches $Source - skipping"
    return
  }

  if (Test-Path -LiteralPath $resolvedTarget) {
    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    # Mirrors $resolvedTarget's path under $homeDir into <BackupDir>/<timestamp>/...
    # so a backup's location tells you where it came from. Some callers
    # (e.g. neovim/install.ps1, via $env:XDG_CONFIG_HOME) pass an
    # already-resolved Target that isn't guaranteed to live under $homeDir -
    # Substring would throw or produce a nonsense path in that case, so fall
    # back to just the leaf name instead of assuming the prefix matches.
    $relative = $resolvedTarget.StartsWith($homeDir) ? $resolvedTarget.Substring($homeDir.Length).TrimStart('/', '\') : (Split-Path -Leaf $resolvedTarget)
    $backupPath = Join-Path $BackupDir $timestamp $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Write-Log -Message "Backing up existing $resolvedTarget -> $backupPath"
    Move-Item -Path $resolvedTarget -Destination $backupPath -Force
  }

  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $resolvedTarget) | Out-Null
  Write-Log -Message "Copying $Source -> $resolvedTarget"
  Copy-Item -Path $Source -Destination $resolvedTarget -Recurse -Force
}

# Sets a few top-level keys in a JSON settings file the user also edits by
# hand (VS Code / RSCode settings.json), unlike Sync-DotLink, which owns the
# whole file. Keys not in $Values are kept. JSONC (comments, trailing
# commas) is read fine by pwsh7, but the rewrite drops comments, so the
# file is rewritten only when a value differs, and backed up first to
# <BackupDir>/<timestamp>/<path under home> (as Sync-DotLink does).
# A file that does not parse is left untouched with a WARN.
# Returns $true when the file holds the values afterwards.
function Set-JsonSettingValues {
  param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][System.Collections.IDictionary]$Values,
    [Parameter(Mandatory)][string]$BackupDir,
    [Parameter(Mandatory)][string]$Tag
  )
  $settings = [ordered]@{}
  if (Test-Path $Path) {
    $raw = Get-Content -Path $Path -Raw
    if (-not [string]::IsNullOrWhiteSpace($raw)) {
      try {
        $settings = $raw | ConvertFrom-Json -AsHashtable -Depth 64
      } catch {
        Write-Log -Tag $Tag -Level "WARN" -Message "$Path does not parse ($($_.Exception.Message)) - left untouched; set $(@($Values.Keys) -join ', ') by hand"
        return $false
      }
    }
  }

  $changed = @()
  foreach ($key in $Values.Keys) {
    $want = ConvertTo-Json -InputObject $Values[$key] -Compress -Depth 64
    $have = if ($settings.Contains($key)) { ConvertTo-Json -InputObject $settings[$key] -Compress -Depth 64 } else { $null }
    if ($have -ne $want) {
      $settings[$key] = $Values[$key]
      $changed += $key
    }
  }
  if ($changed.Count -eq 0) {
    Write-Log -Tag $Tag -Message "OK $Path already has $(@($Values.Keys) -join ', ')"
    return $true
  }

  if (Test-Path $Path) {
    $relative = [System.IO.Path]::GetRelativePath((Get-HomeDir), $Path)
    if ($relative.StartsWith("..") -or [System.IO.Path]::IsPathRooted($relative)) { $relative = Split-Path -Leaf $Path }
    $backupPath = Join-Path $BackupDir (Get-Date -Format "yyyyMMdd-HHmmss") $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Copy-Item -Path $Path -Destination $backupPath -Force
    Write-Log -Tag $Tag -Message "Backed up $Path -> $backupPath (comments are not kept by the rewrite)"
  } else {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path) | Out-Null
  }
  [System.IO.File]::WriteAllText($Path, ($settings | ConvertTo-Json -Depth 64), [System.Text.UTF8Encoding]::new($false))
  Write-Log -Tag $Tag -Message "SET $($changed -join ', ') in $Path"
  return $true
}

# Java extensions for VS Code-family editors (vscode/, rscode/). All five
# are on the VS Code Marketplace and on Open VSX (RSCode's gallery).
$script:EditorJavaExtensions = @(
  "redhat.java",
  "vscjava.vscode-maven",
  "vscjava.vscode-java-debug",
  "vscjava.vscode-java-test",
  "vscjava.vscode-java-dependency"
)

# Installed JDK majors, ascending: @{ Major = 21; Path = <link> }. Mirrors
# neovim/config/lua/plugins/java.lua: mise's per-major links `temurin-<N>`
# and `local-<N>` under <mise data>/installs/java (MISE_DATA_DIR, else
# XDG_DATA_HOME/mise, else ~/.local/share/mise), `local-<N>` wins for its
# major, and an entry counts only when bin/java(.exe) exists through it.
function Get-InstalledJdks {
  $data = $env:MISE_DATA_DIR
  if (-not $data) {
    $data = if ($env:XDG_DATA_HOME) { Join-Path $env:XDG_DATA_HOME "mise" } else { Join-Path (Get-HomeDir) ".local" "share" "mise" }
  }
  $dir = Join-Path $data "installs" "java"
  if (-not (Test-Path $dir)) { return @() }
  $exe = if ($IsWindows) { "java.exe" } else { "java" }
  $byMajor = @{}
  foreach ($entry in Get-ChildItem -Path $dir -Directory) {
    if ($entry.Name -notmatch '^(temurin|local)-(\d+)$') { continue }
    $kind = $Matches[1]
    $major = [int]$Matches[2]
    if (-not (Test-Path (Join-Path $entry.FullName "bin" $exe))) { continue }
    if ($byMajor.ContainsKey($major) -and $kind -ne "local") { continue }
    $byMajor[$major] = @{ Major = $major; Path = $entry.FullName }
  }
  return @($byMajor.Keys | Sort-Object | ForEach-Object { $byMajor[$_] })
}

# The redhat.java settings this repo owns, from the installed JDKs: every
# major as a runtime (JavaSE-1.8 for 8), the default = the one JAVA_HOME
# points at (else the highest); jdtls on the highest JDK >= 21 (when none,
# the key is left out and redhat.java uses its embedded JRE); jdtls heap from
# JDTLS_XMX (default 1G, as in Neovim) on vscode-java's default JVM flags;
# LightWeight launch mode (syntax only, no Maven import, until "Switch to
# Standard Mode"); Red Hat telemetry off.
function Get-EditorJavaSettings {
  $settings = [ordered]@{
    "java.server.launchMode"   = "LightWeight"
    "redhat.telemetry.enabled" = $false
  }
  $xmx = if ($env:JDTLS_XMX) { $env:JDTLS_XMX } else { "1G" }
  $settings["java.jdt.ls.vmargs"] = "-XX:+UseParallelGC -XX:GCTimeRatio=4 -XX:AdaptiveSizePolicyWeight=90 -Dsun.zip.disableMemoryMapping=true -Xmx$xmx -Xms100m -Xlog:disable"

  $jdks = @(Get-InstalledJdks)
  if ($jdks.Count -eq 0) { return $settings }
  $defaultMajor = $jdks[-1].Major
  if ($env:JAVA_HOME) {
    $javaHome = [System.IO.Path]::GetFullPath($env:JAVA_HOME).TrimEnd('\', '/')
    $match = $jdks | Where-Object { [System.IO.Path]::GetFullPath($_.Path).TrimEnd('\', '/') -eq $javaHome } | Select-Object -First 1
    if ($match) { $defaultMajor = $match.Major }
  }
  $settings["java.configuration.runtimes"] = @($jdks | ForEach-Object {
      $runtime = [ordered]@{
        name = if ($_.Major -eq 8) { "JavaSE-1.8" } else { "JavaSE-$($_.Major)" }
        path = $_.Path
      }
      if ($_.Major -eq $defaultMajor) { $runtime["default"] = $true }
      $runtime
    })
  $launcher = $jdks | Where-Object { $_.Major -ge 21 } | Select-Object -Last 1
  if ($launcher) { $settings["java.jdt.ls.java.home"] = $launcher.Path }
  return $settings
}

# Installs the extensions in $Ids that `<Cli> --list-extensions` does not
# show, through the editor's own CLI (`code` / `rscode`), into its default
# profile. $CliArgs is prepended to every call (tests: --user-data-dir /
# --extensions-dir). One failed install is a WARN, the rest still run.
function Install-EditorExtensions {
  param(
    [Parameter(Mandatory)][string]$Cli,
    [Parameter(Mandatory)][string[]]$Ids,
    [string[]]$CliArgs = @(),
    [Parameter(Mandatory)][string]$Tag
  )
  $installed = @(& $Cli @CliArgs --list-extensions 2>$null | ForEach-Object { $_.Trim().ToLowerInvariant() })
  foreach ($id in $Ids) {
    if ($installed -contains $id.ToLowerInvariant()) {
      Write-Log -Tag $Tag -Message "OK extension $id installed"
      continue
    }
    try {
      Invoke-ExternalCommand -Exe $Cli -Arguments (@($CliArgs) + @("--install-extension", $id)) -Label "$Cli --install-extension $id"
    } catch {
      Write-Log -Tag $Tag -Level "WARN" -Message "Installing extension $id failed: $($_.Exception.Message)"
    }
  }
}

# Runs an external program (mise, git, apt-get, ...) and prints clear
# boundary markers around it, so it's unambiguous in the console where this
# repo's own log lines end and the program's OWN output begins - and
# exactly when that program started and finished. The program's
# stdout/stderr are left completely untouched (not captured, not piped,
# not prefixed) so its own live progress bars/spinners still render
# correctly; only the >>>/<<< lines around it come from us.
function Invoke-ExternalCommand {
  param(
    [Parameter(Mandatory)][string]$Exe,
    [string[]]$Arguments = @(),
    [string]$Label = $Exe   # short human name shown in the banners, e.g. "git clone LazyVim/starter"
  )

  $argString = ($Arguments -join " ")
  Write-Log -Tag "external" -Message "STARTING $Label"
  Write-Log -Tag "external" -Message "command: $Exe $argString"
  Write-Log -Tag "external" -Message "--- everything below, until the matching FINISHED line, is printed by $Exe itself, not by this repo's scripts ---"

  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  & $Exe @Arguments
  $exitCode = $LASTEXITCODE
  $sw.Stop()

  Write-Log -Tag "external" -Message "--- end of $Exe output ---"
  Write-Log -Tag "external" -Message "FINISHED $Label (exit code $exitCode, elapsed $([math]::Round($sw.Elapsed.TotalSeconds, 3))s)"

  if ($exitCode -ne 0) {
    throw "$Label exited with code $exitCode"
  }
}

# Sets a user-scope environment variable, persisted and in the current
# session.
#   Windows: HKCU\Environment (registry).
#   Linux:   ~/.profile (idempotent export line).
function Set-UserEnvVar {
  param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Value
  )
  Write-Log -Message "Set-UserEnvVar: $Name=$Value"

  if ($IsWindows) {
    [Environment]::SetEnvironmentVariable($Name, $Value, "User")
  }
  if ($IsLinux) {
    $rc = "$HOME/.profile"
    if (-not (Test-Path $rc)) { New-Item -ItemType File -Path $rc -Force | Out-Null }
    $marker = "export $Name="
    if (Select-String -Path $rc -Pattern ([regex]::Escape($marker)) -Quiet -ErrorAction SilentlyContinue) {
      # Replace the existing line so re-runs update the value instead of
      # accumulating duplicate exports.
      (Get-Content $rc) | ForEach-Object {
        if ($_ -match "^export $([regex]::Escape($Name))=") { "export $Name=`"$Value`"" } else { $_ }
      } | Set-Content $rc
      Write-Log -Message "-> updated existing export in $rc"
    } else {
      Add-Content -Path $rc -Value "`nexport $Name=`"$Value`""
      Write-Log -Message "-> appended new export to $rc"
    }
  }
  Set-Item -Path "Env:$Name" -Value $Value
}
