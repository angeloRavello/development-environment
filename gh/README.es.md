# GitHub CLI (`gh`)

[English](README.md) · **Español**

Guía rápida de autenticación. Comandos verificados contra `gh --help` en la versión instalada (2.100.0).

## Cómo lo conecta este repo

- `gh/install.ps1` instala `gh` con mise y desactiva su telemetría y sus avisos de actualización (`GH_TELEMETRY=false`, `GH_NO_UPDATE_NOTIFIER=1`, `GH_NO_EXTENSION_UPDATE_NOTIFIER=1`).
- `git/gitconfig` hace que **git siempre se autentique en GitHub a través de gh**: `credential.https://github.com.helper` y `credential.https://gist.github.com.helper` son `!gh auth git-credential`. Son las mismas entradas que escribe `gh auth setup-git`. Están versionadas porque `Sync-DotLink` vuelve a desplegar `~/.gitconfig`, y se perdería todo lo que `setup-git` hubiera agregado ahí. No ejecutes `gh auth setup-git`: ya no le queda nada que hacer.
- La línea vacía `helper =` que va antes anula el helper genérico `cache` solo para GitHub. Los demás hosts siguen usando `cache`.
- El token vive en el llavero del SO (Administrador de credenciales de Windows, o el llavero de Linux), no en un archivo.

## Una vez por máquina

```powershell
gh auth login -h github.com -p https -w
```

`-w` abre el navegador (flujo con código de dispositivo). Después verifica:

```powershell
gh auth status
git config --show-origin --get-all credential.https://github.com.helper
```

El segundo comando debe mostrar `!gh auth git-credential` procedente de `~/.gitconfig`.

## Autenticación

| Comando                                   | Acción                                                                                    |
| ----------------------------------------- | ----------------------------------------------------------------------------------------- |
| `gh auth login -h github.com -p https -w` | Inicia sesión con el navegador, git por HTTPS                                             |
| `gh auth status`                          | Cuenta activa, scopes, dónde se guarda el token                                           |
| `gh auth refresh -s <scope>`              | Agrega un scope, p. ej. `read:packages`, `delete_repo`                                    |
| `gh auth switch`                          | Cambia la cuenta activa (varias cuentas con sesión iniciada)                              |
| `gh auth token`                           | Imprime el token (para herramientas que lo necesitan, p. ej. `GH_TOKEN=$(gh auth token)`) |
| `gh auth logout`                          | Borra el token guardado                                                                   |

## Solución de problemas

| Síntoma                                               | Solución                                                                                                                                                                                                                                                                                                              |
| ----------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `git push` pide usuario/contraseña                    | `gh auth status` (vuelve a iniciar sesión); verifica el helper con el comando `git config` de arriba. Vuelve a ejecutar `pwsh ./main.ps1 -Tool git` si `~/.gitconfig` es una copia antigua                                                                                                                            |
| `remote: Permission denied` / falta un scope          | `gh auth refresh -s repo` (o el scope que indique el error)                                                                                                                                                                                                                                                           |
| `schannel: ... CRYPT_E_NO_REVOCATION_CHECK` (Windows) | Git no llega a los servidores de revocación de certificados (proxy, firewall, sin red). `git/install.ps1` pone `http.schannelCheckRevoke=best-effort` en `~/.gitconfig.local`: la revocación se sigue verificando cuando los servidores responden. Verifícalo con `git config --show-origin http.schannelCheckRevoke` |
