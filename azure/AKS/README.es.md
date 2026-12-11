# AKS — iniciar sesión, conectarse y diagnosticar

[English](README.md) · **Español**

Guía del día a día para un clúster AKS detrás de una red corporativa (Azure
Cloud PC, inspección SSL). Ejecuta los comandos `pwsh` desde la raíz de este
repo. Todo comando `kubectl` lleva `-n [namespace]` justo después de
`kubectl`, para no olvidar nunca el namespace: reemplaza `[namespace]`,
`[pod]`, `[container]`, `[deployment]`, `[replicaset]` y `[node]` con los
nombres reales. Para objetos de todo el clúster (nodos) `-n` se acepta y se
ignora.

## 1. Configuración inicial (una sola vez)

| Comando                                               | Acción                                                                             |
| ----------------------------------------------------- | ---------------------------------------------------------------------------------- |
| `git pull`                                            | Actualiza este repo                                                                |
| `pwsh ./main.ps1 -Tool azure-cli,kubectl`             | Instala `az`, `kubectl` y `kubelogin` (sin admin). Después abre una terminal NUEVA |
| `pwsh azure-cli/trust-corporate-ca.ps1 -DiagnoseOnly` | Verifica si `az` confía en el certificado de la organización. No cambia nada       |
| `pwsh azure-cli/trust-corporate-ca.ps1`               | Hace que `az` confíe en él (`REQUESTS_CA_BUNDLE`). Después abre una terminal NUEVA |

Detalles: [`azure-cli/README.es.md`](../../azure-cli/README.es.md).

## 2. Iniciar sesión en Azure

| Comando                            | Acción                                                            |
| ---------------------------------- | ----------------------------------------------------------------- |
| `az login`                         | Login interactivo (`--tenant [tenant]` si tu cuenta tiene varios) |
| `az account list -o table`         | Suscripciones que puedes usar                                     |
| `az account set -s [subscription]` | Elige la suscripción del clúster                                  |
| `az account get-access-token`      | Imprime un token: el login funciona de verdad                     |

## 3. Conectarse al clúster

Repite los pasos 3 y 4 después de CADA `az aks get-credentials`: reescribe la
entrada del kubeconfig y borra tanto el login de Entra ID como el certificado
de la organización.

| Comando                                                   | Acción                                                                                                    |
| --------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| `az aks list -o table`                                    | Clústeres de la suscripción, con su resource group                                                        |
| `az aks get-credentials -g [resource-group] -n [cluster]` | Agrega el clúster a `~/.kube/config` y lo pone como contexto actual                                       |
| `kubelogin convert-kubeconfig -l azurecli`                | Reutiliza tu `az login` para kubectl (sin `--admin`: un certificado de cliente no pasa la inspección SSL) |
| `kubectl -n [namespace] config get-contexts`              | Listar clústeres/contextos                                                                                |
| `kubectl -n [namespace] config use-context [context]`     | Cambiar de clúster                                                                                        |

## 4. Certificado de la organización para kubectl

Corrige `tls: failed to verify certificate: x509: certificate signed by
unknown authority`. Detalles: [`kubectl/README.es.md`](../../kubectl/README.es.md).

| Comando                                                  | Acción                                                                               |
| -------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `pwsh kubectl/trust-corporate-ca.ps1 -DiagnoseOnly`      | Muestra la cadena del API server y si la CA del kubeconfig la acepta. No cambia nada |
| `pwsh kubectl/trust-corporate-ca.ps1`                    | Agrega la CA de la organización al clúster actual (antes respalda el kubeconfig)     |
| `pwsh kubectl/trust-corporate-ca.ps1 -Context [context]` | Lo mismo, para otro contexto                                                         |
| `kubectl -n [namespace] get nodes`                       | Prueba: lista los nodos cuando el login y el certificado funcionan                   |

Nunca uses `--insecure-skip-tls-verify`.

## 5. Nodos

| Comando                                       | Acción                                                                        |
| --------------------------------------------- | ----------------------------------------------------------------------------- |
| `kubectl -n [namespace] get nodes -o wide`    | Nodos con estado, versión, IP y sistema operativo                             |
| `kubectl -n [namespace] describe node [node]` | Condiciones (presión de memoria/disco), CPU/memoria asignadas, pods que corre |
| `kubectl -n [namespace] top nodes`            | CPU/memoria en uso (necesita metrics-server, activo por defecto en AKS)       |

## 6. Deployments

| Comando                                                         | Acción                                                 |
| --------------------------------------------------------------- | ------------------------------------------------------ |
| `kubectl -n [namespace] get deploy`                             | Deployments: ready / up-to-date / available            |
| `kubectl -n [namespace] get deploy [deployment] -o yaml`        | Definición completa: imagen, env, recursos, probes     |
| `kubectl -n [namespace] describe deploy [deployment]`           | Imagen, réplicas, estrategia, condiciones y eventos    |
| `kubectl -n [namespace] rollout status deploy/[deployment]`     | Espera y sigue un rollout                              |
| `kubectl -n [namespace] rollout history deploy/[deployment]`    | Revisiones                                             |
| `kubectl -n [namespace] rollout undo deploy/[deployment]`       | Vuelve a la revisión anterior                          |
| `kubectl -n [namespace] rollout restart deploy/[deployment]`    | Recrea todos los pods                                  |
| `kubectl -n [namespace] scale deploy/[deployment] --replicas=0` | Lo detiene (vuelve a escalarlo con el número original) |

## 7. ReplicaSets

Un deployment crea un ReplicaSet por revisión; el ReplicaSet crea los pods.
Cuando el deployment muestra 0 disponibles, los eventos de su ReplicaSet más
nuevo suelen decir por qué no se creó ningún pod (cuota, política de
admisión).

| Comando                                            | Acción                                                  |
| -------------------------------------------------- | ------------------------------------------------------- |
| `kubectl -n [namespace] get rs`                    | ReplicaSets: desired / current / ready                  |
| `kubectl -n [namespace] get rs -l app=[app-label]` | Solo los de una app (label del selector del deployment) |
| `kubectl -n [namespace] describe rs [replicaset]`  | Plantilla del pod y eventos como `FailedCreate`         |

## 8. Pods

| Comando                                             | Acción                                                                                      |
| --------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `kubectl -n [namespace] get pods`                   | Pods: ready, estado, reinicios, antigüedad                                                  |
| `kubectl -n [namespace] get pods -o wide`           | Además nodo e IP                                                                            |
| `kubectl -n [namespace] get pods -w`                | Sigue los cambios de estado en vivo (Ctrl+C para salir)                                     |
| `kubectl -n [namespace] get pods --show-labels`     | Labels, para filtrar con `-l`                                                               |
| `kubectl -n [namespace] describe pod [pod]`         | Contenedores, estado, último estado, probes, montajes y Events: lo primero que hay que leer |
| `kubectl -n [namespace] get pod [pod] -o yaml`      | Todo, incluido `status.containerStatuses`                                                   |
| `kubectl -n [namespace] top pod [pod] --containers` | CPU/memoria por contenedor                                                                  |

## 9. Logs

| Comando                                                      | Acción                                                                   |
| ------------------------------------------------------------ | ------------------------------------------------------------------------ |
| `kubectl -n [namespace] logs [pod]`                          | Logs del pod (un solo contenedor)                                        |
| `kubectl -n [namespace] logs [pod] -c [container]`           | Logs de un contenedor (pods con varios, sidecars)                        |
| `kubectl -n [namespace] logs -f [pod] --tail=200`            | Seguir, empezando por las últimas 200 líneas                             |
| `kubectl -n [namespace] logs [pod] --previous`               | Logs de la ejecución ANTERIOR: la caída que provocó un reinicio          |
| `kubectl -n [namespace] logs [pod] --since=15m --timestamps` | Últimos 15 minutos, con hora                                             |
| `kubectl -n [namespace] logs deploy/[deployment]`            | Logs de un pod del deployment                                            |
| `kubectl -n [namespace] logs -l app=[app-label] --prefix`    | Logs de todos los pods con ese label, cada línea con el nombre de su pod |

## 10. Cuando un pod no levanta

Lee en este orden: `get pods` (columna STATUS) → `describe pod` (Events al
final, Last State) → `logs --previous` → `get events`.

| Estado / motivo                       | Significado                                                | Revisa                                                                                                            |
| ------------------------------------- | ---------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `Pending`                             | Ningún nodo puede recibirlo                                | `describe pod`: `Insufficient cpu/memory` (requests muy grandes), taints, node selector/affinity, PVC sin enlazar |
| `ImagePullBackOff`, `ErrImagePull`    | El nodo no puede descargar la imagen                       | `describe pod`: nombre/tag equivocado, o sin acceso al registry (ACR asociado al clúster, `imagePullSecrets`)     |
| `CreateContainerConfigError`          | Falta un ConfigMap/Secret referenciado o una de sus claves | `describe pod` lo nombra; `get configmap`, `get secret`                                                           |
| `Init:Error`, `Init:CrashLoopBackOff` | Falla un init container                                    | `logs [pod] -c [init-container]`                                                                                  |
| `CrashLoopBackOff`                    | La app arranca y termina una y otra vez                    | `logs --previous`; `describe pod` > Last State > Exit Code                                                        |
| `OOMKilled` (exit code 137)           | Superó su límite de memoria                                | Sube `resources.limits.memory`, o en Java limita el heap (`-XX:MaxRAMPercentage`)                                 |
| Exit code 1                           | La app falló por sí misma                                  | `logs --previous`: stack trace, configuración faltante                                                            |
| `Running` pero `0/1` ready            | Falla la readiness probe                                   | `describe pod`: `Readiness probe failed`; ruta/puerto de la probe, tiempo de arranque (`startupProbe`)            |
| Reinicios estando `Running`           | La liveness probe lo mata                                  | `describe pod`: `Liveness probe failed`; a menudo un arranque lento de la JVM, agrega una `startupProbe`          |
| `Terminating` para siempre            | Finalizer o nodo trabado                                   | `get pod [pod] -o yaml` > `finalizers`; avisa al dueño del clúster antes de forzar nada                           |

| Comando                                                                                       | Acción                                                                                   |
| --------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| `kubectl -n [namespace] get events --sort-by=.lastTimestamp`                                  | Eventos del namespace, los más nuevos al final                                           |
| `kubectl -n [namespace] get events --field-selector involvedObject.name=[pod]`                | Solo los eventos de un pod                                                               |
| `kubectl -n [namespace] get events --field-selector type=Warning`                             | Solo advertencias                                                                        |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.status.containerStatuses[*].lastState}'` | Exit code y motivo de la última caída                                                    |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.spec.containers[*].resources}'`          | Requests y limits                                                                        |
| `kubectl -n [namespace] get pod [pod] -o jsonpath='{.spec.containers[*].image}'`              | Imagen que realmente usa                                                                 |
| `kubectl -n [namespace] get configmap`                                                        | ConfigMaps que existen                                                                   |
| `kubectl -n [namespace] get secret`                                                           | Secrets que existen                                                                      |
| `kubectl -n [namespace] get resourcequota`                                                    | Límites del namespace que pueden bloquear pods nuevos                                    |
| `kubectl -n [namespace] get limitrange`                                                       | Límites del namespace que pueden bloquear pods nuevos                                    |
| `kubectl -n [namespace] get pvc`                                                              | Volúmenes: uno en `Pending` deja el pod en `Pending`                                     |
| `kubectl -n [namespace] get svc,endpoints`                                                    | Services y las IP de pods detrás de ellos (endpoints vacíos = ningún pod ready coincide) |
| `kubectl -n [namespace] auth can-i get pods`                                                  | Si tienes permiso                                                                        |

Depurar un contenedor que se cae demasiado rápido para entrar con `exec`, o
que no tiene shell:

| Comando                                                                                      | Acción                                                                       |
| -------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| `kubectl -n [namespace] debug -it [pod] --image=busybox --target=[container]`                | Contenedor de depuración efímero que ve los procesos del contenedor objetivo |
| `kubectl -n [namespace] debug [pod] -it --copy-to=[pod]-debug --container=[container] -- sh` | Copia del pod con un shell en lugar del comando normal (bórrala después)     |
| `kubectl -n [namespace] delete pod [pod]-debug`                                              | Borra esa copia                                                              |

## 11. Dentro de un pod

| Comando                                                     | Acción                                                                               |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------ |
| `kubectl -n [namespace] exec -it [pod] -- sh`               | Shell (`-c [container]` para un contenedor específico; `bash` si la imagen lo tiene) |
| `kubectl -n [namespace] exec [pod] -- env`                  | Variables de entorno del contenedor                                                  |
| `kubectl -n [namespace] exec [pod] -- cat /etc/os-release`  | Sistema operativo base de la imagen                                                  |
| `kubectl -n [namespace] port-forward pod/[pod] 8080:8080`   | Acceder al pod en `localhost:8080`                                                   |
| `kubectl -n [namespace] port-forward svc/[service] 8080:80` | Acceder a un service en `localhost:8080`                                             |
| `kubectl -n [namespace] cp [pod]:/path/file ./file`         | Copiar un archivo desde el pod (la imagen necesita `tar`)                            |

## 12. Versión del JDK dentro de un pod

| Comando                                                                     | Acción                                                                   |
| --------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| `kubectl -n [namespace] exec [pod] -- java -version`                        | Versión de Java (sale por stderr, kubectl la muestra)                    |
| `kubectl -n [namespace] exec [pod] -c [container] -- java -version`         | Lo mismo, para un contenedor específico                                  |
| `kubectl -n [namespace] exec [pod] -- sh -c 'echo $JAVA_HOME'`              | Dónde está el JDK                                                        |
| `kubectl -n [namespace] exec [pod] -- sh -c 'cat $JAVA_HOME/release'`       | Proveedor y versión exacta (`JAVA_VERSION`, `IMPLEMENTOR`)               |
| `kubectl -n [namespace] exec [pod] -- cat /opt/java/openjdk/release`        | Lo mismo, imágenes Eclipse Temurin (no necesita shell)                   |
| `kubectl -n [namespace] exec [pod] -- jcmd 1 VM.version`                    | Versión de la JVM EN EJECUCIÓN (PID 1; solo imágenes con JDK completo)   |
| `kubectl -n [namespace] exec [pod] -- java -XshowSettings:vm -version`      | Heap máximo que elige la JVM dentro del límite de memoria del contenedor |
| `kubectl -n [namespace] exec [pod] -- printenv JAVA_TOOL_OPTIONS JAVA_OPTS` | Opciones de la JVM pasadas por el entorno                                |

Si `java` no está en el PATH, encuéntralo con
`kubectl -n [namespace] exec [pod] -- sh -c 'ls -l /proc/1/exe'` (el binario
del proceso principal).
