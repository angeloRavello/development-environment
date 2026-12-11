# Azure CLI (`az`) — cheat sheet

**English** · [Español](README.es.md)

Optional tool: not in the menu or `-All`. Install it with
`pwsh ./main.ps1 -Tool azure-cli` (add `,kubectl` for AKS, see
[`kubectl/README.md`](../kubectl/README.md)). It comes from mise's portable
release zip/tarball, which bundles its own Python, so no admin is needed.
Telemetry and the survey prompt are off (`AZURE_CORE_COLLECT_TELEMETRY`,
`AZURE_OUTPUT_SHOW_SURVEY_MESSAGE`). Upgrade by re-running the stage,
never with `az upgrade`.

## Log in

| Command                                                                                  | When                                                                                                      |
| ---------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `az login`                                                                               | Interactive login. On Windows a Windows account picker opens (WAM broker); on Linux your browser opens    |
| `az config set core.enable_broker_on_windows=false` then `az login`                      | Windows: use the browser instead of the account picker                                                    |
| `az login --use-device-code`                                                             | No usable browser (SSH, WSL, a locked-down browser): open the printed URL on any device and type the code |
| `az login --tenant <tenant-id-or-domain>`                                                | Your account is in several tenants, or MFA is required by a specific tenant                               |
| `az login --allow-no-subscriptions`                                                      | The account has no subscription (tenant-level work only, e.g. `az ad`)                                    |
| `az login --service-principal -u <app-id> --certificate <cert.pem> --tenant <tenant-id>` | Automation with a certificate. The PEM must hold the private key and the certificate (see below)          |
| `az login --service-principal -u <app-id> -p <secret> --tenant <tenant-id>`              | Automation with a client secret. `-p` no longer accepts a certificate                                     |
| `az logout` / `az account clear`                                                         | Log out the current account / every account                                                               |

A `.pfx` certificate must be converted to PEM (key + certificate in one file) first:

```bash
openssl pkcs12 -in cert.pfx -out cert.pem -nodes
```

Keep `cert.pem` outside any git repository: it contains the private key.

## Accounts and subscriptions

| Command                          | Action                                          |
| -------------------------------- | ----------------------------------------------- |
| `az account show -o table`       | Current account, tenant and subscription        |
| `az account list -o table`       | Every subscription you can use                  |
| `az account set -s <name-or-id>` | Switch the default subscription                 |
| `az account get-access-token`    | Check the login actually works (prints a token) |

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

Symptom: `az login` (or any `az` command) fails with `certificate verify
failed`, `CERTIFICATE_VERIFY_FAILED` or `self-signed certificate in
certificate chain`, while the Azure portal works in the browser.

Cause: the company proxy inspects HTTPS. It re-signs every site with the
company's own root certificate. The browser trusts that root because it uses
the Windows certificate store, where IT installed it. `az` does not: its
bundled Python only trusts its own list (`certifi/cacert.pem`). Check it in
the browser: on the Azure portal, padlock > certificate > "Issued by" (or the
top of the certification path) shows your company instead of DigiCert or
Microsoft.

**Fix (no admin): one script.**

| Command                                               | Action                                                                                                                                                                                                                                                                          |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `pwsh azure-cli/trust-corporate-ca.ps1 -DiagnoseOnly` | Shows the certificate chain of `login.microsoftonline.com`, `management.azure.com` and `graph.microsoft.com` (site first, root last) and says, per site, whether `az` trusts it. Changes nothing                                                                                |
| `pwsh azure-cli/trust-corporate-ca.ps1`               | Same diagnosis, then the fix: saves the company certificates to `~/.config/azure-cli/corporate-ca.pem`, writes `~/.config/azure-cli/ca-bundle.pem` (az's list + those certificates) and sets the user variable `REQUESTS_CA_BUNDLE` to it. Open a NEW terminal, then `az login` |
| `pwsh azure-cli/trust-corporate-ca.ps1 -Refresh`      | Rebuilds the bundle from the saved certificates, offline. `pwsh ./main.ps1 -Tool azure-cli` runs it after every upgrade                                                                                                                                                         |

How to read the diagnosis:

| Output                                                     | Meaning                                                                                                  |
| ---------------------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| `OK - the root is already trusted by az` on every site     | No SSL inspection: the problem is something else. Run `az login --debug` and look for the URL that fails |
| `root NOT trusted by az - SSL inspection by: CN=<company>` | The company proxy: the normal run fixes it                                                               |
| `could not connect`                                        | Network or proxy problem before TLS: see "Behind a corporate proxy"                                      |

The script only reads the Windows certificate store, through the same
system proxy settings the browser uses. The bundle keeps every public root
`az` already trusted, so other Python tools that read `REQUESTS_CA_BUNDLE`
keep working. Undo: delete the two files and the `REQUESTS_CA_BUNDLE` user
variable.

Never "fix" this with `AZURE_CLI_DISABLE_CONNECTION_VERIFICATION`: it turns
off TLS verification for every request.

The same company certificate is needed by other tools behind that proxy:
Java/Maven (copy `corporate-ca.pem` into `~/.config/java/certs`, then
`pwsh ./main.ps1 -Tool java`), and npm (`NODE_EXTRA_CA_CERTS` pointing at
`corporate-ca.pem`).

## Troubleshooting

| Command                | Action                                                      |
| ---------------------- | ----------------------------------------------------------- |
| `az version`           | Installed CLI and extension versions                        |
| `az <command> --debug` | Full HTTP trace: shows the proxy, the URL and the TLS error |
| `mise where azure-cli` | Folder of the installed CLI                                 |
| `az config get`        | Settings stored in `~/.azure/config`                        |
