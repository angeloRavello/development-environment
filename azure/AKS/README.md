# AKS — sign in, connect and diagnose

**English** · [Español](README.es.md)

Day-to-day guide for an AKS cluster behind a corporate network (Azure Cloud
PC, SSL inspection). Run the `pwsh` commands from the root of this repo. Every
`kubectl` command carries `-n [namespace]` right after `kubectl`, so the
namespace is never forgotten: replace `[namespace]`, `[pod]`, `[container]`,
`[deployment]`, `[replicaset]` and `[node]` with real names. For cluster-wide
objects (nodes) `-n` is accepted and ignored.

## 1. One-time setup

| Command                                               | Action                                                                       |
| ----------------------------------------------------- | ---------------------------------------------------------------------------- |
| `git pull`                                            | Bring this repo up to date                                                   |
| `pwsh ./main.ps1 -Tool azure-cli,kubectl`             | Install `az`, `kubectl` and `kubelogin` (no admin). Then open a NEW terminal |
| `pwsh azure-cli/trust-corporate-ca.ps1 -DiagnoseOnly` | Check whether `az` trusts the organization's certificate. Changes nothing    |
| `pwsh azure-cli/trust-corporate-ca.ps1`               | Make `az` trust it (`REQUESTS_CA_BUNDLE`). Then open a NEW terminal          |

Details: [`azure-cli/README.md`](../../azure-cli/README.md).

## 2. Sign in to Azure

| Command                            | Action                                                                |
| ---------------------------------- | --------------------------------------------------------------------- |
| `az login`                         | Interactive sign-in (`--tenant [tenant]` if your account has several) |
| `az account list -o table`         | Subscriptions you can use                                             |
| `az account set -s [subscription]` | Pick the subscription of the cluster                                  |
| `az account get-access-token`      | Prints a token: the sign-in really works                              |

## 3. Connect to the cluster

Repeat steps 3 and 4 after EVERY `az aks get-credentials`: it rewrites the
kubeconfig entry and drops both the Entra ID login and the organization's
certificate.

| Command                                                   | Action                                                                                            |
| --------------------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `az aks list -o table`                                    | Clusters in the subscription, with their resource group                                           |
| `az aks get-credentials -g [resource-group] -n [cluster]` | Add the cluster to `~/.kube/config` and make it the current context                               |
| `kubelogin convert-kubeconfig -l azurecli`                | Reuse your `az login` for kubectl (no `--admin`: a client certificate cannot pass SSL inspection) |
| `kubectl -n [namespace] config get-contexts`              | List clusters/contexts                                                                            |
| `kubectl -n [namespace] config use-context [context]`     | Switch cluster                                                                                    |

## 4. Organization certificate for kubectl

Fixes `tls: failed to verify certificate: x509: certificate signed by unknown
authority`. Details: [`kubectl/README.md`](../../kubectl/README.md).

| Command                                                  | Action                                                                              |
| -------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `pwsh kubectl/trust-corporate-ca.ps1 -DiagnoseOnly`      | Show the API server chain and whether the kubeconfig CA accepts it. Changes nothing |
| `pwsh kubectl/trust-corporate-ca.ps1`                    | Add the organization's CA to the current cluster (backs up the kubeconfig first)    |
| `pwsh kubectl/trust-corporate-ca.ps1 -Context [context]` | Same, for another context                                                           |
| `kubectl -n [namespace] get nodes`                       | Test: lists the nodes when sign-in and certificate both work                        |

Never use `--insecure-skip-tls-verify`.

## 5. Nodes

| Command                                       | Action                                                              |
| --------------------------------------------- | ------------------------------------------------------------------- |
| `kubectl -n [namespace] get nodes -o wide`    | Nodes with status, version, IP and OS                               |
| `kubectl -n [namespace] describe node [node]` | Conditions (memory/disk pressure), allocated CPU/memory, pods on it |
| `kubectl -n [namespace] top nodes`            | CPU/memory in use (needs metrics-server, on by default in AKS)      |

## 6. Deployments

| Command                                                         | Action                                           |
| --------------------------------------------------------------- | ------------------------------------------------ |
| `kubectl -n [namespace] get deploy`                             | Deployments: ready / up-to-date / available      |
| `kubectl -n [namespace] get deploy [deployment] -o yaml`        | Full definition: image, env, resources, probes   |
| `kubectl -n [namespace] describe deploy [deployment]`           | Image, replicas, strategy, conditions and events |
| `kubectl -n [namespace] rollout status deploy/[deployment]`     | Wait for and follow a rollout                    |
| `kubectl -n [namespace] rollout history deploy/[deployment]`    | Revisions                                        |
| `kubectl -n [namespace] rollout undo deploy/[deployment]`       | Go back to the previous revision                 |
| `kubectl -n [namespace] rollout restart deploy/[deployment]`    | Recreate every pod                               |
| `kubectl -n [namespace] scale deploy/[deployment] --replicas=0` | Stop it (scale back up with the original number) |

## 7. ReplicaSets

A deployment creates one ReplicaSet per revision; the ReplicaSet creates the
pods. When the deployment shows 0 available, its newest ReplicaSet's events
often say why no pod was created (quota, admission policy).

| Command                                            | Action                                                       |
| -------------------------------------------------- | ------------------------------------------------------------ |
| `kubectl -n [namespace] get rs`                    | ReplicaSets: desired / current / ready                       |
| `kubectl -n [namespace] get rs -l app=[app-label]` | Only those of one app (label from the deployment's selector) |
| `kubectl -n [namespace] describe rs [replicaset]`  | Pod template, and events such as `FailedCreate`              |

## 8. Pods

| Command                                             | Action                                                                            |
| --------------------------------------------------- | --------------------------------------------------------------------------------- |
| `kubectl -n [namespace] get pods`                   | Pods: ready, status, restarts, age                                                |
| `kubectl -n [namespace] get pods -o wide`           | Plus node and IP                                                                  |
| `kubectl -n [namespace] get pods -w`                | Watch status changes live (Ctrl+C to stop)                                        |
| `kubectl -n [namespace] get pods --show-labels`     | Labels, to filter with `-l`                                                       |
| `kubectl -n [namespace] describe pod [pod]`         | Containers, state, last state, probes, mounts and Events: the first thing to read |
| `kubectl -n [namespace] get pod [pod] -o yaml`      | Everything, including `status.containerStatuses`                                  |
| `kubectl -n [namespace] top pod [pod] --containers` | CPU/memory per container                                                          |

## 9. Logs

| Command                                                      | Action                                                             |
| ------------------------------------------------------------ | ------------------------------------------------------------------ |
| `kubectl -n [namespace] logs [pod]`                          | Logs of the pod (single container)                                 |
| `kubectl -n [namespace] logs [pod] -c [container]`           | Logs of one container (pods with several, sidecars)                |
| `kubectl -n [namespace] logs -f [pod] --tail=200`            | Follow, starting with the last 200 lines                           |
| `kubectl -n [namespace] logs [pod] --previous`               | Logs of the PREVIOUS run: the crash that caused a restart          |
| `kubectl -n [namespace] logs [pod] --since=15m --timestamps` | Last 15 minutes, with timestamps                                   |
| `kubectl -n [namespace] logs deploy/[deployment]`            | Logs of one pod of the deployment                                  |
| `kubectl -n [namespace] logs -l app=[app-label] --prefix`    | Logs of every pod with that label, each line prefixed with its pod |

## 10. When a pod does not start

Read in this order: `get pods` (STATUS column) → `describe pod` (Events at the
bottom, Last State) → `logs --previous` → `get events`.

| Status / reason                       | Meaning                                         | Check                                                                                                               |
| ------------------------------------- | ----------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `Pending`                             | No node can take it                             | `describe pod`: `Insufficient cpu/memory` (requests too big), taints, node selector/affinity, PVC not bound         |
| `ImagePullBackOff`, `ErrImagePull`    | The node cannot download the image              | `describe pod`: wrong name/tag, or no pull access to the registry (ACR attached to the cluster, `imagePullSecrets`) |
| `CreateContainerConfigError`          | A referenced ConfigMap/Secret or key is missing | `describe pod` names it; `get configmap`, `get secret`                                                              |
| `Init:Error`, `Init:CrashLoopBackOff` | An init container fails                         | `logs [pod] -c [init-container]`                                                                                    |
| `CrashLoopBackOff`                    | The app starts and exits again and again        | `logs --previous`; `describe pod` > Last State > Exit Code                                                          |
| `OOMKilled` (exit code 137)           | Over its memory limit                           | Raise `resources.limits.memory`, or for Java cap the heap (`-XX:MaxRAMPercentage`)                                  |
| Exit code 1                           | The app failed on its own                       | `logs --previous`: stack trace, missing config                                                                      |
| `Running` but `0/1` ready             | Readiness probe failing                         | `describe pod`: `Readiness probe failed`; path/port of the probe, startup time (`startupProbe`)                     |
| Restarts while `Running`              | Liveness probe kills it                         | `describe pod`: `Liveness probe failed`; often a slow JVM start, add a `startupProbe`                               |
| `Terminating` for ever                | Finalizer or stuck node                         | `get pod [pod] -o yaml` > `finalizers`; tell the cluster owner before forcing anything                              |

| Command                                                                                       | Action                                                                        |
| --------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `kubectl -n [namespace] get events --sort-by=.lastTimestamp`                                  | Namespace events, newest last                                                 |
| `kubectl -n [namespace] get events --field-selector involvedObject.name=[pod]`                | Only the events of one pod                                                    |
| `kubectl -n [namespace] get events --field-selector type=Warning`                             | Only warnings                                                                 |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.status.containerStatuses[*].lastState}'` | Exit code and reason of the last crash                                        |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.spec.containers[*].resources}'`          | Requests and limits                                                           |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.spec.containers[*].image}'`              | Image actually used                                                           |
| `kubectl -n [namespace] get configmap`                                                        | ConfigMaps that exist                                                         |
| `kubectl -n [namespace] get secret`                                                           | Secrets that exist                                                            |
| `kubectl -n [namespace] get resourcequota`                                                    | Namespace limits that can block new pods                                      |
| `kubectl -n [namespace] get limitrange`                                                       | Namespace limits that can block new pods                                      |
| `kubectl -n [namespace] get pvc`                                                              | Volumes: `Pending` keeps the pod `Pending`                                    |
| `kubectl -n [namespace] get svc,endpoints`                                                    | Services and the pod IPs behind them (empty endpoints = no ready pod matches) |
| `kubectl -n [namespace] auth can-i get pods`                                                  | Whether you have permission                                                   |

Debug a container that crashes too fast to `exec` into, or has no shell:

| Command                                                                                      | Action                                                                            |
| -------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| `kubectl -n [namespace] debug -it [pod] --image=busybox --target=[container]`                | Ephemeral debug container that sees the target's processes                        |
| `kubectl -n [namespace] debug [pod] -it --copy-to=[pod]-debug --container=[container] -- sh` | Copy of the pod with a shell instead of the normal command (delete it afterwards) |
| `kubectl -n [namespace] delete pod [pod]-debug`                                              | Remove that copy                                                                  |

## 11. Inside a pod

| Command                                                     | Action                                                                        |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `kubectl -n [namespace] exec -it [pod] -- sh`               | Shell (`-c [container]` for a specific container; `bash` if the image has it) |
| `kubectl -n [namespace] exec [pod] -- env`                  | Environment variables of the container                                        |
| `kubectl -n [namespace] exec [pod] -- cat /etc/os-release`  | Base OS of the image                                                          |
| `kubectl -n [namespace] port-forward pod/[pod] 8080:8080`   | Reach the pod on `localhost:8080`                                             |
| `kubectl -n [namespace] port-forward svc/[service] 8080:80` | Reach a service on `localhost:8080`                                           |
| `kubectl -n [namespace] cp [pod]:/path/file ./file`         | Copy a file out of the pod (needs `tar` in the image)                         |

## 12. JDK version inside a pod

| Command                                                                     | Action                                                     |
| --------------------------------------------------------------------------- | ---------------------------------------------------------- |
| `kubectl -n [namespace] exec [pod] -- java -version`                        | Java version (printed on stderr, kubectl shows it)         |
| `kubectl -n [namespace] exec [pod] -c [container] -- java -version`         | Same, for a specific container                             |
| `kubectl -n [namespace] exec [pod] -- sh -c 'echo $JAVA_HOME'`              | Where the JDK is                                           |
| `kubectl -n [namespace] exec [pod] -- sh -c 'cat $JAVA_HOME/release'`       | Vendor and exact version (`JAVA_VERSION`, `IMPLEMENTOR`)   |
| `kubectl -n [namespace] exec [pod] -- cat /opt/java/openjdk/release`        | Same, Eclipse Temurin images (no shell needed)             |
| `kubectl -n [namespace] exec [pod] -- jcmd 1 VM.version`                    | Version of the RUNNING JVM (PID 1; full JDK images only)   |
| `kubectl -n [namespace] exec [pod] -- java -XshowSettings:vm -version`      | Max heap the JVM picks inside the container's memory limit |
| `kubectl -n [namespace] exec [pod] -- printenv JAVA_TOOL_OPTIONS JAVA_OPTS` | JVM options passed through the environment                 |

When `java` is not on PATH, find it with
`kubectl -n [namespace] exec [pod] -- sh -c 'ls -l /proc/1/exe'` (the binary of
the main process).
