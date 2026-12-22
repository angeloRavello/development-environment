# RSCode — guía rápida

[English](README.md) · **Español**

Herramienta opcional: no está en la `A` del menú ni en `-All`. [RSCode](https://github.com/rokartur/rscode)
es VS Code 1.151 con la interfaz de Electron reemplazada por un único proceso
nativo en Rust dibujado con GPUI (el framework de interfaz de Zed); las
extensiones corren sin cambios en un extension host de Bun, y los webviews
(vista previa de Markdown) usan el motor web del sistema operativo (WebView2
en Windows). Es un proyecto joven, de un solo autor.

Se instala con el backend genérico `github:` de mise: RSCode no está en el
registro de mise ni en aqua, así que el archivo de la release se descarga sin
verificar checksum. Todo lo de abajo pasa por mise, nunca por el instalador
`.exe` propio de RSCode.

## Instalar, actualizar, reinstalar, eliminar

| Comando                                       | Acción                                                                                          |
| --------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| `pwsh ./main.ps1 -Tool rscode`                | Instala (la release más nueva) y apaga la búsqueda de actualizaciones propia de RSCode          |
| `rscode <folder>`                             | Abre una carpeta (terminal nueva después de la primera instalación)                             |
| `mise outdated github:rokartur/rscode`        | Muestra si hay una release más nueva; no instala nada                                           |
| `mise upgrade github:rokartur/rscode`         | Actualiza a la release más nueva; la versión anterior se borra después de `upgrade.prune_after` |
| `mise upgrade --prune github:rokartur/rscode` | Actualiza y borra la versión anterior en el momento                                             |
| `mise install --force github:rokartur/rscode` | Reinstala la versión actual (instalación dañada o borrada a medias)                             |
| `mise unuse --global github:rokartur/rscode`  | Elimina: lo quita de la config global de mise y lo desinstala                                   |
| `mise ls github:rokartur/rscode`              | Versiones instaladas                                                                            |

`mise upgrade` solo (sin nombre de herramienta) actualiza **todas** las
herramientas de mise, no solo RSCode. mise nunca actualiza nada por su
cuenta: la config dice `"github:rokartur/rscode" = "latest"`, que solo
significa "la release más nueva cuando la pidas".

## Java y Maven

La etapa también instala las extensiones de Java desde Open VSX
(`redhat.java`, Maven, Debugger, Test Runner, Project Manager for Java) y la
misma configuración de Java que VS Code: los JDK de mise como runtimes, jdtls
sobre el JDK más alto >= 21 con 1G de heap, modo **LightWeight** hasta
`Java: Switch to Standard Mode`. Verificado aquí: las extensiones se instalan
y el servidor de sintaxis de jdtls arranca con un proyecto Maven; el resto
(modo Standard, debug, tests) no se probó en RSCode. Los modos, leer sin
servidor de lenguaje (`rscode --disable-extensions <folder>`: la gramática de
Java integrada igual lo colorea) y los archivos `.code-workspace` (RSCode
también los abre) funcionan como en [`vscode/README.es.md`](../vscode/README.es.md).

## Configuración y datos

Tamaños de letra (editor, preview de Markdown, terminal, otros; la UI no escala),
y cómo ponerlos desde un solo valor: [FONT-SIZE.es.md](FONT-SIZE.es.md).

| Ruta                                  | Qué es                                                                      |
| ------------------------------------- | --------------------------------------------------------------------------- |
| `~/.rscode/User/settings.json`        | Configuración del usuario (mismas claves que VS Code)                       |
| `~/.rscode/extensions`                | Extensiones instaladas                                                      |
| `%LOCALAPPDATA%\RSCode\WebView2`      | Perfil de los webviews (solo Windows)                                       |

`mise unuse` elimina solo el programa. Para borrar también tu configuración y
extensiones, elimina esas carpetas (pwsh):
`Remove-Item -Recurse -Force ~/.rscode, "$env:LOCALAPPDATA\RSCode"`.

El instalador pone `"update.mode": "none"` en `settings.json` (primero hace un
respaldo en `BACKUP_DIR`; los comentarios del archivo no se conservan al
reescribirlo, y solo lo reescribe cuando el valor es distinto). Sin eso,
RSCode consulta el feed de releases de GitHub 30 s después de iniciar y
luego cada hora; una instalación desde el archivo, como esta, igual no puede
reemplazarse a sí misma, solo ofrece la descarga. No se encontró envío de
telemetría en v1.151.0.4.
