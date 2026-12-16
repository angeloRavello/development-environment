# Neovim (LazyVim) — guía rápida

[English](README.md) · **Español**

Referencia rápida de los atajos que se olvidan con facilidad. `<leader>` es `Space`.
¿Perdido? Presiona `<leader>` y espera: which-key lista todas las teclas que pueden seguir.
Errores al arrancar, o una instalación rota: ver [TROUBLESHOOTING.es.md](TROUBLESHOOTING.es.md).

## Comandos para recordar

| Comando                        | Acción                                                     |
| ------------------------------ | ---------------------------------------------------------- |
| `:Lazy` (`<leader>l`)          | Gestor de plugins: actualizar, sincronizar, perfilar       |
| `:LazyExtras`                  | Activar/desactivar los extras de LazyVim                   |
| `:Mason` (`<leader>cm`)        | Instalar/actualizar servidores LSP, formateadores, linters |
| `:LazyHealth` / `:checkhealth` | Diagnosticar una configuración rota                        |
| `:LazyFormatInfo`              | Qué formateador se ejecuta para el búfer actual            |
| `:LazyRoot`                    | Muestra la raíz de proyecto detectada                      |

## Archivos, búferes y búsqueda

| Tecla                            | Acción                                            |
| -------------------------------- | ------------------------------------------------- |
| `<leader><space>` / `<leader>ff` | Buscar archivos (raíz del proyecto)               |
| `<leader>fF`                     | Buscar archivos (cwd)                             |
| `<leader>fr`                     | Archivos recientes                                |
| `<leader>,`                      | Búferes abiertos                                  |
| `<leader>/` / `<leader>sg`       | Grep (raíz del proyecto)                          |
| `<leader>sw`                     | Grep de la palabra bajo el cursor / la selección  |
| `<leader>sr`                     | Buscar y reemplazar en varios archivos (grug-far) |
| `<leader>sk`                     | Buscar atajos de teclado                          |
| `<leader>sR`                     | Reanudar el último picker                         |
| `<leader>:`                      | Historial de comandos                             |
| `<S-h>` / `<S-l>`                | Búfer anterior / siguiente                        |
| ``<leader>` ``                   | Cambiar al otro búfer (el alternativo)            |
| `<leader>bd` / `<leader>bo`      | Cerrar el búfer / cerrar todos los demás búferes  |

## Código (LSP)

| Tecla              | Acción                                                    |
| ------------------ | --------------------------------------------------------- |
| `gd` / `gr`        | Ir a la definición / referencias                          |
| `gI` / `gy` / `gD` | Ir a la implementación / definición de tipo / declaración |
| `K` / `gK`         | Documentación al pasar / ayuda de firma                   |
| `<leader>ca`       | Acción de código                                          |
| `<leader>cr`       | Renombrar símbolo                                         |
| `<leader>cf`       | Formatear el búfer o la selección                         |
| `<leader>cd`       | Diagnósticos de la línea                                  |
| `]d` / `[d`        | Diagnóstico siguiente / anterior                          |
| `<leader>xx`       | Lista de diagnósticos (Trouble)                           |
| `<leader>ss`       | Símbolos del archivo                                      |
| `<leader>cl`       | Información del LSP                                       |

## Edición

| Tecla             | Acción                                                |
| ----------------- | ----------------------------------------------------- |
| `s` / `S`         | Salto de Flash / selección treesitter de Flash        |
| `gcc` / `gc`      | Comentar/descomentar (línea / movimiento o selección) |
| `<A-j>` / `<A-k>` | Mover la línea o la selección abajo / arriba          |

## Copiar y pegar

LazyVim conecta los registros de nvim con el portapapeles de Windows
(`clipboard = "unnamedplus"`), así que `y` copia directo al portapapeles y `p`
pega desde él. `Ctrl+C` no copia en nvim: en modo normal no hace nada útil, en
modo inserción funciona como `Esc`. En una sesión SSH esa conexión está
apagada, así que usa la selección de la terminal de abajo.

| Tecla                                                  | Acción                                                                             |
| ------------------------------------------------------ | ---------------------------------------------------------------------------------- |
| `v` / `V` / `Ctrl+V`                                   | Iniciar una selección: caracteres / líneas completas / un bloque                   |
| Arrastrar con el mouse                                 | También inicia una selección `v` (el soporte de mouse está activado)               |
| `y`                                                    | Copiar la selección al portapapeles de Windows                                     |
| `yy` / `yiw` / `yip`                                   | Copiar la línea / la palabra / el párrafo, sin seleccionar                         |
| `p` / `P`                                              | Pegar después / antes del cursor                                                   |
| `Ctrl+Shift+V` (terminal)                              | Pegar en modo inserción, como texto escrito                                        |
| `Shift` + arrastrar con el mouse, luego `Ctrl+Shift+C` | Selección de la terminal, fuera de nvim: copia el texto tal como se ve en pantalla |

`y` copia el contenido real del archivo (el markdown fuente, con `#`, `|` y
backticks). La selección de la terminal copia lo que está dibujado, incluidos
los iconos renderizados, los bordes de las tablas y las líneas cortadas, así
que es mejor `y`.

## Actualizar todo

Cada capa se actualiza por separado; no hay un solo comando para todas. En
este orden:

| Comando                                        | Actualiza                                                                                                                          |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| `pwsh ./main.ps1 -Tool neovim` (en PowerShell) | El binario `nvim` (mise), el starter de LazyVim (`git pull`) y la config de este repo                                              |
| `:Lazy sync` (o `S` dentro de `:Lazy`)         | Todos los plugins, incluido LazyVim: instala los que faltan, actualiza y quita los que no se usan                                  |
| `:TSUpdate`                                    | Los parsers de treesitter. `:Lazy sync` ya lo ejecuta cuando se actualiza el propio nvim-treesitter                                |
| `:MasonUpdate`, luego `U` dentro de `:Mason`   | `:MasonUpdate` solo refresca la lista de paquetes; `U` actualiza todos los servidores LSP, formateadores y linters desactualizados |

Después de actualizar, reinicia nvim y ejecuta la verificación final de
[TROUBLESHOOTING.es.md](TROUBLESHOOTING.es.md#9-verificación-final-validar-toda-la-instalación).

## Ventanas, terminal y git

| Tecla                                 | Acción                                                   |
| ------------------------------------- | -------------------------------------------------------- |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | Moverse entre ventanas                                   |
| `<leader>-` / `<leader>\|`            | Dividir la ventana abajo / a la derecha                  |
| `<leader>wd`                          | Cerrar la ventana                                        |
| `<leader>wm`                          | Zoom de la ventana (alternar)                            |
| `<c-/>`                               | Mostrar/ocultar la terminal flotante (raíz del proyecto) |
| `<leader>gg`                          | Lazygit                                                  |
| `<leader>gb`                          | Git blame de la línea actual                             |
| `<leader>qs`                          | Restaurar la sesión de este directorio                   |
| `<leader>qq`                          | Salir de todo                                            |

## Interruptores (`<leader>u`)

| Tecla        | Acción                                                                         |
| ------------ | ------------------------------------------------------------------------------ |
| `<leader>uf` | Formatear al guardar                                                           |
| `<leader>uw` | Ajuste de línea                                                                |
| `<leader>us` | Ortografía (**desactivada por defecto**, también en markdown y commits de git) |
| `<leader>ud` | Diagnósticos                                                                   |
| `<leader>uh` | Inlay hints                                                                    |
| `<leader>uz` | Modo zen                                                                       |
| `<leader>ua` | Animaciones (desplazamiento suave y otras)                                     |

Sesiones remotas: cuando Neovim arranca dentro de Escritorio remoto / un
Cloud PC (`SESSIONNAME` empieza por `RDP`) o por SSH (`SSH_CONNECTION`
definida), `lua/config/options.lua` pone `vim.g.snacks_animate = false`, así
que el desplazamiento y las demás animaciones son instantáneos en lugar de
enviar cada cuadro. `<leader>ua` las vuelve a activar para esa sesión.

## Explorador de archivos (`<leader>e`)

| Tecla       | Acción                                                                                                                         |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `<leader>e` | Abre el explorador en la raíz del proyecto                                                                                     |
| `<leader>E` | Abre el explorador en el directorio de trabajo actual                                                                          |
| `H`         | Mostrar/ocultar archivos ocultos (dotfiles): **visibles por defecto**                                                          |
| `I`         | Mostrar/ocultar archivos ignorados por git (`application.properties`, `node_modules`, `target`, ...): **visibles por defecto** |

## Pickers (buscar archivos / grep)

| Tecla   | Acción                                                                                                                         |
| ------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `<a-h>` | Mostrar/ocultar archivos ocultos dentro del picker: **visibles por defecto**                                                   |
| `<a-i>` | Mostrar/ocultar archivos ignorados por git dentro del picker: **visibles por defecto** (la carpeta `.git` siempre queda fuera) |

Los defaults están en `config/lua/plugins/snacks.lua`.

## Markdown

| Tecla        | Acción                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `<leader>uM` | Activar/desactivar los diagnósticos de markdown, **desactivados por defecto**: markdownlint (reglas de estilo) y marksman (enlaces y anclas rotos, títulos duplicados). Mientras están desactivados, el explorador no muestra triángulos de advertencia en los `.md`. El formateo siempre se ejecuta                                                                                                                                                                     |
| `<leader>um` | Activar/desactivar render-markdown, **desactivado por defecto** (los archivos se abren como texto plano con todos los caracteres visibles: backticks, `**`, así las tablas alineadas se ven alineadas)                                                                                                                                                                                                                                                                   |
| `<leader>uw` | Activar/desactivar el ajuste de línea (los búferes markdown empiezan sin ajuste para que las filas de las tablas no se partan)                                                                                                                                                                                                                                                                                                                                           |
| `zl` / `zh`  | Desplazarse a la derecha / izquierda por una tabla ancha                                                                                                                                                                                                                                                                                                                                                                                                                 |
| `<leader>cp` | Vista previa en el navegador web (markdown-preview.nvim, del extra de markdown de LazyVim), en vivo mientras editas; otra vez para detenerla. Solo búferes markdown. Windows: se abre como pestaña nueva en el navegador que ya está abierto (el primero abierto entre Edge, Chrome, Firefox, Brave, Vivaldi, Opera; si no hay ninguno, Edge), lanzado directamente, no a través de `cmd.exe`; la URL también aparece en una notificación. Si no se abre nada, ver abajo |
| `<leader>cT` | Alinear todas las tablas del archivo (los pipes en una columna; nada más cambia). Solo a pedido, nunca al guardar. Necesita `rumdl` (`pwsh ./main.ps1 -Tool rumdl`); deshaz con `u`                                                                                                                                                                                                                                                                                      |

Los tres están desactivados por defecto y se activan para toda la sesión: `<leader>uM` (diagnósticos), `<leader>um` (renderizado), `<leader>us` (ortografía, solo la ventana actual). Para empezar con los diagnósticos activados, agrega `vim.g.markdown_diagnostics = true` en `config/lua/config/options.lua`. La ortografía solo revisa inglés (`spelllang = en`), así que el texto en español aparece como error.

Renderizado (`plugins/markdown.lua`), cuando está activado: las tablas se dibujan con bordes redondeados y siguen renderizadas en todos los modos, incluida la línea del cursor (render-markdown `render_modes = true`, anti-conceal desactivado).

También se configura ahí: los encabezados llevan un icono y un fondo de todo el ancho; los bloques de código llevan un borde fino más el icono y el nombre del lenguaje; las casillas se dibujan como iconos (el extra de markdown de LazyVim lo desactiva, así que se vuelve a activar); los callouts usan los defaults.

Vista web (`<leader>cp`) no hace nada: copia la URL de la notificación (`<leader>n` lista las anteriores) en el navegador. Si la página carga, solo falló abrir el navegador: no se encontró la ruta del navegador abierto en App Paths (`reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe" /ve`, `HKCU` para instalaciones por usuario), tampoco se encontró Edge y no se pudo abrir el navegador predeterminado. Si no aparece ninguna URL, el servidor de la vista previa no arrancó (el plugin no avisa; `:echo mkdp#rpc#get_server_status()` imprime `-1`). El servidor corre con `node` desde la carpeta `app` del plugin (`<nvim data>/lazy/markdown-preview.nvim/app`), que necesita sus paquetes npm: `:Lazy build markdown-preview.nvim` los instala (`npm install --omit=dev`, necesita `npm` en el PATH: `pwsh ./main.ps1 -Tool node`). `Cannot find module 'tslib'` en `:messages` significa que ese build no se ejecutó (`:checkhealth mkdp` igual dice OK en ese caso). Este repo reemplaza el build propio del plugin, que ejecuta `app/install.cmd` (`PowerShell -ExecutionPolicy Bypass` más `Invoke-Expression`, descargando un `.exe` del servidor sin firma): CrowdStrike lo bloqueó. El build nuevo también borra ese `.exe` (`app/bin`) si un build anterior lo dejó, porque el plugin lo preferiría sobre `node`. El plugin no se actualiza desde 2023.

Los links a otros archivos en la vista del navegador (el selector `English · Español`, `../java/README.es.md`, ...) abren una página `404`: el servidor de la vista previa solo sirve el búfer que se está previsualizando, no el repo. Abre el otro archivo en Neovim (`gf` con el cursor sobre la ruta del link) y presiona `<leader>cp` otra vez; al cambiar de búfer se cierra la vista anterior (el valor predeterminado del plugin `mkdp_auto_close = 1`).

Las imágenes (`snacks.image`) están **desactivadas**: esta configuración es para leer código y texto, así que no se carga nada para imágenes, PDF, LaTeX ni Mermaid. `:checkhealth snacks` igual lista herramientas de imagen que faltan (kitty/wezterm/ghostty, `magick`, `gs`, `pdflatex`, `mmdc`) bajo "Snacks.image": ignóralas.

## Maven (`pom.xml`)

| Tecla       | Acción                                                                            |
| ----------- | --------------------------------------------------------------------------------- |
| `gd` / `gf` | Salta al pom del `<module>`, el `<parent>` o la dependencia/plugin bajo el cursor |

## Parsers de Treesitter

LazyVim usa la rama `main` de nvim-treesitter: descarga cada gramática y la
compila en local. Requisitos (los verifica `:checkhealth nvim-treesitter`):
`tar`, `curl`, `tree-sitter-cli` >= 0.26.1 (lo instala la etapa
`tree-sitter` de este repo, no npm) y un compilador de C.

| Comando                        | Acción                                                               |
| ------------------------------ | -------------------------------------------------------------------- |
| `:checkhealth nvim-treesitter` | Verifica los requisitos de arriba                                    |
| `:TSInstall <lang>`            | Compila e instala un parser                                          |
| `:TSUpdate`                    | Actualiza los parsers instalados                                     |
| `:TSUninstall <lang>`          | Quita un parser (en Windows falla si está cargado; reinicia primero) |

Cómo se elige el compilador de C (`lua/config/options.lua`): si `CC` está
definida, gana. Si no, si `cl`, `gcc`, `cc` o `clang` están en el PATH, no
se hace nada. Si no, si `zig` está en el PATH, `CC` se pone a
`~/.config/nvim/bin/zig-cc.cmd` (Windows) o `zig-cc` (Linux), un wrapper que
quita el `--target=x86_64-pc-windows-msvc` que pasa la CLI de tree-sitter
(zig no lo entiende). Esto se define solo dentro de Neovim, nunca como
variable global.
