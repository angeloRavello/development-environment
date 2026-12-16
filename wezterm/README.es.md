# WezTerm — guía rápida

[English](README.md) · **Español**

Atajos definidos en `wezterm.lua`. El mismo esquema por capas que Windows
Terminal (`Ctrl+Shift+<letra>`); tmux usa las mismas letras con `Alt+Shift`
(`tmux/README.es.md`).

En una computadora corporativa (`CORPORATE__RESTRICTED=true` en
`application.properties`) WezTerm no se instala y su etapa lo elimina: ver
[WezTerm en una computadora corporativa](../README.es.md#wezterm-en-una-computadora-corporativa).

## Paneles

| Tecla                            | Acción                                   |
| -------------------------------- | ---------------------------------------- |
| `Ctrl+Shift+D`                   | Dividir a la derecha (directorio actual) |
| `Ctrl+Shift+S`                   | Dividir hacia abajo (directorio actual)  |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Panel anterior / siguiente, en orden     |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Panel de abajo / de arriba               |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Redimensionar el panel                   |
| `Ctrl+Shift+Z`                   | Zoom del panel (alternar)                |
| `Ctrl+Shift+W`                   | Cerrar el panel (sin confirmación)       |

## Pestañas

| Tecla                           | Acción                                                                 |
| ------------------------------- | ---------------------------------------------------------------------- |
| `Ctrl+Shift+T`                  | Pestaña nueva                                                          |
| `Ctrl+Shift+N` / `Ctrl+Shift+B` | Pestaña siguiente / anterior ("back")                                  |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`   | Pestaña siguiente / anterior (extra)                                   |
| `Ctrl+Shift+1`…`9`              | Ir a la pestaña N (default de WezTerm)                                 |
| `Ctrl+Shift+O`                  | Lanzador: pestaña nueva con otra shell (PowerShell 5 / cmd en Windows) |

## Otros

| Tecla                           | Acción                                                                                                                                                    |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+P`                  | Paleta de comandos                                                                                                                                        |
| `Ctrl+Shift+F`                  | Buscar en el historial de la terminal, sin distinguir mayúsculas como Windows Terminal (`Ctrl+R` en la barra alterna entre distinguir mayúsculas / regex) |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copiar / pegar                                                                                                                                            |
| `Ctrl+V`                        | **Sin** asignar: llega al programa. PowerShell pega con él; Neovim entra en modo visual de bloque                                                         |
| `Ctrl+Shift+X`                  | Modo copia (default de WezTerm)                                                                                                                           |
| `Ctrl+Shift+R`                  | Recargar la config (default de WezTerm)                                                                                                                   |
| `Alt+Enter`                     | Pantalla completa (default de WezTerm; misma tecla que Windows Terminal)                                                                                  |

Escritorio remoto / Cloud PC: cuando `SESSIONNAME` empieza por `RDP`,
`wezterm.lua` pone `animation_fps = 1` (por defecto 10), para que las
animaciones suavizadas no envíen cuadros extra por la conexión.

`wezterm show-keys` imprime todos los atajos activos. Defaults
sobrescritos: `Ctrl+Shift+N` (ventana nueva), `Ctrl+Shift+K` (borrar el
historial), `Ctrl+Shift+L` (overlay de depuración), `Ctrl+Shift+W` (cerrar
pestaña), `Ctrl+Shift+flechas` (mover el foco). Desactivado: `Ctrl+Alt+"`
(dividir): `AltGr` se reporta como `Ctrl+Alt` y `AltGr+Shift+'` escribe `¨`
en US-International; por el mismo motivo no se agrega ningún atajo con
`Ctrl+Alt`.
