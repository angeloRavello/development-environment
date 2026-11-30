#Requires -Version 7.0
# Disables groups of bundled IntelliJ IDEA plugins by adding their IDs to
# <config dir>/disabled_plugins.txt - the same file the Plugins settings
# page writes. Standalone, not a bootstrap stage. See README.md "Plugins".
#
# Only adds IDs, never removes yours. The IDE must be closed (it rewrites
# the file on exit). The previous file is backed up to
# <BackupDir>/<timestamp>/ and -Restore puts it back.
#
#   pwsh intellij-idea/disable-plugins.ps1 -List
#   pwsh intellij-idea/disable-plugins.ps1 -WhatIf
#   pwsh intellij-idea/disable-plugins.ps1                       # default groups
#   pwsh intellij-idea/disable-plugins.ps1 -Groups javascript,css
#   pwsh intellij-idea/disable-plugins.ps1 -Restore <backup file>
[CmdletBinding(SupportsShouldProcess)]
param(
  [string[]]$Groups = @("keymaps", "trainer", "remote-dev", "ml", "quality"),
  [string]$ConfigDir,
  [switch]$List,
  [string]$Restore
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

$tag = "intellij"

# IDs read from a real IDEA 2026.2 install (bundled_plugins.txt / plugin
# folders). An ID the installed build doesn't have is ignored by the IDE.
$pluginGroups = [ordered]@{
  "keymaps"    = @("com.intellij.plugins.eclipsekeymap", "com.intellij.plugins.netbeanskeymap", "com.intellij.plugins.visualstudiokeymap")
  "trainer"    = @("training")
  "remote-dev" = @("com.jetbrains.gateway", "com.jetbrains.remoteDevServer", "com.jetbrains.remoteDevelopment", "com.jetbrains.station", "org.jetbrains.plugins.remote-run", "org.jetbrains.plugins.docker.gateway")
  "ml"         = @("org.jetbrains.completion.full.line", "com.intellij.searcheverywhere.ml")
  "quality"    = @("org.jetbrains.qodana", "org.jetbrains.security.package-checker")
  "ai-agents"  = @("com.intellij.mcpServer", "intellij.debuggerMcp", "com.intellij.platform.acp")
  "javascript" = @("JavaScript", "NodeJS", "JavaScriptDebugger", "Karma", "intellij.javascript.eslint", "intellij.prettierJS", "intellij.webpack", "intellij.vitejs", "intellij.nextjs", "com.intellij.react", "org.jetbrains.plugins.vue", "AngularJS", "JSIntentionPowerPack", "tslint", "jshint", "com.intellij.plugins.webcomponents", "org.jetbrains.plugins.node-remote-interpreter")
  "css"        = @("com.intellij.css", "org.jetbrains.plugins.sass", "org.jetbrains.plugins.less", "org.intellij.plugins.postcss", "com.intellij.stylelint", "com.intellij.tailwindcss")
  "gradle"     = @("org.jetbrains.plugins.gradle", "org.jetbrains.idea.gradle.dsl", "com.android.tools.gradle.dcl", "com.intellij.gradle")
  "app-servers" = @("Tomcat", "JBoss", "com.intellij.javaee.app.servers.integration", "com.jetbrains.plugins.webDeployment")
}

if ($List) {
  foreach ($g in $pluginGroups.Keys) {
    $mark = if ($Groups -contains $g) { "(default)" } else { "" }
    Write-Log -Tag $tag -Message ("{0,-12} {1,-9} {2}" -f $g, $mark, ($pluginGroups[$g] -join ", "))
  }
  return
}

if (-not $ConfigDir) {
  $root = $null
  if ($IsWindows) { $root = Join-Path $env:APPDATA "JetBrains" }
  if ($IsLinux) { $root = Join-Path (Get-HomeDir) ".config" "JetBrains" }
  # Highest version wins: IntelliJIdea2026.2 sorts after IntelliJIdea2025.3.
  # Only real version dirs: a copy like "IntelliJIdea2026.2-backup" would
  # break the [version] sort.
  $found = Get-ChildItem -LiteralPath $root -Directory -Filter "IntelliJIdea*" -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^IntelliJIdea\d+(\.\d+)+$' } |
    Sort-Object { [version]($_.Name -replace "^IntelliJIdea", "") } | Select-Object -Last 1
  if (-not $found) { throw "No IntelliJIdea<version> config dir under $root - start the IDE once, or pass -ConfigDir" }
  $ConfigDir = $found.FullName
}
if (-not (Test-Path -LiteralPath $ConfigDir -PathType Container)) { throw "Config dir not found: $ConfigDir" }
$file = Join-Path $ConfigDir "disabled_plugins.txt"
Write-Log -Tag $tag -Message "Config dir: $ConfigDir"

$running = Get-Process -Name "idea64", "idea" -ErrorAction SilentlyContinue
if ($running -and -not $WhatIfPreference) {
  throw "IntelliJ IDEA is running (pid $($running.Id -join ', ')) - close it first, it rewrites disabled_plugins.txt on exit"
}

if ($Restore) {
  if (-not (Test-Path -LiteralPath $Restore)) { throw "Backup file not found: $Restore" }
  if ($PSCmdlet.ShouldProcess($file, "Restore from $Restore")) {
    Copy-Item -LiteralPath $Restore -Destination $file -Force
    Write-Log -Tag $tag -Message "Restored $file"
  }
  return
}

$groupNames = @($Groups | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$unknown = @($groupNames | Where-Object { -not $pluginGroups.Contains($_) })
if ($unknown) { throw "Unknown group(s): $($unknown -join ', '). See -List" }

$current = @()
if (Test-Path -LiteralPath $file) { $current = @(Get-Content -LiteralPath $file | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
$toAdd = @($groupNames | ForEach-Object { $pluginGroups[$_] } | Where-Object { $current -notcontains $_ } | Select-Object -Unique)

if (-not $toAdd) {
  Write-Log -Tag $tag -Message "Groups $($groupNames -join ', ') already disabled - nothing to change"
  return
}
foreach ($id in $toAdd) { Write-Log -Tag $tag -Message "Disable $id" }

if ($PSCmdlet.ShouldProcess($file, "Add $($toAdd.Count) plugin ID(s)")) {
  $paths = Get-BootstrapPaths
  $dir = Join-Path $paths.BackupDir (Get-Date -Format "yyyyMMdd-HHmmss")
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  $backup = Join-Path $dir "intellij-disabled_plugins.txt"
  # An absent file is backed up as empty, so -Restore re-enables everything.
  Set-Content -LiteralPath $backup -Value $current -Encoding utf8
  Set-Content -LiteralPath $file -Value ($current + $toAdd) -Encoding utf8
  Write-Log -Tag $tag -Message "Added $($toAdd.Count) ID(s). Undo with: pwsh intellij-idea/disable-plugins.ps1 -Restore `"$backup`""
  Write-Log -Tag $tag -Message "Start IDEA: it warns if a disabled plugin is needed by an enabled one"
}
