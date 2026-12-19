#Requires -Version 7.0
# Visual Studio Code: installs it only when missing, then configures two
# extra profiles and turns off Workspace Trust. OPTIONAL stage: not in
# main.ps1's menu "A" nor in -All; only `pwsh ./main.ps1 -Tool vscode`.
# Runs under pwsh7 on both Windows and Linux. See vscode/README.md.
#
# Install (only when `code` is not found; an existing VS Code is never
# reinstalled or downgraded, and VS Code keeps updating itself):
#   Windows - the official per-user setup (VSCodeUserSetup, no admin) from
#             update.code.visualstudio.com, run silently with a timeout.
#   Linux   - the official x64 .tar.gz into INSTALL_DIR/vscode + its bin/
#             folder on the user PATH (no sudo; no .deb).
#
# Settings (vscode/settings/*.json, merged key by key with
# Set-JsonSettingValues, so the user's other settings stay):
#   default.json      -> the Default profile's settings.json. Workspace Trust
#                        off (no Restricted Mode prompt, every folder is
#                        trusted), telemetry off. These are application-scope
#                        settings: VS Code reads them only from the Default
#                        profile, and they apply to every profile.
#   lite.json         -> profile "Lite": its own empty extension set, AI and
#                        git off, background helpers off. For reading code.
#   no-ai-no-git.json -> profile "NoAI-NoGit": shares the Default profile's
#                        extensions, keybindings, snippets and tasks; AI and
#                        git off. Its settings start as a copy of the Default
#                        profile's settings when the profile is created here.
#
# Profiles: `code --profile <name>` only creates a profile when it opens a
# window (the CLI alone says "Profile '<name>' not found"), so the profile is
# registered the way VS Code itself stores one (checked on 1.151.1 by letting
# it create a profile in an isolated --user-data-dir): an entry
# {location: "<id>", name, useDefaultFlags?} in
# User/globalStorage/storage.json's "userDataProfiles" plus a folder
# User/profiles/<id>. A running VS Code rewrites storage.json from memory, so
# profiles are skipped with a WARN while it runs (close it and re-run).
#
# Java (Default profile, so NoAI-NoGit gets it too; Lite stays without):
# the five extensions of $EditorJavaExtensions (lib/common.ps1) through
# `code --install-extension` when missing, plus Get-EditorJavaSettings: the
# mise JDKs as runtimes, jdtls on the highest JDK >= 21 with a 1G heap
# (JDTLS_XMX), and `java.server.launchMode: LightWeight`, so opening a
# folder of microservices imports no Maven project until "Switch to Standard
# Mode". Those Java keys are re-applied to NoAI-NoGit on every run.
#
# -UserDir: VS Code's User folder, for tests against a throwaway
# --user-data-dir; defaults to %APPDATA%\Code\User / ~/.config/Code/User.
# -ExtensionsDir: tests only, passed to the CLI as --extensions-dir.
param([string]$UserDir, [string]$ExtensionsDir)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

$tag = "vscode"
$paths = Get-BootstrapPaths
$settingsDir = Join-Path $PSScriptRoot "settings"

function Get-VscodeCommand {
  if ($IsWindows) {
    $exe = Join-Path $env:LOCALAPPDATA "Programs" "Microsoft VS Code" "Code.exe"
    if (Test-Path $exe) { return $exe }
  }
  $cmd = Get-Command code -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($cmd) { return $cmd.Source }
  return $null
}

function Install-VscodeWindows {
  $url = "https://update.code.visualstudio.com/latest/win32-x64-user/stable"
  $setup = Join-Path $paths.DownloadsDir "VSCodeUserSetup-x64.exe"
  New-Item -ItemType Directory -Force -Path $paths.DownloadsDir | Out-Null
  Write-Log -Tag $tag -Message "Downloading $url -> $setup (timeout 600s)"
  try {
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 600 -Uri $url -OutFile $setup
  } catch {
    throw "Timed out or failed downloading $url (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  Write-Log -Tag $tag -Message "Running the per-user setup silently (no admin)"
  $proc = Start-Process -FilePath $setup -ArgumentList "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/MERGETASKS=!runcode,addtopath" -PassThru
  if (-not $proc.WaitForExit(600000)) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    throw "VS Code setup did not finish in 600s - killed"
  }
  if ($proc.ExitCode -ne 0) { throw "VS Code setup exited with code $($proc.ExitCode)" }
}

function Install-VscodeLinux {
  $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
  if ($arch -ne [System.Runtime.InteropServices.Architecture]::X64) {
    throw "Only x64 is scripted here (this machine is $arch); install VS Code by hand"
  }
  $url = "https://update.code.visualstudio.com/latest/linux-x64/stable"
  $archive = Join-Path $paths.DownloadsDir "vscode-linux-x64.tar.gz"
  $dest = Join-Path $paths.InstallDir "vscode"
  New-Item -ItemType Directory -Force -Path $paths.DownloadsDir, $dest | Out-Null
  Write-Log -Tag $tag -Message "Downloading $url -> $archive (timeout 600s)"
  try {
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 600 -Uri $url -OutFile $archive
  } catch {
    throw "Timed out or failed downloading $url (offline? behind a proxy/firewall?): $($_.Exception.Message)"
  }
  & tar -xzf $archive -C $dest
  if ($LASTEXITCODE -ne 0) { throw "tar exited with code $LASTEXITCODE while extracting $archive" }
  $bin = Get-ChildItem -Path $dest -Recurse -Filter "code" -File | Where-Object { $_.Directory.Name -eq "bin" } | Select-Object -First 1
  if (-not $bin) { throw "No bin/code found under $dest" }
  Add-UserPath -Dir $bin.DirectoryName
}

function Test-VscodeRunning {
  $name = if ($IsWindows) { "Code" } else { "code" }
  return [bool](Get-Process -Name $name -ErrorAction SilentlyContinue)
}

# Registers profile $Name in storage.json unless a profile with that name
# exists. Returns @{ Dir = <profile folder>; Created = <bool> }, or $null
# when storage.json does not parse.
function Register-VscodeProfile {
  param(
    [Parameter(Mandatory)][string]$Name,
    [System.Collections.IDictionary]$UseDefaultFlags
  )
  $storagePath = Join-Path $UserDir "globalStorage" "storage.json"
  $storage = [ordered]@{}
  if (Test-Path $storagePath) {
    try {
      $storage = Get-Content -Path $storagePath -Raw | ConvertFrom-Json -AsHashtable -Depth 64
    } catch {
      Write-Log -Tag $tag -Level "WARN" -Message "$storagePath does not parse - profile $Name not registered"
      return $null
    }
  }
  $profiles = [System.Collections.Generic.List[object]]::new()
  if ($storage.Contains("userDataProfiles")) { foreach ($p in $storage["userDataProfiles"]) { $profiles.Add($p) } }
  $existing = $profiles | Where-Object { $_["name"] -eq $Name } | Select-Object -First 1
  if ($existing) {
    Write-Log -Tag $tag -Message "OK profile $Name exists (location $($existing["location"]))"
    return @{ Dir = (Join-Path $UserDir "profiles" $existing["location"]); Created = $false }
  }

  do {
    $id = "{0:x8}" -f (Get-Random -Minimum 0 -Maximum ([int]::MaxValue))
  } while (Test-Path (Join-Path $UserDir "profiles" $id))
  $entry = [ordered]@{ location = $id; name = $Name }
  if ($UseDefaultFlags) { $entry["useDefaultFlags"] = $UseDefaultFlags }
  $profiles.Add($entry)
  $storage["userDataProfiles"] = $profiles.ToArray()

  if (Test-Path $storagePath) {
    $backupPath = Join-Path $paths.BackupDir (Get-Date -Format "yyyyMMdd-HHmmss") "vscode-storage.json"
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $backupPath) | Out-Null
    Copy-Item -Path $storagePath -Destination $backupPath -Force
    Write-Log -Tag $tag -Message "Backed up $storagePath -> $backupPath"
  }
  $profileDir = Join-Path $UserDir "profiles" $id
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $storagePath), $profileDir | Out-Null
  [System.IO.File]::WriteAllText($storagePath, ($storage | ConvertTo-Json -Depth 64), [System.Text.UTF8Encoding]::new($false))
  Write-Log -Tag $tag -Message "CREATED profile $Name (location $id)"
  return @{ Dir = $profileDir; Created = $true }
}

function Read-SettingsFile([string]$Name) {
  return Get-Content -Path (Join-Path $settingsDir $Name) -Raw | ConvertFrom-Json -AsHashtable
}

# --- install ------------------------------------------------------------------
$code = Get-VscodeCommand
if ($code) {
  Write-Log -Tag $tag -Message "OK VS Code already installed ($code) - not reinstalled"
} else {
  if ($IsWindows) { Install-VscodeWindows } else { Install-VscodeLinux }
  $code = Get-VscodeCommand
  if (-not $code) { Write-Log -Tag $tag -Level "WARN" -Message "VS Code installed, but not found yet - open a NEW terminal" }
  else { Write-Log -Tag $tag -Message "Installed VS Code ($code)" }
}

# --- settings -----------------------------------------------------------------
$cliArgs = @()
if ($PSBoundParameters.ContainsKey("UserDir")) { $cliArgs += @("--user-data-dir", (Split-Path -Parent $UserDir)) }
if ($ExtensionsDir) { $cliArgs += @("--extensions-dir", $ExtensionsDir) }
if (-not $UserDir) {
  $UserDir = if ($IsWindows) { Join-Path $env:APPDATA "Code" "User" } else { Join-Path (Get-HomeDir) ".config" "Code" "User" }
}

# --- Java extensions (Default profile) ------------------------------------------
if ($code) {
  # Code.exe is the GUI; the CLI is bin\code.cmd beside it (Linux: bin/code).
  $cli = if ($code -like "*.exe") { Join-Path (Split-Path -Parent $code) "bin" "code.cmd" } else { $code }
  Install-EditorExtensions -Cli $cli -Ids $EditorJavaExtensions -CliArgs $cliArgs -Tag $tag
}
$javaSettings = Get-EditorJavaSettings

$defaultSettings = Join-Path $UserDir "settings.json"
$defaultValues = Read-SettingsFile "default.json"
foreach ($key in $javaSettings.Keys) { $defaultValues[$key] = $javaSettings[$key] }
[void](Set-JsonSettingValues -Path $defaultSettings -Values $defaultValues -BackupDir $paths.BackupDir -Tag $tag)

if (Test-VscodeRunning) {
  Write-Log -Tag $tag -Level "WARN" -Message "VS Code is running: profiles Lite and NoAI-NoGit skipped (it would overwrite storage.json). Close every VS Code window and re-run: pwsh ./main.ps1 -Tool vscode"
} else {
  $lite = Register-VscodeProfile -Name "Lite"
  if ($lite) {
    [void](Set-JsonSettingValues -Path (Join-Path $lite.Dir "settings.json") -Values (Read-SettingsFile "lite.json") -BackupDir $paths.BackupDir -Tag $tag)
  }

  $shared = [ordered]@{ extensions = $true; keybindings = $true; snippets = $true; tasks = $true }
  $plain = Register-VscodeProfile -Name "NoAI-NoGit" -UseDefaultFlags $shared
  if ($plain) {
    $plainSettings = Join-Path $plain.Dir "settings.json"
    if ($plain.Created -and (Test-Path $defaultSettings)) {
      Copy-Item -Path $defaultSettings -Destination $plainSettings -Force
      Write-Log -Tag $tag -Message "Profile NoAI-NoGit starts with a copy of $defaultSettings"
    }
    $plainValues = Read-SettingsFile "no-ai-no-git.json"
    foreach ($key in $javaSettings.Keys) { $plainValues[$key] = $javaSettings[$key] }
    [void](Set-JsonSettingValues -Path $plainSettings -Values $plainValues -BackupDir $paths.BackupDir -Tag $tag)
  }
}

Write-Log -Tag $tag -Message "Done. Open with: code --profile Lite <folder> / code --profile NoAI-NoGit <folder>. Java starts in LightWeight mode. Profiles, Java and workspaces: see vscode/README.md."
