# WezTerm — cheat sheet

Keybindings set in `wezterm.lua`. Same layered scheme as Windows Terminal
(`Ctrl+Shift+<letter>`); tmux uses the same letters with `Alt+Shift`
(`tmux/README.md`).

## Panes

| Key | Action |
| --- | --- |
| `Ctrl+Shift+D` | Split right (current directory) |
| `Ctrl+Shift+S` | Split down (current directory) |
| `Ctrl+Shift+H` / `Ctrl+Shift+L` | Previous / next pane, in order |
| `Ctrl+Shift+J` / `Ctrl+Shift+K` | Pane below / above |
| `Ctrl+Shift+←` / `↓` / `↑` / `→` | Resize pane |
| `Ctrl+Shift+Z` | Zoom pane (toggle) |
| `Ctrl+Shift+W` | Close pane (no confirmation) |

## Tabs

| Key | Action |
| --- | --- |
| `Ctrl+Shift+T` | New tab |
| `Ctrl+Shift+N` / `Ctrl+Shift+B` | Next / previous ("back") tab |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous tab (extra) |
| `Ctrl+Shift+1`…`9` | Jump to tab N (WezTerm default) |
| `Ctrl+Alt+1` / `2` / `3` | New PowerShell 7 / PowerShell 5 / cmd tab (Windows only) |

## Other

| Key | Action |
| --- | --- |
| `Ctrl+Shift+P` | Command palette |
| `Ctrl+Shift+F` | Search scrollback (WezTerm default) |
| `Ctrl+Shift+X` | Copy mode (WezTerm default) |
| `Ctrl+Shift+R` | Reload config (WezTerm default) |

`wezterm show-keys` prints every active binding. Overridden defaults:
`Ctrl+Shift+N` (new window), `Ctrl+Shift+K` (clear scrollback),
`Ctrl+Shift+L` (debug overlay), `Ctrl+Shift+W` (close tab),
`Ctrl+Shift+arrows` (move focus).
