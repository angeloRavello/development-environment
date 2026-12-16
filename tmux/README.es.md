# tmux — guía rápida

[English](README.md) · **Español**

Atajos definidos en `tmux.conf` (solo Linux). `Alt+Shift+<letra>` sin
prefijo (`bind -n`): las mismas letras que usan las terminales con
`Ctrl+Shift` (`windows-terminal/README.es.md`, `wezterm/README.es.md`). El
prefijo sigue siendo el `Ctrl+B` por defecto.

`Alt+<letra>` a secas se deja libre a propósito: LazyVim y sus pickers lo
usan (`Alt+J`/`Alt+K` mueven la línea, `Alt+N`/`Alt+P` referencia
siguiente/anterior, `Alt+H` archivos ocultos en los pickers), y ninguno usa
`Alt+Shift`.

## Paneles

| Tecla                           | Acción                                              |
| ------------------------------- | --------------------------------------------------- |
| `Alt+Shift+D`                   | Dividir a la derecha (directorio actual)            |
| `Alt+Shift+S`                   | Dividir hacia abajo (directorio actual)             |
| `Alt+Shift+H` / `Alt+Shift+L`   | Panel anterior / siguiente, en orden (da la vuelta) |
| `Alt+Shift+J` / `Alt+Shift+K`   | Panel de abajo / de arriba                          |
| `Alt+Shift+←` / `↓` / `↑` / `→` | Redimensionar el panel                              |
| `Alt+Shift+Z`                   | Zoom del panel (alternar)                           |
| `Alt+Shift+W`                   | Cerrar el panel (sin confirmación)                  |

## Ventanas

| Tecla                         | Acción                                |
| ----------------------------- | ------------------------------------- |
| `Alt+Shift+T`                 | Ventana nueva (directorio actual)     |
| `Alt+Shift+N` / `Alt+Shift+B` | Ventana siguiente / anterior ("back") |

## Otros

| Tecla              | Acción                                                                                                                                |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------- |
| `Alt+Shift+P`      | Paleta de comandos (tmux-fzf; prompt de comandos simple si falta fzf)                                                                 |
| `Ctrl+B` `[`       | Modo copia (`q` para salir)                                                                                                           |
| `Ctrl+B` `d`       | Desconectarse de la sesión (detach)                                                                                                   |
| `Ctrl+B` `I` / `U` | TPM: instalar / actualizar plugins                                                                                                    |
| Mouse              | Clic para enfocar, arrastrar bordes para redimensionar, rueda para desplazarse. Mantén `Shift` para seleccionar texto de forma nativa |

## Comandos para recordar

| Comando                                | Acción                                             |
| -------------------------------------- | -------------------------------------------------- |
| `tmux new -s <name>`                   | Sesión nueva con nombre                            |
| `tmux ls`                              | Listar sesiones                                    |
| `tmux a -t <name>`                     | Conectarse a una sesión                            |
| `tmux source ~/.config/tmux/tmux.conf` | Recargar la config dentro de un servidor en marcha |
