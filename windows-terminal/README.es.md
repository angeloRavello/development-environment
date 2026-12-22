# Windows Terminal — guía rápida

[English](README.md) · **Español**

Atajos aplicados por `install.ps1` (fusionados en el `settings.json` de WT).
Siguen un esquema por capas compartido con WezTerm y tmux: mismas letras,
distinto modificador.

| Capa                                 | Modificador                      |
| ------------------------------------ | -------------------------------- |
| Terminal (Windows Terminal, WezTerm) | `Ctrl+Shift+<letra>`             |
| tmux (`tmux/README.es.md`)           | `Alt+Shift+<letra>`, sin prefijo |

## Paneles

| Tecla                            | Acción                                              |
| -------------------------------- | --------------------------------------------------- |
| `Ctrl+Shift+D`                   | Dividir a la derecha, mismo perfil y carpeta        |
| `Ctrl+Shift+S`                   | Dividir hacia abajo, mismo perfil y carpeta         |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Panel anterior / siguiente, en orden (da la vuelta) |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Panel de abajo / de arriba                          |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Redimensionar el panel                              |
| `Ctrl+Shift+Z`                   | Zoom del panel (alternar)                           |
| `Ctrl+Shift+W`                   | Cerrar el panel                                     |

## Pestañas

| Tecla                             | Acción                                                                                               |
| --------------------------------- | ---------------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+T`                    | Pestaña nueva (perfil por defecto: cmd, con el `cmd-init` de nav)                                    |
| `Ctrl+Shift+O`                    | Menú de perfiles: pestaña nueva de PowerShell 7 / PowerShell 5 / cmd / Git Bash                      |
| `Ctrl+Shift+N` / `Ctrl+Shift+B`   | Pestaña siguiente / anterior ("back")                                                                |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`     | Pestaña siguiente / anterior (extra)                                                                 |
| `pw7` / `pw5` (escrito)           | Pestaña nueva de PowerShell 7 / Windows PowerShell en la carpeta actual ([nav](../nav/README.es.md)) |
| `Ctrl+Shift+P` -> "Duplicate tab" | Pestaña nueva del mismo perfil en la misma carpeta                                                   |

## Otros

| Tecla                           | Acción                                                                                            |
| ------------------------------- | ------------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+P`                  | Paleta de comandos: escribe para buscar cualquier acción, `Enter` la ejecuta                      |
| `Ctrl+Shift+F`                  | Buscar en el historial de la terminal (sin distinguir mayúsculas por defecto)                     |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copiar / pegar (`Ctrl+C` también copia mientras hay texto seleccionado)                           |
| `Ctrl+V`                        | **Sin** asignar: llega al programa. PowerShell pega con él; Neovim entra en modo visual de bloque |
| `Ctrl+Shift+PgUp` / `PgDn`      | Desplazar una página (default de WT)                                                              |
| `Ctrl+,`                        | Configuración (default de WT)                                                                     |
| `Alt+Enter` / `F11`             | Pantalla completa (default de WT; WezTerm también usa `Alt+Enter`)                                |

## Perfiles y paneles

- Perfil por defecto: **cmd**, arrancado como
  `cmd.exe /k "%USERPROFILE%\.local\bin\cmd-init.cmd"` (prompt con la ruta,
  alias de doskey, navegador `t`: ver [`../nav/README.es.md`](../nav/README.es.md)).
  "PowerShell 7" sigue en el menú de `Ctrl+Shift+O`.
- Perfil **Git Bash**, también en ese menú: `"<git>\bin\bash.exe" -i -l` del
  Git portable que `git/install.ps1` extrae en `<INSTALL_DIR>\git` (git no se
  instala con mise: ningún backend de mise descomprime PortableGit, y MinGit no
  trae bash); si falta, del Git for Windows al que resuelve `git` (se omite con
  un WARN si no hay ninguno).
  No le informa su carpeta a WT, así que un panel dividido desde Git Bash
  arranca en `%USERPROFILE%`.
- cmd y Git Bash cierran su pestaña con `exit` sea cual sea el código de salida
  (`closeOnExit` `always`): los dos devuelven el código de error del último comando, y
  el default de WT dejaba la pestaña abierta con `You can now close this terminal with Ctrl+D, or press Enter to restart`.
- Los paneles **sin** foco muestran el texto normal en gris y un cursor hueco
  (`profiles.defaults.unfocusedAppearance`: `foreground` `#8A8A8A`,
  `cursorShape` `emptyBox`), así que con dos paneles lado a lado se nota cuál
  tiene el foco; la salida con colores mantiene sus colores. WT no tiene
  opción para el grosor ni el color del borde del panel.
- Las dos shells le informan su carpeta a WT (OSC 9;9), así que "Duplicate
  tab" y un panel dividido abren en la misma carpeta.

## Defaults sobrescritos y desasignados

- Sobrescritos: `Ctrl+Shift+D` (era duplicar pestaña), `Ctrl+Shift+K` (era
  borrar el búfer), `Ctrl+Shift+N` (era ventana nueva: usa la paleta o
  `wt`), `Ctrl+Shift+↑`/`↓` (era desplazar una línea).
- Desasignados, para que lleguen a tmux o a la shell/nvim (también por SSH):
  `Alt+Shift+D`, `Alt+Shift+-`, `Alt+Shift+Plus`, `Alt+flechas`,
  `Alt+Shift+flechas`.
- Desasignados, para que `AltGr` escriba su carácter: `Ctrl+Alt+1`…`9` (ir a
  la pestaña N) y `Ctrl+Alt+,` (abrir el archivo de defaults). Windows
  reporta `AltGr` como `Ctrl+Alt`, y en la distribución US-International
  `AltGr+1`…`9` / `AltGr+,` escriben `¡ ² ³ ¤ € ¼ ½ ¾ ‘` / `ç`. Este repo no
  agrega ningún atajo con `Ctrl+Alt`.
