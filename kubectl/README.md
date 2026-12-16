# kubectl + Azure kubelogin — cheat sheet

**English** · [Español](README.es.md)

Optional tool: not in the menu or `-All`. Install it with
`pwsh ./main.ps1 -Tool kubectl` (for AKS also `azure-cli`:
`-Tool azure-cli,kubectl`). It installs `kubectl` and Azure `kubelogin`
(the credential plugin AKS clusters with Microsoft Entra ID need) through
mise. Neither has telemetry. Step-by-step AKS guide (sign-in, certificate,
diagnosing pods): [`azure/AKS/README.md`](../azure/AKS/README.md).

## Connect to an AKS cluster

Log in to Azure first (`az login`, see [`azure-cli/README.md`](../azure-cli/README.md)).

| Command                                                                                                   | Action                                                                                                 |
| --------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `az aks get-credentials -g <resource-group> -n <cluster>`                                                 | Add the cluster to `~/.kube/config` and make it the current context                                    |
| `kubelogin convert-kubeconfig -l azurecli`                                                                | Reuse your `az login` for kubectl: no extra browser prompt                                             |
| `kubelogin convert-kubeconfig -l devicecode`                                                              | Log in with a device code instead (default mode)                                                       |
| `kubelogin convert-kubeconfig -l interactive`                                                             | Log in through the browser instead                                                                     |
| `kubelogin convert-kubeconfig -l spn --client-id <app-id> -t <tenant-id> --client-certificate <cert.pfx>` | Service principal with a certificate (PFX or PEM; PFX password in `AZURE_CLIENT_CERTIFICATE_PASSWORD`) |
| `kubelogin remove-cache-dir`                                                                              | Clear cached logins (wrong account, expired login)                                                     |
| `az aks get-credentials -g <rg> -n <cluster> --admin`                                                     | Local admin credentials, only if the cluster allows local accounts                                     |

Run `kubelogin convert-kubeconfig` again after every `az aks get-credentials`,
since that command rewrites the user entry.

## After the cluster is stopped and started

Starting or stopping an AKS cluster does not change your kubeconfig, so do
NOT run `az aks get-credentials` by reflex: it rewrites the cluster and user
entries and drops both the `azurecli` login and the corporate CA (see
"Corporate TLS certificate" below).

1. Check it is up: `az aks show -g <rg> -n <cluster> --query "{power:powerState.code, state:provisioningState}" -o table`
   must show `Running` and `Succeeded`. If `Stopped`: `az aks start -g <rg> -n <cluster>`
   and wait for `Succeeded` (costs money; warn others on a shared cluster).
2. Try it as is: `kubectl get nodes`. Works = done.
3. If it fails, the error says what to do:

| Error                                           | Fix                                                       |
| ----------------------------------------------- | --------------------------------------------------------- |
| `x509: certificate signed by unknown authority` | `pwsh kubectl/trust-corporate-ca.ps1`                     |
| Expired token, `401`, a login prompt            | `az login`; if it persists `kubelogin remove-cache-dir`   |
| `no such host`, `timeout`, `connection refused` | Still starting (back to step 1), or a network/VPN problem |

Only for a new cluster or a broken kubeconfig, run all three, in this order:

```powershell
az aks get-credentials -g <rg> -n <cluster> --overwrite-existing
kubelogin convert-kubeconfig -l azurecli
pwsh kubectl/trust-corporate-ca.ps1
```

## Everyday commands

| Command                                                 | Action                                                                              |
| ------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `kubectl config get-contexts`                           | List clusters/contexts                                                              |
| `kubectl config use-context <name>`                     | Switch cluster                                                                      |
| `kubectl config set-context --current --namespace=<ns>` | Default namespace for the current context                                           |
| `kubectl get pods -A`                                   | Pods in every namespace                                                             |
| `kubectl get pods -n <ns> -o wide`                      | Pods with node and IP                                                               |
| `kubectl describe pod <pod> -n <ns>`                    | Events: why a pod does not start                                                    |
| `kubectl logs -f <pod> -n <ns>`                         | Follow logs (`-c <container>` for multi-container pods, `--previous` after a crash) |
| `kubectl exec -it <pod> -n <ns> -- sh`                  | Shell inside a container                                                            |
| `kubectl port-forward svc/<service> 8080:80 -n <ns>`    | Reach a service on `localhost:8080`                                                 |
| `kubectl rollout restart deploy/<name> -n <ns>`         | Restart a deployment                                                                |
| `kubectl auth can-i <verb> <resource> -n <ns>`          | Check your permissions                                                              |

## Behind a corporate proxy

kubectl and kubelogin are Go programs: they read `HTTPS_PROXY`, `HTTP_PROXY`
and `NO_PROXY` (set them as user variables, see the azure-cli README). Add
the API server addresses of private clusters to `NO_PROXY`. A proxy for one
cluster only goes in the kubeconfig instead:

```powershell
kubectl config set-cluster <cluster> --proxy-url=http://proxy.company.com:8080
```

## Corporate TLS certificate (SSL inspection)

Symptom: `az login` works, but `kubectl get ...` fails with `Unable to connect
to the server: tls: failed to verify certificate: x509: certificate signed by
unknown authority`.

Cause: `az aks get-credentials` writes the cluster's own CA into the
kubeconfig (`certificate-authority-data`), and with a CA there kubectl trusts
**only** that CA, never the Windows certificate store. The company proxy
re-signs the API server's certificate (`*.azmk8s.io`) with the company CA,
which the cluster CA does not know.

| Command                                               | Action                                                                                                                                                                                                                      |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `pwsh kubectl/trust-corporate-ca.ps1 -DiagnoseOnly`   | Prints the API server's certificate chain (current context) and whether the kubeconfig's CA accepts it. Changes nothing                                                                                                     |
| `pwsh kubectl/trust-corporate-ca.ps1`                 | Same, then appends the company CA certificates (from the Windows store, the ones the browser trusts) to that cluster's `certificate-authority-data`. Backs up the kubeconfig to `<BACKUP_DIR>/<timestamp>/kubeconfig` first |
| `pwsh kubectl/trust-corporate-ca.ps1 -Context <name>` | Another context instead of the current one                                                                                                                                                                                  |

It connects the way kubectl does: directly, or through `HTTPS_PROXY` when
that variable is set (kubectl ignores the Windows/browser proxy). If that
route fails it tries the other one, and prints the error of each. When both
fail, the API server is blocked before TLS: give IT those two messages.

Re-run it after every `az aks get-credentials`, which rewrites the cluster
entry. The cluster CA is kept, so the kubeconfig still works outside the
company network. Admin credentials (`--admin`, a client certificate) cannot
work through a TLS-inspecting proxy at all; use the Entra ID login
(`kubelogin convert-kubeconfig -l azurecli`). The clean long-term fix is IT
excluding `*.azmk8s.io` from SSL inspection.

On Linux without a CA in the kubeconfig, add the company root to the system
store or point `SSL_CERT_FILE` at a PEM bundle that contains it. Never use
`--insecure-skip-tls-verify`.

## Troubleshooting

| Command                        | Action                                                             |
| ------------------------------ | ------------------------------------------------------------------ |
| `kubectl version`              | Client and server versions (the server part needs a working login) |
| `kubectl get nodes -v=6`       | Shows each HTTP call: proxy, URL, status code                      |
| `kubectl config view --minify` | The current context's cluster, user and namespace                  |
