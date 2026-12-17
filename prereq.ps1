#Requires -Version 5.1
<#
  PREREQUISITE step for Windows. Runs under the stock Windows PowerShell 5.1
  that ships with every Windows 11 install - nothing else is guaranteed to
  exist yet on a brand new machine.

  Its ONLY job is to get PowerShell 7 (pwsh) installed. It does NOT run the
  tool installs: when it finishes, open a NEW terminal (so the updated PATH
  is picked up) and run main.ps1 - `pwsh ./main.ps1` for the interactive
  menu, or `pwsh ./main.ps1 -All` for everything. main.ps1 assumes pwsh7
  and is the single script (shared with Linux) that installs the tools,
  with no external orchestration tool involved.

  Lives at the repo root, so the repo root is simply this script's own
  directory.

  This script is intentionally self-contained (it does NOT dot-source
  common.ps1) because common.ps1 is written for pwsh7 - it uses the
  $IsWindows/$IsLinux automatic variables, which do not exist under Windows
  PowerShell 5.1 and would silently break the OS branching in every helper
  function. Duplicating this one small "download+extract pwsh7" block (and
  a matching small Write-Log) here is the one deliberate piece of
  duplication in this repo; everything past this point lives in exactly
  one place.
#>

$ErrorActionPreference = "Stop"

# Same "[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message" format (and same
# WARN=yellow/ERROR=red coloring) every other script in this repo uses
# (lib/common.ps1's Write-Log) - duplicated here in its own tiny form
# since this script can't dot-source common.ps1 (see the header comment
# above for why). Ternary/?? aren't available here (Windows PowerShell 5.1,
# not pwsh7), which is why this stays if/else instead of matching
# Write-Log's exact syntax.
function Write-Log {
  param(
    [Parameter(Mandatory)][string]$Message,
    [ValidateSet("INFO", "WARN", "ERROR")][string]$Level = "INFO"
  )
  $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
  $line = "[$timestamp] [$($Level.PadRight(5))] [prereq] $Message"
  if ($Level -eq "WARN") {
    Write-Host $line -ForegroundColor Yellow
  } elseif ($Level -eq "ERROR") {
    Write-Host $line -ForegroundColor Red
  } else {
    Write-Host $line
  }
}

Write-Log "Running under Windows PowerShell $($PSVersionTable.PSVersion) (this is expected - pwsh7 is not installed yet)"

$RepoRoot = $PSScriptRoot
Write-Log "Dotfiles repo: $RepoRoot"

# --- Step 0a: remove Mark of the Web from every script in the repo ---------
# A repo downloaded as a zip (or copied from another machine) has a
# Zone.Identifier alternate stream on each file, and RemoteSigned - set in
# step 6 below - refuses to run such unsigned scripts: the later
# `pwsh ./main.ps1` would be rejected. Unblock-File deletes that stream.
# No admin needed, it only touches files the current user owns.
$ps1Files = @(Get-ChildItem -LiteralPath $RepoRoot -Recurse -Force -File -Filter *.ps1 |
    Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' })
$blockedCount = 0
foreach ($f in $ps1Files) {
  try {
    $zone = Get-Item -LiteralPath $f.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue
    if ($zone) {
      $blockedCount++
      Unblock-File -LiteralPath $f.FullName
    }
  } catch { Write-Log -Level WARN "Could not unblock $($f.FullName): $($_.Exception.Message)" }
}
Write-Log "Unblocked $blockedCount of $($ps1Files.Count) .ps1 file(s) that carried Mark of the Web (Zone.Identifier)"

# --- Step 0b: application.properties - interactive configuration ------------
# Same file main.ps1 reads later via Get-BootstrapPaths - parsed by hand here
# since the common.ps1 helper is pwsh7-only and pwsh7 does not exist yet.
#
# Keys use a "<SECTION>__<KEY>" form; this script reads/asks only the WINDOWS__
# section (DOWNLOADS_DIR, INSTALL_DIR, BACKUP_DIR) plus GIT__NAME/GIT__EMAIL/GIT__SSL_VERIFY and JAVA__VERSIONS/JAVA__DEFAULT.
# ALL EIGHT are required (non-empty) - main.ps1 refuses to run otherwise. Two more
# keys, JAVA__LOCAL_PATHS and MAVEN__LOCAL_PATH, are OPTIONAL (may be empty or absent).
# When non-empty each path must exist and hold bin/java(.exe) / bin/mvn(.cmd); no
# versions are detected here (java/install.ps1 and maven/install.ps1 do that).
# A third optional key, FOLDER__SHORTCUTS, only has its path SHAPES validated here
# (absolute Windows path or "~"); yazi/install.ps1 skips folders that don't exist.
# A fourth optional key, CORPORATE__RESTRICTED, is true or false (empty = false):
# true marks a corporate machine (antivirus/EDR, restricted permissions) where
# WezTerm is not installed and is removed by its stage instead.
# Each path is an absolute Windows path (e.g. "D:\tools\download") or a
# relative fragment joined with %USERPROFILE% - see
# application.properties.sample for the full explanation.
#
# Interactive session (a real console, stdin not redirected):
#   - file missing: ask for the eight values (Enter = the [default] shown),
#     then GENERATE the file: header + only the WINDOWS__ block + GIT__ block + JAVA__ block;
#   - file present: any missing/empty/invalid required key is asked first;
#     then the resolved settings are shown with "Use these settings?
#     [Y/n/e]" (e = edit: same questions, current values as defaults). The
#     file is always rebuilt from the known keys, so other-OS/unknown keys
#     are dropped (announced first) and the result is exactly one OS block.
# Non-interactive: no prompts - the file is generated with the sample's
# defaults when missing (empty git identity), an existing one is left
# untouched (WARN if it has other-OS/unknown keys), and the script FAILS
# listing the required keys still empty.
# Test hook: DEVENV_FORCE_INTERACTIVE=1 forces the interactive path even
# with piped stdin (used to script answers in tests).
$PathKeys = @("WINDOWS__DOWNLOADS_DIR", "WINDOWS__INSTALL_DIR", "WINDOWS__BACKUP_DIR")
$JavaKeys = @("JAVA__VERSIONS", "JAVA__DEFAULT")
$RequiredKeys = $PathKeys + @("GIT__NAME", "GIT__EMAIL", "GIT__SSL_VERIFY") + $JavaKeys
# The ONLY keys allowed to be empty/absent: local JDK homes (";"-separated), a
# local Maven home (empty = download them with mise instead) and FOLDER__SHORTCUTS
# (";"-separated folders for yazi's "g 1".."g 9"; empty = no shortcuts).
# CORPORATE__RESTRICTED is optional too: true/false, empty = false.
$OptionalKeys = @("JAVA__LOCAL_PATHS", "MAVEN__LOCAL_PATH", "FOLDER__SHORTCUTS", "CORPORATE__RESTRICTED")
$KnownKeys = $RequiredKeys + $OptionalKeys

# Parses a JAVA__VERSIONS value ("8, 11,17") into a sorted, de-duplicated
# int[]; $null when empty or when any entry is not a positive integer.
function Get-JavaVersionList {
  param([string]$Value)
  if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
  $list = @()
  foreach ($part in ($Value -split ',')) {
    $p = $part.Trim()
    if ($p -notmatch '^[1-9][0-9]{0,3}$') { return $null }
    $list += [int]$p
  }
  return [int[]]@($list | Sort-Object -Unique)
}

# Error message for an OPTIONAL local-path value ($Exe = "java.exe" / "mvn.cmd"),
# or $null when it is empty or every ";"-separated path is an existing absolute
# Windows path holding bin\$Exe. Versions are NOT detected here (java/install.ps1 does).
function Get-LocalPathListError {
  param([string]$Value, [string]$Exe)
  foreach ($part in ($Value -split ';')) {
    $p = $part.Trim().Trim('"').Trim()
    if (-not $p) { continue }
    if ($p -match '^/') { return "'$p' looks like a Linux absolute path. Use a Windows path (e.g. C:\developmentApps\...)." }
    if (-not (($p -match '^[A-Za-z]:[\\/]') -or ($p -match '^\\\\'))) { return "'$p' must be an absolute Windows path (X:\... or \\server\share)." }
    if (-not (Test-Path -LiteralPath $p -PathType Container)) { return "'$p' does not exist or is not a folder." }
    if (-not (Test-Path -LiteralPath (Join-Path $p (Join-Path "bin" $Exe)) -PathType Leaf)) { return "'$p' has no bin\$Exe - it is not a valid home." }
  }
  return $null
}

# Error message for an OPTIONAL FOLDER__SHORTCUTS value, or $null when it is empty
# or every ";"-separated entry is "~", "~/..." or an absolute Windows path
# (X:\... or \\server\share). Existence is NOT checked.
function Get-ShortcutListError {
  param([string]$Value)
  foreach ($part in ($Value -split ';')) {
    $p = $part.Trim().Trim('"').Trim()
    if (-not $p) { continue }
    if ($p -match '^~([\\/]|$)') { continue }
    if (($p -match '^[A-Za-z]:[\\/]') -or ($p -match '^\\\\')) { continue }
    if ($p -match '^/') { return "'$p' looks like a Linux absolute path. Use a Windows path (e.g. D:\projects) or start with ~." }
    return "'$p' must be an absolute Windows path (X:\... or \\server\share) or start with ~ (your home folder)."
  }
  return $null
}

function Test-InteractiveSession {
  if ($env:DEVENV_FORCE_INTERACTIVE -eq "1") { return $true }
  return ([Environment]::UserInteractive -and -not [Console]::IsInputRedirected)
}

# Returns an error message when $Value is not a valid Windows path shape
# (relative fragment, X:\ / X:/ drive path or \\server\share), else $null.
function Get-WindowsPathShapeError {
  param([string]$Value)
  if (($Value -match '^[A-Za-z]:[\\/]') -or ($Value -match '^\\\\')) { return $null }
  if ($Value -match '^/') { return "'$Value' looks like a Linux absolute path. Use a Windows path (e.g. D:\tools\...) or a path relative to your home folder." }
  if ($Value -match '^\\') { return "'$Value' is rooted but has no drive letter. Use X:\... , \\server\share or a path relative to your home folder." }
  if ($Value -match '^[A-Za-z]:') { return "'$Value' is a drive-relative path. Use X:\... or a path relative to your home folder." }
  return $null
}

function Resolve-ConfiguredPathWindows {
  param([string]$Value, [string]$HomeDir, [string]$KeyName)
  $shapeError = Get-WindowsPathShapeError -Value $Value
  if ($shapeError) { throw "$KeyName is invalid: $shapeError" }
  if (($Value -match '^[A-Za-z]:[\\/]') -or ($Value -match '^\\\\')) { return $Value }
  return Join-Path $HomeDir $Value
}

# Creates $Dir (no admin) and proves it is writable. Returns $null on
# success, else the error message.
function Test-DirectoryWritable {
  param([string]$Dir)
  try {
    New-Item -ItemType Directory -Force -Path $Dir -ErrorAction Stop | Out-Null
    $probe = Join-Path $Dir (".devenv-write-test-" + [guid]::NewGuid().ToString("N"))
    [System.IO.File]::WriteAllText($probe, "x")
    Remove-Item -LiteralPath $probe -Force -ErrorAction Stop
    return $null
  } catch {
    return $_.Exception.Message
  }
}

function Read-Answer {
  param([string]$Prompt, [string]$Default)
  # Plain Write-Host on purpose: this is a question, not a log line.
  if ($Default) { Write-Host "$Prompt [$Default]: " -NoNewline } else { Write-Host "${Prompt}: " -NoNewline }
  $line = [Console]::In.ReadLine()
  if ($null -eq $line) { throw "Input closed before the configuration questions were answered" }
  $line = $line.Trim()
  if ($line -eq "") { return $Default }
  return $line
}

function Read-PathSetting {
  param([string]$Key, [string]$Default)
  while ($true) {
    $answer = Read-Answer -Prompt $Key -Default $Default
    if ([string]::IsNullOrWhiteSpace($answer)) { Write-Log -Level WARN "$Key is required and cannot be empty."; continue }
    $shapeError = Get-WindowsPathShapeError -Value $answer
    if ($shapeError) { Write-Log -Level WARN "${Key}: $shapeError"; continue }
    $resolved = Resolve-ConfiguredPathWindows -Value $answer -HomeDir $env:USERPROFILE -KeyName $Key
    $dirError = Test-DirectoryWritable -Dir $resolved
    if ($dirError) { Write-Log -Level WARN "${Key}: cannot create/write '$resolved': $dirError"; continue }
    Write-Log "$Key -> $resolved"
    return $answer
  }
}

# Asks only for $Keys (in order); every answer must be non-empty and valid.
function Read-ConfigSettings {
  param([string[]]$Keys, [hashtable]$Defaults)
  $result = [ordered]@{}
  foreach ($key in $Keys) {
    if ($key -eq "CORPORATE__RESTRICTED") {
      # Optional: Enter = the shown default (empty when there is none), "-" clears it.
      while ($true) {
        $v = ([string](Read-Answer -Prompt "CORPORATE__RESTRICTED (optional: true = corporate machine with antivirus/EDR or restricted permissions, WezTerm is not installed and is removed; false or empty = no; Enter = keep, - clears)" -Default $Defaults[$key])).ToLowerInvariant()
        if ($v -eq "-") { $v = "" }
        if ($v -and $v -notin @("true", "false")) { Write-Log -Level WARN "CORPORATE__RESTRICTED '$v' must be true, false or empty."; continue }
        $result[$key] = $v
        break
      }
    } elseif ($key -eq "FOLDER__SHORTCUTS") {
      # Optional: Enter = the shown default (empty when there is none), "-" clears it.
      while ($true) {
        $v = Read-Answer -Prompt "FOLDER__SHORTCUTS (optional: up to 9 folders for yazi's g 1..g 9 and nav's t, separated by semicolons; absolute or ~; Enter = none/keep, - clears)" -Default $Defaults[$key]
        if ($v -eq "-") { $v = "" }
        $err = Get-ShortcutListError -Value $v
        if ($err) { Write-Log -Level WARN "${key}: $err"; continue }
        $result[$key] = $v
        break
      }
    } elseif ($OptionalKeys -contains $key) {
      # Optional: Enter = the shown default (empty when there is none), "-" clears it.
      $isJava = $key -eq "JAVA__LOCAL_PATHS"
      $exe = if ($isJava) { "java.exe" } else { "mvn.cmd" }
      $what = if ($isJava) { "existing JDK homes, separated by semicolons" } else { "an existing Maven home" }
      while ($true) {
        $v = Read-Answer -Prompt "$key (optional: $what; Enter = none/keep, - clears)" -Default $Defaults[$key]
        if ($v -eq "-") { $v = "" }
        $err = Get-LocalPathListError -Value $v -Exe $exe
        if ($err) { Write-Log -Level WARN "${key}: $err"; continue }
        $result[$key] = $v
        break
      }
    } elseif ($PathKeys -contains $key) {
      $result[$key] = Read-PathSetting -Key $key -Default $Defaults[$key]
    } elseif ($key -eq "JAVA__VERSIONS") {
      while ($true) {
        $v = Read-Answer -Prompt "JAVA__VERSIONS (comma-separated Temurin majors)" -Default $Defaults[$key]
        $list = Get-JavaVersionList -Value $v
        if (-not $list) { Write-Log -Level WARN "JAVA__VERSIONS '$v' must be a comma-separated list of positive integers (e.g. 8,11,17,21,25)."; continue }
        $result[$key] = ($list -join ",")
        break
      }
    } elseif ($key -eq "JAVA__DEFAULT") {
      # The list it must belong to: the answer just given, else the file's.
      $versionsRaw = $Defaults["JAVA__VERSIONS"]
      if ($result.Contains("JAVA__VERSIONS")) { $versionsRaw = $result["JAVA__VERSIONS"] }
      $list = Get-JavaVersionList -Value $versionsRaw
      $def = $Defaults[$key]
      if ($list -and ($def -notmatch '^[0-9]+$' -or $list -notcontains [int]$def)) {
        $def = [string]($list | Select-Object -Last 1)
        $sampleDef = $Defaults["__SAMPLE_JAVA__DEFAULT"]
        if ($sampleDef -match '^[0-9]+$' -and $list -contains [int]$sampleDef) { $def = $sampleDef }
      }
      while ($true) {
        $v = Read-Answer -Prompt "JAVA__DEFAULT (system default, one of the versions)" -Default $def
        if ($v -notmatch '^[1-9][0-9]{0,3}$') { Write-Log -Level WARN "JAVA__DEFAULT '$v' must be a positive integer."; continue }
        if ($list -and ($list -notcontains [int]$v)) { Write-Log -Level WARN "JAVA__DEFAULT $v is not in JAVA__VERSIONS ($($list -join ','))."; continue }
        $result[$key] = $v
        break
      }
    } elseif ($key -eq "GIT__NAME") {
      while ($true) {
        $v = Read-Answer -Prompt "GIT__NAME (your git user.name)" -Default $Defaults[$key]
        if ([string]::IsNullOrWhiteSpace($v)) { Write-Log -Level WARN "GIT__NAME is required and cannot be empty."; continue }
        $result[$key] = $v
        break
      }
    } elseif ($key -eq "GIT__SSL_VERIFY") {
      $def = if ($Defaults[$key] -match '^(?i:true|false)$') { $Defaults[$key].ToLowerInvariant() } else { "true" }
      while ($true) {
        $v = (Read-Answer -Prompt "GIT__SSL_VERIFY (verify git HTTPS certificates: true or false)" -Default $def).ToLowerInvariant()
        if ($v -notin @("true", "false")) { Write-Log -Level WARN "GIT__SSL_VERIFY '$v' must be true or false."; continue }
        if ($v -eq "false") { Write-Log -Level WARN "GIT__SSL_VERIFY=false turns OFF certificate verification for EVERY git HTTPS remote: credentials and code become exposed to man-in-the-middle attacks. Prefer the Windows certificate store, http.sslCAInfo or a per-host override (see git/README.md)." }
        $result[$key] = $v
        break
      }
    } else {
      while ($true) {
        $v = Read-Answer -Prompt "GIT__EMAIL (your git user.email)" -Default $Defaults[$key]
        if ([string]::IsNullOrWhiteSpace($v)) { Write-Log -Level WARN "GIT__EMAIL is required and cannot be empty."; continue }
        if ($v -notmatch '@') { Write-Log -Level WARN "GIT__EMAIL '$v' must contain '@'."; continue }
        $result[$key] = $v
        break
      }
    }
  }
  return $result
}

# Builds the WHOLE file from the known keys: a short header, only THIS OS's
# block and the GIT block - so the result is always exactly one OS block.
# (Never edited in place; unknown/other-OS keys and old comments are dropped.)
function New-ConfigText {
  param($Values)
  $lines = @(
    "# Per-machine configuration, generated by prereq.ps1 (Windows). Gitignored.",
    "# Edit the values by hand, or re-run prereq.ps1 to be asked again.",
    "# Format: KEY=value, no quoting. Paths are relative to your home folder or",
    "# absolute for this OS. Every value is required. Full documentation of every",
    "# key: application.properties.sample.",
    "",
    "# Where downloaded archives are kept.",
    "WINDOWS__DOWNLOADS_DIR=$($Values['WINDOWS__DOWNLOADS_DIR'])",
    "# Where portable tools are extracted (one subfolder per tool).",
    "WINDOWS__INSTALL_DIR=$($Values['WINDOWS__INSTALL_DIR'])",
    "# Where config files are moved before this repo overwrites them.",
    "WINDOWS__BACKUP_DIR=$($Values['WINDOWS__BACKUP_DIR'])",
    "",
    "# Git identity, written to ~/.gitconfig.local by git/install.ps1.",
    "GIT__NAME=$($Values['GIT__NAME'])",
    "GIT__EMAIL=$($Values['GIT__EMAIL'])",
    "# true|false. false turns OFF TLS certificate verification for every git",
    "# HTTPS remote (http.sslVerify=false in ~/.gitconfig.local): man-in-the-middle risk.",
    "GIT__SSL_VERIFY=$(([string]$Values['GIT__SSL_VERIFY']).ToLowerInvariant())",
    "",
    "# JDKs java/install.ps1 installs (Temurin majors, comma-separated) and the",
    "# one that is the system default (must be in the list). Same on every OS.",
    "JAVA__VERSIONS=$($Values['JAVA__VERSIONS'])",
    "JAVA__DEFAULT=$($Values['JAVA__DEFAULT'])",
    "# OPTIONAL (may be empty = download): existing JDK homes, separated by ;",
    "# Each major must be in JAVA__VERSIONS. Example: C:\developmentApps\jdk-21.0.2",
    "JAVA__LOCAL_PATHS=$($Values['JAVA__LOCAL_PATHS'])",
    "",
    "# OPTIONAL (may be empty = download): an existing Maven home.",
    "MAVEN__LOCAL_PATH=$($Values['MAVEN__LOCAL_PATH'])",
    "",
    "# OPTIONAL (may be empty = none): up to 9 folders for yazi's g 1 .. g 9 and nav's t,",
    "# separated by ; - each absolute or starting with ~ (home). Example: ~/projects;D:\work",
    "FOLDER__SHORTCUTS=$($Values['FOLDER__SHORTCUTS'])",
    "",
    "# OPTIONAL (may be empty = false): true on a corporate machine (antivirus/EDR,",
    "# restricted permissions) - WezTerm is then not installed, and removed if present.",
    "CORPORATE__RESTRICTED=$(([string]$Values['CORPORATE__RESTRICTED']).ToLowerInvariant())",
    ""
  )
  return ($lines -join "`n")
}

# UTF-8 WITHOUT BOM (Set-Content -Encoding UTF8 on 5.1 would add one).
function Write-ConfigFile {
  param([string]$Path, [string]$Text)
  [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

# Required values to save: $Answers over what $Config already holds.
function Save-ConfigValues {
  param([string]$Path, [hashtable]$Config, $Answers)
  $values = [ordered]@{}
  foreach ($key in $KnownKeys) {
    if ($Answers -and $Answers.Contains($key)) { $values[$key] = $Answers[$key] } else { $values[$key] = $Config[$key] }
  }
  Write-ConfigFile -Path $Path -Text (New-ConfigText -Values $values)
}

# Keys in the file that are not this OS's block, GIT__* or JAVA__* (the other OS's
# block, or anything unknown) - they are dropped whenever the file is rewritten.
function Get-ExtraConfigKeys {
  param([hashtable]$Config)
  return @($Config.Keys | Where-Object { $KnownKeys -notcontains $_ } | Sort-Object)
}

function Read-ConfigFile {
  param([string]$Path)
  $values = @{}
  foreach ($l in ([System.IO.File]::ReadAllLines($Path))) {
    if ($l -match '^\s*#' -or $l -match '^\s*$') { continue }
    if ($l -match '^\s*([A-Za-z0-9_]+)\s*=(.*)$') { $values[$matches[1]] = $matches[2].Trim() }
  }
  return $values
}

# Required keys that are absent/empty (or, for paths/email, invalid).
function Get-InvalidConfigKeys {
  param([hashtable]$Config, [switch]$AskAbsentOptional)
  $bad = @()
  # Optional keys: empty is fine; a non-empty one must pass validation. With
  # -AskAbsentOptional (interactive) a key missing from the file is asked once.
  foreach ($key in $OptionalKeys) {
    if (-not $Config.ContainsKey($key)) { if ($AskAbsentOptional) { $bad += $key }; continue }
    if ($key -eq "FOLDER__SHORTCUTS") { if (Get-ShortcutListError -Value $Config[$key]) { $bad += $key }; continue }
    if ($key -eq "CORPORATE__RESTRICTED") { if ($Config[$key] -and $Config[$key] -notmatch '^(?i:true|false)$') { $bad += $key }; continue }
    $exe = if ($key -eq "JAVA__LOCAL_PATHS") { "java.exe" } else { "mvn.cmd" }
    if (Get-LocalPathListError -Value $Config[$key] -Exe $exe) { $bad += $key }
  }
  foreach ($key in $RequiredKeys) {
    $v = $Config[$key]
    if ([string]::IsNullOrWhiteSpace($v)) { $bad += $key; continue }
    if (($PathKeys -contains $key) -and (Get-WindowsPathShapeError -Value $v)) { $bad += $key; continue }
    if (($key -eq "GIT__EMAIL") -and ($v -notmatch '@')) { $bad += $key; continue }
    if (($key -eq "GIT__SSL_VERIFY") -and ($v -notmatch '^(?i:true|false)$')) { $bad += $key; continue }
    if ($key -eq "JAVA__VERSIONS" -and -not (Get-JavaVersionList -Value $v)) { $bad += $key; continue }
    if ($key -eq "JAVA__DEFAULT") {
      if ($v -notmatch '^[1-9][0-9]{0,3}$') { $bad += $key; continue }
      $list = Get-JavaVersionList -Value $Config["JAVA__VERSIONS"]
      if ($list -and ($list -notcontains [int]$v)) { $bad += $key }
    }
  }
  return $bad
}

function Get-GitConfigValue {
  param([string]$Name)
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return "" }
  try {
    $v = & git config --global $Name 2>$null
    if ($v) { return ([string]($v | Select-Object -First 1)).Trim() }
  } catch { }
  return ""
}

$configPath = Join-Path $RepoRoot "application.properties"
$samplePath = Join-Path $RepoRoot "application.properties.sample"
$interactive = Test-InteractiveSession

# Defaults shown in brackets: current file value, else the sample's (paths) or
# `git config --global` (git identity).
function Get-PromptDefaultsFromSample {
  $sample = Read-ConfigFile -Path $samplePath
  $defaults = @{}
  foreach ($key in $KnownKeys) { $defaults[$key] = $sample[$key] }
  $defaults["__SAMPLE_JAVA__DEFAULT"] = $sample["JAVA__DEFAULT"]
  return $defaults
}

function Get-PromptDefaults {
  param([hashtable]$Config)
  $defaults = @{}
  $sample = Read-ConfigFile -Path $samplePath
  foreach ($key in $KnownKeys) { $defaults[$key] = $Config[$key] }
  foreach ($key in $PathKeys) {
    if ([string]::IsNullOrWhiteSpace($defaults[$key]) -or (Get-WindowsPathShapeError -Value $defaults[$key])) { $defaults[$key] = $sample[$key] }
  }
  $defaults["__SAMPLE_JAVA__DEFAULT"] = $sample["JAVA__DEFAULT"]
  if (-not (Get-JavaVersionList -Value $defaults["JAVA__VERSIONS"])) { $defaults["JAVA__VERSIONS"] = $sample["JAVA__VERSIONS"] }
  if ($defaults["GIT__SSL_VERIFY"] -notmatch '^(?i:true|false)$') { $defaults["GIT__SSL_VERIFY"] = "true" }
  if ([string]::IsNullOrWhiteSpace($defaults["GIT__NAME"])) { $defaults["GIT__NAME"] = Get-GitConfigValue -Name "user.name" }
  if ([string]::IsNullOrWhiteSpace($defaults["GIT__EMAIL"])) { $defaults["GIT__EMAIL"] = Get-GitConfigValue -Name "user.email" }
  return $defaults
}

if (-not (Test-Path -LiteralPath $configPath)) {
  # application.properties is per machine and gitignored; create it from the
  # tracked sample (main.ps1's Get-AppConfig does the same).
  if (-not (Test-Path -LiteralPath $samplePath)) { throw "Missing config file $configPath and its template $samplePath" }
  if ($interactive) {
    Write-Log "No application.properties yet - answer the questions below (Enter keeps the [default]; every value is required)."
    $answers = Read-ConfigSettings -Keys $KnownKeys -Defaults (Get-PromptDefaults -Config @{})
    Save-ConfigValues -Path $configPath -Config @{} -Answers $answers
    Write-Log "Created $configPath (only the WINDOWS__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks) with your answers."
  } else {
    # Sample defaults for this OS's paths; git identity stays empty (the
    # check below then fails by design - it can only be filled in by hand).
    Save-ConfigValues -Path $configPath -Config (Get-PromptDefaultsFromSample) -Answers $null
    Write-Log "Non-interactive session: created $configPath with the sample's default values (only the WINDOWS__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks)."
  }
}

if ($interactive) {
  while ($true) {
    $cfg = Read-ConfigFile -Path $configPath
    $missing = @(Get-InvalidConfigKeys -Config $cfg -AskAbsentOptional)
    $extra = @(Get-ExtraConfigKeys -Config $cfg)
    if ($extra.Count -gt 0 -and -not $extraWarned) {
      Write-Log -Level WARN "$configPath has key(s) outside the WINDOWS__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks (other OS or unknown): $($extra -join ', '). They will be REMOVED when the file is saved below."
      $extraWarned = $true
    }
    if ($missing.Count -gt 0) {
      Write-Log -Level WARN "$configPath has missing/empty/invalid required value(s): $($missing -join ', ') - asking for them now."
      $answers = Read-ConfigSettings -Keys $missing -Defaults (Get-PromptDefaults -Config $cfg)
      Save-ConfigValues -Path $configPath -Config $cfg -Answers $answers
      Write-Log "Saved $configPath."
      continue
    }
    Write-Log "Current settings from ${configPath}:"
    foreach ($key in $PathKeys) {
      Write-Host "  $($key.PadRight(24)) $(Resolve-ConfiguredPathWindows -Value $cfg[$key] -HomeDir $env:USERPROFILE -KeyName $key)"
    }
    Write-Host "  GIT__NAME                $($cfg['GIT__NAME'])"
    Write-Host "  GIT__EMAIL               $($cfg['GIT__EMAIL'])"
    Write-Host "  GIT__SSL_VERIFY          $($cfg['GIT__SSL_VERIFY'])"
    Write-Host "  JAVA__VERSIONS           $($cfg['JAVA__VERSIONS'])"
    Write-Host "  JAVA__DEFAULT            $($cfg['JAVA__DEFAULT'])"
    Write-Host "  JAVA__LOCAL_PATHS        $($cfg['JAVA__LOCAL_PATHS'])"
    Write-Host "  MAVEN__LOCAL_PATH        $($cfg['MAVEN__LOCAL_PATH'])"
    Write-Host "  FOLDER__SHORTCUTS        $($cfg['FOLDER__SHORTCUTS'])"
    Write-Host "  CORPORATE__RESTRICTED    $($cfg['CORPORATE__RESTRICTED'])"
    $choice = $null
    while (-not $choice) {
      $a = (Read-Answer -Prompt "Use these settings? [Y/n/e]" -Default "y").ToLowerInvariant()
      if ($a -in @("y", "yes")) { $choice = "y" } elseif ($a -in @("n", "no")) { $choice = "n" } elseif ($a -in @("e", "edit")) { $choice = "e" }
      else { Write-Log -Level WARN "Please answer Y, n or e." }
    }
    if ($choice -eq "y") {
      # Confirmed: a file with extra keys is normalized to the single-OS layout.
      if ($extra.Count -gt 0) {
        Save-ConfigValues -Path $configPath -Config $cfg -Answers $null
        Write-Log "Saved $configPath without: $($extra -join ', ')"
      }
      break
    }
    if ($choice -eq "n") {
      Write-Log -Level WARN "Aborted by user: nothing was installed and $configPath was left untouched. Edit it and re-run prereq.ps1."
      exit 1
    }
    $answers = Read-ConfigSettings -Keys $KnownKeys -Defaults (Get-PromptDefaults -Config $cfg)
    Save-ConfigValues -Path $configPath -Config $cfg -Answers $answers
    Write-Log "Saved $configPath."
  }
} else {
  $cfgNow = Read-ConfigFile -Path $configPath
  $extra = @(Get-ExtraConfigKeys -Config $cfgNow)
  if ($extra.Count -gt 0) {
    Write-Log -Level WARN "$configPath has key(s) outside the WINDOWS__, GIT__, JAVA__, MAVEN__, FOLDER__ and CORPORATE__ blocks (other OS or unknown): $($extra -join ', '). Left untouched (non-interactive); an interactive prereq run removes them."
  }
  $missing = @(Get-InvalidConfigKeys -Config $cfgNow)
  if ($missing.Count -gt 0) {
    throw "Non-interactive session and $configPath has missing/empty/invalid required value(s): $($missing -join ', '). Fill them in (see application.properties.sample) or run prereq.ps1 from an interactive console."
  }
  Write-Log "Non-interactive session: using the existing $configPath as is, no questions asked."
}

# Resolve AFTER the prompts, so everything below (pwsh7 download/install)
# uses the confirmed values.
$rawConfig = Read-ConfigFile -Path $configPath
$downloadsDir = Resolve-ConfiguredPathWindows -Value $rawConfig["WINDOWS__DOWNLOADS_DIR"] -HomeDir $env:USERPROFILE -KeyName "WINDOWS__DOWNLOADS_DIR"
$installDir = Resolve-ConfiguredPathWindows -Value $rawConfig["WINDOWS__INSTALL_DIR"] -HomeDir $env:USERPROFILE -KeyName "WINDOWS__INSTALL_DIR"
$backupDir = Resolve-ConfiguredPathWindows -Value $rawConfig["WINDOWS__BACKUP_DIR"] -HomeDir $env:USERPROFILE -KeyName "WINDOWS__BACKUP_DIR"
New-Item -ItemType Directory -Force -Path $downloadsDir | Out-Null
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
Write-Log "DownloadsDir: $downloadsDir"
Write-Log "InstallDir:   $installDir"
Write-Log "BackupDir:    $backupDir"

# --- Step 1: is pwsh7 already available anywhere on PATH? -------------
$existing = Get-Command pwsh -ErrorAction SilentlyContinue
$destDir = Join-Path $installDir "pwsh7"
$pwshExe = Join-Path $destDir "pwsh.exe"

if ($existing) {
  Write-Log "pwsh already on PATH at $($existing.Source) - skipping download"
  $pwshExe = $existing.Source
} elseif (Test-Path $pwshExe) {
  Write-Log "pwsh7 already installed at $pwshExe - skipping download"
} else {
  Write-Log "pwsh7 not found - downloading PowerShell 7 (portable, no admin)"

  # --- Step 2: resolve the latest release asset URL -------------------
  $repo = "PowerShell/PowerShell"
  $pattern = '^PowerShell-[\d.]+-win-x64\.zip$'
  Write-Log "Querying GitHub API for latest release of $repo"
  try {
    $release = Invoke-RestMethod -UseBasicParsing -TimeoutSec 30 -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers @{ "User-Agent" = "dotfiles-bootstrap" }
  } catch {
    throw "Timed out or failed reaching GitHub API for $repo after 30s (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  $asset = $release.assets | Where-Object { $_.name -match $pattern } | Select-Object -First 1
  if (-not $asset) {
    throw "No release asset matching '$pattern' found in latest release of $repo"
  }
  $url = $asset.browser_download_url
  Write-Log "Resolved download URL: $url"

  # --- Step 3: download the zip into DownloadsDir (guarded with a timeout,
  # kept afterwards - not deleted - so a re-run skips re-downloading it) ---
  $zipFileName = Split-Path -Leaf ([Uri]$url).AbsolutePath
  $zipPath = Join-Path $downloadsDir $zipFileName
  if (Test-Path $zipPath) {
    Write-Log "Already downloaded at $zipPath - skipping download"
  } else {
    Write-Log "Downloading to $zipPath (timeout 300s)"
    try {
      Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -Uri $url -OutFile $zipPath
    } catch {
      throw "Timed out or failed downloading $url after 300s (offline? behind a proxy/firewall?): $($_.Exception.Message)"
    }
  }
  Write-Log "$((Get-Item $zipPath).Length) bytes - extracting to $destDir"

  # --- Step 4: extract ---------------------------------------------------
  New-Item -ItemType Directory -Force -Path $destDir | Out-Null
  Expand-Archive -Path $zipPath -DestinationPath $destDir -Force

  if (-not (Test-Path $pwshExe)) {
    throw "pwsh.exe not found at $pwshExe after extracting - archive layout may have changed"
  }
  Write-Log "pwsh7 extracted successfully to $pwshExe"
}

# --- Step 5: put pwsh7 on PATH (user scope, persisted + current session) ---
Write-Log "Adding $destDir to user PATH"
$current = [Environment]::GetEnvironmentVariable("Path", "User")
$parts = @()
if ($current) { $parts = $current -split ";" }
if (-not ($parts -contains $destDir)) {
  $new = if ($current) { "$current;$destDir" } else { $destDir }
  [Environment]::SetEnvironmentVariable("Path", $new, "User")
}
if (($env:Path -split ";") -notcontains $destDir) {
  $env:Path = "$env:Path;$destDir"
}

# --- Step 6: allow local (unsigned) scripts to run for CurrentUser ---------
# No admin needed - CurrentUser scope only. RemoteSigned still blocks
# unsigned scripts *downloaded* from the internet (their Zone.Identifier
# marks them), but allows the ones in this repo to run without needing
# -ExecutionPolicy Bypass on every single `pwsh -File ...` invocation.
$currentPolicy = Get-ExecutionPolicy -Scope CurrentUser
Write-Log "Current CurrentUser execution policy: $currentPolicy"
if ($currentPolicy -ne "RemoteSigned" -and $currentPolicy -ne "Unrestricted" -and $currentPolicy -ne "Bypass") {
  Write-Log "Setting CurrentUser execution policy to RemoteSigned"
  Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
}

Write-Log "pwsh7 executable: $pwshExe"
$pwshVersion = & $pwshExe -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
Write-Log "pwsh7 version: $pwshVersion"

# --- Step 7: next step (no hand-off: PATH changes only reach NEW terminals) -
Write-Log "Done. Open a NEW terminal, cd to $RepoRoot and run:"
Write-Log "  pwsh ./main.ps1         (interactive menu: pick the tools to install)"
Write-Log "  pwsh ./main.ps1 -All    (install everything, non-interactive)"
Write-Log "  pwsh ./main.ps1 -List   (list the available tools)"
