# kubectl + Azure kubelogin — guía rápida

[English](README.md) · **Español**

Herramienta opcional: no está en el menú ni en `-All`. Instálala con
`pwsh ./main.ps1 -Tool kubectl` (para AKS también `azure-cli`:
`-Tool azure-cli,kubectl`). Instala `kubectl` y Azure `kubelogin` (el plugin
de credenciales que necesitan los clústeres AKS con Microsoft Entra ID) con
mise. Ninguno de los dos tiene telemetría. Guía paso a paso de AKS (login,
certificado, diagnóstico de pods): [`azure/AKS/README.es.md`](../azure/AKS/README.es.md).

## Conectarse a un clúster AKS

Primero inicia sesión en Azure (`az login`, ver
[`azure-cli/README.es.md`](../azure-cli/README.es.md)).

| Comando                                                                                                   | Acción                                                                                                         |
| --------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| `az aks get-credentials -g <resource-group> -n <cluster>`                                                 | Agrega el clúster a `~/.kube/config` y lo pone como contexto actual                                            |
| `kubelogin convert-kubeconfig -l azurecli`                                                                | Reutiliza tu `az login` para kubectl: sin otra ventana de navegador                                            |
| `kubelogin convert-kubeconfig -l devicecode`                                                              | Inicia sesión con un código de dispositivo (modo por defecto)                                                  |
| `kubelogin convert-kubeconfig -l interactive`                                                             | Inicia sesión con el navegador                                                                                 |
| `kubelogin convert-kubeconfig -l spn --client-id <app-id> -t <tenant-id> --client-certificate <cert.pfx>` | Service principal con certificado (PFX o PEM; la contraseña del PFX va en `AZURE_CLIENT_CERTIFICATE_PASSWORD`) |
| `kubelogin remove-cache-dir`                                                                              | Borra los logins en caché (cuenta equivocada, login caducado)                                                  |
| `az aks get-credentials -g <rg> -n <cluster> --admin`                                                     | Credenciales de admin locales, solo si el clúster permite cuentas locales                                      |

Vuelve a ejecutar `kubelogin convert-kubeconfig` después de cada
`az aks get-credentials`, porque ese comando reescribe la entrada de
usuario.

## Después de detener e iniciar el clúster

Iniciar o detener un clúster AKS no cambia tu kubeconfig, así que NO
ejecutes `az aks get-credentials` por reflejo: reescribe las entradas de
clúster y de usuario, y elimina tanto el login `azurecli` como la CA
corporativa (ver "Certificado TLS corporativo" más abajo).

1. Verifica que esté activo: `az aks show -g <rg> -n <cluster> --query "{power:powerState.code, state:provisioningState}" -o table`
   debe mostrar `Running` y `Succeeded`. Si dice `Stopped`: `az aks start -g <rg> -n <cluster>`
   y espera a que diga `Succeeded` (cuesta dinero; avisa a los demás si el clúster es compartido).
2. Pruébalo tal como está: `kubectl get nodes`. Si funciona, listo.
3. Si falla, el error indica qué hacer:

| Error                                           | Solución                                                                |
| ----------------------------------------------- | ----------------------------------------------------------------------- |
| `x509: certificate signed by unknown authority` | `pwsh kubectl/trust-corporate-ca.ps1`                                   |
| Token caducado, `401`, un pedido de login       | `az login`; si persiste, `kubelogin remove-cache-dir`                   |
| `no such host`, `timeout`, `connection refused` | Todavía está iniciando (vuelve al paso 1), o hay un problema de red/VPN |

Solo para un clúster nuevo o un kubeconfig dañado, ejecuta los tres, en este orden:

```powershell
az aks get-credentials -g <rg> -n <cluster> --overwrite-existing
kubelogin convert-kubeconfig -l azurecli
pwsh kubectl/trust-corporate-ca.ps1
```

## Comandos del día a día

| Comando                                                 | Acción                                                                                                 |
| ------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `kubectl config get-contexts`                           | Listar clústeres/contextos                                                                             |
| `kubectl config use-context <name>`                     | Cambiar de clúster                                                                                     |
| `kubectl config set-context --current --namespace=<ns>` | Namespace por defecto del contexto actual                                                              |
| `kubectl get pods -A`                                   | Pods de todos los namespaces                                                                           |
| `kubectl get pods -n <ns> -o wide`                      | Pods con nodo e IP                                                                                     |
| `kubectl describe pod <pod> -n <ns>`                    | Eventos: por qué un pod no arranca                                                                     |
| `kubectl logs -f <pod> -n <ns>`                         | Seguir los logs (`-c <container>` para pods con varios contenedores, `--previous` después de un crash) |
| `kubectl exec -it <pod> -n <ns> -- sh`                  | Shell dentro de un contenedor                                                                          |
| `kubectl port-forward svc/<service> 8080:80 -n <ns>`    | Acceder a un servicio en `localhost:8080`                                                              |
| `kubectl rollout restart deploy/<name> -n <ns>`         | Reiniciar un deployment                                                                                |
| `kubectl auth can-i <verb> <resource> -n <ns>`          | Verificar tus permisos                                                                                 |

## Detrás de un proxy corporativo

kubectl y kubelogin son programas en Go: leen `HTTPS_PROXY`, `HTTP_PROXY` y
`NO_PROXY` (defínelas como variables de usuario, ver el README de
azure-cli). Agrega a `NO_PROXY` las direcciones del API server de los
clústeres privados. Un proxy solo para un clúster va en el kubeconfig:

```powershell
kubectl config set-cluster <cluster> --proxy-url=http://proxy.company.com:8080
```

## Certificado TLS corporativo (inspección SSL)

Síntoma: `az login` funciona, pero `kubectl get ...` falla con `Unable to
connect to the server: tls: failed to verify certificate: x509: certificate
signed by unknown authority`.

Causa: `az aks get-credentials` escribe la CA propia del clúster en el
kubeconfig (`certificate-authority-data`), y con una CA ahí kubectl confía
**solo** en esa CA, nunca en el almacén de certificados de Windows. El proxy
de la empresa vuelve a firmar el certificado del API server (`*.azmk8s.io`)
con la CA de la empresa, que la CA del clúster no conoce.

| Comando                                               | Acción                                                                                                                                                                                                                                                |
| ----------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `pwsh kubectl/trust-corporate-ca.ps1 -DiagnoseOnly`   | Imprime la cadena de certificados del API server (contexto actual) y si la CA del kubeconfig la acepta. No cambia nada                                                                                                                                |
| `pwsh kubectl/trust-corporate-ca.ps1`                 | Lo mismo, y después agrega los certificados de la CA de la empresa (del almacén de Windows, los que confía el navegador) al `certificate-authority-data` de ese clúster. Antes hace una copia del kubeconfig en `<BACKUP_DIR>/<timestamp>/kubeconfig` |
| `pwsh kubectl/trust-corporate-ca.ps1 -Context <name>` | Otro contexto en lugar del actual                                                                                                                                                                                                                     |

Se conecta como lo hace kubectl: directamente, o a través de `HTTPS_PROXY`
cuando esa variable está definida (kubectl ignora el proxy de
Windows/navegador). Si esa ruta falla, prueba la otra e imprime el error de
cada una. Cuando las dos fallan, el API server está bloqueado antes de TLS:
pásale esos dos mensajes a IT.

Vuelve a ejecutarlo después de cada `az aks get-credentials`, que reescribe
la entrada del clúster. La CA del clúster se conserva, así que el kubeconfig
sigue funcionando fuera de la red de la empresa. Las credenciales de admin
(`--admin`, un certificado de cliente) no pueden funcionar a través de un
proxy con inspección TLS; usa el login de Entra ID
(`kubelogin convert-kubeconfig -l azurecli`). La solución limpia a largo
plazo es que IT excluya `*.azmk8s.io` de la inspección SSL.

En Linux sin una CA en el kubeconfig, agrega la raíz de la empresa al almacén
del sistema o apunta `SSL_CERT_FILE` a un bundle PEM que la contenga. Nunca
uses `--insecure-skip-tls-verify`.

## Solución de problemas

| Comando                        | Acción                                                                                      |
| ------------------------------ | ------------------------------------------------------------------------------------------- |
| `kubectl version`              | Versiones del cliente y del servidor (la parte del servidor necesita un login que funcione) |
| `kubectl get nodes -v=6`       | Muestra cada llamada HTTP: proxy, URL, código de estado                                     |
| `kubectl config view --minify` | El clúster, usuario y namespace del contexto actual                                         |
