#Requires -Version 7.0
# Fixes `kubectl` failing with "tls: failed to verify certificate: x509:
# certificate signed by unknown authority" against an AKS cluster behind a
# corporate proxy that inspects HTTPS (SSL inspection).
#
# Why: `az aks get-credentials` stores the cluster's OWN CA in the kubeconfig
# (clusters[].cluster.certificate-authority-data). With a CA there, kubectl
# trusts ONLY that CA - not the Windows certificate store. The proxy
# re-signs the API server's certificate (*.azmk8s.io) with the company CA,
# which that CA does not know.
#
# What it does, for the current kubectl context (or -Context):
#   1. Connects to the cluster's API server through the system proxy and
#      prints the certificate chain it gets.
#   2. Checks that chain against the cluster CA from the kubeconfig. Valid =
#      no inspection, nothing to do.
#   3. Otherwise appends the chain's CA certificates (the company's, taken
#      from the Windows store, which the browser trusts) to that cluster's
#      certificate-authority-data with `kubectl config set`. The cluster CA
#      stays, so it keeps working off the corporate network too.
# No admin: only the kubeconfig is written. A backup of it goes to
# <BACKUP_DIR>/<timestamp>/kubeconfig first.
#
#   pwsh kubectl/trust-corporate-ca.ps1 -DiagnoseOnly
#   pwsh kubectl/trust-corporate-ca.ps1
#   pwsh kubectl/trust-corporate-ca.ps1 -Context <name>
#
# Re-run it after every `az aks get-credentials`: that command rewrites the
# cluster entry, CA included.
[CmdletBinding()]
param(
  [switch]$DiagnoseOnly,
  [string]$Context,
  [int]$TimeoutSec = 20
)
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")
$tag = "kubectl"

# True when $Chain (leaf first) validates against $Roots ONLY (custom trust,
# no system store), the way kubectl does with certificate-authority-data.
# Revocation is not checked (kubectl does not either).
function Test-ChainTrustedBy {
  param([Parameter(Mandatory)][object[]]$Chain, [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Roots)
  if ($Roots.Count -eq 0) { return $false }
  $x = [System.Security.Cryptography.X509Certificates.X509Chain]::new()
  try {
    $x.ChainPolicy.TrustMode = [System.Security.Cryptography.X509Certificates.X509ChainTrustMode]::CustomRootTrust
    $x.ChainPolicy.RevocationMode = [System.Security.Cryptography.X509Certificates.X509RevocationMode]::NoCheck
    foreach ($r in $Roots) { [void]$x.ChainPolicy.CustomTrustStore.Add($r) }
    foreach ($c in ($Chain | Select-Object -Skip 1)) { [void]$x.ChainPolicy.ExtraStore.Add($c) }
    return $x.Build($Chain[0])
  } finally { $x.Dispose() }
}

# CA certificates to append: every non-leaf chain certificate not already in
# the cluster CA. Pure, tested with fixtures.
function Get-CertificatesToAppend {
  param([Parameter(Mandatory)][object[]]$Chain, [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$ClusterCa)
  $have = @($ClusterCa | ForEach-Object Thumbprint)
  return @($Chain | Select-Object -Skip 1 | Where-Object { $_.Thumbprint -notin $have })
}

function ConvertFrom-PemText {
  param([Parameter(Mandatory)][string]$Pem)
  $collection = [System.Security.Cryptography.X509Certificates.X509Certificate2Collection]::new()
  $collection.ImportFromPem($Pem)
  return @($collection)
}

if ($MyInvocation.InvocationName -eq '.') { return }   # dot-sourced by a test: functions only

$kubectl = (Get-Command kubectl -ErrorAction SilentlyContinue).Source
if (-not $kubectl) { throw "kubectl not found on PATH. Run: pwsh ./main.ps1 -Tool kubectl" }

$viewArgs = @("config", "view", "--minify", "--raw", "-o", "json")
if ($Context) { $viewArgs += @("--context", $Context) }
$view = Invoke-ProcessWithTimeout -FilePath $kubectl -Arguments $viewArgs -TimeoutSec 30
if ($view.ExitCode -ne 0) { throw "kubectl config view failed: $($view.StdErr.Trim()). Run az aks get-credentials first (see kubectl/README.md)." }
$config = $view.StdOut | ConvertFrom-Json
$cluster = @($config.clusters)[0]
if (-not $cluster) { throw "No cluster in the current kubeconfig context." }
$clusterName = $cluster.name
$server = $cluster.cluster.server
Write-Log -Tag $tag -Message "Context: $(@($config.contexts)[0].name)  cluster: $clusterName  server: $server"

$caData = $cluster.cluster.'certificate-authority-data'
if (-not $caData) {
  Write-Log -Tag $tag -Level "WARN" -Message "This cluster has no certificate-authority-data (it uses a CA file or the system store). Nothing to change here: if it fails, the CA file must contain the company certificate."
  return
}
$caPem = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($caData))
$clusterCa = @(ConvertFrom-PemText -Pem $caPem)

# Connect the way kubectl does: through a proxy only when HTTPS_PROXY is set
# (Go ignores the Windows/browser proxy), else directly. The other route is
# the fallback, since the corporate setup may differ.
$envProxy = $env:HTTPS_PROXY ? $env:HTTPS_PROXY : $env:https_proxy
$routes = $envProxy ? @("proxy", "direct") : @("direct", "proxy")
$chain = $null
$failures = @()
foreach ($route in $routes) {
  try {
    $chain = @(Get-TlsChain -Target $server -TimeoutSec $TimeoutSec -NoProxy:($route -eq "direct"))
    Write-Log -Tag $tag -Message "Connected to the API server ($route)"
    break
  } catch {
    $msg = $_.Exception.GetBaseException().Message
    $failures += "${route}: $msg"
    Write-Log -Tag $tag -Level "WARN" -Message "Could not connect to $server ($route): $msg"
  }
}
if (-not $chain) {
  throw "Could not connect to $server by any route ($($failures -join ' / ')). kubectl itself reaches it (it fails later, on the certificate), so tell IT both messages: the API server ($(([uri]$server).Host)) is blocked or needs a proxy setting."
}
Write-Log -Tag $tag -Message "API server certificate chain (site first, root last):"
for ($i = 0; $i -lt $chain.Count; $i++) {
  Write-Log -Tag $tag -Message ("  {0}. {1}  (issued by: {2})" -f ($i + 1), $chain[$i].Subject, $chain[$i].Issuer)
}

if (Test-ChainTrustedBy -Chain $chain -Roots $clusterCa) {
  Write-Log -Tag $tag -Message "OK - the kubeconfig's CA already validates this chain (no SSL inspection, or already fixed). If kubectl still fails, run it with -v=6."
  return
}
Write-Log -Tag $tag -Level "WARN" -Message "The kubeconfig's CA does NOT validate this chain - SSL inspection by: $($chain[-1].Subject)"

$add = @(Get-CertificatesToAppend -Chain $chain -ClusterCa $clusterCa)
if ($add.Count -eq 0) { throw "The proxy sent no CA certificate to add, and the Windows store could not complete the chain. Export the company root from the browser and append it to the CA manually (kubectl/README.md)." }
# Must validate after the change, or the edit would be pointless.
if (-not (Test-ChainTrustedBy -Chain $chain -Roots (@($clusterCa) + $add))) {
  throw "Even with the company certificates the chain does not validate - not changing the kubeconfig."
}

if (@($config.users)[0].user.'client-certificate-data') {
  Write-Log -Tag $tag -Level "WARN" -Message "This context logs in with a client certificate (az aks get-credentials --admin). A proxy that inspects TLS breaks client-certificate login; use the Entra ID login (kubelogin convert-kubeconfig -l azurecli) or ask IT to exclude *.azmk8s.io from inspection."
}

if ($DiagnoseOnly) {
  Write-Log -Tag $tag -Message "DiagnoseOnly: would append $($add.Count) certificate(s) to cluster '$clusterName': $(($add | ForEach-Object Subject) -join '; ')"
  return
}

# Backup of the kubeconfig file(s) in use before writing.
$paths = Get-BootstrapPaths
$backupDir = Join-Path $paths.BackupDir (Get-Date -Format "yyyyMMdd-HHmmss") "kubeconfig"
New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
$kubeconfigs = if ($env:KUBECONFIG) { $env:KUBECONFIG -split [IO.Path]::PathSeparator } else { @(Join-Path (Get-HomeDir) ".kube" "config") }
foreach ($file in ($kubeconfigs | Where-Object { $_ -and (Test-Path -LiteralPath $_) })) {
  Copy-Item -LiteralPath $file -Destination (Join-Path $backupDir ([IO.Path]::GetFileName($file))) -Force
}
Write-Log -Tag $tag -Message "Backup of the kubeconfig: $backupDir"

$newPem = $caPem.TrimEnd() + "`n" + (($add | ForEach-Object { $_.ExportCertificatePem() }) -join "`n") + "`n"
$newData = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($newPem))
# kubectl base64-decodes the value it is given for a []byte field (--set-raw-bytes=false, the default).
$set = Invoke-ProcessWithTimeout -FilePath $kubectl -Arguments @("config", "set", "clusters.$clusterName.certificate-authority-data", $newData) -TimeoutSec 30
if ($set.ExitCode -ne 0) { throw "kubectl config set failed: $($set.StdErr.Trim())" }
Write-Log -Tag $tag -Message "Appended $($add.Count) certificate(s) to cluster '$clusterName': $(($add | ForEach-Object Subject) -join '; ')"
Write-Log -Tag $tag -Message "Try: kubectl get deployments. Re-run this script after every az aks get-credentials."
