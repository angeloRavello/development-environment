#Requires -Version 7.0
# Installs the JDKs listed in application.properties (JAVA__VERSIONS, e.g.
# 8,11,17,21,25) side-by-side via mise: Eclipse Temurin downloads, or a JDK
# you already have on disk (JAVA__LOCAL_PATHS). Runs under pwsh7 on both
# Windows and Linux. JAVA__DEFAULT is set as the global default (what
# `java`/`javac` resolve to with no extra config) and as the JAVA_HOME user
# variable; the other versions stay installed so any project can pin to them
# via its own mise.toml without re-downloading.
#
# Temurin specifically (not the generic "openjdk-N" mise resolves by
# default) - Adoptium keeps Temurin build artifacts available long-term
# for every LTS release, unlike some other distributions whose older
# builds get pulled once a newer one ships. `mise latest java@temurin-<N>`
# resolves 8, 11, 17, 21 and 25; a major that Temurin does not publish makes
# `mise install` fail with its own error.
#
# Local JDKs (JAVA__LOCAL_PATHS=<path>[;<path>...], optional): each path is an
# existing JDK home. Its major is read from <path>/release (JAVA_VERSION), else
# from `bin/java -version`. That major must be in JAVA__VERSIONS (the list stays
# the single source of truth) and two paths may not share a major. For such a
# major nothing is downloaded: `mise link --force java@local-<N> <path>`
# registers the directory (a junction on Windows / symlink on Linux under
# <mise installs>/java/local-<N>); it is only re-run when the link points
# somewhere else. mise never modifies or deletes the target directory.
#
# JAVA_HOME (user scope, no admin) points at mise's per-major link for the
# default: <mise installs>/java/temurin-<DEFAULT> (a junction/symlink mise
# keeps on the newest patch, so patch upgrades never need a JAVA_HOME change)
# or <mise installs>/java/local-<DEFAULT> when the default is a local JDK.
#
# Steps, in this order:
#   1. Install / link. `mise install java@temurin-<N>` resolves the prefix
#      against the REMOTE list, so it installs every new patch release of that
#      major as it ships (a no-op when the newest patch is already there).
#      Local majors are linked instead. Any failure aborts the stage here, so
#      nothing below (which removes things) runs after a failed install.
#   2. `mise use --global` for the default.
#   3. Prune patches. Per downloaded major, keep only the two newest installed
#      patches (current + previous as a fallback) and uninstall the rest.
#   4. JAVA_HOME.
#   5. Uninstall what is no longer wanted (Get-JavaUninstallPlan): temurin
#      versions of majors dropped from JAVA__VERSIONS, temurin versions of a
#      major now covered by a local JDK, and local-<N> links whose major left
#      the list or whose path left JAVA__LOCAL_PATHS. Only names starting with
#      "temurin-" or "local-" are ever touched. One failure WARNs and the rest
#      continue. `mise uninstall` of a linked version removes only the link,
#      never the JDK directory it points at (verified on a throwaway copy).
#      Not `mise prune java`: that removes every version no config file
#      references, and only the default is in the global config, so it would
#      delete every other major entirely - the plan is targeted instead.
#   6. Certificates. Import every certificate in ~/.config/java/certs into
#      the cacerts truststore of every installed JDK, local ones included
#      (see Sync-JdkCerts).
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

# Versions, default and local paths come from application.properties
# (JAVA__VERSIONS / JAVA__DEFAULT / JAVA__LOCAL_PATHS), validated by Get-JavaConfig.
$javaConfig = Get-JavaConfig
# Resolved (and validated) BEFORE anything is installed: a bad local path or a
# major missing from JAVA__VERSIONS fails fast with nothing half-done.
$localJdks = Resolve-LocalJdks -Paths $javaConfig.LocalPaths -Versions $javaConfig.Versions
# A local path inside mise's own java installs (e.g. installs/java/temurin-21)
# would be uninstalled by step 5 as "superseded" - refuse it up front.
if ($localJdks.Count -gt 0) {
  $alreadyInstalled = Get-MiseInstalled -Tool "java"
  foreach ($info in $localJdks.Values) { Assert-OutsideMiseInstalls -Path $info.Path -Installed $alreadyInstalled -Key "JAVA__LOCAL_PATHS" }
}
$localMajors = @($localJdks.Keys | ForEach-Object { [int]$_ })
$downloadMajors = @($javaConfig.Versions | Where-Object { $localMajors -notcontains $_ })
$defaultIsLocal = $localMajors -contains $javaConfig.Default
$default = $defaultIsLocal ? "local-$($javaConfig.Default)" : "temurin-$($javaConfig.Default)"
$keepPerMajor = 2

# Per-machine certificates (corporate proxy, internal CAs). Kept outside
# this repo on purpose: they belong to the machine, not to the dotfiles.
$certsDir = Join-Path (Get-HomeDir) ".config" "java" "certs"
$certAliasPrefix = "devenv-"
$storePass = "changeit"   # JDK default cacerts password

Write-Log -Tag "java" -Message "Majors wanted: $($javaConfig.Versions -join ', ') (downloaded: $($downloadMajors -join ', '); local: $(if ($localMajors.Count) { $localMajors -join ', ' } else { 'none' }))"
Write-Log -Tag "java" -Message "Global default will be: $default"

# Installed java versions as reported by mise: objects with .version
# (e.g. "temurin-17.0.21+9", "local-21") and .install_path.
function Get-InstalledJava { return Get-MiseInstalled -Tool "java" }

# What to uninstall, as a pure function (testable with a fake installed list):
# a list of [pscustomobject]@{ Version; Reason } for
#   - dropped:    temurin-<N>.* whose major N is not in $Wanted
#   - superseded: temurin-<N>.* whose major N IS wanted but is covered by a
#                 local JDK ($LocalMajors) - the download is dead weight
#   - stale-link: local-<N> whose major N is not in $LocalMajors (the major
#                 left JAVA__VERSIONS, or its path left JAVA__LOCAL_PATHS)
# Safety rails: only "temurin-*" and "local-*" names are considered (any other
# vendor/source is left alone), and nothing the current default resolves to is
# ever planned: temurin-<Default> when the default is downloaded, local-<Default>
# when it is local (the latter is never stale by definition).
function Get-JavaUninstallPlan {
  param(
    [Parameter(Mandatory)]$Installed,
    [Parameter(Mandatory)][int[]]$Wanted,
    [int[]]$LocalMajors = @(),
    [Parameter(Mandatory)][int]$Default
  )
  $defaultIsLocal = $LocalMajors -contains $Default
  $plan = @()
  foreach ($item in $Installed) {
    $v = [string]$item.version
    if ($v -match '^temurin-(\d+)[.+]') {
      $major = [int]$Matches[1]
      if ($major -eq $Default -and -not $defaultIsLocal) { continue }
      if ($Wanted -notcontains $major) { $plan += [pscustomobject]@{ Version = $v; Reason = "dropped" } }
      elseif ($LocalMajors -contains $major) { $plan += [pscustomobject]@{ Version = $v; Reason = "superseded" } }
    } elseif ($v -match '^local-(\d+)$') {
      $major = [int]$Matches[1]
      if ($LocalMajors -contains $major) { continue }
      $plan += [pscustomobject]@{ Version = $v; Reason = "stale-link" }
    }
  }
  return $plan
}

# --- 1. Install / link ---
foreach ($major in $javaConfig.Versions) {
  if ($localJdks.Contains("$major")) {
    $info = $localJdks["$major"]
    Write-Log -Tag "java" -Message "Java ${major}: local JDK $($info.FullVersion) at $($info.Path) - linking, not downloading"
    Set-MiseLink -Tool "java" -Version "local-$major" -Path $info.Path -Tag "java" | Out-Null
  } else {
    Invoke-ExternalCommand -Exe "mise" -Arguments @("install", "java@temurin-$major") -Label "mise install java@temurin-$major"
  }
}

# --- 2. Global default ---
Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "java@$default") -Label "mise use --global java@$default"

# --- 3. Prune: keep the $keepPerMajor newest patches of each downloaded major ---
$installed = Get-InstalledJava
foreach ($major in $downloadMajors) {
  $patches = @($installed | Where-Object { $_.version -match "^temurin-$major[.+]" } |
      Sort-Object -Property { Get-VersionSortKey $_.version } -Descending)
  $keep = @($patches | Select-Object -First $keepPerMajor)
  $remove = @($patches | Select-Object -Skip $keepPerMajor)
  Write-Log -Tag "java" -Message "temurin-$major installed: $($patches.Count), keeping: $(($keep.version) -join ', ')"
  foreach ($old in $remove) {
    Invoke-ExternalCommand -Exe "mise" -Arguments @("uninstall", "java@$($old.version)") -Label "mise uninstall java@$($old.version)"
  }
}

# --- 4. JAVA_HOME ---

# JAVA_HOME target for the default: mise's own per-major link
# (<installs>/java/<name>, always the newest patch for temurin-<N>; the
# junction to the user's directory for local-<N>), derived from the
# concrete dir `mise where` returns so no data-dir location is assumed. For
# temurin, falls back to the concrete patch dir (WARN) when the link does not exist.
function Get-JavaHomeLink {
  param([Parameter(Mandatory)][int]$Major, [switch]$Local)
  $name = $Local ? "local-$Major" : "temurin-$Major"
  $whereOut = @(& mise where "java@$name")
  $concrete = [string]($whereOut | Select-Object -First 1)
  if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($concrete)) { throw "mise where java@$name failed (exit code $LASTEXITCODE)" }
  $concrete = $concrete.Trim()
  if ($Local) { return $concrete }
  $link = Join-Path (Split-Path -Parent $concrete) $name
  $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType) { return $link }
  Write-Log -Tag "java" -Level "WARN" -Message "$link is not a mise link; JAVA_HOME falls back to the concrete patch dir $concrete (re-run this script after patch upgrades)"
  return $concrete
}

$javaHome = Get-JavaHomeLink -Major $javaConfig.Default -Local:$defaultIsLocal
Set-UserEnvVar -Name "JAVA_HOME" -Value $javaHome
$env:JAVA_HOME = $javaHome
Write-Log -Tag "java" -Message "JAVA_HOME (user) = $javaHome (open a new terminal to pick it up)"

# --- 5. Uninstall what is no longer wanted ---
$plan = @(Get-JavaUninstallPlan -Installed (Get-InstalledJava) -Wanted $javaConfig.Versions -LocalMajors $localMajors -Default $javaConfig.Default)
if ($plan.Count -eq 0) {
  Write-Log -Tag "java" -Message "Nothing to uninstall (no dropped, superseded or stale JDKs)"
}
foreach ($entry in $plan) {
  Write-Log -Tag "java" -Message "Uninstalling java@$($entry.Version) ($($entry.Reason))"
  try {
    Invoke-ExternalCommand -Exe "mise" -Arguments @("uninstall", "java@$($entry.Version)") -Label "mise uninstall java@$($entry.Version)"
  } catch {
    Write-Log -Tag "java" -Level "WARN" -Message "Could not uninstall java@$($entry.Version): $($_.Exception.Message). Continuing; run 'mise uninstall java@$($entry.Version)' by hand."
  }
}

# --- 6. Certificates ---

# Reads every certificate in $Dir (*.crt, *.cer, *.pem, *.der; PEM or DER).
# A PEM file may hold several certificates (e.g. root + intermediate);
# each one becomes its own entry. Returns alias -> @{ Sha256; Pem }.
# Aliases are "<prefix><file name>" (plus "-<n>" for multi-cert files),
# lowercased, so this script only ever touches entries it created.
function Get-DesiredCerts {
  param([Parameter(Mandatory)][string]$Dir, [Parameter(Mandatory)][string]$Prefix)

  $result = [ordered]@{}
  $files = Get-ChildItem -LiteralPath $Dir -File | Where-Object { $_.Extension -in ".crt", ".cer", ".pem", ".der" } | Sort-Object Name
  foreach ($file in $files) {
    $baseAlias = $Prefix + (($file.BaseName.ToLowerInvariant()) -replace "[^a-z0-9._-]", "-")
    $text = [System.IO.File]::ReadAllText($file.FullName)
    # Leading comma: emit each byte[] as ONE pipeline item. Without it,
    # ForEach-Object unrolls the array into individual bytes.
    $blocks = @([regex]::Matches($text, "-----BEGIN CERTIFICATE-----\s*([A-Za-z0-9+/=\s]+?)\s*-----END CERTIFICATE-----") |
        ForEach-Object { , [Convert]::FromBase64String(($_.Groups[1].Value -replace "\s", "")) })
    if ($blocks.Count -eq 0) {
      # No PEM markers: treat the whole file as a single DER certificate.
      $blocks = @(, [System.IO.File]::ReadAllBytes($file.FullName))
    }
    for ($i = 0; $i -lt $blocks.Count; $i++) {
      $alias = $blocks.Count -eq 1 ? $baseAlias : "$baseAlias-$($i + 1)"
      $result[$alias] = @{
        Sha256 = [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($blocks[$i]))
        Pem    = "-----BEGIN CERTIFICATE-----`n" + [Convert]::ToBase64String($blocks[$i], "InsertLineBreaks") + "`n-----END CERTIFICATE-----`n"
      }
    }
  }
  return $result
}

# Entries already in a truststore whose alias starts with $Prefix:
# alias -> SHA-256 of the certificate. Uses `keytool -list -rfc` forced to
# English (-J-Duser.language=en), since keytool localizes "Alias name:".
function Get-StoreCerts {
  param(
    [Parameter(Mandatory)][string]$Keytool,
    [Parameter(Mandatory)][string]$Store,
    [Parameter(Mandatory)][string]$Prefix
  )
  $out = (& $Keytool "-J-Duser.language=en" "-J-Duser.country=US" -list -rfc -keystore $Store -storepass $storePass 2>&1) -join "`n"
  if ($LASTEXITCODE -ne 0) { throw "keytool -list failed for $Store (exit code $LASTEXITCODE): $out" }

  $result = @{}
  $entries = [regex]::Matches($out, "Alias name:\s*(\S+)[\s\S]*?-----BEGIN CERTIFICATE-----\s*([A-Za-z0-9+/=\s]+?)\s*-----END CERTIFICATE-----")
  foreach ($e in $entries) {
    $alias = $e.Groups[1].Value
    if (-not $alias.StartsWith($Prefix)) { continue }
    $der = [Convert]::FromBase64String(($e.Groups[2].Value -replace "\s", ""))
    $result[$alias] = [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($der))
  }
  return $result
}

# Makes the cacerts of one JDK match $Desired for every "$Prefix*" alias:
# missing -> import, changed (different SHA-256) -> replace, alias whose
# file was removed from $certsDir -> delete. Entries the JDK ships with
# are never touched. Unchanged entries are skipped, so reruns are cheap.
function Sync-JdkCerts {
  param(
    [Parameter(Mandatory)][string]$JdkHome,
    [Parameter(Mandatory)][System.Collections.IDictionary]$Desired,
    [Parameter(Mandatory)][string]$Prefix
  )

  $keytool = Join-Path $JdkHome "bin" ($IsWindows ? "keytool.exe" : "keytool")
  # JDK 9+: lib/security/cacerts. JDK 8: jre/lib/security/cacerts.
  $store = @(
    (Join-Path $JdkHome "lib" "security" "cacerts"),
    (Join-Path $JdkHome "jre" "lib" "security" "cacerts")
  ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
  if (-not (Test-Path -LiteralPath $keytool) -or -not $store) {
    Write-Log -Tag "java" -Level "WARN" -Message "Skipping $JdkHome - keytool or cacerts not found"
    return
  }

  $existing = Get-StoreCerts -Keytool $keytool -Store $store -Prefix $Prefix
  $added = 0; $replaced = 0; $removed = 0; $unchanged = 0

  foreach ($alias in $Desired.Keys) {
    if ($existing.ContainsKey($alias) -and $existing[$alias] -eq $Desired[$alias].Sha256) { $unchanged++; continue }
    if ($existing.ContainsKey($alias)) {
      & $keytool -delete -alias $alias -keystore $store -storepass $storePass 2>&1 | Out-Null
      if ($LASTEXITCODE -ne 0) { throw "keytool -delete $alias failed for $store (exit code $LASTEXITCODE)" }
      $replaced++
    } else {
      $added++
    }
    $tmp = [System.IO.Path]::GetTempFileName()
    try {
      Set-Content -LiteralPath $tmp -Value $Desired[$alias].Pem -NoNewline -Encoding ascii
      # -noprompt: without it keytool asks "Trust this certificate?" on stdin.
      $out = & $keytool -importcert -noprompt -trustcacerts -alias $alias -file $tmp -keystore $store -storepass $storePass 2>&1
      if ($LASTEXITCODE -ne 0) { throw "keytool -importcert $alias failed for $store (exit code $LASTEXITCODE): $out" }
    } finally {
      Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
  }

  foreach ($alias in @($existing.Keys | Where-Object { -not $Desired.Contains($_) })) {
    & $keytool -delete -alias $alias -keystore $store -storepass $storePass 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "keytool -delete $alias failed for $store (exit code $LASTEXITCODE)" }
    $removed++
  }

  Write-Log -Tag "java" -Message "Certs in $(Split-Path -Leaf $JdkHome): added $added, replaced $replaced, removed $removed, unchanged $unchanged"
}

if (-not (Test-Path -LiteralPath $certsDir)) {
  New-Item -ItemType Directory -Force -Path $certsDir | Out-Null
  Write-Log -Tag "java" -Message "Created $certsDir - drop .crt/.cer/.pem/.der files here and re-run to trust them in every JDK"
}
$desired = Get-DesiredCerts -Dir $certsDir -Prefix $certAliasPrefix
Write-Log -Tag "java" -Message "Certificates in ${certsDir}: $($desired.Count)"
foreach ($jdk in Get-InstalledJava) {
  if ($jdk.version -match '^local-\d+$') {
    # A JDK the user owns: its cacerts is modified in place (devenv-* aliases
    # only). A read-only location (e.g. under Program Files) must not fail the stage.
    Write-Log -Tag "java" -Message "$($jdk.version) is a local JDK ($(Get-LinkTarget -Path $jdk.install_path)): its cacerts is modified in place (only devenv-* entries)"
    try { Sync-JdkCerts -JdkHome $jdk.install_path -Desired $desired -Prefix $certAliasPrefix }
    catch { Write-Log -Tag "java" -Level "WARN" -Message "Could not sync certificates into $($jdk.version): $($_.Exception.Message)" }
    continue
  }
  Sync-JdkCerts -JdkHome $jdk.install_path -Desired $desired -Prefix $certAliasPrefix
}

Write-Log -Tag "java" -Message "Verifying default version"
& mise exec "java@$default" -- java -version
