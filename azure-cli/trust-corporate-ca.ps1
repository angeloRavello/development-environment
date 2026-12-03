#Requires -Version 7.0
# Fixes `az login` failing with "certificate verification failed" behind a
# corporate proxy that inspects HTTPS (SSL inspection: the proxy re-signs
# every site with the company's own root CA).
#
# Why az fails while the browser works: browsers use the Windows certificate
# store, where IT installed the company root. The Azure CLI bundles its own
# Python, which trusts only its own `certifi` bundle (cacert.pem) and ignores
# the Windows store.
#
# What it does (no admin: it only READS the Windows store):
#   1. Connects to the Azure endpoints az uses, through the system proxy, and
#      prints the certificate chain each one presents.
#   2. Every chain certificate (except the site's own) whose root is NOT in
#      az's certifi bundle is the company's: it is saved to
#      ~/.config/azure-cli/corporate-ca.pem.
#   3. Writes ~/.config/azure-cli/ca-bundle.pem = certifi bundle + those
#      certificates, and sets the user env var REQUESTS_CA_BUNDLE to it.
#
#   pwsh azure-cli/trust-corporate-ca.ps1 -DiagnoseOnly   # print, change nothing
#   pwsh azure-cli/trust-corporate-ca.ps1                 # diagnose + fix
#   pwsh azure-cli/trust-corporate-ca.ps1 -Refresh        # rebuild the bundle from
#                                                         # the saved corporate-ca.pem
#                                                         # (no network; azure-cli/install.ps1
#                                                         # runs this after an upgrade)
[CmdletBinding()]
param(
  [switch]$DiagnoseOnly,
  [switch]$Refresh,
  [string[]]$Hosts = @("login.microsoftonline.com", "management.azure.com", "graph.microsoft.com"),
  [int]$TimeoutSec = 20
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")
$tag = "azure-cli"

$configDir = Join-Path (Get-HomeDir) ".config" "azure-cli"
$corporateFile = Join-Path $configDir "corporate-ca.pem"
$bundleFile = Join-Path $configDir "ca-bundle.pem"

# The certifi bundle shipped inside the installed az (Lib/site-packages/
# certifi/cacert.pem on Windows; found by name so the Linux layout works too).
function Get-AzCertifiBundle {
  $mise = (Get-Command mise -ErrorAction Stop).Source
  $where = Invoke-ProcessWithTimeout -FilePath $mise -Arguments @("where", "azure-cli") -TimeoutSec 30
  $root = "$($where.StdOut)".Trim()
  if ($where.ExitCode -ne 0 -or -not $root) { throw "azure-cli is not installed through mise (mise where azure-cli failed). Run: pwsh ./main.ps1 -Tool azure-cli" }
  $file = Get-ChildItem -LiteralPath $root -Recurse -Filter "cacert.pem" -File |
    Where-Object { $_.Directory.Name -eq "certifi" } | Select-Object -First 1
  if (-not $file) { throw "certifi/cacert.pem not found under $root" }
  return $file.FullName
}

function Import-PemCertificates {
  param([Parameter(Mandatory)][string]$Path)
  $collection = [System.Security.Cryptography.X509Certificates.X509Certificate2Collection]::new()
  $collection.ImportFromPemFile($Path)
  return @($collection)
}

# The chain a TLS endpoint presents, as .NET builds it (Windows store +
# what the server sent). Goes through the system proxy like az does. A C#
# helper because the validation callback runs on a thread with no
# PowerShell runspace.
if (-not ("DevEnv.TlsChainProbe" -as [type])) {
  Add-Type -TypeDefinition @"
using System;
using System.Linq;
using System.Net.Http;
using System.Security.Cryptography.X509Certificates;
namespace DevEnv {
  public static class TlsChainProbe {
    public static X509Certificate2[] Get(string host, int timeoutSec) {
      X509Certificate2[] result = null;
      var handler = new HttpClientHandler();
      handler.ServerCertificateCustomValidationCallback = (req, cert, chain, errors) => {
        if (chain != null && chain.ChainElements.Count > 0) {
          result = chain.ChainElements.Cast<X509ChainElement>().Select(e => new X509Certificate2(e.Certificate)).ToArray();
        } else if (cert != null) {
          result = new[] { new X509Certificate2(cert) };
        }
        return true;
      };
      using (var client = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(timeoutSec) }) {
        try { client.GetAsync("https://" + host + "/").GetAwaiter().GetResult().Dispose(); }
        catch (Exception) { if (result == null) throw; }
      }
      return result;
    }
  }
}
"@
}

# Pure decision, tested with fixtures: from one chain (leaf first, root
# last) and the thumbprints certifi already trusts, the certificates to add.
# Empty when the root is publicly trusted (no inspection on that host).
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

function Write-CaBundle {
  param([Parameter(Mandatory)][string]$CertifiPath, [Parameter(Mandatory)][object[]]$Extra)
  New-Item -ItemType Directory -Force -Path $configDir | Out-Null
  $extraPem = ($Extra | ForEach-Object { "# $($_.Subject)`n" + $_.ExportCertificatePem() }) -join "`n"
  Set-Content -LiteralPath $corporateFile -Value $extraPem -Encoding utf8NoBOM
  $bundle = (Get-Content -LiteralPath $CertifiPath -Raw).TrimEnd() + "`n`n# --- corporate CA (azure-cli/trust-corporate-ca.ps1) ---`n" + $extraPem + "`n"
  Set-Content -LiteralPath $bundleFile -Value $bundle -Encoding utf8NoBOM -NoNewline
  Set-UserEnvVar -Name "REQUESTS_CA_BUNDLE" -Value $bundleFile
  Write-Log -Tag $tag -Message "Wrote $bundleFile ($($Extra.Count) corporate certificate(s) + az's certifi bundle). Open a NEW terminal, then: az login"
}

if ($MyInvocation.InvocationName -eq '.') { return }   # dot-sourced by a test: functions only

$certifi = Get-AzCertifiBundle

if ($Refresh) {
  if (-not (Test-Path -LiteralPath $corporateFile)) { Write-Log -Tag $tag -Message "No $corporateFile - nothing to refresh"; return }
  Write-CaBundle -CertifiPath $certifi -Extra (Import-PemCertificates -Path $corporateFile)
  return
}

$trusted = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($c in (Import-PemCertificates -Path $certifi)) { [void]$trusted.Add($c.Thumbprint) }
Write-Log -Tag $tag -Message "az trusts $($trusted.Count) certificates ($certifi)"

$missing = [ordered]@{}
foreach ($h in $Hosts) {
  try {
    $chain = @([DevEnv.TlsChainProbe]::Get($h, $TimeoutSec))
  } catch {
    Write-Log -Tag $tag -Level "WARN" -Message "${h}: could not connect ($($_.Exception.GetBaseException().Message))"
    continue
  }
  Write-Log -Tag $tag -Message "${h}: certificate chain (site first, root last):"
  for ($i = 0; $i -lt $chain.Count; $i++) {
    Write-Log -Tag $tag -Message ("  {0}. {1}  (issued by: {2})" -f ($i + 1), $chain[$i].Subject, $chain[$i].Issuer)
  }
  $add = @(Get-MissingChainCertificates -Chain $chain -TrustedThumbprints $trusted)
  if ($add.Count -eq 0) {
    Write-Log -Tag $tag -Message "${h}: OK - the root is already trusted by az, no SSL inspection here"
  } else {
    Write-Log -Tag $tag -Level "WARN" -Message "${h}: root NOT trusted by az - SSL inspection by: $($chain[-1].Subject)"
    foreach ($c in $add) { $missing[$c.Thumbprint] = $c }
  }
}

if ($missing.Count -eq 0) {
  Write-Log -Tag $tag -Message "Nothing to fix: az trusts every chain. If az login still fails, run it with --debug and look for the failing URL."
  return
}
if ($DiagnoseOnly) {
  Write-Log -Tag $tag -Message "DiagnoseOnly: $($missing.Count) certificate(s) would be added. Run again without -DiagnoseOnly to fix it."
  return
}
Write-CaBundle -CertifiPath $certifi -Extra @($missing.Values)
