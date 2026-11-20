#Requires -Version 7.0
# Installs Eclipse Temurin JDK 8, 11, 17, 21 and 25 side-by-side via mise.
# Runs under pwsh7 on both Windows and Linux. 25 is set as the global
# default (what `java`/`javac` resolve to with no extra config); the other
# four stay installed on disk so any project can pin to them via its own
# mise.toml without re-downloading.
#
# Temurin specifically (not the generic "openjdk-N" mise resolves by
# default) - Adoptium keeps Temurin build artifacts available long-term
# for every LTS release, unlike some other distributions whose older
# builds get pulled once a newer one ships. Confirmed all five versions
# below resolve via `mise latest java@temurin-<N>` before writing this.
#
# Three steps, in this order:
#   1. Install. `mise install java@temurin-<N>` resolves the prefix against
#      the REMOTE list, so it installs every new patch release of that
#      major as it ships (it is only a no-op when the newest patch is
#      already installed). Older patches are not removed by mise.
#   2. Prune. Per major, keep only the two newest installed patches (the
#      current one and the previous one, as a fallback) and uninstall the
#      rest. Not `mise prune`: that removes every version no config file
#      references, and only the default (temurin-25) is in the global
#      config, so it would delete 8/11/17/21 entirely.
#   3. Certificates. Import every certificate in ~/.config/java/certs into
#      the cacerts truststore of every installed JDK (see Sync-JdkCerts).
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "bootstrap" "common.ps1")

$versions = @("temurin-8", "temurin-11", "temurin-17", "temurin-21", "temurin-25")
$default = "temurin-25"
$keepPerMajor = 2

# Per-machine certificates (corporate proxy, internal CAs). Kept outside
# this repo on purpose: they belong to the machine, not to the dotfiles.
$certsDir = Join-Path (Get-HomeDir) ".config" "java" "certs"
$certAliasPrefix = "devenv-"
$storePass = "changeit"   # JDK default cacerts password

Write-Log -Tag "java" -Message "Versions to ensure installed: $($versions -join ', ')"
Write-Log -Tag "java" -Message "Global default will be: $default"

# --- 1. Install ---
foreach ($v in $versions) {
  Invoke-ExternalCommand -Exe "mise" -Arguments @("install", "java@$v") -Label "mise install java@$v"
}

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "java@$default") -Label "mise use --global java@$default"

# Installed java versions as reported by mise: objects with .version
# (e.g. "temurin-17.0.21+9") and .install_path.
function Get-InstalledJava {
  $json = & mise ls java --installed --json
  if ($LASTEXITCODE -ne 0) { throw "mise ls java --installed --json exited with code $LASTEXITCODE" }
  return @($json | ConvertFrom-Json)
}

# Sort key that orders patch releases numerically: every digit group is
# zero-padded, so "17.0.20+101" sorts after "17.0.20+8" and "17.0.21+9"
# after both.
function Get-VersionSortKey {
  param([Parameter(Mandatory)][string]$Version)
  return (([regex]::Matches($Version, "\d+") | ForEach-Object { $_.Value.PadLeft(10, "0") }) -join ".")
}

# --- 2. Prune: keep the $keepPerMajor newest patches of each managed major ---
$installed = Get-InstalledJava
foreach ($v in $versions) {
  $major = $v -replace "^temurin-", ""
  $patches = @($installed | Where-Object { $_.version -match "^temurin-$major\." } |
      Sort-Object -Property { Get-VersionSortKey $_.version } -Descending)
  $keep = @($patches | Select-Object -First $keepPerMajor)
  $remove = @($patches | Select-Object -Skip $keepPerMajor)
  Write-Log -Tag "java" -Message "$v installed: $($patches.Count), keeping: $(($keep.version) -join ', ')"
  foreach ($old in $remove) {
    Invoke-ExternalCommand -Exe "mise" -Arguments @("uninstall", "java@$($old.version)") -Label "mise uninstall java@$($old.version)"
  }
}

# --- 3. Certificates ---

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
  Sync-JdkCerts -JdkHome $jdk.install_path -Desired $desired -Prefix $certAliasPrefix
}

Write-Log -Tag "java" -Message "Verifying default version"
& mise exec "java@$default" -- java -version
