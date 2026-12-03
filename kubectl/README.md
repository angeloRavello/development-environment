# kubectl + Azure kubelogin — cheat sheet

Optional tool: not in the menu or `-All`. Install it with
`pwsh ./main.ps1 -Tool kubectl` (for AKS also `azure-cli`:
`-Tool azure-cli,kubectl`). It installs `kubectl` and Azure `kubelogin`
(the credential plugin AKS clusters with Microsoft Entra ID need) through
mise. Neither has telemetry.

## Connect to an AKS cluster

Log in to Azure first (`az login`, see [`azure-cli/README.md`](../azure-cli/README.md)).

| Command | Action |
| --- | --- |
| `az aks get-credentials -g <resource-group> -n <cluster>` | Add the cluster to `~/.kube/config` and make it the current context |
| `kubelogin convert-kubeconfig -l azurecli` | Reuse your `az login` for kubectl: no extra browser prompt |
| `kubelogin convert-kubeconfig -l devicecode` | Log in with a device code instead (default mode) |
| `kubelogin convert-kubeconfig -l interactive` | Log in through the browser instead |
| `kubelogin convert-kubeconfig -l spn --client-id <app-id> -t <tenant-id> --client-certificate <cert.pfx>` | Service principal with a certificate (PFX or PEM; PFX password in `AZURE_CLIENT_CERTIFICATE_PASSWORD`) |
| `kubelogin remove-cache-dir` | Clear cached logins (wrong account, expired login) |
| `az aks get-credentials -g <rg> -n <cluster> --admin` | Local admin credentials, only if the cluster allows local accounts |

Run `kubelogin convert-kubeconfig` again after every `az aks get-credentials`,
since that command rewrites the user entry.

## Everyday commands

| Command | Action |
| --- | --- |
| `kubectl config get-contexts` | List clusters/contexts |
| `kubectl config use-context <name>` | Switch cluster |
| `kubectl config set-context --current --namespace=<ns>` | Default namespace for the current context |
| `kubectl get pods -A` | Pods in every namespace |
| `kubectl get pods -n <ns> -o wide` | Pods with node and IP |
| `kubectl describe pod <pod> -n <ns>` | Events: why a pod does not start |
| `kubectl logs -f <pod> -n <ns>` | Follow logs (`-c <container>` for multi-container pods, `--previous` after a crash) |
| `kubectl exec -it <pod> -n <ns> -- sh` | Shell inside a container |
| `kubectl port-forward svc/<service> 8080:80 -n <ns>` | Reach a service on `localhost:8080` |
| `kubectl rollout restart deploy/<name> -n <ns>` | Restart a deployment |
| `kubectl auth can-i <verb> <resource> -n <ns>` | Check your permissions |

## Behind a corporate proxy

kubectl and kubelogin are Go programs: they read `HTTPS_PROXY`, `HTTP_PROXY`
and `NO_PROXY` (set them as user variables, see the azure-cli README). Add
the API server addresses of private clusters to `NO_PROXY`. A proxy for one
cluster only goes in the kubeconfig instead:

```powershell
kubectl config set-cluster <cluster> --proxy-url=http://proxy.company.com:8080
```

Corporate TLS certificate (SSL inspection): on Windows, Go uses the Windows
certificate store, so a company root CA installed by IT already works. On
Linux add it to the system store, or point `SSL_CERT_FILE` at a PEM bundle
that contains it. Never use `--insecure-skip-tls-verify`.

## Troubleshooting

| Command | Action |
| --- | --- |
| `kubectl version` | Client and server versions (the server part needs a working login) |
| `kubectl get nodes -v=6` | Shows each HTTP call: proxy, URL, status code |
| `kubectl config view --minify` | The current context's cluster, user and namespace |
