# tmux — cheat sheet

Keybindings set in `tmux.conf` (Linux only). `Alt+<letter>` with no prefix
(`bind -n`) — the same letters the terminals use with `Ctrl+Shift`
(`windows-terminal/README.md`, `wezterm/README.md`). The prefix stays the
default `Ctrl+B`.

## Panes

| Key | Action |
| --- | --- |
| `Alt+D` | Split right (current directory) |
| `Alt+S` | Split down (current directory) |
| `Alt+H` / `J` / `K` / `L` | Move to pane left / down / up / right |
| `Alt+Shift+H` / `J` / `K` / `L` | Resize pane |
| `Alt+Z` | Zoom pane (toggle) |
| `Alt+W` | Close pane (no confirmation) |

## Windows

| Key | Action |
| --- | --- |
| `Alt+T` | New window (current directory) |
| `Alt+N` / `Alt+P` | Next / previous window |

## Other

| Key | Action |
| --- | --- |
| `Alt+Shift+P` | Command palette (tmux-fzf; plain command prompt if fzf is missing) |
| `Ctrl+B` `[` | Copy mode (`q` to exit) |
| `Ctrl+B` `d` | Detach session |
| `Ctrl+B` `I` / `U` | TPM: install / update plugins |
| Mouse | Click to focus, drag borders to resize, wheel to scroll. Hold `Shift` to select text natively |

## Commands to remember

| Command | Action |
| --- | --- |
| `tmux new -s <name>` | New named session |
| `tmux ls` | List sessions |
| `tmux a -t <name>` | Attach to a session |
| `tmux source ~/.config/tmux/tmux.conf` | Reload config inside a running server |

While tmux runs, these `Alt` keys never reach the program in the pane — for
example LazyVim's `Alt+J`/`Alt+K` (move line) or readline's `Alt+D`/`Alt+T`.
