# Neovim — diagnosticar una instalación rota

[English](TROUBLESHOOTING.md) · **Español**

Los errores al arrancar aparecen como notificaciones y desaparecen a los
pocos segundos. No se pierde nada: cada uno queda en un historial o en un
log. Sigue los pasos en orden y detente en el primero que muestre el
problema.

## 1. Leer los mensajes que desaparecieron

| Tecla / comando               | Muestra                                                                                                                |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `<leader>n`                   | Historial de notificaciones (snacks): cada popup desde el arranque, con nivel y hora                                   |
| `<leader>snh` / `<leader>snl` | Historial de mensajes de Noice / solo el último mensaje                                                                |
| `<leader>sna`                 | Todos los mensajes que ha visto Noice, incluidos los que ocultó                                                        |
| `:messages`                   | La lista de mensajes propia de Neovim (`:messages clear` para vaciarla)                                                |
| `:Lazy`                       | Gestor de plugins: las entradas en rojo fallaron al instalarse o cargarse; presiona `L` para el log de actualizaciones |
| `:Mason`                      | Instalador de herramientas (servidores LSP, formateadores): los paquetes fallidos aparecen con su error                |

Copia el primer ERROR que encuentres: los errores posteriores suelen ser
consecuencia de él.

## 2. Ejecutar los health checks

| Comando                             | Verifica                                                                                                        |
| ----------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `:LazyHealth`                       | Los plugins, más las verificaciones propias de cada plugin                                                      |
| `:checkhealth`                      | Todo (lento)                                                                                                    |
| `:checkhealth vim.lsp` (`:LspInfo`) | Qué servidores de lenguaje se conectaron al búfer actual, y por qué no                                          |
| `:checkhealth mason`                | Herramientas que Mason necesita en el PATH (`git`, `curl`, `tar`, `unzip`/`7z`, `node`/`npm`, `java`, `python`) |
| `:checkhealth nvim-treesitter`      | La CLI de `tree-sitter` y el compilador de C (ver el README principal)                                          |

Exporta el informe completo a un archivo, para comparar máquinas o
compartirlo:

```powershell
nvim --headless "+checkhealth" "+w! $HOME/nvim-health.txt" +qa
```

Después busca `ERROR` en el archivo. Al ejecutarse sin interfaz, algunos
errores son esperables e inofensivos: `setup did not run`,
`vim.ui.input`/`vim.ui.select` no asignados a Snacks,
`kitty graphics protocol`, `is not ready` (sin UI). Todo lo que aparece bajo
`Snacks.image` también es esperable, con o sin interfaz: esta config apaga
las vistas previas de imágenes (`setup {disabled}`), pero la verificación
igual busca kitty/wezterm/ghostty, `magick`, `gs`, `pdflatex` y `mmdc`, y
ninguno hace falta.

## 3. Reinstalar los plugins y ver los errores en la terminal

```powershell
nvim --headless "+Lazy! sync" +qa
```

Esto imprime cada error de clonado/compilación directamente en la consola,
sin popups. Una carpeta de plugin que termina en `.cloning` (en
`<data>/lazy`, ver el paso 8) es un clon interrumpido: bórrala y vuelve a
ejecutar el comando.

## 4. Logs en disco

`:lua =vim.fn.stdpath("log")` imprime la carpeta (con las variables XDG de
este repo en Windows es `~/.local/state/nvim-data`).

| Archivo       | Lo escribe                                          | Abrir con                                           |
| ------------- | --------------------------------------------------- | --------------------------------------------------- |
| `nvim.log`    | El propio Neovim (crashes, errores de RPC)          | `:e` con la ruta                                    |
| `lsp.log`     | Los servidores de lenguaje (jdtls, pyright, lua-ls) | `:LspLog`                                           |
| `mason.log`   | Descargas e instalaciones de Mason                  | `:MasonLog`                                         |
| `conform.log` | Formateadores (markdownlint-cli2, stylua, ...)      | `:ConformInfo` muestra su ruta y las últimas líneas |

## 5. Causas conocidas en una máquina nueva

| Síntoma                                                                                     | Causa                                                                                                                                                 | Solución                                                                                                                                                                                                                              |
| ------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Mason: fallan `markdownlint-cli2`, `pyright` o `markdown-toc`; no se encuentra `npm`        | Estos tres son paquetes de npm, y Mason usa el `npm` del PATH                                                                                         | `pwsh ./main.ps1 -Tool node` (también lo arrastra `-Tool neovim` cuando no encuentra `node`), abre una terminal nueva y vuelve a abrir nvim: Mason reintenta los paquetes que faltan al arrancar, o ejecuta `:MasonInstall <package>` |
| `tree-sitter-cli not found` / `program not found` (cl.exe)                                  | No hay CLI de tree-sitter ni compilador de C                                                                                                          | `pwsh ./main.ps1 -Tool tree-sitter,zig,neovim` (ver "Parsers de Treesitter" en README.es.md)                                                                                                                                          |
| jdtls nunca arranca en archivos Java                                                        | No hay ningún JDK >= 21 instalado con mise                                                                                                            | `pwsh ./main.ps1 -Tool java`; verifícalo con `:checkhealth vim.lsp`                                                                                                                                                                   |
| Fallan los pickers de grep/búsqueda de archivos (`<leader>/`)                               | `rg` (ripgrep) o `fd` no están en el PATH                                                                                                             | `pwsh ./main.ps1 -Tool ripgrep,fd` (también los arrastra `-Tool neovim`), después una terminal nueva                                                                                                                                  |
| Comportamiento antiguo o errores que ya estaban arreglados                                  | Otro `nvim` va antes en el PATH (scoop, winget)                                                                                                       | `Get-Command nvim -All` lista todas las copias; desinstala las que no estén bajo mise                                                                                                                                                 |
| Los cambios de config en el repo no hacen nada                                              | Las configs se copian, no se enlazan                                                                                                                  | Vuelve a ejecutar `pwsh ./main.ps1 -Tool neovim`                                                                                                                                                                                      |
| Plugins a medio instalar después de un corte de red                                         | Clon de git interrumpido                                                                                                                              | Paso 3                                                                                                                                                                                                                                |
| Mason: `failed to spawn process` `cmd="wget"` `ENOENT`                                      | No es el error real: Mason prueba `curl`, después `wget` (no existe en Windows), después `Invoke-WebRequest` de PowerShell, y muestra la última falla | `:MasonLog`: el error de `curl` justo antes es el real (normalmente la fila de `.curlrc` de abajo)                                                                                                                                    |
| `Error during download` en `treesitter/install` (Windows), `CRYPT_E_NO_REVOCATION_CHECK`    | El `curl.exe` de Windows no llega al servidor de revocación de certificados (proxy, inspección SSL)                                                   | `pwsh ./main.ps1 -Tool neovim` (la etapa de variables de entorno escribe `ssl-revoke-best-effort` en `%USERPROFILE%\.curlrc`), después `:TSUpdate`                                                                                    |
| Otros errores de treesitter (`Could not rename temp: EPERM`, `Lock file ... appears stale`) | Ver el paso 6                                                                                                                                         | Paso 6                                                                                                                                                                                                                                |

## 6. Parsers de treesitter: diagnosticar y arreglar

Un parser (`ninja.so`, `lua.so`, ...) se compila **una sola vez** y después
se carga desde el disco. Un parser que falló no queda instalado, así que
LazyVim lo vuelve a intentar **cada vez que abres nvim**: los mismos errores
vuelven en cada arranque hasta que una instalación termina bien. Sigue los
pasos en orden.

### 6.1 Encontrar el error

`:TSLog` solo guarda la sesión actual de nvim, en memoria: está vacío después
de reiniciar, y vacío cuando no se instaló nada (entonces no falta nada). Para
ver un error, provoca la instalación en la misma sesión primero: ejecuta
`:TSInstall! <lang>`, espera a que termine y luego `:TSLog` (los mensajes
también quedan en `<leader>sna` y `:messages`). Busca el error aquí:

| Error                                                                               | Causa                                                                                                 | Ir a                                             |
| ----------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- | ------------------------------------------------ |
| `Error during download` (`CRYPT_E_NO_REVOCATION_CHECK`, `SSL certificate problem`)  | El `curl.exe` de Windows detrás de un proxy o de inspección SSL                                       | Fila de `.curlrc` en el paso 5, después 6.4      |
| `Error during tarball extraction`                                                   | Descarga incompleta, o el antivirus bloqueó `tar`                                                     | 6.3, 6.4                                         |
| `Could not rename temp: EPERM: operation not permitted`                             | El antivirus todavía tiene abiertos los archivos extraídos, o quedó una carpeta de un intento fallido | 6.3, 6.4                                         |
| `Error during "tree-sitter build"` ... `Lock file '...' appears stale`              | Una compilación anterior murió a la mitad y dejó su archivo de bloqueo                                | 6.2, 6.3, 6.4                                    |
| `Error during "tree-sitter build"` ... `program not found` / errores del compilador | No hay compilador de C, o el antivirus bloquea `zig cc`                                               | Fila de `tree-sitter-cli not found` en el paso 5 |
| `Error during parser installation`                                                  | Otro nvim está usando el parser anterior                                                              | Cierra todos los nvim, después 6.4               |

### 6.2 Verificar qué `tree-sitter` usa nvim

Dentro de nvim:

```vim
:lua =vim.fn.exepath("tree-sitter")
```

- Una ruta con `mise`: la que instala este repo. Continúa con 6.3.
- Una ruta con `mason\bin`: LazyVim instaló su propia copia con Mason (lo
  hace cuando no encuentra `tree-sitter` en el PATH), y Mason la pone
  primero en el PATH de nvim. En `:Mason`, pon el cursor sobre
  `tree-sitter-cli` y presiona `X`. Después abre una terminal nueva y
  verifica `tree-sitter --version`.

Por qué queda el archivo de bloqueo: desde tree-sitter 0.27 el bloqueo es un
archivo normal que `tree-sitter build` borra al terminar. Una compilación que
muere (cerraste nvim, el antivirus detuvo el compilador) lo deja ahí, y la
siguiente compilación lo espera 30 segundos y luego falla.

### 6.3 Limpiar

1. Cierra **todos** los nvim.
2. Verifica que no haya una compilación corriendo todavía (si la hay,
   espera a que termine):

   ```powershell
   Get-Process tree-sitter, zig -ErrorAction SilentlyContinue
   ```

3. Borra los restos de la instalación fallida (aquí `ninja`; usa `*` para
   todos los parsers):

   ```powershell
   Remove-Item -Recurse -Force "$HOME\.cache\nvim\tree-sitter-ninja*"
   ```

4. Borra los archivos de bloqueo. La carpeta exacta está en el mensaje de
   error; normalmente es una de estas:

   ```powershell
   Remove-Item -Recurse -Force "$env:LOCALAPPDATA\tree-sitter\lock" -ErrorAction SilentlyContinue
   Remove-Item -Recurse -Force "$HOME\.cache\tree-sitter\lock" -ErrorAction SilentlyContinue
   ```

Si `Remove-Item` dice que un archivo está en uso, el antivirus todavía lo
tiene abierto: espera un minuto y vuelve a ejecutarlo.

### 6.4 Reinstalar y verificar

1. Abre nvim y ejecuta `:TSInstall! ninja` (`!` = reinstalar aunque ya exista).
2. Espera a que diga `Language installed`. No cierres nvim antes.
3. Ejecuta `:checkhealth nvim-treesitter`: el parser aparece en la lista.
4. Cierra nvim y vuelve a abrirlo: no aparece ningún mensaje de treesitter.

### 6.5 Si sigue fallando

El mismo error justo después de limpiar significa que algo detiene la
instalación cada vez. En una computadora corporativa normalmente es el
antivirus (CrowdStrike): pide a TI el evento de bloqueo de `tree-sitter.exe`,
`zig.exe`, `curl.exe` o `tar.exe` a esa hora, o una exclusión para
`~\.cache\nvim` (`:lua =vim.fn.stdpath("cache")` la muestra).

## 7. ¿Ya quedó resuelto?

Los logs y los historiales guardan los errores viejos, así que un error ahí
no significa que el problema siga. Verifica el estado actual:

| Área       | Verificación                                                           | Resuelto cuando                                                                |
| ---------- | ---------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Todo       | `:checkhealth` (se calcula en el momento, no se lee de un log)         | No hay `ERROR` fuera de los esperables que lista el paso 2                     |
| Treesitter | `:TSInstall! <lang>`, luego `:checkhealth nvim-treesitter`             | `Language installed` y el parser aparece en la lista                           |
| Mason      | En `:Mason`, `X` (desinstalar) y luego `i` (instalar) sobre un paquete | Aparece como instalado; `:MasonLog` no tiene errores nuevos con la hora actual |
| curl       | `curl.exe -fsSI https://github.com` en PowerShell                      | Imprime cabeceras `HTTP/...`, sin error                                        |
| Arranque   | Reinicia nvim, luego `<leader>n`                                       | No hay notificaciones de error nuevas                                          |

## 8. Lado de la instalación y reinicio limpio

1. Vuelve a ejecutar solo esta etapa y lee sus líneas de log:
   `pwsh ./main.ps1 -Tool neovim`. Cada línea tiene marca de tiempo. Una
   etapa fallida termina con `[ERROR] [neovim]` y aparece como `FAILED` en
   el resumen.
2. Verifica qué se usa realmente: `nvim --version` y
   `Get-Command nvim -All`.
3. Reinicio limpio (conserva tu config, vuelve a descargar los plugins y las
   herramientas de Mason): cierra nvim, renombra las carpetas de datos y de
   estado y vuelve a abrir nvim. Renombra, no borres, para poder volver
   atrás.

```powershell
nvim --headless "+lua io.write(vim.fn.stdpath('data') .. '\n' .. vim.fn.stdpath('state'))" +qa
# renombra las dos carpetas impresas, p. ej.:
Rename-Item "$HOME\.local\share\nvim-data" "nvim-data.bak"
Rename-Item "$HOME\.local\state\nvim-data" "nvim-data.bak"
```

## 9. Verificación final: validar toda la instalación

Ejecútala después de una primera instalación, o después de arreglar
cualquier cosa de arriba. Ve en orden; cada fila debe dar el resultado
esperado.

**En una terminal de PowerShell nueva** (los cambios del PATH solo llegan a
terminales nuevas):

| Verificación                        | Esperado                                                                 |
| ----------------------------------- | ------------------------------------------------------------------------ |
| `Get-Command nvim -All`             | Un solo `nvim`, bajo mise                                                |
| `nvim --version`                    | `NVIM v0.11.2` o más nuevo (requisito de LazyVim)                        |
| `tree-sitter --version`             | Una versión (necesaria para compilar parsers)                            |
| `zig version`                       | Una versión (compilador de C para los parsers, cuando no hay `gcc`/`cl`) |
| `node --version`                    | Una versión (paquetes npm de Mason)                                      |
| `rg --version` / `fd --version`     | Una versión cada uno (búsqueda de archivos y de texto)                   |
| `git --version`                     | Una versión (instalación y actualización de plugins)                     |
| `curl.exe -fsSI https://github.com` | Cabeceras `HTTP/...`, sin error                                          |

**En nvim:**

1. Abre nvim y espera a que ya no se esté instalando nada: `:Lazy` no tiene
   plugins en rojo, y `:Mason` no muestra nada en "Installing" ni paquetes
   fallidos.
2. `:lua =vim.fn.exepath("tree-sitter")`: la ruta contiene `mise`, no
   `mason\bin` (paso 6.2).
3. `:checkhealth nvim-treesitter`: sin `ERROR`, y los parsers aparecen en la
   lista.
4. `:checkhealth`: sin `ERROR` fuera de los esperables que lista el paso 2.
5. Cierra nvim y ábrelo de nuevo, dos veces: no aparece ninguna
   notificación, y `<leader>n` no tiene errores.

**Úsalo** (cada uno prueba una parte distinta):

| Haz                                   | Esperado                                                                 |
| ------------------------------------- | ------------------------------------------------------------------------ |
| Abre un archivo `.lua`                | Sintaxis con colores (treesitter); `:LspInfo` muestra `lua_ls` conectado |
| `<leader>ff`                          | El buscador de archivos lista los archivos de la carpeta                 |
| `<leader>/`                           | La búsqueda de texto encuentra coincidencias (ripgrep)                   |
| Abre un archivo `.md`                 | Encabezados, tablas y bloques de código renderizados                     |
| `<leader>cf` en un archivo modificado | El archivo se formatea, sin error                                        |

Todas las filas como se espera: la instalación está completa. Una fila que
falla indica el paso que hay que leer: herramientas en el PATH en el paso 5,
plugins en los pasos 1 y 3, Mason en los pasos 4 y 5, parsers en el paso 6.
