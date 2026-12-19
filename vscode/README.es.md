# Perfiles de VS Code — guía rápida

[English](README.md) · **Español**

Herramienta opcional: no está en la `A` del menú ni en `-All`.
`pwsh ./main.ps1 -Tool vscode` instala VS Code solo si falta (Windows: el
instalador por usuario de Microsoft, sin admin; Linux: el `.tar.gz` oficial
en `INSTALL_DIR/vscode`), luego agrega dos perfiles y apaga Workspace Trust.
Un VS Code existente nunca se reinstala, y VS Code se sigue actualizando
solo. **Cierra todas las ventanas de VS Code antes de ejecutarlo**: un VS Code
abierto sobrescribe la lista de perfiles, así que los perfiles se omiten con
un WARN.

## Perfiles

| Perfil       | Extensiones                        | Qué se apaga                                                                                                                                                                                             | Para qué                                    |
| ------------ | ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------- |
| `Default`    | Las tuyas                          | Nada (solo Workspace Trust y telemetría, ver abajo)                                                                                                                                                      | El trabajo de todos los días                |
| `Lite`       | Ninguna (su propio conjunto vacío) | IA (chat, sugerencias en línea), git, búsqueda de actualizaciones de extensiones, recomendaciones, minimapa, breadcrumbs, detección de tareas/npm, descarga de tipos de TypeScript, página de bienvenida | Leer código: arranca rápido, mínima memoria |
| `NoAI-NoGit` | Compartidas con `Default`          | IA (chat, sugerencias en línea) y git                                                                                                                                                                    | Trabajo normal sin IA ni git                |

La configuración sale de `vscode/settings/lite.json` y
`vscode/settings/no-ai-no-git.json`. Volver a ejecutar la etapa pone esas
claves de nuevo y no toca el resto de tu configuración. `NoAI-NoGit` empieza
con una copia de tu configuración de `Default` (fuente, tema) cuando la etapa
lo crea; los cambios posteriores en `Default` no le llegan.

## Cambiar de perfil

| Cómo                                                                | Acción                                                              |
| ------------------------------------------------------------------- | ------------------------------------------------------------------- |
| `code --profile Lite <folder>`                                      | Abre una carpeta con el perfil `Lite`                               |
| `code --profile NoAI-NoGit <folder>`                                | Abre una carpeta con el perfil `NoAI-NoGit`                         |
| `code --profile Default <folder>`                                   | Vuelve a tu perfil normal                                           |
| `Ctrl+Shift+P` > `Profiles: Switch Profile...`                      | Cambia el perfil de la ventana actual                               |
| Ícono de engranaje (abajo a la izquierda) > `Profiles` > elige uno  | Lo mismo, con el mouse                                              |
| `code --profile Lite --disable-extensions <folder>`                 | Todavía más liviano: todas las extensiones apagadas en esa ventana  |

VS Code recuerda el perfil por carpeta: abre una carpeta una vez con
`--profile Lite` y desde entonces se abre con `Lite`, hasta que lo cambies.
El nombre del perfil actual aparece en el ícono de engranaje.

## Workspace Trust está apagado

`security.workspace.trust.enabled` está en `false` en el `settings.json` del
perfil `Default` (es una configuración de aplicación: aplica a todos los
perfiles). VS Code ya no pregunta "Do you trust the authors of the files in
this folder?" y nunca abre una carpeta en Restricted Mode. El costo: las
tareas, configuraciones de depuración y extensiones se ejecutan en
**cualquier** carpeta que abras, incluido un repo que acabas de descargar.
Para volver a activarlo, ponlo en `true` en `Settings`.

La telemetría también está apagada (`telemetry.telemetryLevel: off`,
`workbench.enableExperiments: false`, `vscode/settings/default.json`).

## Eliminar un perfil

`Ctrl+Shift+P` > `Profiles: Delete Profile...` y elígelo (o ícono de
engranaje > `Profiles`, el perfil, `Delete`). Ejecutar la etapa de nuevo lo
vuelve a crear.
