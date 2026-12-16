# Git

[English](README.md) · **Español**

Qué configura este repo para git, y soluciones a los errores que ya resuelve. Valores verificados contra `git/gitconfig`, `git/install.ps1` y Git for Windows 2.49.

## Cómo lo instala este repo

- `git/install.ps1`: usa `git` si ya está en el PATH; si no, en Windows descarga PortableGit en `WINDOWS__INSTALL_DIR\git` y en Linux usa apt.
- `Sync-DotLink` despliega `git/gitconfig` en `~/.gitconfig` (el archivo anterior va al directorio de respaldos). Edita el archivo versionado, no `~/.gitconfig`, y después vuelve a ejecutar `pwsh ./main.ps1 -Tool git`.
- Los valores por máquina van a `~/.gitconfig.local` (no versionado), que `~/.gitconfig` incluye. Lo escribe `git/install.ps1`.

## Ajustes

| Clave                                  | Valor                                                             | Dónde                              | Por qué                                                                                                                                         |
| -------------------------------------- | ----------------------------------------------------------------- | ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| `init.defaultBranch`                   | `master`                                                          | `gitconfig`                        | Rama por defecto de los repos nuevos                                                                                                            |
| `pull.rebase`                          | `false`                                                           | `gitconfig`                        | `git pull` hace merge                                                                                                                           |
| `core.autocrlf`                        | `input`                                                           | `gitconfig`                        | Se hace commit con LF, nunca se convierte al hacer checkout                                                                                     |
| `core.editor`                          | `nvim`                                                            | `gitconfig`                        | Mensajes de commit en Neovim                                                                                                                    |
| `core.longpaths`                       | `true`                                                            | `gitconfig`                        | Rutas de más de 260 caracteres en Windows (`target/` de Maven, `node_modules`); no hace nada en Linux                                           |
| `credential.helper`                    | `cache --timeout=86400`                                           | `gitconfig`                        | Guarda en caché las credenciales 24 h para hosts que no son GitHub                                                                              |
| `credential.https://github.com.helper` | `!gh auth git-credential`                                         | `gitconfig`                        | La autenticación en GitHub (y gist) siempre pasa por GitHub CLI; ver `gh/README.es.md`                                                          |
| `user.name` / `user.email`             | de `GIT__NAME` / `GIT__EMAIL`                                     | `~/.gitconfig.local`               | Identidad por máquina desde `application.properties`                                                                                            |
| `http.schannelCheckRevoke`             | `best-effort`                                                     | `~/.gitconfig.local`, solo Windows | Ver solución de problemas abajo                                                                                                                 |
| `http.sslVerify`                       | `false` solo cuando `GIT__SSL_VERIFY=false`; ausente en otro caso | `~/.gitconfig.local`               | Interruptor opcional que DESACTIVA la verificación de certificados TLS para todos los remotos HTTPS; ver "Desactivar la verificación TLS" abajo |

Verificar de dónde sale cualquier valor:

```powershell
git config --show-origin --get <key>
git config --show-origin --list
```

## Solución de problemas

| Error                                                                                    | Causa                                                                                                                                                                                          | Solución                                                                                                                                                                                                                                                         |
| ---------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `schannel: next InitializeSecurityContext failed: CRYPT_E_NO_REVOCATION_CHECK` (Windows) | Git for Windows usa Schannel, que verifica la revocación de certificados contra los servidores CRL/OCSP de la CA. Un proxy, un firewall o la falta de red los bloquea y el handshake TLS falla | Ya lo pone `git/install.ps1`: `http.schannelCheckRevoke=best-effort` en `~/.gitconfig.local`. La revocación se sigue verificando cuando los servidores responden; solo se ignora un servidor inalcanzable. Más seguro que `false`, que desactiva la verificación |
| Lo mismo, antes de ejecutar la etapa git                                                 | `~/.gitconfig.local` aún no se ha escrito                                                                                                                                                      | Una sola vez: `git config --global http.schannelCheckRevoke best-effort` (la siguiente etapa git reemplaza `~/.gitconfig`; para entonces el valor ya está en `.gitconfig.local`)                                                                                 |
| `Filename too long` (Windows)                                                            | Ruta de más de 260 caracteres                                                                                                                                                                  | `core.longpaths = true` ya está en `gitconfig`. Otras herramientas también necesitan el flag del SO `LongPathsEnabled` (admin); `main.ps1` informa de su estado                                                                                                  |
| `git push` pide usuario/contraseña en GitHub                                             | Sin sesión en `gh`, o `~/.gitconfig` es una copia antigua                                                                                                                                      | `gh auth status`; `gh auth login -h github.com -p https -w`; vuelve a ejecutar `pwsh ./main.ps1 -Tool git`                                                                                                                                                       |
| `Author identity unknown` / autor equivocado                                             | Faltan `GIT__NAME` / `GIT__EMAIL`, o la etapa git no se ha ejecutado                                                                                                                           | Complétalos en `application.properties` (o vuelve a ejecutar `prereq`), después `pwsh ./main.ps1 -Tool git`                                                                                                                                                      |
| Un cambio hecho con `git config --global` desapareció                                    | `~/.gitconfig` se vuelve a desplegar desde `git/gitconfig`                                                                                                                                     | Pon los ajustes compartidos en `git/gitconfig` y los de cada máquina en `~/.gitconfig.local` (`git config --file ~/.gitconfig.local <key> <value>`)                                                                                                              |

No pongas `http.schannelCheckRevoke = best-effort` en el `gitconfig` compartido: es un valor de Git for Windows, y el git de upstream en Linux interpreta la clave como booleana y termina con "bad boolean config value".

## Desactivar la verificación TLS (`GIT__SSL_VERIFY`)

`GIT__SSL_VERIFY=true|false` en `application.properties` (obligatorio, sin distinguir mayúsculas, por defecto `true`; `prereq` lo pregunta).

- `false`: `git/install.ps1` escribe `http.sslVerify = false` en `~/.gitconfig.local` y registra un WARN en cada ejecución. Git acepta entonces CUALQUIER certificado para TODOS los remotos HTTPS, así que las credenciales y el código quedan expuestos a ataques man-in-the-middle. El `git/gitconfig` versionado nunca se toca.
- `true`: la siguiente etapa git quita `http.sslVerify` de `~/.gitconfig.local` si está (`git config --file ~/.gitconfig.local --unset-all http.sslVerify`).
- Para volver a activar la verificación: pon `GIT__SSL_VERIFY=true` en `application.properties` (o responde `true` cuando `prereq` lo pregunte) y después `pwsh ./main.ps1 -Tool git`. Verifícalo con `git config --show-origin --get http.sslVerify` (sin salida = valor por defecto, verificación activada).
- Una clave ausente en un `application.properties` antiguo se trata como `true` con un WARN; vuelve a ejecutar `prereq`.

Primero las opciones más seguras: en Windows, Schannel ya usa el almacén de certificados de Windows (así que una CA corporativa instalada ahí funciona sin más); si no, confía en la CA con `git config --file ~/.gitconfig.local http.sslCAInfo <ca-bundle.pem>`, o desactiva la verificación solo para un host con `git config --file ~/.gitconfig.local http.https://host.example/.sslVerify false`.
