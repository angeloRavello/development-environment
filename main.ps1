#Requires -Version 7.0
<#
  Unified installer entry point - runs under pwsh7 on BOTH Windows and Linux.

  Do not run this directly on a brand new machine: use prereq.ps1 (Windows)
  or prereq.sh (Linux) first. Those install pwsh7 if it isn't already
  present (nothing else is guaranteed to exist on a fresh machine). They do
  NOT hand off to this script: open a NEW terminal afterwards (so the
  updated PATH is picked up) and run it yourself:

    pwsh ./main.ps1                     interactive menu (pick tools)
    pwsh ./main.ps1 -All                everything, non-interactive
    pwsh ./main.ps1 -Tool lazysql       one or more tools ("a,b" or -Tool a,b)
    pwsh ./main.ps1 -List               print the tools and exit

  Optional tools (azure-cli, kubectl, windows-optimize, edge-tabs) are NOT part of -All nor of the
  menu's "A": the menu lists them in a separate "Other installs" section
  (pick them by number), and -Tool installs them when named.

  There is no external orchestration tool involved (no rotz, no dot.yaml
  manifests) - this script IS the orchestrator. It calls each tool's own
  install.ps1 directly. $Catalog below is the single source of truth: one
  ordered table with every tool's name, folder, description, platform and
  hard dependencies. Canonical order (also the order selections run in):

    1. Environment variables ($DOTFILES, and on Windows only, XDG_*) -
       always runs first, whatever was selected.
    2. mise       - "hard" tool: every mise-installed tool needs it, and
                    everything downstream would just fail confusingly
                    without it, so a failure aborts the whole run instead
                    of continuing.
    3. git        - also hard: neovim's install step needs `git` on PATH to
                    clone LazyVim (tmux clones its plugins with it too).
    4. fonts, wezterm, windows-terminal, atac, gh, python, rust, zig, java,
       maven, fzf, zoxide, yazi, tmux, lazygit, lazysql, tree-sitter,
       node, ripgrep, fd, rumdl, neovim - "soft" stages: a
       failure is logged and the run keeps going, since none of these block
       each other. windows-terminal no-ops on Linux (nothing to configure)
       and tmux no-ops on Windows (no native build); neovim is last
       because it depends on mise, git, tree-sitter, node, ripgrep, fd and
       rumdl.

  Selections (-Tool / menu) run the selected tools in canonical order. For
  every hard dependency (mise, git) the selection needs that is NOT already
  resolvable on PATH, its stage is added first and runs as a hard stage.
  Explicitly selecting mise or git always runs them (hard).

  Every stage is run through Invoke-Stage (lib/common.ps1), which logs a
  start line, an end line with elapsed time, and - on failure - an ERROR
  line, all in the same "[yyyy-MM-dd HH:mm:ss.fff] [LEVEL] [tag] message"
  format every script in this repo uses. That timestamp (millisecond
  resolution) is what lets you look at the console output after a hang and
  see exactly which stage was running and how long it had already been
  running for.

  Each tool's own install.ps1 deploys its own config files (if any) by
  calling Sync-DotLink directly - there's no separate "link" pass here.
#>
[CmdletBinding()]
param(
  [switch]$All,
  [string[]]$Tool,
  [switch]$List
)

$ErrorActionPreference = "Stop"

if ($PSVersionTable.PSVersion.Major -lt 7) {
  throw "main.ps1 requires pwsh7, but is running under PowerShell $($PSVersionTable.PSVersion). Run prereq.ps1 (Windows) or prereq.sh (Linux) first - they install pwsh7 - then open a new terminal and run 'pwsh ./main.ps1'."
}

. (Join-Path $PSScriptRoot "lib" "common.ps1")

# --- Tool catalog: the ONE ordered table everything below derives from ------
# Name/Folder: install script is <Folder>/install.ps1. Needs: hard
# dependencies (names of other catalog entries). Hard: a failure aborts the
# run (see header). Platform: all|windows|linux - informational only; the
# install.ps1 of a platform-specific tool no-ops on the other OS.
# Optional: left out of -All and the menu's "A"; shown in the menu's "Other
# installs" section and installed only when picked there or named in -Tool.
# Command: executable that proves the tool is already there when it is a
# dependency (default: Name; ripgrep's is rg). Folder/Script/Arguments: the
# script run for the stage (default <Name>/install.ps1, no arguments).
function New-CatalogEntry {
  param([string]$Name, [string]$Description, [string[]]$Needs = @(), [string]$Platform = "all", [switch]$Hard, [switch]$Optional, [string]$Command,
    [string]$Folder, [string]$Script = "install.ps1", [hashtable]$Arguments = @{})
  [pscustomobject]@{ Name = $Name; Folder = ($Folder ? $Folder : $Name); Script = $Script; Arguments = $Arguments; Description = $Description; Needs = $Needs; Platform = $Platform; Hard = [bool]$Hard; Optional = [bool]$Optional; Command = ($Command ? $Command : $Name) }
}
$Catalog = @(
  New-CatalogEntry -Name "mise"             -Hard -Description "Tool/version manager; installs most tools below"
  New-CatalogEntry -Name "git"              -Hard -Description "Portable Git (apt on Linux)"
  New-CatalogEntry -Name "fonts"            -Description "JetBrainsMono Nerd Font, per-user"
  New-CatalogEntry -Name "wezterm"          -Description "WezTerm terminal (nightly) + config; removed instead when CORPORATE__RESTRICTED=true"
  New-CatalogEntry -Name "windows-terminal" -Platform "windows" -Description "Windows Terminal settings and keybindings"
  New-CatalogEntry -Name "atac"             -Needs @("mise") -Description "ATAC API client (TUI)"
  New-CatalogEntry -Name "gh"               -Needs @("mise") -Description "GitHub CLI"
  New-CatalogEntry -Name "python"           -Needs @("mise") -Description "Python"
  New-CatalogEntry -Name "rust"             -Needs @("mise") -Description "Rust toolchain"
  New-CatalogEntry -Name "zig"              -Needs @("mise") -Description "Zig"
  New-CatalogEntry -Name "java"             -Needs @("mise") -Description "JDKs (JAVA__VERSIONS; Temurin or JAVA__LOCAL_PATHS) + JAVA_HOME + certificates"
  New-CatalogEntry -Name "maven"            -Needs @("mise") -Description "Apache Maven (latest, or MAVEN__LOCAL_PATH)"
  New-CatalogEntry -Name "fzf"              -Needs @("mise") -Description "Fuzzy finder"
  New-CatalogEntry -Name "zoxide"           -Needs @("mise") -Description "Smarter cd (recent directories)"
  New-CatalogEntry -Name "yazi"             -Needs @("mise") -Description "Terminal file manager + config"
  New-CatalogEntry -Name "nav"              -Needs @("mise", "fzf", "zoxide") -Platform "windows" -Description "Folder navigator t + cmd/pwsh helpers (z, zi, recents, pw5/pw7)"
  New-CatalogEntry -Name "tmux"             -Needs @("mise", "git") -Platform "linux" -Description "tmux + config + plugins"
  New-CatalogEntry -Name "lazygit"          -Needs @("mise") -Description "Git TUI (used by LazyVim)"
  New-CatalogEntry -Name "lazysql"          -Needs @("mise") -Description "Terminal SQL client"
  New-CatalogEntry -Name "tree-sitter"      -Needs @("mise") -Description "tree-sitter CLI (nvim-treesitter builds parsers with it)"
  New-CatalogEntry -Name "node"             -Needs @("mise") -Description "Node.js LTS, global (Mason installs npm packages with it)"
  New-CatalogEntry -Name "ripgrep"          -Needs @("mise") -Command "rg" -Description "ripgrep (rg): Neovim's grep pickers"
  New-CatalogEntry -Name "fd"               -Needs @("mise") -Description "fd: Neovim's file pickers"
  New-CatalogEntry -Name "rumdl"            -Needs @("mise") -Description "rumdl: aligns markdown tables (<leader>cT in Neovim)"
  New-CatalogEntry -Name "neovim"           -Needs @("mise", "git", "tree-sitter", "node", "ripgrep", "fd", "rumdl") -Description "Neovim + LazyVim + config"
  # Optional ("Other installs": menu number or -Tool only). Keep them LAST:
  # the menu numbers the whole catalog in this order.
  New-CatalogEntry -Name "azure-cli"        -Needs @("mise") -Optional -Description "Azure CLI (az); login guide in azure-cli/README.md"
  New-CatalogEntry -Name "kubectl"          -Needs @("mise") -Optional -Description "kubectl + Azure kubelogin (AKS)"
  New-CatalogEntry -Name "rscode"           -Needs @("mise") -Optional -Description "RSCode editor (VS Code ported to Rust/GPUI) + Java/Maven extensions; see rscode/README.md"
  New-CatalogEntry -Name "vscode"           -Optional -Command "code" -Description "VS Code (only if missing) + Java/Maven (LightWeight jdtls) + Lite and NoAI-NoGit profiles, Workspace Trust off"
  New-CatalogEntry -Name "toolbox"          -Optional -Platform "windows" -Command "jetbrains-toolbox" -Description "JetBrains Toolbox App (only if missing, Windows), anonymous statistics off; see toolbox/README.md"
  New-CatalogEntry -Name "windows-optimize" -Optional -Platform "windows" -Folder "windows" -Script "optimize.ps1" -Description "Per-user Windows tweaks (privacy, Start, Explorer, Alt+Tab); see windows/README.md"
  New-CatalogEntry -Name "edge-tabs"        -Optional -Platform "windows" -Folder "windows" -Script "optimize.ps1" -Arguments @{ Tweak = @("EdgeTabsAltTab") } -Description "Only the Edge tweak: Alt+Tab shows windows, not every Edge tab"
)
# What -All and the menu's "A" install: everything except the optional tools.
$MenuCatalog = @($Catalog | Where-Object { -not $_.Optional })

function Get-PlatformLabel {
  param([Parameter(Mandatory)][string]$Platform)
  switch ($Platform) {
    "windows" { return " [Windows only]" }
    "linux"   { return " [Linux only]" }
    default   { return "" }
  }
}

# Turns the raw -Tool value into canonical tool names. `pwsh -File` hands
# "a,b" over as ONE string, so every element is split on commas/whitespace
# too. Unknown names throw, listing the valid ones.
function Resolve-ToolNames {
  param([string[]]$Requested, [Parameter(Mandatory)][object[]]$Catalog)
  $names = @()
  foreach ($item in $Requested) {
    foreach ($token in ($item -split '[,\s]+')) {
      if ($token) { $names += $token }
    }
  }
  $resolved = @()
  $unknown = @()
  foreach ($name in $names) {
    $match = $Catalog | Where-Object { $_.Name -ieq $name } | Select-Object -First 1
    if ($match) { $resolved += $match.Name } else { $unknown += $name }
  }
  if ($unknown.Count -gt 0) {
    throw "Unknown tool(s): $($unknown -join ', '). Valid names: $(($Catalog.Name) -join ', ')"
  }
  return @($resolved | Select-Object -Unique)
}

# Computes what to run, in canonical order: the selected tools plus every
# dependency they need that $TestResolvable says is not available yet
# ($TestResolvable gets the dependency's Command, e.g. rg for ripgrep).
# Returns objects with Tool (catalog entry) and Reason (selected|dependency).
function Get-InstallPlan {
  param(
    [Parameter(Mandatory)][string[]]$Selected,
    [Parameter(Mandatory)][object[]]$Catalog,
    [Parameter(Mandatory)][scriptblock]$TestResolvable   # called with a command name, returns $true if already on PATH
  )
  $wanted = @{}
  foreach ($name in $Selected) { $wanted[$name] = "selected" }
  foreach ($entry in ($Catalog | Where-Object { $wanted.ContainsKey($_.Name) })) {
    foreach ($dep in $entry.Needs) {
      $depEntry = $Catalog | Where-Object { $_.Name -eq $dep } | Select-Object -First 1
      $depCommand = $depEntry ? $depEntry.Command : $dep
      if (-not $wanted.ContainsKey($dep) -and -not (& $TestResolvable $depCommand)) { $wanted[$dep] = "dependency" }
    }
  }
  return @($Catalog | Where-Object { $wanted.ContainsKey($_.Name) } |
    ForEach-Object { [pscustomobject]@{ Tool = $_; Reason = $wanted[$_.Name] } })
}

# Parses one line typed at the menu prompt. Action is all|quit|select|invalid.
function ConvertFrom-MenuInput {
  param([string]$Text, [Parameter(Mandatory)][int]$Count)
  $trimmed = "$Text".Trim()
  if ($trimmed -ieq "a") { return [pscustomobject]@{ Action = "all"; Indexes = @(); Error = $null } }
  if ($trimmed -ieq "q") { return [pscustomobject]@{ Action = "quit"; Indexes = @(); Error = $null } }
  $tokens = @($trimmed -split '[,\s]+' | Where-Object { $_ })
  if ($tokens.Count -eq 0) {
    return [pscustomobject]@{ Action = "invalid"; Indexes = @(); Error = "Nothing entered." }
  }
  $indexes = @()
  foreach ($token in $tokens) {
    $number = 0
    if (-not [int]::TryParse($token, [ref]$number) -or $number -lt 1 -or $number -gt $Count) {
      return [pscustomobject]@{ Action = "invalid"; Indexes = @(); Error = "'$token' is not a number between 1 and $Count (or A / Q)." }
    }
    $indexes += $number
  }
  return [pscustomobject]@{ Action = "select"; Indexes = @($indexes | Select-Object -Unique); Error = $null }
}

function Write-ToolList {
  param([Parameter(Mandatory)][object[]]$Catalog, [switch]$Numbered, [int]$Start = 1)
  $i = $Start - 1
  foreach ($entry in $Catalog) {
    $i++
    $prefix = $Numbered ? ("{0,2}. " -f $i) : "  "
    Write-Log -Tag "bootstrap" -Message ("{0}{1,-17} {2}{3}" -f $prefix, $entry.Name, $entry.Description, (Get-PlatformLabel $entry.Platform))
  }
}

# Interactive menu. Numbers run over the whole catalog: the main tools first,
# then the optional ones under their own "Other installs" heading (they are
# last in $Catalog). "A" selects only the main tools. Returns the selected
# tool names, or $null when the user quits.
function Read-ToolSelection {
  param([Parameter(Mandatory)][object[]]$Catalog)
  $main = @($Catalog | Where-Object { -not $_.Optional })
  $other = @($Catalog | Where-Object { $_.Optional })
  $ordered = @($main) + @($other)
  Write-Log -Tag "bootstrap" -Message "Development tools:"
  Write-ToolList -Catalog $main -Numbered
  if ($other.Count -gt 0) {
    Write-Log -Tag "bootstrap" -Message "Other installs (not included in A):"
    Write-ToolList -Catalog $other -Numbered -Start ($main.Count + 1)
  }
  Write-Log -Tag "bootstrap" -Message "Enter A = all development tools, numbers separated by commas/spaces (e.g. 3,5 7), or Q = quit."
  while ($true) {
    $answer = Read-Host "Selection"
    $parsed = ConvertFrom-MenuInput -Text $answer -Count $ordered.Count
    switch ($parsed.Action) {
      "quit"   { return $null }
      "all"    { return @($main.Name) }
      "select" { return @($parsed.Indexes | ForEach-Object { $ordered[$_ - 1].Name }) }
      default  { Write-Log -Tag "bootstrap" -Level "WARN" -Message "Invalid selection: $($parsed.Error)" }
    }
  }
}

# Windows-only, read-only: reports whether OS-wide long path support
# (HKLM ...\FileSystem\LongPathsEnabled) is on. Reading HKLM needs no admin;
# this repo never writes it (that needs an elevated shell). Git already
# copes through core.longpaths in git/gitconfig. Returns $true when enabled.
function Test-WindowsLongPaths {
  $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'
  $value = (Get-ItemProperty -LiteralPath $regPath -Name LongPathsEnabled -ErrorAction SilentlyContinue).LongPathsEnabled
  if ($value -eq 1) {
    Write-Log -Tag "bootstrap" -Message "Windows long paths: OK (LongPathsEnabled = 1)"
    return $true
  }
  Write-Log -Tag "bootstrap" -Level "WARN" -Message "Windows long paths are NOT enabled (LongPathsEnabled = $(if ($null -eq $value) { 'not set' } else { $value })). Git already handles long paths through core.longpaths, but other tools (Maven/node_modules trees beyond 260 chars) may still fail. Enabling it OS-wide needs admin, so this repo never does it; from an ELEVATED PowerShell run: New-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force"
  return $false
}

# --- Decide what to install --------------------------------------------------
if ($List) {
  Write-Log -Tag "bootstrap" -Message "Tools (canonical install order):"
  Write-ToolList -Catalog $MenuCatalog
  Write-Log -Tag "bootstrap" -Message "Other installs (optional: not in -All; pick them in the menu or use -Tool <name>):"
  Write-ToolList -Catalog @($Catalog | Where-Object { $_.Optional })
  return
}

if ($All -and $Tool) { throw "-All and -Tool are mutually exclusive." }

# Every required application.properties value (this OS's paths + git identity)
# must be filled in - prereq.ps1/prereq.sh ask for them; this catches a
# hand-edited or skipped file before anything is installed.
Test-AppConfigComplete

if ($All) {
  $selected = @($MenuCatalog.Name)
} elseif ($Tool) {
  $selected = Resolve-ToolNames -Requested $Tool -Catalog $Catalog
  if ($selected.Count -eq 0) { throw "-Tool was given but no tool names were found in it. Use -List to see the valid names." }
} else {
  if (-not [Environment]::UserInteractive -or [Console]::IsInputRedirected) {
    throw "No interactive terminal available for the menu. Re-run with -All (everything) or -Tool <name[,name...]> (see -List)."
  }
  $selected = Read-ToolSelection -Catalog $Catalog
  if ($null -eq $selected) {
    Write-Log -Tag "bootstrap" -Message "Quit - nothing installed."
    return
  }
}

$RepoRoot = $PSScriptRoot
$HomeDir = Get-HomeDir

Write-Log -Tag "bootstrap" -Message "Dotfiles repo: $RepoRoot"
Write-Log -Tag "bootstrap" -Message "pwsh version: $($PSVersionTable.PSVersion)  IsWindows=$IsWindows  IsLinux=$IsLinux  Home=$HomeDir"

$plan = Get-InstallPlan -Selected $selected -Catalog $Catalog -TestResolvable { param($name) [bool](Get-Command $name -ErrorAction SilentlyContinue) }
$planText = ($plan | ForEach-Object { if ($_.Reason -eq "dependency") { "$($_.Tool.Name) (dependency)" } else { $_.Tool.Name } }) -join ", "
Write-Log -Tag "bootstrap" -Message "Plan: $planText"

$bootstrapStopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$results = [ordered]@{}

# --- Stage: environment variables (always first - nothing downstream works without $DOTFILES) ---
Invoke-Stage -Name "environment variables" -Action {
  Set-UserEnvVar -Name "DOTFILES" -Value $RepoRoot
  # Cross-tool opt-out convention (https://consoledonottrack.com), honored by
  # gh and lazysql among others. Each tool's install.ps1 also sets its own
  # explicit switch, so running one install on its own is just as quiet.
  Set-UserEnvVar -Name "DO_NOT_TRACK" -Value "1"
  if ($IsWindows) {
    Set-UserEnvVar -Name "XDG_CONFIG_HOME" -Value (Join-Path $env:USERPROFILE ".config")
    Set-UserEnvVar -Name "XDG_DATA_HOME"   -Value (Join-Path $env:USERPROFILE ".local\share")
    Set-UserEnvVar -Name "XDG_CACHE_HOME"  -Value (Join-Path $env:USERPROFILE ".cache")
    Set-UserEnvVar -Name "XDG_STATE_HOME"  -Value (Join-Path $env:USERPROFILE ".local\state")
    # Windows' curl.exe: don't fail when the revocation server is unreachable
    # (proxy / SSL inspection). Used by nvim-treesitter, Mason and others.
    Set-CurlRevokeBestEffort -Path (Join-Path $env:USERPROFILE ".curlrc")
  }
  if ($IsLinux) {
    Write-Log -Tag "bootstrap" -Message "Linux: leaving XDG_* vars alone (tools default to ~/.config etc. on their own)"
  }
} | Out-Null

# --- Windows long paths (read-only check, never written) ---------------------
if ($IsWindows) {
  Invoke-Stage -Name "long paths check" -ContinueOnError -Action { Test-WindowsLongPaths | Out-Null } | Out-Null
}

# --- Tool stages, canonical order. Hard tools (mise, git) abort the run on
# failure - or if their command isn't resolvable afterwards; everything else
# is soft: failures are logged and the run keeps going. -------------------
foreach ($step in $plan) {
  $entry = $step.Tool
  $installScript = Join-Path $RepoRoot $entry.Folder $entry.Script
  $scriptArgs = $entry.Arguments
  $action = { & $installScript @scriptArgs }.GetNewClosure()

  if ($entry.Hard) {
    Invoke-Stage -Name $entry.Name -Action $action | Out-Null
    $cmd = Get-Command $entry.Name -ErrorAction SilentlyContinue
    if (-not $cmd) {
      throw "$($entry.Name) did not install correctly - '$($entry.Name)' not found on PATH after $($entry.Folder)/install.ps1 ran"
    }
    Write-Log -Tag "bootstrap" -Message "$($entry.Name) executable: $($cmd.Source)"
    $results[$entry.Name] = $true
  } else {
    $results[$entry.Name] = Invoke-Stage -Name $entry.Name -Action $action -ContinueOnError
  }
}

$bootstrapStopwatch.Stop()

Write-Log -Tag "bootstrap" -Message ""
Write-Log -Tag "bootstrap" -Message "===== Summary (total elapsed $([math]::Round($bootstrapStopwatch.Elapsed.TotalSeconds, 3))s) ====="
$failedStages = @()
foreach ($stageName in $results.Keys) {
  $status = "OK"
  if (-not $results[$stageName]) {
    $status = "FAILED"
    $failedStages += $stageName
  }
  Write-Log -Tag "bootstrap" -Message "  $stageName : $status"
}

if ($failedStages.Count -gt 0) {
  Write-Log -Tag "bootstrap" -Level "ERROR" -Message "Done, but $($failedStages.Count) stage(s) failed: $($failedStages -join ', '). Scroll up to the matching 'Stage FAILED' line for each to see why."
} else {
  Write-Log -Tag "bootstrap" -Message "Done, all stages succeeded. Open a NEW terminal so the updated PATH/env vars take effect."
}
