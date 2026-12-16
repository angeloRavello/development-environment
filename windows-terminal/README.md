# Windows Terminal — cheat sheet

**English** · [Español](README.es.md)

Keybindings applied by `install.ps1` (merged into WT's `settings.json`).
They follow one layered scheme shared with WezTerm and tmux: same letters,
different modifier.

| Layer                                | Modifier                        |
| ------------------------------------ | ------------------------------- |
| Terminal (Windows Terminal, WezTerm) | `Ctrl+Shift+<letter>`           |
| tmux (`tmux/README.md`)              | `Alt+Shift+<letter>`, no prefix |

## Panes

| Key                              | Action                                        |
| -------------------------------- | --------------------------------------------- |
| `Ctrl+Shift+D`                   | Split right                                   |
| `Ctrl+Shift+S`                   | Split down                                    |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Previous / next pane, in order (wraps around) |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Pane below / above                            |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Resize pane                                   |
| `Ctrl+Shift+Z`                   | Zoom pane (toggle)                            |
| `Ctrl+Shift+W`                   | Close pane                                    |

## Tabs

| Key                             | Action                                                  |
| ------------------------------- | ------------------------------------------------------- |
| `Ctrl+Shift+T`                  | New tab (default profile: PowerShell 7)                 |
| `Ctrl+Shift+O`                  | Profile menu: new PowerShell 7 / PowerShell 5 / cmd tab |
| `Ctrl+Shift+N` / `Ctrl+Shift+B` | Next / previous ("back") tab                            |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`   | Next / previous tab (extra)                             |

## Other

| Key                             | Action                                                                                         |
| ------------------------------- | ---------------------------------------------------------------------------------------------- |
| `Ctrl+Shift+P`                  | Command palette                                                                                |
| `Ctrl+Shift+F`                  | Find in the scrollback (case-insensitive by default)                                           |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copy / paste (`Ctrl+C` also copies while text is selected)                                     |
| `Ctrl+V`                        | **Not** bound: goes to the program. PowerShell pastes with it; Neovim starts visual-block mode |
| `Ctrl+Shift+PgUp` / `PgDn`      | Scroll one page (WT default)                                                                   |
| `Ctrl+,`                        | Settings (WT default)                                                                          |

## Overridden and unbound defaults

- Overridden: `Ctrl+Shift+D` (was duplicate tab), `Ctrl+Shift+K` (was clear
  buffer), `Ctrl+Shift+N` (was new window — use the palette or `wt`),
  `Ctrl+Shift+↑`/`↓` (was scroll one line).
- Unbound, so they reach tmux or the shell/nvim (also over SSH): `Alt+Shift+D`,
  `Alt+Shift+-`, `Alt+Shift+Plus`, `Alt+arrows`, `Alt+Shift+arrows`.
- Unbound, so `AltGr` types its character: `Ctrl+Alt+1`…`9` (jump to tab N)
  and `Ctrl+Alt+,` (open defaults file). Windows reports `AltGr` as
  `Ctrl+Alt`, and on the US-International layout `AltGr+1`…`9` / `AltGr+,`
  type `¡ ² ³ ¤ € ¼ ½ ¾ ‘` / `ç`. This repo adds no `Ctrl+Alt` shortcuts.
