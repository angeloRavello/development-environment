#Requires -Version 7.0
# Installs kubectl and Azure kubelogin via mise. OPTIONAL stage: not in
# main.ps1's menu nor in -All; only `pwsh ./main.ps1 -Tool kubectl` installs
# it. Runs under pwsh7 on both Windows and Linux.
#
#   kubectl         - registry `kubectl` = aqua:kubernetes/kubernetes/kubectl
#   azure-kubelogin - registry `azure-kubelogin` = aqua:Azure/kubelogin.
#                     AKS clusters with Microsoft Entra ID authentication
#                     call `kubelogin get-token` from the kubeconfig, so
#                     kubectl fails against them without it. NOT the
#                     registry's `kubelogin` (aqua:int128/kubelogin), a
#                     different OIDC plugin with the same binary name.
#
# Checked with mise 2026.11.12: kubectl 1.37.3 and kubelogin 0.2.22 run, and
# mise puts kubelogin's bin/<os>_<arch> folder on PATH by itself.
# Neither tool has telemetry or an update check.
#
# Idempotent: `mise use --global` is a no-op when already up to date.
$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot ".." "lib" "common.ps1")

Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "kubectl") -Label "mise use --global kubectl"
Invoke-ExternalCommand -Exe "mise" -Arguments @("use", "--global", "azure-kubelogin") -Label "mise use --global azure-kubelogin"

Write-Log -Tag "kubectl" -Message "Done. Open a NEW terminal. AKS: az aks get-credentials, then kubelogin convert-kubeconfig (see kubectl/README.md)."
