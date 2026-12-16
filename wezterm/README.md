# WezTerm — cheat sheet

**English** · [Español](README.es.md)

Keybindings set in `wezterm.lua`. Same layered scheme as Windows Terminal
(`Ctrl+Shift+<letter>`); tmux uses the same letters with `Alt+Shift`
(`tmux/README.md`).

On a corporate machine (`CORPORATE__RESTRICTED=true` in
`application.properties`) WezTerm is not installed and its stage removes it:
see [WezTerm on a corporate machine](../README.md#wezterm-on-a-corporate-machine).

## Panes

| Key                              | Action                          |
| -------------------------------- | ------------------------------- |
| `Ctrl+Shift+D`                   | Split right (current directory) |
| `Ctrl+Shift+S`                   | Split down (current directory)  |
| `Ctrl+Shift+H` / `Ctrl+Shift+L`  | Previous / next pane, in order  |
| `Ctrl+Shift+J` / `Ctrl+Shift+K`  | Pane below / above              |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Resize pane                     |
| `Ctrl+Shift+Z`                   | Zoom pane (toggle)              |
| `Ctrl+Shift+W`                   | Close pane (no confirmation)    |

## Tabs

| Key                             | Action                                                               |
| ------------------------------- | -------------------------------------------------------------------- |
| `Ctrl+Shift+T`                  | New tab                                                              |
| `Ctrl+Shift+N` / `Ctrl+Shift+B` | Next / previous ("back") tab                                         |
| `Ctrl+Tab` / `Ctrl+Shift+Tab`   | Next / previous tab (extra)                                          |
| `Ctrl+Shift+1`…`9`              | Jump to tab N (WezTerm default)                                      |
| `Ctrl+Shift+O`                  | Launcher: new tab with another shell (PowerShell 5 / cmd on Windows) |

## Other

| Key                             | Action                                                                                                             |
| ------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `Ctrl+Shift+P`                  | Command palette                                                                                                    |
| `Ctrl+Shift+F`                  | Find in the scrollback, case-insensitive like Windows Terminal (`Ctrl+R` in the bar cycles case-sensitive / regex) |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copy / paste                                                                                                       |
| `Ctrl+V`                        | **Not** bound: goes to the program. PowerShell pastes with it; Neovim starts visual-block mode                     |
| `Ctrl+Shift+X`                  | Copy mode (WezTerm default)                                                                                        |
| `Ctrl+Shift+R`                  | Reload config (WezTerm default)                                                                                    |
| `Alt+Enter`                     | Full screen (WezTerm default; same key as Windows Terminal)                                                        |

Remote Desktop / Cloud PC: when `SESSIONNAME` starts with `RDP`, `wezterm.lua`
sets `animation_fps = 1` (default 10), so eased animations do not stream
extra frames over the connection.

`wezterm show-keys` prints every active binding. Overridden defaults:
`Ctrl+Shift+N` (new window), `Ctrl+Shift+K` (clear scrollback),
`Ctrl+Shift+L` (debug overlay), `Ctrl+Shift+W` (close tab),
`Ctrl+Shift+arrows` (move focus). Disabled: `Ctrl+Alt+"` (split) — `AltGr`
is reported as `Ctrl+Alt` and `AltGr+Shift+'` types `¨` on US-International;
no `Ctrl+Alt` shortcuts are added for the same reason.
