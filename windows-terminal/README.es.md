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
| `Ctrl+Shift+D`                   | Dividir a la derecha                                |
| `Ctrl+Shift+S`                   | Dividir hacia abajo                                 |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Panel anterior / siguiente, en orden (da la vuelta) |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Panel de abajo / de arriba                          |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Redimensionar el panel                              |
| `Ctrl+Shift+Z`                   | Zoom del panel (alternar)                           |
| `Ctrl+Shift+W`                   | Cerrar el panel                                     |

## Pestañas

| Tecla                           | Acción                                                               |
| ------------------------------- | -------------------------------------------------------------------- |
| `Ctrl+Shift+T`                  | Pestaña nueva (perfil por defecto: PowerShell 7)                     |
| `Ctrl+Shift+O`                  | Menú de perfiles: pestaña nueva de PowerShell 7 / PowerShell 5 / cmd |
| `Ctrl+Shift+N` / `Ctrl+Shift+B` | Pestaña siguiente / anterior ("back")                                |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`   | Pestaña siguiente / anterior (extra)                                 |

## Otros

| Tecla                           | Acción                                                                                            |
| ------------------------------- | ------------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+P`                  | Paleta de comandos                                                                                |
| `Ctrl+Shift+F`                  | Buscar en el historial de la terminal (sin distinguir mayúsculas por defecto)                     |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copiar / pegar (`Ctrl+C` también copia mientras hay texto seleccionado)                           |
| `Ctrl+V`                        | **Sin** asignar: llega al programa. PowerShell pega con él; Neovim entra en modo visual de bloque |
| `Ctrl+Shift+PgUp` / `PgDn`      | Desplazar una página (default de WT)                                                              |
| `Ctrl+,`                        | Configuración (default de WT)                                                                     |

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
