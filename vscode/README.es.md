# Perfiles de VS Code — guía rápida

[English](README.md) · **Español**

Herramienta opcional: no está en la `A` del menú ni en `-All`.
`pwsh ./main.ps1 -Tool vscode` instala VS Code solo si falta (Windows: el
instalador por usuario de Microsoft, sin admin; Linux: el `.tar.gz` oficial
en `INSTALL_DIR/vscode`), luego configura Java/Maven, agrega dos perfiles y apaga Workspace Trust.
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

## Java y Maven

El perfil `Default` (y por lo tanto `NoAI-NoGit`, que comparte sus
extensiones) recibe la extensión Java de Red Hat (`redhat.java`, el servidor
de lenguaje jdtls) más Maven, Debugger, Test Runner y Project Manager for
Java. La misma configuración de JDK que Neovim: cada JDK de mise como runtime
(`java.configuration.runtimes`, el de `JAVA_HOME` como default), jdtls sobre
el JDK más alto >= 21 con 1G de heap (`JDTLS_XMX` para cambiarlo), Maven = el
`mvn` de mise en el PATH, telemetría de Red Hat apagada. `Lite` no tiene
extensiones: ahí Java es solo colores (ver abajo).

jdtls arranca en modo **LightWeight** (`java.server.launchMode`): solo
sintaxis (colores, outline, plegado, ir a un símbolo del archivo), sin
importar Maven, sin compilar. Abrir una carpeta de microservicios cuesta un
solo proceso chico.

| Cómo                                                                       | Acción                                                                              |
| -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `Ctrl+Shift+P` > `Java: Switch to Standard Mode`                           | jdtls completo ahora: importa los proyectos Maven, compila, refactors, debug, tests |
| Ícono `{ }` de Java en la barra de estado                                  | Lo mismo, con el mouse                                                              |
| `Ctrl+Shift+P` > `Developer: Reload Window`                                | Vuelve a LightWeight (no verificado aquí)                                           |
| `"java.server.launchMode": "Standard"` en la configuración de un workspace | Ese workspace siempre arranca en modo Standard                                      |
| `Ctrl+Shift+P` > `Java: Clean Java Language Server Workspace`              | jdtls perdido: borra su caché y reimporta                                           |

## Leer código sin servidor de lenguaje

Los colores no necesitan jdtls: VS Code colorea palabras clave, strings,
comentarios, nombres de clases y métodos en sus declaraciones, anotaciones y
tipos con su gramática de Java integrada. Lo único que agrega un servidor de
lenguaje es el coloreado semántico (un campo vs una variable local, una
llamada estática) y la navegación entre archivos. Entonces:

| Quieres                                   | Usa                                                                 |
| ----------------------------------------- | ------------------------------------------------------------------- |
| Solo colores, nada más corriendo          | `code --profile Lite <folder>`                                      |
| Colores + outline, todavía liviano        | Perfil `Default`, LightWeight (como queda instalado)                |
| Todo                                      | Perfil `Default` + `Java: Switch to Standard Mode`                  |

## Workspaces: varios microservicios y repos

Un archivo `.code-workspace` lista carpetas de cualquier lugar del disco
(cada una es una raíz en el Explorer, con su propio repo git):

```json
{
  "folders": [
    { "path": "ms-customers" },
    { "path": "ms-orders" },
    { "path": "D:/work/shared/common-lib" }
  ],
  "settings": {
    "java.import.exclusions": [
      "**/node_modules/**",
      "**/.metadata/**",
      "**/archetype-resources/**",
      "**/META-INF/maven/**",
      "**/ms-orders/**"
    ]
  }
}
```

Las rutas relativas son relativas al archivo `.code-workspace`. Ábrelo con
`code <name>.code-workspace` (o `File > Open Workspace from File...`).

| Quieres                                                | Cómo                                                                                 |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------ |
| Agregar una carpeta de cualquier lugar                 | `File > Add Folder to Workspace...`, luego `File > Save Workspace As...`             |
| Sacar una carpeta por completo                         | Clic derecho en su raíz en el Explorer > `Remove Folder from Workspace`              |
| Dejarla visible pero fuera de jdtls (modo Standard)    | Agrega `**/<folder>/**` a `java.import.exclusions` en los `settings` del workspace   |
| Cambiar entre grupos de servicios                      | Un archivo `.code-workspace` por grupo (p. ej. `payments.code-workspace`)            |

`java.import.exclusions` reemplaza la lista por defecto, así que conserva
sus cuatro entradas por defecto (arriba) cuando agregues las tuyas. En modo
Standard jdtls importa cada proyecto Maven de cada carpeta que no esté
excluida: con muchos servicios, excluye los que no estás tocando.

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
