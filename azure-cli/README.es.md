# Azure CLI (`az`) — guía rápida

[English](README.md) · **Español**

Herramienta opcional: no está en el menú ni en `-All`. Instálala con
`pwsh ./main.ps1 -Tool azure-cli` (agrega `,kubectl` para AKS, ver
[`kubectl/README.es.md`](../kubectl/README.es.md)). Viene del zip/tarball
portable de la release de mise, que incluye su propio Python, así que no
hace falta admin. La telemetría y la encuesta están desactivadas
(`AZURE_CORE_COLLECT_TELEMETRY`, `AZURE_OUTPUT_SHOW_SURVEY_MESSAGE`).
Actualízala volviendo a ejecutar la etapa, nunca con `az upgrade`.

## Iniciar sesión

| Comando                                                                                  | Cuándo                                                                                                                           |
| ---------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `az login`                                                                               | Login interactivo. En Windows se abre un selector de cuentas de Windows (broker WAM); en Linux se abre tu navegador              |
| `az config set core.enable_broker_on_windows=false` y después `az login`                 | Windows: usar el navegador en lugar del selector de cuentas                                                                      |
| `az login --use-device-code`                                                             | No hay navegador utilizable (SSH, WSL, un navegador bloqueado): abre la URL impresa en cualquier dispositivo y escribe el código |
| `az login --tenant <tenant-id-or-domain>`                                                | Tu cuenta está en varios tenants, o un tenant concreto exige MFA                                                                 |
| `az login --allow-no-subscriptions`                                                      | La cuenta no tiene suscripción (solo trabajo a nivel de tenant, p. ej. `az ad`)                                                  |
| `az login --service-principal -u <app-id> --certificate <cert.pem> --tenant <tenant-id>` | Automatización con certificado. El PEM debe contener la clave privada y el certificado (ver abajo)                               |
| `az login --service-principal -u <app-id> -p <secret> --tenant <tenant-id>`              | Automatización con un client secret. `-p` ya no acepta un certificado                                                            |
| `az logout` / `az account clear`                                                         | Cierra la sesión de la cuenta actual / de todas las cuentas                                                                      |

Un certificado `.pfx` hay que convertirlo antes a PEM (clave + certificado
en un solo archivo):

```bash
openssl pkcs12 -in cert.pfx -out cert.pem -nodes
```

Guarda `cert.pem` fuera de cualquier repositorio de git: contiene la clave
privada.

## Cuentas y suscripciones

| Comando                          | Acción                                                       |
| -------------------------------- | ------------------------------------------------------------ |
| `az account show -o table`       | Cuenta, tenant y suscripción actuales                        |
| `az account list -o table`       | Todas las suscripciones que puedes usar                      |
| `az account set -s <name-or-id>` | Cambiar la suscripción por defecto                           |
| `az account get-access-token`    | Verificar que el login funciona de verdad (imprime un token) |

## Detrás de un proxy corporativo

`az` lee las variables de proxy estándar. Defínelas como variables de
**usuario** (sin admin) y después abre una terminal nueva:

```powershell
[Environment]::SetEnvironmentVariable("HTTPS_PROXY", "http://proxy.company.com:8080", "User")
[Environment]::SetEnvironmentVariable("HTTP_PROXY",  "http://proxy.company.com:8080", "User")
[Environment]::SetEnvironmentVariable("NO_PROXY",    "localhost,127.0.0.1,.company.com", "User")
```

Linux: `export HTTPS_PROXY=...` (las mismas tres) en `~/.bashrc`. Con
credenciales de proxy: `http://user:password@proxy.company.com:8080`
(codifica en URL los caracteres especiales; la contraseña queda guardada en
texto plano).

## Certificado TLS corporativo (inspección SSL)

Síntoma: `az login` (o cualquier comando de `az`) falla con
`certificate verify failed`, `CERTIFICATE_VERIFY_FAILED` o
`self-signed certificate in certificate chain`, mientras que el portal de
Azure funciona en el navegador.

Causa: el proxy de la empresa inspecciona el HTTPS. Vuelve a firmar cada
sitio con el certificado raíz propio de la empresa. El navegador confía en
esa raíz porque usa el almacén de certificados de Windows, donde IT la
instaló. `az` no: su Python incluido solo confía en su propia lista
(`certifi/cacert.pem`). Verifícalo en el navegador: en el portal de Azure,
candado > certificado > "Emitido por" (o la parte de arriba de la ruta de
certificación) muestra tu empresa en lugar de DigiCert o Microsoft.

**Solución (sin admin): un script.**

| Comando                                               | Acción                                                                                                                                                                                                                                                                                                                          |
| ----------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `pwsh azure-cli/trust-corporate-ca.ps1 -DiagnoseOnly` | Muestra la cadena de certificados de `login.microsoftonline.com`, `management.azure.com` y `graph.microsoft.com` (el sitio primero, la raíz al final) y dice, por sitio, si `az` confía en ella. No cambia nada                                                                                                                 |
| `pwsh azure-cli/trust-corporate-ca.ps1`               | El mismo diagnóstico y después la solución: guarda los certificados de la empresa en `~/.config/azure-cli/corporate-ca.pem`, escribe `~/.config/azure-cli/ca-bundle.pem` (la lista de az + esos certificados) y define la variable de usuario `REQUESTS_CA_BUNDLE` apuntando a él. Abre una terminal NUEVA y después `az login` |
| `pwsh azure-cli/trust-corporate-ca.ps1 -Refresh`      | Reconstruye el bundle a partir de los certificados guardados, sin conexión. `pwsh ./main.ps1 -Tool azure-cli` lo ejecuta después de cada actualización                                                                                                                                                                          |

Cómo leer el diagnóstico:

| Salida                                                       | Significado                                                                                     |
| ------------------------------------------------------------ | ----------------------------------------------------------------------------------------------- |
| `OK - the root is already trusted by az` en todos los sitios | No hay inspección SSL: el problema es otro. Ejecuta `az login --debug` y busca la URL que falla |
| `root NOT trusted by az - SSL inspection by: CN=<company>`   | El proxy de la empresa: la ejecución normal lo soluciona                                        |
| `could not connect`                                          | Problema de red o de proxy antes de TLS: ver "Detrás de un proxy corporativo"                   |

El script solo lee el almacén de certificados de Windows, a través de la
misma configuración de proxy del sistema que usa el navegador. El bundle
conserva todas las raíces públicas en las que `az` ya confiaba, así que
otras herramientas de Python que leen `REQUESTS_CA_BUNDLE` siguen
funcionando. Para deshacerlo: borra los dos archivos y la variable de
usuario `REQUESTS_CA_BUNDLE`.

Nunca lo "arregles" con `AZURE_CLI_DISABLE_CONNECTION_VERIFICATION`:
desactiva la verificación TLS para todas las peticiones.

El mismo certificado de la empresa lo necesitan otras herramientas detrás de
ese proxy: Java/Maven (copia `corporate-ca.pem` en `~/.config/java/certs` y
después `pwsh ./main.ps1 -Tool java`), y npm (`NODE_EXTRA_CA_CERTS`
apuntando a `corporate-ca.pem`).

## Solución de problemas

| Comando                | Acción                                                          |
| ---------------------- | --------------------------------------------------------------- |
| `az version`           | Versiones instaladas de la CLI y de las extensiones             |
| `az <command> --debug` | Traza HTTP completa: muestra el proxy, la URL y el error de TLS |
| `mise where azure-cli` | Carpeta de la CLI instalada                                     |
| `az config get`        | Ajustes guardados en `~/.azure/config`                          |
