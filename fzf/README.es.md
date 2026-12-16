# fzf

[English](README.md) · **Español**

[fzf](https://github.com/junegunn/fzf) es un **buscador difuso** de uso
general. Lee una lista de líneas, te deja filtrarla escribiendo e imprime lo
que seleccionas. Otras herramientas le pasan sus listas: archivos,
directorios, comandos, historial, etc.

## Cómo lo usa este repo

- Se instala con `mise use --global fzf` (`install.ps1`, Windows y Linux).
  Volver a ejecutarlo no hace nada salvo que haya una release más nueva.
- **yazi**: `z` (buscar archivos/carpetas) y `g z` / `Z` (directorios
  recientes a través de zoxide) abren fzf. Ver
  [`../yazi/README.es.md`](../yazi/README.es.md).
- **tmux** (Linux): la paleta de comandos de `Alt+Shift+P` es `tmux-fzf`.
  Ver [`../tmux/README.es.md`](../tmux/README.es.md).
- No se instalan atajos de shell (`fzf --bash` / `Ctrl+R` / `Ctrl+T`).

## Teclas

Defaults de fzf, verificados contra `fzf --man` (fzf 0.75).

| Tecla                                  | Acción                                                        |
| -------------------------------------- | ------------------------------------------------------------- |
| `Ctrl+J` / `Down`                      | Bajar                                                         |
| `Ctrl+K` / `Up`                        | Subir                                                         |
| `Ctrl+N` / `Ctrl+P`                    | Coincidencia siguiente / anterior                             |
| `Enter`                                | Aceptar                                                       |
| `Esc` / `Ctrl+C` / `Ctrl+G` / `Ctrl+Q` | Cancelar                                                      |
| `Tab` / `Shift+Tab`                    | Marcar y bajar / subir (solo con selección múltiple activada) |
| `Ctrl+U`                               | Borrar la búsqueda                                            |
| `Ctrl+W`                               | Borrar la palabra anterior                                    |

## Sintaxis de búsqueda

Los términos separados por espacios se combinan con AND.

| Búsqueda   | Coincide con                       |
| ---------- | ---------------------------------- |
| `abc`      | Difusa: `a`, `b`, `c` en ese orden |
| `'abc`     | Subcadena exacta `abc`             |
| `^abc`     | Empieza por `abc`                  |
| `abc$`     | Termina en `abc`                   |
| `!abc`     | No contiene `abc`                  |
| `a$ \| b$` | Termina en `a` O termina en `b`    |

**En `g z` / `Z` de yazi** fzf se ejecuta con `--exact`, así que un término
simple ya es una subcadena exacta y `'abc` lo vuelve difuso.

## Verificación rápida

```
fzf --version
```
