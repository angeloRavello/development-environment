# Azure CLI (`az`) — cheat sheet

Optional tool: not in the menu or `-All`. Install it with
`pwsh ./main.ps1 -Tool azure-cli` (add `,kubectl` for AKS, see
[`kubectl/README.md`](../kubectl/README.md)). It comes from mise's portable
release zip/tarball, which bundles its own Python, so no admin is needed.
Telemetry and the survey prompt are off (`AZURE_CORE_COLLECT_TELEMETRY`,
`AZURE_OUTPUT_SHOW_SURVEY_MESSAGE`). Upgrade by re-running the stage,
never with `az upgrade`.

## Log in

| Command | When |
| --- | --- |
| `az login` | Interactive login. On Windows a Windows account picker opens (WAM broker); on Linux your browser opens |
| `az config set core.enable_broker_on_windows=false` then `az login` | Windows: use the browser instead of the account picker |
| `az login --use-device-code` | No usable browser (SSH, WSL, a locked-down browser): open the printed URL on any device and type the code |
| `az login --tenant <tenant-id-or-domain>` | Your account is in several tenants, or MFA is required by a specific tenant |
| `az login --allow-no-subscriptions` | The account has no subscription (tenant-level work only, e.g. `az ad`) |
| `az login --service-principal -u <app-id> --certificate <cert.pem> --tenant <tenant-id>` | Automation with a certificate. The PEM must hold the private key and the certificate (see below) |
| `az login --service-principal -u <app-id> -p <secret> --tenant <tenant-id>` | Automation with a client secret. `-p` no longer accepts a certificate |
| `az logout` / `az account clear` | Log out the current account / every account |

A `.pfx` certificate must be converted to PEM (key + certificate in one file) first:

```bash
openssl pkcs12 -in cert.pfx -out cert.pem -nodes
```

Keep `cert.pem` outside any git repository: it contains the private key.

## Accounts and subscriptions

| Command | Action |
| --- | --- |
| `az account show -o table` | Current account, tenant and subscription |
| `az account list -o table` | Every subscription you can use |
| `az account set -s <name-or-id>` | Switch the default subscription |
| `az account get-access-token` | Check the login actually works (prints a token) |

## Behind a corporate proxy

`az` reads the standard proxy variables. Set them as **user** variables
(no admin), then open a new terminal:

```powershell
[Environment]::SetEnvironmentVariable("HTTPS_PROXY", "http://proxy.company.com:8080", "User")
[Environment]::SetEnvironmentVariable("HTTP_PROXY",  "http://proxy.company.com:8080", "User")
[Environment]::SetEnvironmentVariable("NO_PROXY",    "localhost,127.0.0.1,.company.com", "User")
```

Linux: `export HTTPS_PROXY=...` (same three) in `~/.bashrc`. With proxy
credentials: `http://user:password@proxy.company.com:8080` (URL-encode
special characters; the password is then stored in plain text).

## Corporate TLS certificate (SSL inspection)

Errors like `CERTIFICATE_VERIFY_FAILED` or `self-signed certificate in
certificate chain` mean the proxy re-signs HTTPS with a company root CA. The
bundled Python does **not** use the Windows certificate store: it trusts only
its own `certifi` bundle. Give it a bundle that also contains the company CA:

```powershell
# 1. Find the bundle shipped with the installed az
$bundle = Get-ChildItem -Recurse -Filter cacert.pem (mise where azure-cli) | Select-Object -First 1
# 2. Copy it next to your config and append the company root CA (PEM, Base-64)
$custom = Join-Path $HOME ".config" "azure-cli" "ca-bundle.pem"
New-Item -ItemType Directory -Force (Split-Path $custom) | Out-Null
Get-Content $bundle.FullName, "C:\path\to\company-root-ca.pem" | Set-Content $custom
# 3. Point az (Python requests) at it
[Environment]::SetEnvironmentVariable("REQUESTS_CA_BUNDLE", $custom, "User")
```

Export the company root CA from the browser (padlock > certificate > the top
of the chain > Export, "Base-64 encoded X.509") or ask IT for it. Redo step 1
and 2 after an `az` upgrade only if Microsoft's own CAs change; the copy
keeps working otherwise. Never "fix" this with `AZURE_CLI_DISABLE_CONNECTION_VERIFICATION`:
it turns TLS verification off for every request.

## Troubleshooting

| Command | Action |
| --- | --- |
| `az version` | Installed CLI and extension versions |
| `az <command> --debug` | Full HTTP trace: shows the proxy, the URL and the TLS error |
| `mise where azure-cli` | Folder of the installed CLI |
| `az config get` | Settings stored in `~/.azure/config` |
