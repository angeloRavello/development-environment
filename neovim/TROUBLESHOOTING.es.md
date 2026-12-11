# Neovim — diagnosticar una instalación rota

[English](TROUBLESHOOTING.md) · **Español**

Los errores al arrancar aparecen como notificaciones y desaparecen a los
pocos segundos. No se pierde nada: cada uno queda en un historial o en un
log. Sigue los pasos en orden y detente en el primero que muestre el
problema.

## 1. Leer los mensajes que desaparecieron

| Tecla / comando | Muestra |
| --- | --- |
| `<leader>n` | Historial de notificaciones (snacks): cada popup desde el arranque, con nivel y hora |
| `<leader>snh` / `<leader>snl` | Historial de mensajes de Noice / solo el último mensaje |
| `<leader>sna` | Todos los mensajes que ha visto Noice, incluidos los que ocultó |
| `:messages` | La lista de mensajes propia de Neovim (`:messages clear` para vaciarla) |
| `:Lazy` | Gestor de plugins: las entradas en rojo fallaron al instalarse o cargarse; presiona `L` para el log de actualizaciones |
| `:Mason` | Instalador de herramientas (servidores LSP, formateadores): los paquetes fallidos aparecen con su error |

Copia el primer ERROR que encuentres: los errores posteriores suelen ser
consecuencia de él.

## 2. Ejecutar los health checks

| Comando | Verifica |
| --- | --- |
| `:LazyHealth` | Los plugins, más las verificaciones propias de cada plugin |
| `:checkhealth` | Todo (lento) |
| `:checkhealth vim.lsp` (`:LspInfo`) | Qué servidores de lenguaje se conectaron al búfer actual, y por qué no |
| `:checkhealth mason` | Herramientas que Mason necesita en el PATH (`git`, `curl`, `tar`, `unzip`/`7z`, `node`/`npm`, `java`, `python`) |
| `:checkhealth nvim-treesitter` | La CLI de `tree-sitter` y el compilador de C (ver el README principal) |

Exporta el informe completo a un archivo, para comparar máquinas o
compartirlo:

```powershell
nvim --headless "+checkhealth" "+w! $HOME/nvim-health.txt" +qa
```

Después busca `ERROR` en el archivo. Al ejecutarse sin interfaz, algunos
errores son esperables e inofensivos: `setup did not run`,
`vim.ui.input`/`vim.ui.select` no asignados a Snacks,
`kitty graphics protocol`, `is not ready` (sin UI), y
`Tool not found: 'gs'` / `'mmdc'` (vistas previas opcionales de PDF y
Mermaid en snacks.image).

## 3. Reinstalar los plugins y ver los errores en la terminal

```powershell
nvim --headless "+Lazy! sync" +qa
```

Esto imprime cada error de clonado/compilación directamente en la consola,
sin popups. Una carpeta de plugin que termina en `.cloning` (en
`<data>/lazy`, ver el paso 6) es un clon interrumpido: bórrala y vuelve a
ejecutar el comando.

## 4. Logs en disco

`:lua =vim.fn.stdpath("log")` imprime la carpeta (con las variables XDG de
este repo en Windows es `~/.local/state/nvim-data`).

| Archivo | Lo escribe | Abrir con |
| --- | --- | --- |
| `nvim.log` | El propio Neovim (crashes, errores de RPC) | `:e` con la ruta |
| `lsp.log` | Los servidores de lenguaje (jdtls, pyright, lua-ls) | `:LspLog` |
| `mason.log` | Descargas e instalaciones de Mason | `:MasonLog` |
| `conform.log` | Formateadores (markdownlint-cli2, stylua, ...) | `:ConformInfo` muestra su ruta y las últimas líneas |

## 5. Causas conocidas en una máquina nueva

| Síntoma | Causa | Solución |
| --- | --- | --- |
| Mason: fallan `markdownlint-cli2`, `pyright` o `markdown-toc`; no se encuentra `npm` | Estos tres son paquetes de npm, y Mason usa el `npm` del PATH | `pwsh ./main.ps1 -Tool node` (también lo arrastra `-Tool neovim` cuando no encuentra `node`), abre una terminal nueva y vuelve a abrir nvim: Mason reintenta los paquetes que faltan al arrancar, o ejecuta `:MasonInstall <package>` |
| `tree-sitter-cli not found` / `program not found` (cl.exe) | No hay CLI de tree-sitter ni compilador de C | `pwsh ./main.ps1 -Tool tree-sitter,zig,neovim` (ver "Parsers de Treesitter" en README.es.md) |
| jdtls nunca arranca en archivos Java | No hay ningún JDK >= 21 instalado con mise | `pwsh ./main.ps1 -Tool java`; verifícalo con `:checkhealth vim.lsp` |
| Fallan los pickers de grep/búsqueda de archivos (`<leader>/`) | `rg` (ripgrep) o `fd` no están en el PATH | `pwsh ./main.ps1 -Tool ripgrep,fd` (también los arrastra `-Tool neovim`), después una terminal nueva |
| Comportamiento antiguo o errores que ya estaban arreglados | Otro `nvim` va antes en el PATH (scoop, winget) | `Get-Command nvim -All` lista todas las copias; desinstala las que no estén bajo mise |
| Los cambios de config en el repo no hacen nada | Las configs se copian, no se enlazan | Vuelve a ejecutar `pwsh ./main.ps1 -Tool neovim` |
| Plugins a medio instalar después de un corte de red | Clon de git interrumpido | Paso 3 |
| `Error during download` en `treesitter/install` (Windows), `CRYPT_E_NO_REVOCATION_CHECK` | El `curl.exe` de Windows no llega al servidor de revocación de certificados (proxy, inspección SSL) | `pwsh ./main.ps1 -Tool neovim` (la etapa de variables de entorno escribe `ssl-revoke-best-effort` en `%USERPROFILE%\.curlrc`), después `:TSUpdate` |

## 6. Lado de la instalación y reinicio limpio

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
