# tmux — cheat sheet

**English** · [Español](README.es.md)

Keybindings set in `tmux.conf` (Linux only). `Alt+Shift+<letter>` with no
prefix (`bind -n`) — the same letters the terminals use with `Ctrl+Shift`
(`windows-terminal/README.md`, `wezterm/README.md`). The prefix stays the
default `Ctrl+B`.

Plain `Alt+<letter>` is left alone on purpose: LazyVim and its pickers use
it (`Alt+J`/`Alt+K` move line, `Alt+N`/`Alt+P` next/previous reference,
`Alt+H` hidden files in pickers), and none of them use `Alt+Shift`.

## Panes

| Key                             | Action                                        |
| ------------------------------- | --------------------------------------------- |
| `Alt+Shift+D`                   | Split right (current directory)               |
| `Alt+Shift+S`                   | Split down (current directory)                |
| `Alt+Shift+H` / `Alt+Shift+L`   | Previous / next pane, in order (wraps around) |
| `Alt+Shift+J` / `Alt+Shift+K`   | Pane below / above                            |
| `Alt+Shift+←` / `↓` / `↑` / `→` | Resize pane                                   |
| `Alt+Shift+Z`                   | Zoom pane (toggle)                            |
| `Alt+Shift+W`                   | Close pane (no confirmation)                  |

## Windows

| Key                           | Action                          |
| ----------------------------- | ------------------------------- |
| `Alt+Shift+T`                 | New window (current directory)  |
| `Alt+Shift+N` / `Alt+Shift+B` | Next / previous ("back") window |

## Other

| Key                | Action                                                                                        |
| ------------------ | --------------------------------------------------------------------------------------------- |
| `Alt+Shift+P`      | Command palette (tmux-fzf; plain command prompt if fzf is missing)                            |
| `Ctrl+B` `[`       | Copy mode (`q` to exit)                                                                       |
| `Ctrl+B` `d`       | Detach session                                                                                |
| `Ctrl+B` `I` / `U` | TPM: install / update plugins                                                                 |
| Mouse              | Click to focus, drag borders to resize, wheel to scroll. Hold `Shift` to select text natively |

## Commands to remember

| Command                                | Action                                |
| -------------------------------------- | ------------------------------------- |
| `tmux new -s <name>`                   | New named session                     |
| `tmux ls`                              | List sessions                         |
| `tmux a -t <name>`                     | Attach to a session                   |
| `tmux source ~/.config/tmux/tmux.conf` | Reload config inside a running server |
