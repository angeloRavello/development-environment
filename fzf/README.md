# fzf

**English** · [Español](README.es.md)

[fzf](https://github.com/junegunn/fzf) is a general-purpose **fuzzy
finder**. It reads a list of lines, lets you filter it by typing, and
prints what you select. Other tools hand it their lists: files, directories,
commands, history and so on.

## How this repo uses it

- Installed with `mise use --global fzf` (`install.ps1`, Windows and
  Linux). Rerunning it is a no-op unless a newer release exists.
- **yazi**: `z` (find files/folders) and `g z` / `Z` (recent directories
  through zoxide) open fzf. See [`../yazi/README.md`](../yazi/README.md).
- **tmux** (Linux): the `Alt+Shift+P` command palette is `tmux-fzf`. See
  [`../tmux/README.md`](../tmux/README.md).
- No shell key bindings (`fzf --bash` / `Ctrl+R` / `Ctrl+T`) are installed.

## Keys

fzf defaults, checked against `fzf --man` (fzf 0.75).

| Key                                    | Action                                                 |
| -------------------------------------- | ------------------------------------------------------ |
| `Ctrl+J` / `Down`                      | Move down                                              |
| `Ctrl+K` / `Up`                        | Move up                                                |
| `Ctrl+N` / `Ctrl+P`                    | Next / previous match                                  |
| `Enter`                                | Accept                                                 |
| `Esc` / `Ctrl+C` / `Ctrl+G` / `Ctrl+Q` | Cancel                                                 |
| `Tab` / `Shift+Tab`                    | Mark and move down / up (only when multi-select is on) |
| `Ctrl+U`                               | Clear the query                                        |
| `Ctrl+W`                               | Delete the previous word                               |

## Search syntax

Space-separated terms are combined with AND.

| Query      | Matches                            |
| ---------- | ---------------------------------- |
| `abc`      | Fuzzy: `a`, `b`, `c` in that order |
| `'abc`     | Exact substring `abc`              |
| `^abc`     | Starts with `abc`                  |
| `abc$`     | Ends with `abc`                    |
| `!abc`     | Does not contain `abc`             |
| `a$ \| b$` | Ends with `a` OR ends with `b`     |

**In yazi's `g z` / `Z`** fzf runs with `--exact`, so a plain term is
already an exact substring and `'abc` turns it back to fuzzy.

## Quick check

```
fzf --version
```
